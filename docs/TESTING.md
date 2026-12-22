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

## Manual Android device checklist
- [ ] APK installs successfully on the target Android device.
- [ ] Game opens in landscape orientation.
- [ ] Touch movement responds across the full virtual joystick area.
- [ ] Attack and return-to-camp buttons respond.
- [ ] Music and SFX are audible and their toggles work.
- [ ] App can be backgrounded and resumed without losing the run.
- [ ] Returning to camp saves progress.
- [ ] Closing and reopening the app restores saved progress.
- [ ] No crashes occur during a normal expedition and boss encounter.

A green CI run verifies export and packaging, not physical-device performance. Real Android testing is still required for touch behavior, device compatibility, thermal behavior, and frame rate.
