# Steal My Customers! — Technical Architecture

## 1. Stack

| Layer | Technology |
| --- | --- |
| Language | Luau |
| Runtime | Roblox client + server |
| Source sync | Rojo 7 (`default.project.json`) |
| Version control | Git |
| Authoring tools | Roblox Studio, OpenCode |
| Persistence | DataStoreService (introduced in Phase 4) |
| Third-party libraries | None required for v1 |

## 2. Layering

```
┌──────────────────────────────────────────────────────────────┐
│ CLIENT — StarterPlayerScripts/Controllers, StarterGui          │
│ Controllers send intent, cache snapshots, render UI/world.     │
│ No authoritative state, no economy math, no trust in self.     │
└──────────────┬──────────────────────────────▲─────────────────┘
               │ RequestAction (RemoteFunction)
               │                              │ state snapshots (RemoteEvents)
┌──────────────▼──────────────────────────────┴─────────────────┐
│ SERVER — ServerScriptService/Bootstrap + Services              │
│ Owns all mutable state. Validates every request. Runs the      │
│ simulation. Emits snapshots. Persistence lives in DataService. │
└──────────────┬─────────────────────────────────────────────────┘
               │ DataStoreService
┌──────────────▼─────────────────────────────────────────────────┐
│ DATA — PlayerData records, leaderboard aggregation              │
└─────────────────────────────────────────────────────────────────┘

SHARED — ReplicatedStorage/Shared (Config, Types)
Required by both sides; no side effects, no service access.
```

## 3. Source tree

```
src/
├── ReplicatedStorage/
│   ├── Shared/
│   │   ├── Config/     GameConfig.luau, Balance.luau
│   │   └── Types/      Types.luau
│   └── Remotes/
│       └── Registry.luau
├── ServerScriptService/
│   ├── Services/       RestaurantService, EconomyService, ... (added per phase)
│   └── Bootstrap.server.luau
├── StarterPlayer/StarterPlayerScripts/
│   ├── Controllers/    HUDController, KitchenController, ... (added per phase)
│   └── Client.client.luau
└── StarterGui/         UI instances created at runtime by controllers
```

Rojo suffixes: `.server.luau` → `Script`, `.client.luau` → `LocalScript`, `.luau` → `ModuleScript`. Empty folders are kept in Git with `.gitkeep`, which Rojo ignores via `globIgnorePaths`.

Runtime containers declared directly in the Rojo map: `ReplicatedStorage.Assets`, `ServerStorage.Assets`, `Workspace.RestaurantPlots`, `Workspace.CustomerSpawns`.

## 4. Module contracts

**Service** (server ModuleScript):
```luau
{
    Name = "EconomyService",   -- required, unique
    Priority = 20,             -- optional, lower boots first (default 100)
    Init = function(self, context) end,  -- required; context:Get(name) for dependencies
    Start = function(self) end,          -- required; begin loops/listeners here
}
```

**Controller** (client ModuleScript):
```luau
{
    Name = "HUDController",
    Priority = 10,
    Init = function(self) end,   -- cache references, bind remotes
    Start = function(self) end,  -- build UI, begin rendering
}
```

`Bootstrap.server.luau` and `Client.client.luau` discover ModuleScripts in their respective folders, sort by `Priority` then name, call `Init` on all, then `Start` on all, with `pcall` per call. A module failing validation is skipped with a `warn`; one bad system cannot stop the rest of the game from booting. Dependencies are resolved through the context's `Get(name)` rather than circular `require`s.

## 5. Service catalog

| Service | Priority | Owns | Status |
| --- | --- | --- | --- |
| `DataService` | 10 | `PlayerData` cache, snapshot pushes | **Phase 1 implemented** (in-memory only) |
| `EconomyService` | 20 | Money ledger | **Phase 1 implemented** |
| `RestaurantService` | 30 | Plot assignment, levels, upgrades, signs | **Phase 1 implemented** |
| `RecipeService` | 35 | Server-only recipe catalog | **Phase 1 implemented** |
| `KitchenService` | 40 | Grill jobs, burger inventory | **Phase 1 implemented** |
| `CustomerService` | 50 | NPC lifecycle, patience, order indicator | **Phase 1 implemented** (walk-to, no pathfinding) |
| `OrderService` | 60 | Order queue, exactly-once serving reward | **Phase 1 implemented** |
| `ActionRouter` | 95 | Validated client ingress | **Phase 1 implemented** |
| `CompetitionService` | 70 | Lure/steal, cooldowns, defense | Phase 3 planned |
| `LeaderboardService` | 80 | Rankings | Phase 4 planned |
| `MatchService` | 90 | Round phase | Phase 4 planned |

Client controllers: `StateController` (snapshot cache), `HUDController` (UI and input), and `FeedbackController` (floating reward/arrival callouts). Server-only helpers: `RecipeCatalog.luau` and `EnvironmentBuilder.luau`. The latter owns the plaza, plots, props, lighting, and upgrade visuals while keeping the public API stable for gameplay services.

## 6. How components communicate

### Flow A — Client intent (request/response)

1. Player presses a key / taps a button. A controller calls `RequestAction:InvokeServer(payload)`.
2. The server's action router validates: caller identity, payload shape, action allow-list, cooldown, range, affordability.
3. The router calls the owning service method. The service mutates server state.
4. The function returns `{ ok = true, data = ... }` or `{ ok = false, reason = "..." }`.
5. The controller shows success/fail feedback. The client never computes the outcome itself.

