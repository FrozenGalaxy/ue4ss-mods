# ExodusDebugCheatMod

- Version 0.3.2
- EXODUS Demo (Steam build 26657393, executable 1.7.23.0)
- Unreal Engine 5.5.4
- UE4SS 4.0.0, build `30afe5ff`

A local-player trainer for Ghost movement, magazine refill, God mode, reload suppression, and actor summoning. Mod commands and hotkeys start with all toggles off. The mod does not write saves or change in-game settings directly.

## Install

1. Close the game and copy `ExodusDebugCheatMod` into `ue4ss/Mods`.
2. Enable `ExodusDebugCheatMod : 1` in `ue4ss/Mods/mods.txt`.
3. Back up any existing `ue4ss/VTableLayout.ini`, then copy `ExodusDebugCheatMod/Config/VTableLayout.ini` to `ue4ss/VTableLayout.ini`. This build-specific layout corrects UE4SS's `UObject::ProcessEvent` slot. Use it with Steam build 26657393.
4. In `ue4ss/UE4SS-settings.ini`, enable `HookLocalPlayerExec` for console commands and `HookEngineTick` for game-thread actions. The trainer uses UE4SS Lua and the bundled UEHelpers.

## Use

Enable Num Lock for the numpad controls. The UE4SS log records action results. Console commands also report status in the in-game console.

| Key | Command | Effect |
| --- | --- | --- |
| Numpad 1 | `exodus_ghost on\|off\|status` | Toggle Ghost from solid ground. Move with WASD, hold Space to ascend, and hold C to descend. Page Up and Page Down also control altitude. Disabling restores the normal controls, movement, and collision at the current position. |
| Numpad 2 | `exodus_refillammo` | Refill the drawn gun's active magazine from reserve ammo. Reports available ammo, capacity, and reserves before and after the refill. |
| Numpad 3 | `exodus_god on\|off\|status` | Toggle damage immunity and immortality through the player health and death components. |
| Numpad 4 | `exodus_noreload on\|off\|status` | Disable automatic reload and cancel manual reload before it transfers rounds in the tested gun mode. An empty magazine stays empty until refilled or suppression is disabled. |
| Numpad 5 | | Spawn another actor of the last class successfully summoned in this session. With no summon yet, the key prints usage help. |
| Numpad 0 | `exodus_ghost recover` | Return to the Ghost entry point on the same pawn and restore normal movement and collision. |

`exodus_help` lists commands. `exodus_status` reports controller, pawn, cheat-manager class, and Ghost state. `exodus_ammo` reads the drawn gun mode. `exodus_fly`, `exodus_noclip`, `exodus_walk`, and `exodus_refillmag` are compatibility aliases. Omitting the argument to a toggle command reports its current state.

### Summon catalog

Browse the [full summon catalog](SUMMON_CATALOG.md) for class names, full paths, and enemy subtypes.

`exodus_summonlist [filter] [page]` searches the bundled catalog by class name, path, or category. For example, `exodus_summonlist enemy 2` lists the second page of matches. Run `exodus_summon <class name or path>` to spawn an actor about 3.5 meters in front of the player. For example, `exodus_summon bp_pickup_t1_health_kit` selects a health kit. Use the full class path from a search result when short names overlap. `exodus_summonlist all 1` starts the unfiltered list.

The `enemy` filter lists 63 installed Blueprint enemy classes followed by three native enemy classes. Add a subtype to narrow the results, such as `exodus_summonlist enemy:ghost_sniper` or `exodus_summonlist enemy:zealot`. Encounter spawners can apply additional configuration to the same actor class.

The catalog contains 1,317 candidate actor classes identified from native reflection and Blueprint packages present in the Steam build. It includes enemies, NPCs, companions, pickups, weapon actors, spawners, engine classes, and world objects. Some classes depend on a particular encounter, level, or owner for their normal behavior. Inventory data assets and other non-actor assets use separate game systems.

## Verification and limitations

- **Ghost** passed a solid-floor test with horizontal and vertical movement. Space and C control altitude during Ghost and return to their gameplay bindings on disable or recovery. Disabling keeps the new location, and the recovery action returns to the entry point. Gravity and collision resume on disable.
- **Magazine refill** changed the drawn Single Fire DMR's magazine and reserve ammo after rounds were fired. Refill draws from the game's reserves.
- **God mode** prevented damage and death in a fall test. A comparable fall after disabling killed the player and triggered checkpoint respawn.
- **No Reload** canceled the tested DMR's manual reload and kept its empty magazine from auto-reloading with reserves available. Both reload paths resumed after disabling. Other weapon modes and reload paths have not been verified.
- **Summon** created a TargetPoint, a visible health kit, and a visible Ghost Grunt in gameplay. Numpad 5 repeated the TargetPoint summon. This test verified actor creation. Encounter behavior and the remaining catalog entries have not been verified.

Automatic handling of pawn replacement while a toggle is active has not been verified in gameplay.

## Remove

Turn off the toggles, exit the game, and remove `ExodusDebugCheatMod` from the UE4SS mod list and `Mods` directory. Remove the supplied `ue4ss/VTableLayout.ini` or restore the previous file if one was backed up.
