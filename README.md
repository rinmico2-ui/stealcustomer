# Steal My Customers!

A multiplayer Roblox restaurant tycoon. Players own restaurants on a shared street, attract NPC customers, take orders, cook and serve food, earn money, upgrade their businesses, and lure customers away from rivals.

> **Status: Phase 1 implemented — pending Roblox Studio verification.** A complete first playable loop exists: restaurant assignment, one NPC customer, burger ordering/cooking/serving, server-authoritative coins, and a real upgrade. **Persistence is intentionally not implemented; progress does not survive rejoining.** See [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md).

## Quick start

**Requirements:** Roblox Studio, Rojo 7 CLI, Git. Rojo 7.7.1, Luau 0.740, Selene 0.33.0 (light), and StyLua 2.6.0 are installed locally under `tools/` and on your user `PATH` — open a new shell to pick up the path. See [Dependencies](docs/DEPENDENCIES.md) for versions and a machine-specific Selene caveat.

```powershell
# Build a place file
rojo build default.project.json -o StealMyCustomers.rbxl

# Or use the repository launcher once tools/rojo/rojo.exe is installed
.\rojo.cmd build default.project.json -o StealMyCustomers.rbxl

# Live sync into Studio (connect with the Rojo plugin)
rojo serve
```

Open the generated `.rbxl` in Roblox Studio and press **Play**. The Output should show:

```
[Steal My Customers] Booted 9 server service(s).
[Steal My Customers] Booted 2 client controller(s).
```

The plaza, four restaurant plots, grills, upgrade stands, NPC customers, and HUD are all created at runtime — no manual Studio setup is required. Generated `.rbxl` / `.rbxlx` files are gitignored.

## Project structure

```
.
├── .opencode/
│   └── instructions.md               # Project development rules
├── src/
│   ├── ReplicatedStorage/
│   │   ├── Shared/
│   │   │   ├── Config/               # GameConfig.luau, Balance.luau
│   │   │   └── Types/                # Types.luau (shared data model)
│   │   └── Remotes/
│   │       └── Registry.luau         # Resolves remotes declared in default.project.json
│   ├── ServerScriptService/
│   │   ├── Services/                 # Data, Economy, Restaurant, Recipe, Kitchen,
│   │   │                             # Customer, Order, ActionRouter
│   │   ├── RecipeCatalog.luau        # Server-only burger definition
│   │   ├── EnvironmentBuilder.luau   # Procedural plaza and restaurant plots
│   │   └── Bootstrap.server.luau     # Service discovery + lifecycle
│   ├── StarterPlayer/StarterPlayerScripts/
│   │   ├── Controllers/              # StateController, HUDController, FeedbackController
│   │   └── Client.client.luau        # Controller discovery + lifecycle
│   └── StarterGui/                   # UI created by controllers at runtime
├── assets/                           # Source art/audio/meshes, not synced by Rojo
├── docs/
│   ├── GAME_DESIGN.md
│   ├── TECHNICAL_ARCHITECTURE.md
│   ├── DEVELOPMENT_ROADMAP.md
│   ├── CODING_STANDARDS.md
│   └── DEPENDENCIES.md
├── default.project.json              # Rojo project map
└── README.md
```

## Architecture at a glance

```
Client (intent + presentation)
   │  RequestAction (RemoteFunction) ──► server
   ◄── state snapshots (RemoteEvents) ── server
Server (authoritative services)
   │  DataStoreService (persistence)
Shared (config, types) — required by both sides, no side effects
```

Full detail: [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md).

## Conventions (summary)

- Luau only. Rojo suffixes: `.server.luau` → `Script`, `.client.luau` → `LocalScript`, `.luau` → `ModuleScript`.
- Server owns all state. Clients send intent and render snapshots; no client-side economy math.
- Config in `Shared/Config`, types in `Shared/Types`, gameplay in `Services`.
- Remotes are declared in `default.project.json` and resolved via `Remotes.Registry`.
- See [Coding Standards](docs/CODING_STANDARDS.md) for the full rules.

## Network contract

| Remote | Kind | Direction | Purpose |
| --- | --- | --- | --- |
| `RequestAction` | Function | Client → Server | All validated player intents; returns `{ ok, data?, reason? }` |
| `PlayerDataUpdated` | Event | Server → Client | Money, reputation, statistics snapshot |
| `RestaurantUpdated` | Event | Server → Client | Restaurant snapshots |
| `CustomerUpdated` | Event | Server → Client | Customer snapshots |
| `OrderUpdated` | Event | Server → Client | Order snapshots |
| `KitchenUpdated` | Event | Server → Client | Station/cooking snapshots |
| `LeaderboardUpdated` | Event | Server → Client | Ranked results |
| `MatchStateUpdated` | Event | Server → Client | Round phase |
| `Notify` | Event | Server → Client | Toast / feedback messages |

These are declared contracts; handlers are introduced with their systems. Adding a remote requires updating `default.project.json`, `Registry.luau`, this table, and the architecture doc.

## Documentation index

- [Game Design](docs/GAME_DESIGN.md) — vision, loop, systems, visual direction, scope.
- [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md) — layers, communication, services, security.
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md) — phased implementation plan.
- [Coding Standards](docs/CODING_STANDARDS.md) — naming, module shapes, validation rules.
- [Dependencies](docs/DEPENDENCIES.md) — tools and content required for the first playable version.
- [Map Layout](docs/MAP_LAYOUT.md) — modern district, exact plot dimensions and expansion stages.
