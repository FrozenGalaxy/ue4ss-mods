# EXODUS Demo Mods and Configuration

UE4SS mods and optional configuration for the Steam EXODUS Demo.

## Status

| Feature | Method | Status |
| --- | --- | --- |
| Motion blur off | `[SystemSettings]` in `Engine.ini` | Configuration provided; in-game result not verified |
| Configurable gameplay FOV | CameraFOVMod plus `CameraFOV.ini` | Verified: F6 cycles Default, 85°, 95°, and 105° |
| Skip five startup screens | StartupLogoSkipMod | Verified: skips the three logos, photosensitivity warning, and demo disclaimer |
| Configurable pause-menu FPS cap | [MenuFPSUnlockMod](MenuFPSUnlockMod/README.md) | Verified at 45 and 90 FPS through engine readback |
| Gameplay cheats | ExodusDebugCheatMod | Ghost, magazine refill, God mode, No Reload, and actor summoning tested in gameplay |

The startup skip, FOV, pause-menu, and cheat mods require UE4SS. The motion-blur configuration does not.

## Versions and compatibility

- Game: EXODUS Demo (Steam)
- Steam build 26657393, executable 1.7.23.0
- Unreal Engine version: 5.5.4
- UE4SS: 4.0.0, build `30afe5ff`
- Mod versions: StartupLogoSkipMod 0.2.0, CameraFOVMod 0.1.0, MenuFPSUnlockMod 0.1.0, ExodusDebugCheatMod 0.3.2
- Startup skip tested on the build listed above.

See [the console command reference](COMMAND_AUDIT.md) for commands declared by the game and their observed results.

## Use

### Motion blur

The Engine.ini override sets both motion-blur quality controls to zero:

    [SystemSettings]
    r.MotionBlurQuality=0
    r.DefaultFeature.MotionBlur=0

These settings set the engine's motion-blur quality and default feature values to zero.

### CameraFOVMod

The mod reads CameraFOV.ini from the game's local config directory under %LOCALAPPDATA%\Exodus (Demo)\Saved\Config\Windows\. Example:

    FOVStep1=85
    FOVStep2=95
    FOVStep3=105

The three configurable targets are limited to 60–110 degrees. F6 cycles through Default, 85°, 95°, and 105°. Scope zoom remains controlled by the game.

### StartupLogoSkipMod

Automatically skips the three logo screens, the photosensitivity warning, and the demo disclaimer. The mod filters the boot screen list in memory.

### ExodusDebugCheatMod

The trainer provides numpad controls and console commands for Ghost movement, magazine refill, God mode, No Reload, and actor summoning. See the [trainer README](ExodusDebugCheatMod/README.md) for installation and test coverage, and the [summon catalog](ExodusDebugCheatMod/SUMMON_CATALOG.md) for actor classes and enemy subtypes.

## Install

Each mod's README describes its configuration entry, controls, and requirements.

## Remove

Each mod's README describes how to disable and remove it.

## Dependencies and files

- UE4SS 4.0.0
- CameraFOVMod uses the built-in UEHelpers and delayed-action APIs.
- The mods do not change saves.
- CameraFOVMod reads `CameraFOV.ini`; the motion-blur override is an optional Engine.ini setting.
