# AFTER THE FLOOD — A World That Learns to Rise

A larger, single-build Godot 4.7 third-person adventure prototype. The project now contains the complete playable story route and the core systems for all five regions, rather than stopping after the first hamlet interaction.

## Open and run

1. Extract the ZIP to a new folder.
2. Open Godot 4.7 (or a compatible later Godot 4 release).
3. Import the extracted folder by selecting `project.godot`.
4. Press F6/F5 to run the project.
5. Click in the game window to capture the mouse.

## Controls

- **WASD / Arrow keys** — move
- **Shift** — run
- **Space** — jump
- **Left mouse + mouse movement** — capture and orbit the third-person camera
- **E** — interact with nearby characters and restoration objects
- **F** — Field Scanner: highlight important objects
- **Q** — Memory Seed: reveal remembered landscape clues
- **J** — open/close Field Journal and resilience status
- **F5** — save progress
- **F9** — load progress
- **Esc** — release/capture mouse

## Complete story route

1. **Flooded Hamlet — Mira:** speak with Mira, then restore her mixed-crop seed beds.
2. **Drowned Fields — Noah:** speak with Noah, then repair the workshop generator.
3. **Whispering Wetlands — Elder Rowan:** speak with Rowan, then stabilize the hillside with native trees.
4. **Broken Woods — Lena:** speak with Lena, then restore the wetland filter.
5. **Highland Observatory:** activate the warning beacon, then start **The Last Storm** resilience test at the nearby console.
6. **Ending:** the final outcome reflects the resilience projects completed. The story does not claim the valley returns to its old state; it learns to adapt.

Approach the named character or object until the interaction prompt appears, then press E. Follow the current objective in the upper-left HUD. Use J to read the Field Journal.

## Included systems

- Seeded 160 m procedural terrain with five visually differentiated biome bands.
- Heightmap terrain collision generated from the same height function as the visible terrain.
- Third-person movement, running, jumping, camera orbit and floor snapping.
- Five connected regions with landmarks, generated trees and vegetation.
- Four character-led restoration quest lines and a final storm event.
- Visible restoration changes for crop beds, hillside trees, wetland plants, workshop and beacon.
- Four resilience dimensions: ecological health, food security, infrastructure resilience and community resilience.
- Field Scanner, Memory Seed, Field Journal, objective HUD and save/load.
- Deterministic decoration placement from the exported world seed.

## Important prototype limitations

This is a complete *playable prototype route*, not a finished commercial-quality game. Characters and environments currently use procedural primitive meshes and materials; bespoke hand-painted assets, animation, authored music/audio, advanced water simulation, robust streaming, controller support, accessibility options, and extensive playtesting still need production work. The Last Storm is currently a timed narrative resilience check, not a physically accurate flood simulation. Educational explanations are simplified and are not engineering advice or flood predictions.

The project has not been launched in a Godot runtime in this environment. Please run it locally and inspect **Debugger → Errors** on first launch. In particular, confirm the terrain collider, camera orientation, interaction distances, save/load, and browser export in your installed Godot version.

## Harvest submission note

Check the current Harvest rules before submitting. The jam restricts AI-generated art/music and limits AI-written project content. Treat this build as a technical prototype to inspect, learn from, substantially customize, and document honestly; do not submit it unchanged as if every part were authored manually. Create original permitted art/audio yourself and confirm the latest policy and attribution requirements.


## Ending sequence
After the Last Storm, the game displays a fade-in ending cinematic with the ending narrative and credits.
- **Play Again** reloads the current game scene and starts a fresh run.
- **Explore the Valley** closes the ending screen and lets you revisit the restored world.


## Fixes in this build
- Added physical collision to rocks, trees, houses, NPCs, interactable objects and the water channel.
- Added a proper river barrier so the player cannot simply walk through the river; the raised bridge remains the intended crossing.
- Removed procedural wetland plants from the river channel so vegetation stays on land.
- Reworked the player and NPC visuals with distinct torsos, limbs, boots, hair, accessories and backpacks instead of simple capsule figures.
- Added collision to the water gate and restoration objects.
- Kept the terrain collision generated from the same height function as the visible terrain.

## Visual / movement pass — 30 Nov 2026
- River surface now conforms to the terrain depression instead of floating as a flat slab.
- Animated water has directional flow, ripples and subtle foam highlights.
- River remains blocked except at the raised bridge.
- River vegetation is filtered out, including after wetland restoration.
- Rocks are placed against terrain with collision adjusted to better match their visible footprint.
- Ari now has procedural walk/run animation: alternating legs and arms, body bob and subtle torso movement.

## Background music
The game uses a sequential, human-made CC0 playlist from OpenGameArt.org. Tracks are downloaded on first run and cached locally, then played continuously in order with a short crossfade. The playlist loops indefinitely so it exceeds 30 minutes without requiring AI-generated music.
