# Phase 2A — Modern World & Expandable Plot Layout

The map is generated at runtime by `src/ServerScriptService/EnvironmentBuilder.luau`. No manual Studio placement is required.

## World structure

- **Ground:** 210 × 210 studs, centred at (0, 0, 0).
- **Central plaza:** 56 × 56 studs, centred at (0, 0, 0). Paving grid, modern fountain, four trees, six benches, eight lamps, eight planters.
- **Inner ring road:** four 68-stud segments at z = ±40 and x = ±40, forming a square around the plaza. Length is limited to the gaps between plots.
- **Outer ring road:** four 180-stud segments at z = ±78 and x = ±78, beyond every plot's level-3 boundary.
- **Connectors:** four segments at x = 0 and z = 0 between the inner and outer rings, passing only through the gaps between plots.
- **Sidewalks:** inner ring edges at ±34.5; pedestrian spurs to each plot entrance.
- **Player spawn:** (0, 1, 24) on the plaza's south edge.

## Four plots (exactly)

| Plot | Centre | Faces |
| --- | --- | --- |
| 1 | (-52, 0, -52) | +Z (toward plaza) |
| 2 | (52, 0, -52) | +Z (toward plaza) |
| 3 | (-52, 0, 52) | -Z (toward plaza) |
| 4 | (52, 0, 52) | -Z (toward plaza) |

All four plots use identical dimensions and expansion allowances. The ownership system still uses plot indices 1–4; nothing about plot assignment changed.

## Expansion stages

Reserved land is identical for every plot and is marked by boundary strips and corner posts. Structures are **not** pre-built for higher levels — `ApplyUpgrade(index, level)` adds them when the player actually upgrades.

| Stage | Footprint | What exists |
| --- | --- | --- |
| Level 1 | 18 × 14 starter pad | Small modern storefront, glass windows, canopy, counter, one grill, two outdoor tables, entrance and waiting spot |
| Level 2 | 30 × 24 reserved | Adds a side annex with glazing, extra seating, a planter and warm lighting |
| Level 3 | 44 × 36 reserved | Adds a premium annex, large canopy, four premium seats, hedge row and a feature sign |

## Collision check

- Plot 1 reserved X: -74 to -30; Plot 2 reserved X: 30 to 74 → 60-stud gap.
- Plot 1 reserved Z: -70 to -34; Plot 3 reserved Z: 34 to 70 → 68-stud gap.
- Plaza extends to ±28; nearest plot boundary is ±30 → 2-stud minimum gap.
- Inner roads occupy 36–44 studs from centre, i.e. outside plot boundaries (±30 in X, ±34 in Z).
- Outer roads start at 74 studs, beyond the level-3 limit of ±74 in X and ±70 in Z.
- Connectors run at x = 0 or z = 0, entirely between plot columns/rows.

No expansion area overlaps a road, the plaza, or a neighbouring plot.

## Navigation preserved

`GetPlot(index)` still returns `station`, `upgradeStand`, `cookPrompt`, `upgradePrompt`, `signLabel`, `waiting`, `spawn` and `exit`. Customers spawn at `zAt(26)`, walk to `zAt(9)`, and leave via `zAt(16)`. Kitchen distance checks use the same `station` reference. No gameplay script was changed.

## Materials

White/light-gray concrete, charcoal accents, glass, natural wood, green landscaping and warm architectural lighting. No custom meshes or textures are used; all geometry is procedural primitives.
