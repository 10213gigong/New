# Godot 3D vertical slice — technical notes

## Engine and renderer
- Godot 4.8 stable.
- Forward+ desktop renderer, Mobile renderer profile as a secondary setting.
- This choice follows Godot's release policy recommendation to use the newest stable release for new projects and its renderer guidance for desktop 3D work.
- The original Canvas prototype remains at repository root. This project is isolated under /godot.

## Scene construction
The main scene creates a procedural road mesh and triangle-mesh collision, a ground collision plane, road markings, curbs, barriers, light poles, a small tree set, a player rigid body, a chase camera and a weather controller.

The vehicle uses a custom RigidBody3D arcade controller. It applies engine force, braking, lateral grip, downforce, yaw torque and four raycast-based spring/damper forces. It also animates wheel spin, front-wheel steering, wheel travel, chassis roll and pitch. A capped procedural mesh records tire marks during drifts.

## Effects pipeline
1. WorldEnvironment: procedural sky, filmic tone mapping, glow, SSAO, fog and color adjustments.
2. Weather: rain/snow GPU emitters, fog density and color grading presets, wet-road material response and rear tire spray.
3. Windshield: procedural rain-droplet shader; wiper arms animate in front of the glass.
4. Camera: SpringArm3D collision avoidance, target smoothing, speed-based FOV and collision trauma.
5. Speed cues: screen-space radial streak shader. It is not a physical motion blur pass.
6. Vehicle: wheel travel, body roll/pitch and rear tire smoke while drifting.

## Current control bindings
- W / Up: throttle
- S / Down: brake
- A,D / Left,Right: steering
- Shift / Space: nitro
- X: drift
- 1–4: clear / rain / fog / snow
- T: cycle track palette
- N: day/night
- V: wipers on/off
- [ / ]: wiper color
- Escape: release mouse capture

## Known limits and next engineering work
- The vehicle body is a procedural blockout, not a licensed or production-ready model.
- The track is a generated open-ended S-curve segment, not a closed circuit with lap gates or AI opponents.
- Tire friction is a simplified arcade approximation; suspension geometry, tire slip curves, load transfer, differential, braking distribution, aero and damage need calibration.
- Wipers are visible moving geometry. The glass shader simulates droplets and a stylized cleared arc, not a physically accurate water simulation.
- Wet and snowy presets also adjust the simplified lateral-grip coefficient. This is a coarse arcade modifier, not a tire model.
- Snow currently changes the environment and particles; there is no accumulated snow or snow tire grip model.
- Fog is non-volumetric in this slice. Volumetric fog can be introduced as an optional Forward+ quality tier after profiling.
- No native motion-vector blur, reflection-probe tuning, SSR, DLSS/FSR integration, dynamic weather transitions or temporal history effects have been validated.
- There is no imported GLB car model, production track asset, audio, replay, career, save system or Steam export.
- The project must pass Godot headless import and scene-run checks before being described as engine-validated. Real visual QA still requires running it in the Godot editor on target hardware.
