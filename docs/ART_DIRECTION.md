# EMBERWILD: Riftbound — Art Direction & World Bible

## Creative north star
A world so beautiful that nobody wants to leave, and so deeply broken that it should never have existed.

The visual north star deliberately combines broad atmospheric and architectural ideas associated with BioShock 1, BioShock 2 and BioShock Infinite: underwater Art Deco dystopia, monumental civic interiors, retro-futurist machinery, floating-city spectacle, period propaganda and unsettling beauty. All locations, characters, factions, props, logos and story content remain original to EMBERWILD; no game assets or recognizable protected designs are reproduced.

## Camera and dimensional language
- **Target camera: real 3D orthographic 3/4 view**, elevated to show top surfaces, vertical facade depth and readable ground navigation. Do not fake depth with a rotated 2D canvas or flattened sprites.
- Player movement is camera-relative on the X/Z ground plane; the camera follows smoothly while architecture remains fixed in world space.
- Architecture uses authored 3D facades, visible side faces, cornices, arches, pilasters, windows, rails, pipes and cast-shadow silhouettes.
- Characters and enemies use volumetric meshes/rigs, ground shadows and directional equipment. The world must never regress to a flat overhead arena or side-scroller.
- Pixel-art readability informs silhouettes, textures, UI and VFX; it does not constrain the world to 2D. Lighting and particles remain tuned for Android GL Compatibility.
- **Migration status:** the production main scene is still the proven legacy 2D gameplay scene. The new real-3D Cloudreach slice is isolated and must pass movement, collision, combat, progression, save and Redmi device QA before replacing it.

## Art direction
- **Rapture influence:** aged brass, dark teal, pressure pipes, riveted metal, stained glass, submerged civic grandeur and decayed luxury.
- **Columbia influence:** ivory limestone, monumental plazas, elevated rails, airship routes, banners, heroic statuary and bright cloud-city silhouettes.
- Palette: limestone/ivory, oxidized brass, muted rose, deep teal, smoked blue, warm amber and Rift violet.
- Beauty is the first impression; unease comes from abandoned civic spaces, propaganda, sealed machinery, impossible shadows and dimensional distortion.
- Combat readability and touch target size take priority over decorative density on mobile.

## Connected world
The world is a semi-open network of handcrafted districts connected by transit, lifts, bridges and Rift Gates. The player returns to a safe hub between expeditions, while a successful expedition can push through successive districts without returning to camp.

| District | Identity | Visual language |
|---|---|---|
| Cloudreach | Welcoming upper city and first safe routes | Ivory stone, open sky, cloud bridges, airships and brass trim |
| Gilded Ward | Wealthy civic heart and propaganda district | Grand galleries, gold ornament, monumental facades and elevated transit |
| The Undertow | Industrial underside and abandoned experiments | Dark teal, rust, pressure pipes, flooded machinery and pressure doors |
| The Rift Scar | Fractured reality and endgame territory | Violet tears, broken geometry, spectral light and impossible architecture |

## Gameplay pillars
1. **Dead Cells-inspired combat pacing:** responsive movement, readable enemy tells, weapon identity, dodge/spacing mastery and satisfying hit feedback. This is an inspiration for combat feel, not a side-scrolling camera or copied content.
2. **Semi-open exploration:** connected districts, shortcuts, locked paths, landmarks, secrets and backtracking as traversal abilities expand.
3. **Action roguelite runs:** temporary mutations and build choices create variation; permanent camp upgrades, blueprints and discovered routes reward long-term play.
4. **Handcrafted + procedural:** author the district layout and landmarks; vary encounter rooms, enemy groups, rewards and events within authored boundaries.
5. **Offline ownership:** local saves only; no account, backend, analytics, ads or runtime internet dependency.

## Expedition loop
Prepare at camp → enter a district → explore and fight → earn temporary build upgrades → defeat a guardian → open the next Rift Gate → choose to continue deeper or extract → spend banked resources at camp.

## Audio direction
- Upper city: restrained chamber strings, distant civic bells, airy ambience and mechanical clockwork.
- Industrial underside: low machinery drones, water resonance, pressure valves and metallic impacts.
- Rift: reversed textures, unstable pulses and spectral accents.
- Combat SFX must remain concise and legible on phone speakers.
- Do not re-enable procedural AudioStream playback on Android until the native AudioTrack crash is resolved. Prefer imported, tested OGG assets.

## Implementation status
This visual foundation introduces an elevated rotated camera, screen-relative movement conversion, dimensional character/enemy silhouettes and an original Art Deco environment pass. It is still a visual prototype: production sprite sheets, authored TileMap districts, parallax layers, animated props, connected semi-open topology and real-device render verification remain required before calling the art pipeline complete.
