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

The first playable slice is a third-person driving sandbox on a generated road. It is a separate 3D implementation track; the original browser game remains unchanged.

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
- Procedural 3D road mesh and collision
- Chase camera with spring arm, smoothing and speed-based field-of-view increase
- Camera trauma/shake hook
- Body roll and pitch, wheel rotation and front wheel steering animation
- Clear, rain, fog and snow weather presets
- GPU rain/snow particles and speed-sensitive rear tire water spray
- Environment fog, filmic tonemapping, glow, ambient occlusion and color adjustments
- Animated windshield wipers with five selectable blade colors
- Three procedural track palettes and day/night lighting

## Important limits
- This is a 3D vertical slice, not a finished racing game.
- Car geometry is a temporary procedural blockout, not a production-quality vehicle model.
- The controller is an arcade prototype. Tire curves, suspension raycasts, wheel-ground contact simulation, tire temperature, damage, and robust collision response remain to be built and tuned.
- Windshield rain droplets and a physical windshield clearing shader are not yet implemented; the current rain is particle-based and wipers animate as visible geometry.
- Motion blur is not enabled as a native post-process in this project. Speed is communicated with camera FOV response and camera movement; a dedicated motion-blur pass requires a separate shader/render pipeline and should be profiled before enabling.
- No Godot editor or target PC hardware test is claimed until the project is opened and run in Godot.
