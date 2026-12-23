# EMBERWILD: Riftbound — Testing

## Automated Godot 4.8 checks
GitHub Actions validates the exact Godot 4.8 Stable version, imports the project, explicitly reloads every GDScript, and runs gameplay/save smoke tests on every push and pull request.

## Android APK release
The Android release workflow:
1. Uses Java 17 and Android SDK build tools.
2. Downloads the matching Godot 4.8 Stable Android export templates.
3. Exports a debug-signed APK for direct device testing.
4. Verifies the APK archive and Android signature.
5. Publishes the versioned APK to GitHub Releases.

The APK is named `EMBERWILD-Riftbound-vX.Y.Z.apk`. The root `VERSION` file controls the version for builds from `main`. The workflow keeps a stable test signing key in GitHub Actions cache so successive test APKs can update the same installed app.

## Automated coverage scope
The smoke suite checks script parsing, title-menu construction, LDtk manifest loading, 3D slice creation, orthographic camera, stationary world geometry, analog joystick direction changes without release, 3D player movement, scene startup, shared stage graph/layout consistency, two-slot firearm/Vigor collection and hold-to-replace behavior, save-store version validation and corrupt-primary backup recovery, malformed checkpoint rejection, integral JSON-number restoration, save-point/room consistency, equipment collection sanitization and Sanctum Continue without a prior SAFE rest, Hub upgrades for collected items, miniboss Vigor attacks and relocation, Shield regeneration timing, checkpoint/Hub save round-trip, currency transactions, guardian progression, projectile cleanup and full campaign death reset. It does not replace combat balance tests, touch-device tests, long-session soak tests, visual review or Android lifecycle testing.

## Manual Android device checklist
- [ ] APK installs successfully on the target Android device.
- [ ] Game opens in landscape orientation.
- [ ] Touch movement responds; diagonal movement works when two direction buttons are held together.
- [ ] Melee, firearm, Vigor and reload controls respond; movement and attacks work simultaneously.
- [ ] DODGE follows the held movement direction (or current facing direction when stationary), respects collision and briefly avoids incoming damage; confirm its cooldown prevents repeated dashes.
- [ ] New ranged-enemy firearms can replace an equipped slot when both slots are full; the previous firearm remains in the collection.
- [ ] Vigor loadout can be changed only at SAFEZONE or the Rift Sanctum Hub, with no more than two equipped.
- [ ] Shield loses capacity when hit and begins regenerating only after three seconds without another hit.
- [ ] SAFEZONE rest relocates the miniboss to a different room and saves the current checkpoint.
- [ ] Hub can upgrade every collected firearm with banked currency and every collected Vigor with Boss Sigils.
- [ ] Audio playback remains disabled pending explicit audio-direction review and physical-device approval.
- [ ] App can be backgrounded and resumed; it should remain paused until RESUME is pressed.
- [ ] Closing and reopening the app restores the exact last SAFEZONE or Sanctum save.
- [ ] No crashes occur during a normal expedition and boss encounter.

A green CI run verifies export and packaging, not physical-device performance. Real Android testing is still required for touch behavior, device compatibility, thermal behavior, and frame rate.


## Pause and title-menu regression coverage
- Title screen exposes New Game, conditional Continue, Settings, Controls and Exit Game.
- New Game confirms before deleting a valid Continue profile; Title Exit Game also requires confirmation.
- The 3D stage pause input bridge remains active with SceneTree.paused enabled.
- Pause overlay is rendered above the gameplay HUD and remains interactive while gameplay is paused.
- Opening Pause clears held analog movement; Resume restores normal SceneTree processing.
- Settings and Controls sub-panels do not resume gameplay.
- Return to Title confirmation explicitly warns about progress since the last SAFE / Sanctum save.
- Android Back and application-background notifications route through the always-processing pause input bridge; application resume leaves the game paused until the player selects Resume.
