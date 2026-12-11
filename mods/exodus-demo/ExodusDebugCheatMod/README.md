# ExodusDebugCheatMod

- Version: 0.1.0 experimental
- Game: EXODUS Demo (Steam)
- Game / Steam build: 26657393
- Unreal Engine: 5.5.4
- UE4SS: 4.0.0, build `30afe5ff`
- Dependencies: UE4SS Lua API and UEHelpers
- Controls: F7 toggles manual flight, F8 toggles noclip, F9 requests walk recovery; W/A/S/D and Q/E move by camera-relative steps while manual flight is active
- Save behavior: commands do not write saves directly

Registers console commands and hotkeys for player immortality, flight, noclip, and ammunition diagnostics. This prototype is experimental; flight and noclip do not work in the tested build.

F7, F8, and F9 are test controls for flight, noclip, and movement recovery. W/A/S/D and Q/E are registered as experimental movement inputs. These controls have not produced working flight or noclip in the tested build.

## Install

1. Copy `ExodusDebugCheatMod` into the game's UE4SS `Mods` directory.
2. Add `ExodusDebugCheatMod : 1` to `Mods/mods.txt`.
3. Open the in-game console and enter `exodus_help`.

## Use

| Command | Effect |
| --- | --- |
| `exodus_help` | Lists mod commands. |
| `exodus_status` | Reports the local controller, pawn, cheat manager, movement mode, collision state, immortality state, and equipped weapon class. |
| `exodus_god [on\|off\|status]` | Adds or removes this mod's own death-component immortality handle. With no argument, toggles the mod-owned handle. |
| `exodus_fly [on\|off]` | Requests native flight, then falls back to manual camera-relative movement if the game leaves the player in Walking mode. Disabling restores captured gravity and collision settings. With no argument, toggles it. |
| `exodus_noclip [on\|off]` | Requests ghost mode and disables actor or capsule collision; disabling restores the captured collision state. With no argument, toggles it. |
| `exodus_walk` | Removes the mod's flight override and restores collision if noclip was active. |
| `exodus_ammo` | Reads the active gun mode's available and reserve ammo values. |
| `exodus_refillmag` | Calls the active gun mode's magazine refill function and reports ammo readbacks. |

## Remove

Set `ExodusDebugCheatMod : 0` in `Mods/mods.txt` and delete the installed `ExodusDebugCheatMod` folder.

## Verification and limitations

**Flight and noclip: Does not work.** Native `Fly` and `Ghost`, movement-mode overrides, and the mod's movement inputs did not move the character or provide a useful collision-free mode. Magazine refill and immortality are not verified in gameplay.

The mod only removes immortality handles and movement overrides it creates. It does not write saves directly.
