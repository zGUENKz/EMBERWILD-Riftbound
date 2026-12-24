# EMBERWILD: Riftbound — UI/UX Visual Direction

**Status:** Concept exploration — v1.0  
**Date:** 2026-12-24  
**Authority:** Concept Board Round 2 and the approved Global Visual Style Rules

## Purpose

Establish one coherent interface identity for the game while preserving the world identity: **Beautiful World, Hidden Horror**. The interface should feel like an artifact of the same world as the environments, characters, weapons, and Vigors—not a generic fantasy-game overlay.

## Approved visual foundation

- Hybrid Isometric Pixel Art
- Handcrafted Pixel Art textures
- Stylized 3D geometry
- Hybrid cinematic lighting
- Balanced atmosphere
- Isometric-inspired 2.5D top-down gameplay camera

Reference use:
- **BioShock 1:** Art Deco, architecture, atmosphere, environmental storytelling.
- **BioShock 2:** Character, enemy, armor, and industrial-design language.
- **BioShock Infinite:** Architecture, color composition, weapons, and Vigors.
- **Hades:** Camera and gameplay perspective only.

All designs must remain original EMBERWILD work.

## UI/UX scope

### Front-end screens
- Title screen background and logo-safe composition
- Main menu: New Game, Continue, Load Game, Settings, Exit
- Pause menu
- Save/load flows
- Settings: Graphics, Audio, Controls, Accessibility

### Gameplay interface
- HUD: health, shield, ammunition, equipped weapon, Vigor, status effects
- Vigor selection, charge/resource state, and cooldown feedback
- Contextual interaction prompts for objects, doors, and NPCs
- Inventory: weapons, equipment, items, and resources
- Map, discovered areas, objectives, and quest tracking

### Transitions and loading
- Loading-screen artwork
- Scene-transition compositions
- Level-transition compositions
- Zone-specific transition artwork and identity
- Loading progress and optional location/lore hints

## Visual principles

1. Preserve a shared visual language across all screens and in-world assets.
2. Use restrained Art Deco framing, engraved/metallic details, industrial materials, and pixel-art accents.
3. Prioritize hierarchy, contrast, legibility, and fast recognition during combat.
4. Keep decorative elements subordinate to gameplay information.
5. Design responsive layouts and readable touch targets for Android.
6. Keep UI graphics, icons, fonts, animation, and UI logic separable.
7. Consider Godot 4.8 and Android performance from the prototype stage.

## Prototype-first workflow

1. Produce concept references for the title screen, core HUD, and one representative menu.
2. Build a small UI prototype with temporary content.
3. Review it at the actual gameplay camera and target device aspect ratios.
4. Validate readability, interaction flow, performance, and accessibility in Godot 4.8.
5. Revise and obtain approval for the visual benchmark.
6. Only then expand into the full screen and asset set.

## Technical values deliberately left undecided

Do not finalize texture resolution, pixel density, texel density, tile size, polygon budget, character scale, render resolution, or lighting/shadow budgets from concept artwork. These require prototype testing and explicit approval.

## Current concept-board scope

The first exploration board covers:
- Title screen and main menu
- Loading-screen examples
- Zone/scene transition examples
- Gameplay HUD and Vigor interface
- Inventory, map, and quest interface
- Pause menu and settings
- Icon and UI-element direction

**Important:** This board is a visual exploration reference only. It is not approved production UI, a final layout specification, or a validated Godot implementation. Text, values, icon details, and layout proportions must be reviewed and rebuilt as clean, usable assets during prototyping.
