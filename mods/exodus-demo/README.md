# EXODUS Demo Mods and Configuration

UE4SS mods and optional configuration for the Steam EXODUS Demo.

## Status

| Feature | Method | Status |
| --- | --- | --- |
| Motion blur off | `[SystemSettings]` in `Engine.ini` | Configuration provided; in-game result not verified |
| Configurable gameplay FOV | CameraFOVMod plus `CameraFOV.ini` | Verified: F6 cycles Default, 85°, 95°, and 105° |
| Skip five startup screens | StartupLogoSkipMod | Verified: skips the three logos, photosensitivity warning, and demo disclaimer |
| Gameplay cheats | ExodusDebugCheatMod | Experimental; flight and noclip do not work |

The startup skip, FOV, and cheat mods require UE4SS. The motion-blur configuration does not.

## Versions and compatibility

- Game: EXODUS Demo (Steam)
- Steam build 26657393, executable 1.7.23.0
- Unreal Engine version: 5.5.4
- UE4SS: 4.0.0, build `30afe5ff`
- Mod versions: StartupLogoSkipMod 0.2.0, CameraFOVMod 0.1.0, ExodusDebugCheatMod 0.1.0 experimental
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

This experimental mod registers console commands and test hotkeys for flight, noclip, immortality, and ammunition. Flight and noclip have no working in-game effect in the tested build. They are not listed as available features.

## Install

Each mod's README describes its configuration entry, controls, and requirements.

## Remove

Each mod's README describes how to disable and remove it.

## Dependencies and files

- UE4SS 4.0.0
- CameraFOVMod uses the built-in UEHelpers and delayed-action APIs.
- The mods do not change saves.
- CameraFOVMod reads `CameraFOV.ini`; the motion-blur override is an optional Engine.ini setting.
