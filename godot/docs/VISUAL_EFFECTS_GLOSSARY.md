# Visual effects glossary — APEX RUSH

This glossary names the effects used in the Godot 3D slice and separates implemented effects from planned production work.

| Term | Meaning in a racing game | Current slice |
|---|---|---|
| Body roll | Body leans sideways under cornering load | Lightweight visual animation |
| Pitch | Nose dips under braking and rises under acceleration | Lightweight visual animation |
| Suspension travel | Wheels move relative to the chassis as springs compress and rebound | Four wheel raycasts, spring/damper forces and wheel visual travel |
| Wheel rotation | Tire meshes rotate in proportion to vehicle speed | Implemented visual rotation |
| Steering angle | Front wheels visibly turn with steering input | Implemented on front axle |
| Chase camera | Camera follows the player from behind | Implemented |
| Camera smoothing / lag | Camera eases toward the target rather than snapping | Implemented |
| Spring arm | Collision-aware camera boom that shortens near geometry | Implemented |
| Camera shake / trauma | Brief camera impulse after impacts | Collision signal hook and decaying shake |
| FOV punch | Camera field of view widens at high speed | Implemented |
| Speed lines | Screen-space streaks that communicate speed | Lightweight shader overlay |
| Motion blur | Image-space blur based on per-pixel motion vectors | Not implemented; not equivalent to speed lines |
| Particle system / VFX | GPU particles for rain, snow, smoke and spray | Rain, snow, rear tire smoke and water spray prototypes |
| Windshield rain shader | Animated droplet and streak detail on glass | Implemented shader; not a physically simulated fluid layer |
| Wiper animation | Mechanical wiper arms sweep across the windshield | Implemented procedural geometry |
| Material customization | Change the wiper blade's material color | Five color choices |
| Weather presets | Environment and particle state changes for weather | Clear, rain, fog and snow |
| Wet asphalt response | Road albedo, roughness and metallic response change in rain | Simple material preset plus reduced arcade lateral grip |
| Fog / volumetric fog | Distance haze or light-scattering fog volume | Depth/exponential fog only; volumetric fog is a later quality tier |
| Color grading | Saturation, brightness and overall color mood | Per-weather adjustments |
| Tone mapping | Maps HDR lighting to display range | Filmic |
| Bloom / glow | Bright lights bleed into nearby pixels | Enabled at restrained intensity |
| SSAO | Screen-space ambient occlusion adds contact depth | Enabled |
| Day/night lighting | Sky and key-light color/intensity shift | Day/night toggle |
| Skid marks | Persistent tire marks on the road surface | Procedural mesh segments while drifting; capped history |
| Tire temperature / wet grip | Tire state changes grip over time | Not implemented |

## Design guardrails
- Effects should reinforce speed, surface, weather and handling; they must not obscure braking points or the racing line.
- Camera shake must remain low amplitude and short-lived. Do not shake continuously just because the car is moving quickly.
- Rain and snow particle counts should be quality-scalable. GPU particles are appropriate for the desktop target, but lower-end settings should reduce counts or use CPU particles.
- Native motion blur is intentionally not claimed. The current FOV response and speed-line overlay are stylized speed cues, not a motion-vector blur pass.
- Visual body roll and pitch are presentation layers. They are not a substitute for physical suspension or tire dynamics.
