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

## Phase 1 — First playable vertical slice ✅ implemented, pending Studio test

Goal: one restaurant, one customer, one burger, one served order, real money — all server-authoritative.

- [x] `RestaurantService`: unique plot assignment for 4 players, release on leave, owner sign
- [x] 500 starting coins through `DataService`
- [x] `RecipeCatalog` + `RecipeService`: server-controlled burger (40 cost / 120 reward)
- [x] `EnvironmentBuilder`: plaza, 4 plots, grill, upgrade stand, tables, signage, lighting
- [x] `CustomerService`: NPC spawn, walk to waiting spot, order indicator, patience, exit, cleanup
- [x] `KitchenService`: validated cooking job, readiness notification, collect burger
- [x] `OrderService`: place/serve/expire, exactly-once reward, statistics
- [x] `EconomyService`: sole money writer, validated costs and rewards
- [x] `RestaurantService`: real upgrade (faster cooking, capacity, attraction, visual trim)
- [x] `ActionRouter`: allow-listed actions, schema checks, rate limit, ownership checks
- [x] `StateController` + `HUDController`: full responsive HUD with touch and keyboard input
- [x] Rojo build, StyLua check, and Selene clean after Phase 1
- [ ] Playtest end-to-end in Roblox Studio with two players (manual verification required)

**Not in Phase 1:** DataStore persistence. Player progress resets on rejoin by design.

## Phase 1.5 — Visual redesign ✅ implemented, pending Studio look

- [x] Central plaza: patterned pavement, fountain centerpiece, trees, flowers, benches, bins, street lamps
- [x] Roads, sidewalks, dashed lines, and four paths connecting plaza to plots
- [x] Four restaurant plots with unique accent colours, glass windows, doors, awnings, roofs, signs, counters, seating, planters
- [x] Camera-friendly open fronts and clear plot boundaries
- [x] Daylight lighting, warm interior and lamp lights
- [x] Level-based upgrade visuals (neon trim, string lights, planters, lit sign panel, roof gem)
- [x] Floating reward popups and customer-arrival callouts
- [x] Compact pixel-sized HUD (buttons/labels reduced to professional scale)
- [x] Extra facade detail: window mullions, awning scallops, menu boards, patios, hedges, chair backs
- [ ] Visual review in Roblox Studio and part-count sanity check
- [-] Custom meshes/textures — not created; procedural primitives only

## Phase 2A — Modern world & expandable plots ✅ implemented, pending Studio review

- [x] Four symmetric plots around a central modern plaza (identical starting dimensions)
- [x] Reserved level-2 (30×24) and level-3 (44×36) land per plot with boundary markers
- [x] Level 2/3 structures added only through the existing `ApplyUpgrade` path
- [x] Inner ring roads, outer ring roads, connectors, sidewalks and pedestrian spurs
- [x] Modern concrete/glass/wood/landscaping palette and daytime lighting
- [x] `docs/MAP_LAYOUT.md` with dimensions and collision analysis
- [x] Gameplay systems, ownership, economy and UI untouched
- [x] Plaza design vendor NPC kiosk with ProximityPrompt stall design purchases (`CosmeticService`)
- [ ] Studio visual review and two-player NPC route test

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
