# ROUTINE Comfort Mod

Mod version: 0.1.0

License: AGPL-3.0-only, under the repository license.

ROUTINE Comfort Mod adds toggleable enemy behavior controls, CAT battery convenience, flashlight control, on-demand checkpoint saving, and chapter-area status messages.

## Compatibility

| Item | Tested target |
| --- | --- |
| Game | ROUTINE |
| Game release version | Unknown; no separate release version was available in the inspected build metadata |
| Executable | `Routine-Win64-Shipping.exe` |
| Executable build string | `++UE5+Release-5.5-CL-40574608` |
| Unreal Engine | 5.5 |
| UE4SS | 4.0.0, build `30afe5ff` |
| Platform | Windows x64 |
| Mod | 0.1.0 |

The recorded target was identified from the executable metadata and UE4SS log. Other game builds and UE4SS releases have not been verified.

## Features and controls

Use the numpad during gameplay.

| Key | Behavior |
| --- | --- |
| Numpad 1 | Toggle enemy movement between 35% and the neutral 100% movement modifier. |
| Numpad 2 | Disable enemy AI. Press again to restore each captured AI component's original enabled state. |
| Numpad 3 | Make enemies forget the player: clear tracking and active chases, and suppress AI sight for five seconds. |
| Numpad 4 | Toggle invisibility to AI, suppressing sight and chase behavior while enabled. The effect is reapplied after a player replacement. |
| Numpad 5 | Toggle unlimited CAT battery energy. Turning it off restores captured battery values. |
| Numpad 6 | Toggle the flashlight. The mod retries activation to handle the game's unreliable first ON event and restores captured light values when turned off. |
| Numpad 7 | Write an on-demand checkpoint to the active save slot. |

State messages appear in ROUTINE's chapter/subtitle area. The mod currently attempts to clear its message after four seconds and restore the previous subtitle; the latest expiry change has not been retested in-game.

Only Numpad 1-7 are registered in this release. Development-only Numpad 8/9 bindings have been removed.

## Startup logos

The mod tries to hide Raw Fury and Unreal logo layers by hooking ROUTINE's launch-screen widgets, and the package includes engine movie-player settings. Previous in-game runs still displayed the logos, so this feature remains experimental and may not work for every startup path.

## Download UE4SS

1. Find the official UE4SS project, `UE4SS-RE/RE-UE4SS`, and open its Releases section.
2. Select a stable Windows package compatible with the game's Unreal version. Use the standard package for playing; zDEV is intended for development and inspection tools.
3. This mod was built against UE4SS 4.0.0. Review release notes before using another version.
4. Extract one complete release archive and preserve its directory structure. Do not mix files from different UE4SS releases.

With UE4SS 4.0.0, place `dwmapi.dll` beside the game executable. The other UE4SS files, settings, and `Mods` folder belong under the neighboring `ue4ss` directory. Older or newer UE4SS releases may use another layout; follow the instructions for that exact release.

## Download this mod

Download the mod's release archive from the repository, or use the repository's Code menu and Download ZIP option. The mod source is in `mods/RoutineComfortMod`. Copy only the `RoutineComfortMod` folder into UE4SS; do not copy the full repository into the game's files.

## Install

1. Install UE4SS for the game using its release-specific instructions. For UE4SS 4.0.0, its `Mods` folder is under `ue4ss` beside the game executable.
2. Copy the `RoutineComfortMod` folder into that UE4SS `Mods` folder. Confirm that `RoutineComfortMod/Scripts/main.lua` exists.
3. Add this line to UE4SS `Mods/mods.txt`:

   ```text
   RoutineComfortMod : 1
   ```

4. The package includes `Config/DefaultEngine.ini` and `Config/Windows/Engine.ini`. To install these settings, merge their movie-player sections into the matching game configuration files. Keep unrelated settings and back up the original files first. These settings have not been shown to skip ROUTINE's image-based logos.
5. Launch the game and check `UE4SS.log` for the mod's load message or script errors. Confirm that the folder name and enabled entry match exactly.

## Save behavior

Numpad 7 writes a checkpoint to the active save slot through ROUTINE's save archive API. It can change the checkpoint used by the game. The mod serializes player data separately from level actors; one earlier trace found zero actors with save IDs in the active level. Back up saves before using this feature.

## Remove

1. Remove the `RoutineComfortMod : 1` entry from UE4SS `Mods/mods.txt`.
2. Remove the `RoutineComfortMod` folder from UE4SS `Mods`.
3. Revert only the movie-player settings added to the game's configuration files, preserving unrelated settings.
4. Leave UE4SS installed if other mods depend on it.

## Verification and limitations

- The gameplay toggles and on-demand save were exercised on the target build. The in-game chapter/subtitle status display was confirmed visible.
- The latest four-second status-message expiry change has not been checked in-game; earlier behavior could leave a message displayed.
- Startup logo suppression did not work reliably in prior runs and remains experimental.
- The exact game release version was unavailable in executable metadata and is recorded as unknown.
- The save feature writes to the active slot and can change the checkpoint. Back up save data before use.
- Game or UE4SS updates can change reflected classes and behavior. Recheck compatibility after either is updated.

## Package contents

- `Scripts/main.lua` — hotkeys, gameplay behavior, and chapter/subtitle status messages.
- `Config/DefaultEngine.ini` — general movie-player setting.
- `Config/Windows/Engine.ini` — Windows movie-player setting.
