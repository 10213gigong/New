# APEX RUSH — Godot 3D vertical slice

This folder is a separate Godot 4 project. It does not replace or delete the original browser prototype at the repository root.

## Engine decision
- Godot 4.x
- Forward+ renderer for desktop-class 3D rendering.
- Procedural prototype geometry; no third-party car, track, audio, or texture assets are bundled.
- A custom arcade-oriented RigidBody3D controller is used rather than relying on VehicleBody3D as a complete simulation. Godot's documentation notes known issues and that VehicleBody3D is not designed for realistic vehicle physics.

## Open
Open this folder as a Godot project:
- Project file: godot/project.godot
- Main scene: godot/scenes/main.tscn

The current 3D slice is a third-person driving prototype on a closed elliptical coastal circuit. It includes a continuous road mesh and collision surface, alternating kerbs, roadside trees, trackside structures, and a start/finish gantry. It is a separate 3D implementation track; the original browser game remains unchanged.

## Controls
- W / Up: accelerate
- S / Down: brake
- A,D / Left,Right: steer
- Shift / Space: nitro
- X: drift
- 1: clear weather
- 2: rain
- 3: fog
- 4: snow
- T: cycle coast / neon city / alpine palette
- N: day/night
- V: toggle wipers
- [ / ]: change wiper blade color
- Escape: release mouse capture

## Visual systems in this slice
- Closed-loop coastal circuit with a continuous procedural 3D road mesh and collision
- Curved kerbs, trackside guard posts, trees, lighting structures and a start/finish gantry
- 16 ordered checkpoints, lap timer, best-lap and last-lap tracking
- Previous-lap ghost recording and synchronized replay after completing a lap
- Three moving 3D rival cars following the circuit on staggered lanes and speeds
- Chase camera with spring arm, smoothing and speed-based field-of-view increase
- Camera trauma/shake on collision
- Body roll and pitch, four-ray suspension/damper response, wheel travel/rotation and front wheel steering animation
- Clear, rain, fog and snow weather presets
- GPU rain/snow particles, speed-sensitive rear tire water spray and drifting tire smoke
- Persistent procedural skid marks while drifting
- Environment fog, filmic tonemapping, glow, ambient occlusion and color adjustments
- Wet asphalt material response and weather-dependent tire grip
- Animated windshield wipers with five selectable blade colors
- Three procedural track palettes and day/night lighting

## Further documentation
- [Visual effects glossary](docs/VISUAL_EFFECTS_GLOSSARY.md)
- [3D architecture and limitations](docs/3D_VERTICAL_SLICE.md)

## Important limits
- This is a 3D vertical slice, not a finished racing game.
- Car geometry is a temporary procedural blockout, not a production-quality vehicle model.
- The controller is an arcade prototype. Four suspension raycasts and spring/damper forces are present, but suspension geometry, tire slip curves, load transfer, wheel-ground contact calibration, tire temperature, damage, and robust collision response remain to be tuned or built.
- A stylized windshield droplet shader and a wiper-cleared arc are implemented. This is not a physically simulated water layer or fluid-clearing interaction; wipers are animated geometry.
- Motion blur is not enabled as a native post-process in this project. Speed is communicated with camera FOV response and camera movement; a dedicated motion-blur pass requires a separate shader/render pipeline and should be profiled before enabling.
- No Godot editor or target PC hardware test is claimed until the project is opened and run in Godot.
