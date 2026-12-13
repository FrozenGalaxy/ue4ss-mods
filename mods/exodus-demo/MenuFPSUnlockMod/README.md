# MenuFPSUnlockMod

- Version 0.1.0
- EXODUS Demo (Steam build 26657393, executable 1.7.23.0)
- Unreal Engine 5.5.4
- UE4SS 4.0.0, build `30afe5ff`

Replaces the in-game pause menu's 30 FPS throttle with a configurable cap that defaults to 90 FPS. Closing the menu restores the game's frame-rate setting. VSync and rendering performance still affect the achieved frame rate. The mod does not write saves or change game settings.

## Install

1. Close the demo and copy `MenuFPSUnlockMod` to `ue4ss/Mods`.
2. Add `MenuFPSUnlockMod : 1` to `ue4ss/Mods/mods.txt`.
3. Use the build-specific [UE4SS vtable layout](../ExodusDebugCheatMod/Config/VTableLayout.ini) in `ue4ss/VTableLayout.ini`. Back up any existing layout before replacing it.
4. To customize the cap, copy `MenuFPSUnlock.ini` to `%LOCALAPPDATA%\Exodus (Demo)\Saved\Config\Windows\`.

## Use

Open the in-game pause menu normally. The mod reads `MenuFPS` each time the menu opens. Use a whole number from 15 to 1000, or set `MenuFPS=0` to use the normal game limit. A missing file or invalid value uses 90 FPS.

## Verification

The Steam build applies a separate native 30 FPS request when the pause menu opens. A test with `t.MaxFPS=120` in `Engine.ini` still showed 30 FPS on the character page. The mod removed that throttle, and runtime readback confirmed custom 45 FPS and default 90 FPS caps. Closing the menu restored the prior gameplay cap in testing.

## Remove

Exit the demo, remove `MenuFPSUnlockMod` from `ue4ss/Mods/mods.txt`, and remove its directory from `ue4ss/Mods`. Remove the optional `MenuFPSUnlock.ini` from the saved configuration directory.
