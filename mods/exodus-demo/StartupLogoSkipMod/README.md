# StartupLogoSkipMod

Automatically skips Wizards of the Coast, Archetype Entertainment, Unreal Engine, the photosensitivity warning, and the demo disclaimer at startup.

## Compatibility

Version 0.2.0 was tested on the Steam EXODUS Demo, build 26657393, executable 1.7.23.0, with Unreal Engine 5.5.4 and UE4SS 4.0.0 build `30afe5ff`.

## Install

1. Close the game.
2. Copy the `StartupLogoSkipMod` folder into `AE/Binaries/Win64/ue4ss/Mods/`.
3. Enable `StartupLogoSkipMod : 1` in `Mods/mods.txt`.
4. Start the game normally.

## Behavior

At launch, the mod filters five exact widget classes from the in-memory boot screen list. The game evaluates the remaining entries in their original order, including accessibility, terms of service, and privacy policy. Shader compilation and level loading still take their usual time. The mod uses no keybinds and writes no saves, settings, or movie files.

Verified: the main menu opens without the five screens, and story videos play when starting a new game. First-run onboarding and other game builds are untested.

## Remove

Set `StartupLogoSkipMod : 0` in `Mods/mods.txt` and restart the game to restore its normal boot list. The disabled mod folder can also be deleted.
