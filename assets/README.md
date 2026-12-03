# Assets

Source art, audio, and meshes live here before import into Roblox Studio. This folder is intentionally **not** mapped by Rojo, so only raw source files belong here (PNG, WAV, FBX, etc.).

Imported assets go into the runtime containers declared in `default.project.json`:

- `ReplicatedStorage.Assets` — client-visible UI icons, food models, shared visuals.
- `ServerStorage.Assets` — server-only NPC and station templates.
- `Workspace.RestaurantPlots` — plot bases and signs.
- `Workspace.CustomerSpawns` — customer spawn markers.

Suggested source layout:

```
assets/
├── art/          # restaurant facades, signs, props
├── food/         # ingredient and finished dish models
├── characters/   # customer and owner stylized characters
├── ui/           # icons, panels, button states
├── audio/        # cooking, reward, lure, ambience
└── materials/    # textures and material references
```

Visual target: premium colorful stylized 3D with detailed restaurant environments, polished materials, attractive readable food, and smooth animation. Source files here should match that direction; avoid default-block geometry as final content.
