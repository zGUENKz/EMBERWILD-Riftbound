# EMBERWILD: Riftbound — Art Direction Bible

## Creative north star
A world so beautiful that nobody wants to leave, and so deeply broken that it should never have existed.

The game is an original setting. It borrows broad atmospheric ideas from floating-city adventure, underwater dystopia, Art Deco civic design and retro-futurist horror. It must not reproduce BioShock characters, factions, locations, logos, props or story beats.

## World structure
- **Cloudreach:** the welcoming upper city; ivory stone, pale blue sky, brass ornament, cloud bridges and ceremonial plazas.
- **Gilded Ward:** the wealthy civic heart; grand galleries, propaganda architecture, elevated transit and immaculate facades.
- **The Undertow:** the industrial underside; flooded machinery, rusted lift shafts, pressure doors and discarded experiments.
- **The Rift Scar:** a reality fracture where architecture, light and enemies distort around unstable portals.

## Mood and palette
Beautiful but unsettling. The first impression is warm daylight, clear silhouettes and elegant architecture. Unease comes from propaganda, empty streets, impossible shadows, sealed machinery and violet Rift phenomena.

Core palette:
- Limestone / ivory: `#D8D1B6`
- Sky blue: `#83B8C5`
- Civic teal: `#526E70`
- Aged brass: `#B88A4D`
- Muted rose: `#A65D4F`
- Abyss navy: `#172638`
- Rift violet: `#8B4C91`

## Visual production rules
- Pixel-art silhouettes and tile scale first; modern lighting and particles second.
- Keep combat readability above decorative density, especially on mobile.
- Separate gameplay planes with value contrast and restrained outlines.
- Use brass ornament as navigation language: safe routes, interactables and civic authority.
- Use violet/cold distortion only for Rift influence and corrupted spaces.

## Gameplay pillars
1. Mobile-first roguelike combat: melee, firearms, elemental powers and temporary mutations.
2. Expedition loop: enter a district, gather resources, survive escalating threats, extract and upgrade.
3. Distinct biome identity: every district changes its palette, hazards, enemy mix and environmental storytelling.
4. Offline ownership: local saves only; no account, backend, analytics, ads or runtime internet dependency.

## Audio direction
- Upper city: restrained chamber strings, distant civic bells, airy ambience and mechanical clockwork.
- Industrial underside: low machinery drones, water resonance, pressure valves and metallic impacts.
- Rift: reversed textures, unstable pulses and short spectral accents.
- Combat SFX must remain concise and legible on phone speakers.
- Do not re-enable procedural AudioStream playback on Android until the native AudioTrack crash is resolved. Prefer imported, tested OGG assets.

## Current implementation note
The in-engine scene currently uses code-drawn placeholder geometry. The new biome palette and environmental language are a first visual pass, not final sprite sheets or final level art.
