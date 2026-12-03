# Dependencies — First Playable Version

This lists everything required to reach the Phase 1 vertical slice (one restaurant, one customer, one recipe, one served order). No third-party game libraries are required.

## 1. Required tooling

| Dependency | Version | Purpose | Status |
| --- | --- | --- | --- |
| Roblox Studio | current | Author/test place, run multiplayer test | Required — not verified here |
| Rojo CLI | 7.7.1 | `rojo build` / `rojo serve` | Installed at `tools/rojo/rojo.exe` |
| Rojo Studio plugin | latest | Live sync from `rojo serve` | Recommended, not installed |
| Git | installed | Version control | Available; repository not initialized yet |
| OpenCode | current | AI-assisted development using `.opencode/instructions.md` | Available |

### Installed toolchain (this machine)

| Command | Version | Location | Verified |
| --- | --- | --- | --- |
| `rojo` | 7.7.1 | `tools/rojo/rojo.exe` | `rojo --version`, `rojo build` ✅ |
| `luau` | 0.740 | `tools/luau/` (`luau`, `luau-analyze`, `luau-ast`, `luau-compile`) | runs a test script ✅ |
| `selene` | 0.33.0 (light build) | `tools/selene/selene.cmd` → approved temp path | `selene src`: 0 errors/warnings ✅ |
| `stylua` | 2.6.0 | `tools/stylua/stylua.exe` | `stylua --check src` clean ✅ |

All four directories are on the user `PATH`; open a new shell after changes to pick it up. `tools/` is gitignored, so these binaries are local-only.

**Machine-specific caveat:** Windows Smart App Control / Device Guard blocks unsigned executables launched from most paths. Luau 0.740 is used instead of 0.748 because the newer binary is blocked. The full Selene build and the winget build are also blocked; only the light build at the pre-approved temp path executes. `tools/selene/selene.cmd` forwards to that binary. If the temp folder is cleaned, re-extract `selene-light-0.33.0-windows.zip` to the same path or ask IT to allow the signed/full build. Nothing in the game depends on these tools at runtime.

## 2. Optional tooling (deferred)

| Dependency | Purpose | Status |
| --- | --- | --- |
| Selene | Luau linting in CI/editors | Installed (light build, see caveat above) |
| StyLua | Automatic Luau formatting | Installed |
| luau-lsp | Editor diagnostics and IntelliSense | Not installed |
| Wally | Package manager — not needed until a third-party library is justified | Deferred |

## 3. Built-in Roblox services used

| Service | Used for | Phase |
| --- | --- | --- |
| `Players` | Player lifecycle, `PlayerGui` | 0+ |
| `ReplicatedStorage` | Shared modules, remotes, replicated assets | 0+ |
| `ServerStorage` | Server-only templates | 1+ |
| `RunService` | Fixed-rate simulation tick | 1+ |
| `TweenService` | UI and dish animation | 1+ |
| `CollectionService` | Tagging stations/plots/customer models | 1+ |
| `DataStoreService` | Player persistence | 4 |
| `PathfindingService` | Optional customer navigation upgrade | Deferred |
| `MarketplaceService` | Monetization | Out of scope |

## 4. Runtime modules (this repository)

Foundation modules that already exist and are required by Phase 1:

- `Shared/Config/GameConfig.luau` — game-wide constants.
- `Shared/Config/Balance.luau` — tunable economy/customer/cooking values.
- `Shared/Types/Types.luau` — shared data model and `ActionResult`.
- `Remotes/Registry.luau` — single resolver for the remote contract.
- `Bootstrap.server.luau` — discovers and boots services.
- `Client.client.luau` — discovers and boots controllers.

Systems that Phase 1 must add (in dependency order): `DataService` (in-memory only), `EconomyService`, `RestaurantService`, `RecipeService`, `KitchenService`, `CustomerService`, `OrderService`, plus a server action router and `HUDController`.

## 5. Content dependencies for the first playable version

Minimal, non-fake content — simple but deliberate assets used by real systems:

| Asset | Container | Purpose |
| --- | --- | --- |
| Restaurant plot base + sign | `Workspace.RestaurantPlots` | Assign one plot per player |
| One grill station model | `ServerStorage.Assets` | Cooking interaction point |
| One customer character model | `ServerStorage.Assets` | Spawned NPC |
| Two food models (ingredient + finished dish) | `ReplicatedStorage.Assets` | Cook/serve feedback |
| Small coin and order icon set | `ReplicatedStorage.Assets` | HUD feedback |
| Initial UI theme (colors, font, panel style) | Client controller code | Professional HUD baseline |

Placeholder geometry is acceptable only while it drives a real, working system. Placeholder *logic* is not acceptable: no service that exists solely to do nothing.

## 6. Verification checklist before Phase 1 starts

- [x] Rojo CLI available (`rojo --version` → 7.7.1)
- [x] `rojo build default.project.json -o StealMyCustomers.rbxl` succeeds (6,350-byte place file)
- [x] `selene src` reports 0 errors and `stylua --check src` is clean
- [ ] Studio Play shows both bootstrap messages with 0 services and 0 controllers
- [x] Git repository initialized on `main` with generated place files ignored
