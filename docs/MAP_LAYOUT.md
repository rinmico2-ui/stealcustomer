# Phase 2A — Modern World & Expandable Plot Layout

The map is generated at runtime by `src/ServerScriptService/EnvironmentBuilder.luau`. No manual Studio placement is required.

## World structure

- **Ground:** 210 × 210 studs of grassy meadow with twelve lighter/darker meadow patches and small flowers, centred at (0, 0, 0).
- **Central plaza:** 56 × 56 studs of white paving, centred at (0, 0, 0). Paving grid, modern fountain, four trees, six benches, eight lamps, eight planters, four flower beds and four trash bins. **Lighting (final):** Ambient `RGB(84,88,94)`, OutdoorAmbient `RGB(168,176,184)`, Brightness `0.85`, soft morning sky `ClockTime 12.0`.
- **Inner ring road:** four 68-stud modern asphalt segments at z = ±40 and x = ±40, with raised concrete curbs, lane markings, sidewalks at ±34.5, four road spurs and zebra crossings to the plots.
- **Outer ring road:** four 180-stud segments at z = ±88 and x = ±88, beyond every plot's level-3 boundary.
- **Connectors:** four segments at x = 0 and z = 0 between the inner and outer rings, passing only through the gaps between plots.
- **Player spawn:** (0, 1, 24) on the plaza's south edge.
- **Design vendor:** an NPC kiosk at (0, 0, -18) in the plaza with a `ThemePrompt` ProximityPrompt. Pressing E buys the next stall design (Classic → Garden → Sunset → Ocean) through `CosmeticService` and the existing economy.

## Four plots (exactly)

| Plot | Centre | Faces |
| --- | --- | --- |
| 1 | (-60, 0, -60) | +Z (toward plaza) |
| 2 | (60, 0, -60) | +Z (toward plaza) |
| 3 | (-60, 0, 60) | -Z (toward plaza) |
| 4 | (60, 0, 60) | -Z (toward plaza) |

All four plots use identical dimensions and expansion allowances. The ownership system still uses plot indices 1–4; nothing about plot assignment changed.

## Expansion stages

Reserved land is identical for every plot and is marked by boundary strips and corner posts. Structures are **not** pre-built for higher levels — `ApplyUpgrade(index, level)` adds them when the player actually upgrades.

| Stage | Footprint | What exists |
| --- | --- | --- |
| Level 1 | 26 × 20 starter pad | Full-size modern stall: storefront with four glass windows, door, 28×14 canopy on posts, service counter, grill, upgrade stand, two outdoor tables, planters, entrance and waiting spot |
| Level 2 | 30 × 24 reserved | Adds a side annex with glazing, extra seating, a planter and warm lighting |
| Level 3 | 44 × 36 reserved | Adds a premium annex, large canopy, four premium seats, hedge row and a feature sign |

## Collision check

- Plot 1 reserved X: -82 to -38; Plot 2 reserved X: 38 to 82 → 76-stud gap.
- Plot 1 reserved Z: -78 to -42; Plot 3 reserved Z: 42 to 78 → 84-stud gap.
- Plaza extends to ±28; nearest plot boundary is ±38 → 10-stud gap.
- Inner roads occupy 36–44 studs from centre, outside plot boundaries (±38 in X, ±42 in Z).
- Road spurs run from the ring road to each plot entrance at 42–34 studs from centre, stopping at the reserved boundary.
- Outer roads start at 84 studs, beyond the level-3 limit of ±82 in X and ±78 in Z.
- Connectors run at x = 0 or z = 0, entirely between plot columns/rows.
- Grass meadow patches are placed only in the open gaps and outside the outer ring; none overlap a plot, road, or plaza.

No expansion area overlaps a road, the plaza, or a neighbouring plot.

## Navigation preserved

`GetPlot(index)` still returns `station`, `upgradeStand`, `cookPrompt`, `upgradePrompt`, `signLabel`, `waiting`, `spawn` and `exit`. Customers spawn at `zAt(26)`, walk to `zAt(9)`, and leave via `zAt(16)`. Kitchen distance checks use the same `station` reference. No gameplay script was changed.

## Materials

White/light-gray concrete, charcoal accents, glass, natural wood, green landscaping and warm architectural lighting. No custom meshes or textures are used; all geometry is procedural primitives.
