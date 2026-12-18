ENVIRONMENT EXPLORER - ANDROID CLOUD-BUILD PROJECT

This is a Godot 4.3 project built around the supplied environment-only GLB. It is a non-combat exploration viewer; it does not execute Roblox Lua scripts or reproduce Roblox networking/gameplay.

Mobile controls:
- Drag the virtual joystick on the lower-left to move.
- Drag the right side of the screen to look around.
Desktop controls:
- WASD to move; Space/Ctrl to move vertically; right mouse button to look.

Important limitations:
- The included environment GLB is large (~271 MiB) and has roughly 18,690 nodes and 9,824 meshes. This starter does NOT yet reduce polygon count or merge geometry, so performance on low-end phones is not guaranteed.
- The source GLB contains no embedded textures or animations.
- The original Roblox scripts are not run. Recreating gameplay systems would require separate Godot implementation.

Cloud build:
1. Create a GitHub repository and upload the contents of this folder to its main branch (including the hidden .github folder).
2. Open the repository's Actions tab and run "Build Android APK" (or push to main).
3. When the workflow completes, open its run and download the EnvironmentExplorer-Android-APK artifact.
4. Extract the artifact ZIP and install the APK on Android. For a public release, configure a private release keystore and update the export preset; this workflow is intended as a debug/test build.
