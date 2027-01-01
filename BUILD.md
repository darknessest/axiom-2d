# Axiom on iPhone and iPad

The native game targets iOS and iPadOS 17 or later in portrait and landscape. Xcode 16 or newer picks up Swift files under `Sources/` automatically. The device build has no third-party package dependencies.

## Make an unsigned IPA on GitHub

1. Use the full `darknessest/axiom-2d` checkout, including `Sources/`, `Tests/`, `Tools/`, `Axiom.xcodeproj/` and `.github/workflows/`. The standalone Xcode ZIP only covers local builds.
2. On the default branch, open **Actions → Release Axiom → Run workflow** once. Alternatively, push a version tag like `v0.1.0`. Use one method per release. Branch pushes, pull requests and schedules do not trigger this workflow.
3. The workflow replays all 36 solutions before compiling. It verifies the iPhoneOS target, ARM64 executable, twelve audio files and ZIP structure, then publishes **Axiom.ipa** with a SHA-256 checksum under **Releases**. Manual builds use a unique build tag. A version tag builds that specific commit. The job runs only in `darknessest/axiom-2d`. Releases inherit the repository’s visibility.
4. Download **Axiom.ipa** directly from the release and import it into your LiveContainer setup. Compatibility depends on your iOS version and configuration. Launching in LiveContainer is not part of CI.

The job uses one GitHub-hosted macOS runner and has a 12-minute timeout. No scheduled builds, automatic retries or retained Actions artifact copies are configured. GitHub Releases uses the job's built-in token with Contents write access.

The workflow needs no signing secrets. An unsigned IPA cannot be installed directly through the standard iOS installer. For a signed local build, open `Axiom.xcodeproj` on a Mac, choose a development team under **Signing & Capabilities** and set a unique bundle identifier before running on your device.

## Try it in Simulator

Open `Axiom.xcodeproj`, select the **Axiom** scheme and an iOS 17+ simulator, and press **Run**. A simulator build uses a different platform than the IPA.


## Device check

1. In The Bell, hold until the hammer heats up and lift. Check the glass sounds and haptic impacts. Rewind just one pane in Backscatter and check that the other stays broken. Restart the stage. Try to collide the two bells in Counterstrike and invert the city in The Falling Sky.
2. In Undertow, drag between the three amber ports. Pause and resume while fragments are moving. In Accretion, check that the orbits respond to winding direction. Make the beams cross in Bent Light. Check that the spark changes direction after coupling in The Other Side.
3. In Eclipse, stop two orbits in turn. Use a recorded gesture to pull the sun apart. Run each half of the blast separately. Try two identical orbits before trying opposite directions in The Last Orbit.
4. In The Ascent, check that returning a stroke without lifting cancels the motion. Lift after each downward stroke, then tear the cables out of their anchors. In Two Insides, check the alignment indicators on both axes. Wind the city around the core in The Last Frame. Tap after the discovery to reopen the menu.
5. Keep a finger down through a discovery and confirm that the next stage waits for release. Rotate and check that long titles fit. On an upgrade from v0.9.0, check that completed experiments unlock stage 02. Reopen an earlier stage, quit and relaunch. Check that the stage reopens, later stages stay accessible, and sound and haptic preferences survive. Enter **Original chambers** and choose **Live experiments** to return. The two modes have independent progress.

### Original chambers

Use an iPhone with haptics enabled. In First Impulse, swipe down-left into the field, tap the first cube and wait for the magnetic catch. Tapping the rubble two tiles away should leave the robot in place. Tapping the adjacent tile should advance it one step. Undo the step. The blue field should buzz briefly. The launch, fracture and catch should feel distinct. Walk two steps down-right, then push up-right without One-way force to test a recoil fall. Repeat with sound muted and then with haptics disabled. Check that restarting after several quick swipes cancels pending footsteps.

Finish First Impulse and advance to Kickback. Close and reopen the app. It should open on Kickback with the room reset. Replay First Impulse from Chambers and repeat the check. Progress should still allow entry into Kickback.

From the start of First Impulse, swipe up-right off the far edge. The deck should hide the robot as it falls. After the reset, rotate the room twice in the same direction and swipe down-left off that same edge. The robot should now pass in front of the deck. Neither fall should shrink the robot or lift the board on reset.

In Open Shaft, swipe down-right twice to collect the crystal, then down-left with normal gravity. Watch the robot fall behind the middle platform. Repeat with low gravity. The robot should land on the middle platform, bend its knees and kick up dust in time with the impact sound and haptic. Undo should follow the same path back up.

In Outer Circuit, turn on Edge Loop. Tapping the opposite side should leave the robot where it is. Swipe across the seam to travel. Rotate the room and check that the background piers stay fixed while floor markings and shadows follow the tiles.

## LiveContainer distribution

In LiveContainer, open **Sources → +** and paste `https://github.com/darknessest/axiom-2d/releases/latest/download/apps.json`. If Sources is unavailable, use the [direct IPA download](https://github.com/darknessest/axiom-2d/releases/latest/download/Axiom.ipa).

Each release from v0.8.0 includes `apps.json` and `icon.png`. The [latest GitHub manifest](https://github.com/darknessest/axiom-2d/releases/latest/download/apps.json) points at the matching tagged IPA and icon. A private GitHub manifest requires authentication, so use Safari for the private download. Never embed a GitHub access token in a feed URL.

For an existing release missing its feed, run **Actions → Add LiveContainer feed to an existing release** on main with the release tag. The manual Linux job checks the existing IPA, fills in missing files, and verifies both downloads. It never replaces existing assets or compiles the game.

The optional second repository is `darknessest/axiom-ipa`. Only the IPA, checksum, icon and AltStore-compatible manifest are published there. An anonymous LiveContainer source requires public access to these files. This mirror is optional while the game repository is public. It can keep downloads available if the game repository goes private. When the separate feed is published publicly, add `https://github.com/darknessest/axiom-ipa/releases/latest/download/apps.json` in LiveContainer’s Sources manager. Each manifest pins its download URL to one release tag.

To populate a new mirror from an existing release without rebuilding, sign into GitHub CLI with access to both repositories and run the following from the source checkout. Confirm the mirror visibility before publishing.

```bash
tag=v0.7.0
stage=$(mktemp -d)
gh repo view darknessest/axiom-ipa --json visibility
gh release download "$tag" -R darknessest/axiom-2d -D "$stage" -p 'Axiom.ipa*'
date=$(gh release view "$tag" -R darknessest/axiom-2d --json publishedAt --jq .publishedAt)
python3 Tools/distribute.py "$stage/Axiom.ipa" "$stage/Axiom.ipa.sha256" "$tag" "$stage/upload" --date "$date" --publish
```

Omit `--publish` to prepare files offline. This command checks the archive, checksum, bundle identity, device target and version before publishing. Existing release tags are never overwritten.

For future automatic mirroring, the game repository's built-in Actions token only covers its own repository. A fine-grained GitHub token restricted to **axiom-ipa → Contents → Read and write** can be stored in the source repository under **Settings → Secrets and variables → Actions → AXIOM_IPA_TOKEN**. Leave it unset to publish only in the game repository. When configured, the existing release job mirrors the assets after the main upload. This adds no scheduled work or additional macOS builds. If the mirror fails, retry the transfer with the commands above using the actual release tag.
