# Axiom on iPhone and iPad

The native game targets iOS and iPadOS 17 or later in portrait and landscape. Xcode 16 or newer picks up Swift files under `Sources/` automatically. The device build has no third-party package dependencies.

## Make an unsigned IPA on GitHub

1. Put the **full repository** in a private GitHub repository. Include `Sources/`, `Tests/`, `Axiom.xcodeproj/` and the hidden `.github/workflows/ios.yml` file. The standalone Xcode ZIP only covers local builds.
2. On the default branch, open **Actions → Release Axiom → Run workflow** once. Alternatively, push a version tag like `v0.1.0`. Use one method per release. Branch pushes, pull requests and schedules do not trigger this workflow.
3. The workflow replays all 36 solutions before compiling. It verifies the iPhoneOS target, ARM64 executable, twelve audio files and ZIP structure, then publishes **Axiom.ipa** with a SHA-256 checksum under **Releases**. Manual builds use a unique build tag. A version tag builds that specific commit. Only private repositories run the job.
4. Download **Axiom.ipa** directly from the release and import it into your LiveContainer setup. Compatibility depends on your iOS version and configuration. Launching in LiveContainer is not part of CI.

The job uses one GitHub-hosted macOS runner and has a 12-minute timeout. macOS consumes the free Actions allowance faster than Linux. No scheduled builds, automatic retries or retained Actions artifact copies are configured. GitHub Releases uses the job's built-in token with Contents write access.

The workflow needs no signing secrets. An unsigned IPA cannot be installed directly through the standard iOS installer. For a signed local build, open `Axiom.xcodeproj` on a Mac, choose a development team under **Signing & Capabilities** and set a unique bundle identifier before running on your device.

## Try it in Simulator

Open `Axiom.xcodeproj`, select the **Axiom** scheme and an iOS 17+ simulator, and press **Run**. A simulator build uses a different platform than the IPA.


## Device check

Use an iPhone with haptics enabled. In First Impulse, swipe down-left into the field, tap the first cube and wait for the magnetic catch. Tapping the rubble two tiles away should leave the robot in place. Tapping the adjacent tile should advance it one step. Undo the step. The blue field should buzz briefly. The launch, fracture and catch should feel distinct. Walk two steps down-right, then push up-right without Follow Through to test a recoil fall. Repeat with sound muted and then with haptics disabled. Check that restarting after several quick swipes cancels pending footsteps.

Finish First Impulse and advance to Kickback. Close and reopen the app. It should open on Kickback with the room reset. Replay First Impulse from Chambers and repeat the check. Progress should still allow entry into Kickback.

In Outer Circuit, turn on Edge Loop. Tapping the opposite side should leave the robot where it is. Swipe across the seam to travel. Rotate the room and check that the background piers stay fixed while floor markings and shadows follow the tiles.
