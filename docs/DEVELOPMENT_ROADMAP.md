# Steal My Customers! — Development Roadmap

Legend: `[x]` done · `[ ]` planned · `[-]` deferred. Update a task when it ships; update the architecture doc when a service, remote, or data shape changes.

## Phase 0 — Foundation ✅ current

- [x] Inspected existing project before making changes
- [x] Designed complete modular architecture
- [x] Rojo project map with runtime containers (`default.project.json`)
- [x] Shared config modules (`GameConfig.luau`, `Balance.luau`)
- [x] Shared data types (`Types.luau`)
- [x] Remote contract declared + `Registry.luau`
- [x] Server bootstrap with service discovery and lifecycle
- [x] Client bootstrap with controller discovery and lifecycle
- [x] Game design document
- [x] Technical architecture document
- [x] Coding standards and naming rules
- [x] Dependency list for the first playable version
- [x] Git repository initialized on `main`; tools and generated places ignored
- [x] Verify `rojo build` produces a working place file (Rojo 7.7.1, 6,350-byte `.rbxl`)
- [x] Verify toolchain: `selene src` clean, `stylua --check src` clean
- [ ] Confirm Studio console shows both boot messages

## Phase 1 — First playable vertical slice

Goal: one restaurant, one customer, one recipe, one served order, real money — all server-authoritative.

- [ ] `RestaurantService`: assign plot on `PlayerAdded`, create restaurant record
- [ ] `CustomerService`: spawn one NPC at a spawn point, walk to assigned restaurant
- [ ] `OrderService`: place an order when the customer is seated
- [ ] `RecipeService`: define the first recipe in a shared catalog
- [ ] `KitchenService`: one station, start cook / collect dish
- [ ] `EconomyService`: debit cost, credit reward, all through one ledger
- [ ] `OrderService`: serve dish, remove order, pay customer, update loyalty
- [ ] Action router in the server: validate `start_cook`, `collect_dish`, `serve_order`
- [ ] `HUDController`: money, order prompt, station timer (basic functional UI)
- [ ] Playtest end-to-end in Studio with two players

## Phase 2 — Restaurant growth

- [ ] Seating capacity and multiple simultaneous customers
- [ ] 2–3 additional recipes with unlock levels
- [ ] Second and third station types
- [ ] Upgrade actions: seating, kitchen speed, attraction
- [ ] Visual restaurant level changes (model swaps, signs, lighting)
- [ ] `RestaurantUpdated` snapshot rendering

## Phase 3 — Competition & reputation

- [ ] `CompetitionService` with `lure_customer` action
- [ ] Range, cooldown, chance formula, loyalty resistance
- [ ] Reputation gains/losses wired into attraction and lure chance
- [ ] Loyalty recovery / defense action
- [ ] Customer transfer visuals and feedback animations
- [ ] Playtest: luring feels fair, losing a customer is recoverable

## Phase 4 — Persistence & leaderboard

- [ ] `DataService`: DataStore load on join, save on leave, timed autosave
- [ ] `UpdateAsync` merge, pcall/retry, defaults on failure
- [ ] `LeaderboardService`: revenue, customers served, restaurant level
- [ ] `MatchService`: round phases and reset rules
- [ ] Rejoin test: data survives leaving and returning

## Phase 5 — Visual & UX polish

- [ ] Premium stylized street environment with detailed restaurant facades
- [ ] Consistent materials, lighting, and color language
- [ ] Attractive food models and smooth dish animations
- [ ] Professional responsive UI (HUD, management panel, scoreboard, onboarding)
- [ ] Character animations, patience rings, floating reward indicators
- [ ] SFX and ambience; mobile input mapping
- [ ] Performance pass: reuse templates, cap effects, batch UI updates

## Phase 6 — Quality & launch

- [ ] Security audit against the architecture security checklist
- [ ] Load test at `GameConfig.MaxPlayers`
- [ ] Multiplayer tests: two clients, rejoin, DataStore outage fallback
- [ ] Build release place via Rojo, tag `GameConfig.Version`
- [ ] Update README status and check off remaining items

## Deferred / out of scope for v1

- [-] Multiple maps or districts
- [-] Franchises, guilds, trading, pets
- [-] Monetization
- [-] Advanced pathfinding / customer preferences
- [-] Full cosmetic catalog

## Change process

1. Read `.opencode/instructions.md`, this roadmap, and the architecture doc.
2. Add or confirm a roadmap task before writing code.
3. Implement one system at a time; never ship stubs as finished features.
4. Verify in Studio and record the result.
5. Update docs with what actually changed.
