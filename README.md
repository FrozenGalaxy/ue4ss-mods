# UE4SS Mods

A collection of Lua mods for games built with Unreal Engine 4 or 5 and loaded through UE4SS. Each mod has its own folder and README with its tested game build, requirements, controls, installation steps, and limitations.

## Available mods

| Mod | Game | README |
| --- | --- | --- |
| ROUTINE Comfort Mod | ROUTINE | [Features, compatibility, and installation](mods/RoutineComfortMod/README.md) |
| EXODUS Demo CameraFOVMod | EXODUS Demo | [Features, compatibility, and installation](mods/exodus-demo/CameraFOVMod/README.md) |
| EXODUS Demo StartupLogoSkipMod | EXODUS Demo | [Features, compatibility, and installation](mods/exodus-demo/StartupLogoSkipMod/README.md) |
| EXODUS Demo MenuFPSUnlockMod | EXODUS Demo | [Features, compatibility, and installation](mods/exodus-demo/MenuFPSUnlockMod/README.md) |
| EXODUS Demo ExodusDebugCheatMod | EXODUS Demo | [Trainer controls, compatibility, and installation](mods/exodus-demo/ExodusDebugCheatMod/README.md) |

See [the full mod catalog](mods/README.md).

Experimental source is kept with its game-specific documentation and is not included in the available-mod list until its behavior is verified.

## Get UE4SS

1. Find the official UE4SS project, `UE4SS-RE/RE-UE4SS`, and open its Releases section.
2. Choose a stable Windows package that matches the game's Unreal Engine version. The standard package is intended for players; the zDEV package includes development tools.
3. Download a release archive and extract it while preserving its directory structure. UE4SS compatibility varies between games, so check the release notes and the target mod's compatibility table.
4. UE4SS v4.0.0 uses a changed layout: `dwmapi.dll` sits beside the game executable, and UE4SS files, settings, and `Mods` sit under a neighboring `ue4ss` directory. Older or newer releases may differ; follow the instructions shipped with the selected release.
5. Launch the game and check `UE4SS.log` in the UE4SS installation for successful initialization. If UE4SS does not load, resolve that before troubleshooting a Lua mod.

## Install a mod

1. Download the mod's release archive, or use the repository's Code menu and Download ZIP option. A clone also works.
2. Copy the mod's own folder into the `Mods` folder created by UE4SS. For the v4 layout, this is `ue4ss/Mods/<ModName>` beside the game executable. The folder should contain `Scripts/main.lua`.
3. Add `<ModName> : 1` to UE4SS `Mods/mods.txt` to enable it. Use `0` to disable it.
4. Follow the mod README for any separate configuration or asset steps. Merge config snippets into their matching files; do not overwrite unrelated game configuration.
5. Launch the game and check `UE4SS.log` for the mod's load message or Lua errors. Use the exact game and UE4SS versions listed in the mod README when possible.

## Requesting a mod

Use the [UE4SS mod request template](templates/ue4ss-mod-request.md) to describe a new mod or add features to an existing one. It captures the game and tool versions, requested behavior, launch and save boundaries, and delivery preferences.

## Compatibility and license

Each mod README records the game release version, executable/build version, Unreal Engine version, UE4SS version, and mod version. Unknown values are marked as unknown instead of guessed. The repository is licensed under AGPL-3.0-only unless a mod README says otherwise for separately licensed assets or dependencies.

## AI-assisted code

Some code is AI-assisted; code is human-reviewed and tested as documented in each mod's README.
