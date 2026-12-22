# EMBERWILD: Riftbound — Art Direction & World Bible

## Creative north star
A world so beautiful that nobody wants to leave, and so deeply broken that it should never have existed.

Original setting only. The project may take broad atmospheric inspiration from floating-city adventure, underwater dystopia, Art Deco civic design and retro-futurist horror. Never reproduce BioShock characters, factions, locations, logos, props or story beats.

## Art direction
- Pixel-art silhouettes and tile scale first; restrained modern lighting, particles and shaders second.
- Isometric-inspired 2.5D top-down camera; do not switch to side-scrolling.
- Bright ivory, limestone and sky-blue surfaces contrast with aged brass, muted rose, deep teal and Rift violet.
- The first impression is wonder. Unease comes from propaganda, abandoned civic spaces, impossible shadows, sealed machinery and dimensional distortion.
- Combat readability and touch targets take priority over decorative density on mobile.

## Connected world
The world is a semi-open network of handcrafted districts connected by transit, lifts, bridges and Rift Gates. The player returns to a safe hub between expeditions, while a successful expedition can push through successive districts without returning to camp.

| District | Identity | Visual language |
|---|---|---|
| Cloudreach | Welcoming upper city and first safe routes | Ivory stone, open sky, cloud bridges, brass trim |
| Gilded Ward | Wealthy civic heart and propaganda district | Grand galleries, gold ornament, elevated transit |
| The Undertow | Industrial underside and abandoned experiments | Rust, dark teal, flooded machinery, pressure doors |
| The Rift Scar | Fractured reality and endgame territory | Violet tears, broken geometry, cold spectral light |

## Gameplay pillars
1. **Dead Cells-inspired combat pacing:** responsive movement, readable enemy tells, weapon identity, dodge/spacing mastery and satisfying hit feedback. This is an inspiration for combat feel, not a side-scrolling camera or copied content.
2. **Semi-open exploration:** connected districts, shortcuts, locked paths, landmarks, secrets and backtracking as traversal abilities expand.
3. **Action roguelite runs:** temporary mutations and build choices create variation; permanent camp upgrades, blueprints and discovered routes reward long-term play.
4. **Handcrafted + procedural:** author the district layout and landmarks; vary encounter rooms, enemy groups, rewards and events within authored boundaries.
5. **Offline ownership:** local saves only; no account, backend, analytics, ads or runtime internet dependency.

## Expedition loop
Prepare at camp → enter a district → explore and fight → earn temporary build upgrades → defeat a guardian → open the next Rift Gate → choose to continue deeper or extract → spend banked resources at camp.

A failed expedition should preserve permanent unlocks and a portion of secured progress; unbanked run resources remain at risk. Final loss rules are still a balancing decision, not yet implemented.

## Audio direction
- Upper city: restrained chamber strings, distant civic bells, airy ambience and mechanical clockwork.
- Industrial underside: low machinery drones, water resonance, pressure valves and metallic impacts.
- Rift: reversed textures, unstable pulses and spectral accents.
- Combat SFX must remain concise and legible on phone speakers.
- Do not re-enable procedural AudioStream playback on Android until the native AudioTrack crash is resolved. Prefer imported, tested OGG assets.

## Implementation status
The current build is a playable combat-and-expedition prototype with code-drawn placeholder environments. Boss defeat now advances the expedition route through the four district identities. It is **not yet a full semi-open world**: connected map geometry, traversal abilities, secrets, NPC quests, handcrafted rooms and final sprite sheets remain planned production work.
