# MenuFPSUnlockMod

- Version 0.1.0
- EXODUS Demo (Steam build 26657393, executable 1.7.23.0)
- Unreal Engine 5.5.4
- UE4SS 4.0.0, build `30afe5ff`

Replaces the in-game pause menu's 30 FPS throttle with a configurable cap that defaults to 90 FPS. Closing the menu restores the gameplay cap. The mod runs automatically and has no separate keybinds. VSync and rendering load still affect the achieved frame rate.

The mod temporarily sets Unreal's `t.MaxFPS` and leaves game saves and persistent game settings untouched.

## Install

1. Close the demo. Install UE4SS with its bundled `UEHelpers` module in `AE/Binaries/Win64`.
2. Copy the complete `MenuFPSUnlockMod` folder into `AE/Binaries/Win64/ue4ss/Mods`.
3. Back up any existing `ue4ss/VTableLayout.ini` and copy the supplied `MenuFPSUnlockMod/Config/VTableLayout.ini` there. This game-wide UE4SS override corrects the reflected call layout for Steam build 26657393.
4. Add or enable `MenuFPSUnlockMod : 1` in `ue4ss/Mods/mods.txt`.
5. To customize the cap, copy the supplied `MenuFPSUnlock.ini` to `%LOCALAPPDATA%\Exodus (Demo)\Saved\Config\Windows\`.

## Use

Open the in-game pause menu normally. The mod reads `MenuFPS` each time the menu opens. Use a whole number from 15 to 1000, or set `MenuFPS=0` to use the normal game limit. A missing file or invalid value uses 90 FPS.

## Verification

- **Verified** on the in-game character menu. An `Engine.ini` test with `t.MaxFPS=120` still showed the native 30 FPS throttle.
- **Verified** by engine readback. The mod applied the 45 FPS test cap and the 90 FPS default. Closing the menu restored the prior gameplay cap.
- **Not verified** on other builds or in menus outside the in-game pause UI.

## Remove

1. Exit the demo and remove the mod's entry from `ue4ss/Mods/mods.txt`.
2. Delete `ue4ss/Mods/MenuFPSUnlockMod` and the optional `MenuFPSUnlock.ini` from the saved configuration directory.
3. If this mod was the only one using the supplied `ue4ss/VTableLayout.ini`, restore the backed-up layout or delete the override if no previous layout existed.
