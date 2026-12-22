# EMBERWILD: Riftbound — 3D Visual Slice

## Purpose
This is an isolated, playable 3D proof-of-direction. It does not replace the production main scene yet. The legacy game remains intact while the new camera, world scale, collision and mobile movement are validated on the target Android device.

## Current implementation
- Godot 4.8 native 3D scene with an orthographic elevated 3/4 camera.
- World-space static architecture: marble promenade, large building masses, stepped brass cornices, Art Deco pilasters, stained glass, monumental arch, elevated transit bridge, street lamps, pressure pipe and a Rift seam.
- Player uses CharacterBody3D with a capsule collider and camera-relative movement.
- Three 3D hostile combatants use CharacterBody3D chase behavior, attack cooldowns, damage flash and health.
- The slice has directional melee, a moving firearm projectile and an area Volt burst, plus a player health/hostile-count HUD.
- Original OGG ambience and menu/impact/fire/Rift cues are loaded through the shared AudioManager.
- Mobile controls use a continuous-drag analog joystick plus three native TouchScreenButtons. Godot tracks their touch IDs independently, allowing movement and combat on separate fingers; desktop bindings use WASD, Space, F and Q.
- Mobile analog joystick tracks a held finger and continuously updates direction while dragging; releasing resets the stick.
- Lighting uses a directional sun with shadows and warm local street lamps.
- The architecture is attached to a world root, not drawn relative to the player or camera.

## Important limitations
- Geometry is a greybox/procedural proof, not final Blender-authored production art.
- Character and environment materials are blockout materials. Blender models, UVs, textures, detailed trims, rigging and animations are still required.
- Audio now uses imported OGG assets through the shared AudioManager. The new mix includes a longer Cloudreach pressure-drone/strings/brass ambience and distinct melee, fire, hit, enemy defeat, pickup, Volt, Rift, craft, camp and death cues. The old procedural AudioStreamGenerator remains disabled because it caused an Android AudioTrack callback crash. The revised mix still needs physical-device listening QA.
- The slice's melee/fire/Volt loop is a new 3D prototype implementation; the legacy campaign's mutations, pickups, guardian routes, camp upgrades and save system are not yet integrated.
- This scene is not the app's main scene and is not an APK release. It must pass CI and Redmi Android 16 testing before integration.

## Blender asset pipeline\n\nA reproducible Blender 4.x generator is now included at `tools/blender/build_cloudreach.py`. Run it with `blender --background --python tools/blender/build_cloudreach.py` to generate `assets/environment/cloudreach_artdeco_kit.glb`. The Blender generator has produced and committed `assets/environment/cloudreach_artdeco_kit.glb`. The 3D slice instantiates this authored GLB and retains procedural collision proxies so mobile navigation stays predictable.
1. Model modular architecture in Blender at metre scale: wall modules, arch kits, columns, cornices, windows, railings, lamps and pressure-pipe fittings.
2. Apply transforms, use low/medium-poly meshes, create UVs and pack texture atlases.
3. Export glTF 2.0 (.glb) with materials and animation.
4. Import .glb into Godot; create reusable PackedScenes with collision proxies separated from render meshes.
5. Author district layouts with fixed world-space transforms. Use Blender for 3D scenes/props and LDtk only where 2D planning data helps.
6. Build character rigs and animation in Blender; keep mobile skeleton and material counts modest.

## Acceptance criteria before integration
- Camera visibly shows top surfaces and vertical building faces, not an overhead 2D plane.
- Buildings remain stationary in world space while the player moves and camera follows.
- Player collides with building footprints.
- Joystick supports continuous drag direction changes without lifting the finger.
- Melee, firearm projectile, Volt burst, enemy chase/attack, player damage and Blender GLB import pass automated smoke checks.
- Android rendering remains stable with shadows and lighting enabled.
- Revised OGG cue balance and ambience quality are only marked complete after listening QA on the target Android hardware.
- Combat, enemy navigation, pickups, mutation rewards, route progression and save/load are integrated and regression-tested before replacing the production scene.
