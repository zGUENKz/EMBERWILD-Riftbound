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
The smoke suite checks script parsing, title-menu construction, LDtk manifest loading, 3D slice creation, orthographic camera, stationary world geometry, analog joystick direction changes without release, 3D player movement, scene startup, two-slot firearm/Vigor collection and swapping, Hub upgrades for collected items, miniboss Vigor attacks and relocation, Shield regeneration timing, checkpoint/Hub save round-trip, currency transactions, guardian progression, projectile cleanup and full campaign death reset. It does not replace combat balance tests, touch-device tests, long-session soak tests, visual review or Android lifecycle testing.

## Manual Android device checklist
- [ ] APK installs successfully on the target Android device.
- [ ] Game opens in landscape orientation.
- [ ] Touch movement responds; diagonal movement works when two direction buttons are held together.
- [ ] Attack and return-to-camp buttons respond.
- [ ] Audio playback is currently disabled after a native Android AudioTrack crash; do not treat the visible toggles as proof that audio is working.
- [ ] App can be backgrounded and resumed; it should remain paused until RESUME is pressed.
- [ ] Returning to camp saves progress.
- [ ] Closing and reopening the app restores saved progress.
- [ ] No crashes occur during a normal expedition and boss encounter.

A green CI run verifies export and packaging, not physical-device performance. Real Android testing is still required for touch behavior, device compatibility, thermal behavior, and frame rate.