Payload shape: `{ action: string, ...fields }`, e.g.
`{ action = "start_cook", restaurantId = "...", stationId = "...", recipeId = "..." }`.

### Flow B — Server state push (one-way snapshots)

1. A service changes state during the fixed-rate simulation tick (`GameConfig.TickRate`).
2. The service marks its snapshot dirty.
3. Once per tick, changed snapshots are fired on the matching `Registry` RemoteEvent.
4. Client controllers cache the latest snapshot and reconcile visuals/UI.
5. No per-frame UI rebuilds; rendering reads from cache.

Events: `PlayerDataUpdated`, `RestaurantUpdated`, `CustomerUpdated`, `OrderUpdated`, `KitchenUpdated`, `LeaderboardUpdated`, `MatchStateUpdated`, `Notify`.

### Flow C — Server-to-server

- Services reference each other only through `context:Get("ServiceName")` received in `Init`.
- No remotes between server modules; no `require` cycles.
- Example: `OrderService` asks `EconomyService` to debit recipe cost, then `KitchenService` to start a job.

### Flow D — Shared definitions

- `Config` and `Types` are required by both sides at startup.
- They contain values and type declarations only — no `game:GetService`, no event connections, no mutable state.

### Flow E — Persistence

- `DataService` is the only module that touches DataStoreService.
- Load on `PlayerAdded`; save on `PlayerRemoving` and on `GameConfig.SaveIntervalSeconds` autosave.
- `UpdateAsync` with a merge function prevents lost updates; `pcall` + bounded retry; defaults on failure with a `Notify` message.

## 7. Remote contract

Declared as instances in `default.project.json`, resolved by `Remotes/Registry.luau`.

| Remote | Kind | Direction | Payload |
| --- | --- | --- | --- |
| `RequestAction` | RemoteFunction | Client → Server | `{ action: string, ... }` → `ActionResult` |
| `PlayerDataUpdated` | RemoteEvent | Server → Client | PlayerData snapshot |
| `RestaurantUpdated` | RemoteEvent | Server → Client | Restaurant snapshot list |
| `CustomerUpdated` | RemoteEvent | Server → Client | Customer snapshot list |
| `OrderUpdated` | RemoteEvent | Server → Client | Order snapshot list |
| `KitchenUpdated` | RemoteEvent | Server → Client | Station snapshot list |
| `LeaderboardUpdated` | RemoteEvent | Server → Client | Ranked entries |
| `MatchStateUpdated` | RemoteEvent | Server → Client | `{ phase: string, timeLeft: number }` |
| `Notify` | RemoteEvent | Server → Client | `{ message: string, kind: string? }` |

**Rules:** never send internal state tables directly (send plain snapshots); validate caller identity on the server for every request; remote functions always return `ActionResult`; rate-limit actions per player.

## 8. Data model (server-owned)

```luau
type PlayerData = {
    UserId: number,
    DisplayName: string,
    Money: number,
    Reputation: number,
    Restaurant: RestaurantData?,
    Statistics: PlayerStatistics,
    JoinedAt: number,
}
```

`RestaurantData`, `CustomerData`, `OrderData`, `KitchenStationData`, `RecipeData` and `ActionResult` are declared in `Shared/Types/Types.luau`. Clients hold copies of snapshots for rendering only.

## 9. Security model

- Server is the only writer of money, prices, cook times, lure chances, and customer state.
- Every `RequestAction` goes through one router: allow-list of actions, schema validation, cooldown, range, affordability.
- Re-derive costs and outcomes on the server; clamp numeric inputs; reject malformed payloads.
- No sensitive or economy values in client scripts — client config contains presentation values only.
- Use `pcall` around persistence and external calls; fail closed with a clear reason.
- Flag insecure patterns in review: client-side price math, trusting `LocalPlayer` identity, unbounded remotes, direct DataStore access outside `DataService`.

## 10. Performance & visual considerations

- One fixed-rate simulation loop; batch snapshot sends per tick.
- Reuse customer/station visuals via templates in `ServerStorage.Assets` / `ReplicatedStorage.Assets`.
- Tween UI and dish movement; avoid per-frame `Instance.new` in hot paths.
- Cache all `WaitForChild` results at startup; no waits inside loops.
- Keep `Types.luau` side-effect free so both sides can require it cheaply.

## 11. Build & verification

```powershell
rojo build default.project.json -o StealMyCustomers.rbxl
```

Verified locally: `rojo build default.project.json -o StealMyCustomers.rbxl` succeeds (Rojo 7.7.1), `selene src` reports 0 errors/warnings/parse errors, and `stylua --check src` is clean.

Then in Roblox Studio: Play → Output should show **8 services** and **2 controllers**. `luau-analyze` cannot run on this machine because Smart App Control blocks that binary; Selene provides parse/lint coverage instead.

## 12. Current state — Phase 1

| Item | State |
| --- | --- |
| Rojo map + runtime containers | Done |
| Shared config + types | Done (4 players, burger recipe config) |
| Remote declarations + registry | Done |
| Service/controller bootstraps with discovery | Done |
| Restaurants, 500 starting coins, upgrades | Implemented |
| Customer NPC, burger order, cook, serve, reward | Implemented |
| Procedural plaza, plots, stations, signage, lighting | Implemented + visually redesigned |
| HUD with money/order/progress/buttons/toasts | Implemented |
| Two-player Studio playtest | Pending manual verification |
| DataStore persistence | Deferred to Phase 4 — progress resets on rejoin |
| Pathfinding, multiple recipes, competition | Deferred to Phases 2–3 |
