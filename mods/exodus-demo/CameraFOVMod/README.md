# CameraFOVMod

- Version: 0.1.0
- Game: EXODUS Demo (Steam)
- Steam build: 26657393; executable version: 1.7.23.0
- Unreal Engine: 5.5.4
- UE4SS: 4.0.0, build 30afe5ff
- Dependencies: UE4SS UEHelpers and delayed-action API
- Controls: F6 cycles Default -> 85° -> 95° -> 105°
- Save behavior: no saves read or written

Status: Verified on the listed game build.

F6 cycles through the game default and three configurable values. The default steps are 85°, 95°, and 105°. Custom values are limited to 60°–110°. Scope zoom remains controlled by the game.

## Install

1. Copy CameraFOVMod into the game's UE4SS Mods directory.
2. Add CameraFOVMod : 1 to Mods/mods.txt.
3. Optionally create `%LOCALAPPDATA%\Exodus (Demo)\Saved\Config\Windows\CameraFOV.ini`. `FOVStep1` through `FOVStep3` set the three cycle values. Each value must be between 60 and 110 degrees. For example:

   ```ini
   FOVStep1=85
   FOVStep2=95
   FOVStep3=105
   ```

## Remove

Set CameraFOVMod : 0 in Mods/mods.txt, delete the installed CameraFOVMod folder, and remove the optional CameraFOV.ini.

## Verification

Verified: F6 changes the gameplay view and cycles through Default, 85°, 95°, and 105° on the listed build.
