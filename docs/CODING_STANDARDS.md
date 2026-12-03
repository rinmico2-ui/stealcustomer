# Coding Standards & Naming Conventions

These rules apply to every Luau file in this repository. They support the server-authoritative architecture described in [Technical Architecture](TECHNICAL_ARCHITECTURE.md).

## 1. Files and Rojo

| Suffix | Roblox class | Use |
| --- | --- | --- |
| `.server.luau` | `Script` | Server entry points only |
| `.client.luau` | `LocalScript` | Client entry points only |
| `.luau` | `ModuleScript` | Services, controllers, config, types, utils |

- Match on-disk folders to the Rojo tree in `default.project.json`.
- Keep gameplay modules out of `ReplicatedStorage` — only config, types, remotes, and assets belong there.
- Keep non-Luau files in `assets/` or `docs/`; Rojo maps must contain only source modules.
- Use `.gitkeep` for empty folders; `globIgnorePaths` keeps them out of Rojo.

## 2. Naming

| Thing | Style | Example |
| --- | --- | --- |
| Types | `PascalCase` | `RestaurantData`, `ActionResult` |
| Services / controllers | `<Domain>Service`, `<Domain>Controller` | `KitchenService`, `HUDController` |
| Instances in Rojo map | `PascalCase` | `RestaurantPlots`, `RequestAction` |
| Modules / files | `PascalCase.luau` | `GameConfig.luau` |
| Local variables and fields | `camelCase` | `readyAt`, `customerCount` |
| Functions | `VerbPhrase`, `camelCase` | `startCook`, `getRestaurant` |
| Constants | `SCREAMING_SNAKE_CASE` | `MAX_RETRIES` |
| Remote actions | `snake_case` strings | `start_cook`, `lure_customer` |
| DataStore keys | `PascalCase_vN` | `StealMyCustomers_PlayerData_v1` |

No single-letter variables except loop indices `i`, `j`. No abbreviations that obscure meaning (`Rest` → `Restaurant`).

## 3. Module shape

- Services/controllers are tables with `Name`, optional `Priority`, `Init`, and `Start`.
- `Init` caches references and binds listeners; `Start` begins loops and UI creation.
- Keep all mutable module state private (`_field` convention) and expose read methods.
- Do not `require` another service at the top level — use `context:Get("Name")` in `Init`.
- No gameplay logic in bootstrap files; they only discover and lifecycle modules.

## 4. Server authority

- The server owns money, prices, recipes, cook times, order state, customer state, lure outcomes, and persistence.
- Clients send intent only. They never send prices, durations, rewards, or success states.
- Never trust a payload's identity, amount, or timestamp — re-derive on the server.
- Client config may contain presentation values; economy values live in server-only code or shared `Balance.luau` read by the server.
- Every `RequestAction` is allow-listed, schema-checked, rate-limited, and validated for cooldown/range/affordability.

## 5. Remotes

- Declare instances in `default.project.json`; resolve through `Remotes.Registry`.
- Client → server: `RequestAction` RemoteFunction returning `ActionResult`:
  `{ ok = true, data = ... }` or `{ ok = false, reason = "..." }`.
- Server → client: one-way RemoteEvents carrying plain snapshot tables.
- Send deltas or compact snapshots, never internal tables with methods or references.
- Adding/removing a remote requires updating the map, registry, README, and architecture doc in the same change.

## 6. Luau style

- Tabs for indentation.
- Prefer typed function signatures and typed state tables using `Shared/Types/Types.luau`.
- Use `task.wait`, `task.spawn`, `task.defer` — never deprecated `wait`, `spawn`, `delay`.
- Use string interpolation (`\`text {value}\``) for logs; avoid concatenation chains.
- Use `pcall` around persistence, remote-adjacent external calls, and module loading in bootstraps.
- Always use `WaitForChild` at startup boundaries, then cache the result. No waits inside loops.
- Comments explain *why*, not *what*. Use `-- TODO(Phase N):` only for planned work, never as a substitute for implementation.
- One purpose per module. If a service grows past its responsibility, split it and add it to the architecture doc.

## 7. Visual and UI code

- Build UI from controller code with reusable constructor helpers; avoid default-looking Roblox dialogs.
- Use `TweenService` for transitions; never animate with per-frame manual repositioning when a tween suffices.
- Mobile-first layout: scale with `UDim2`, `TextScaled`, and safe-area-aware offsets.
- Cache UI element references; update text/progress only when values change.
- Keep effects bounded: cap particles and concurrent tweens, reuse templates from asset folders.

## 8. Git workflow

- Never commit generated `.rbxl` / `.rbxlx`, `.solo/`, `.vscode/`, or secrets.
- One system per commit/branch; commit message states the system and test result.
- Verify `rojo build` and Studio behavior before marking a roadmap task done.
- Do not delete or replace working files without reading them first and explaining the change.
