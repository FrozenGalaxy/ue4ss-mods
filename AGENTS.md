# UE4SS Modding Guide

This guide applies to every game and mod in this repository. Keep game-specific facts in that mod's README and source comments. Add a README for every published mod.

## Before changing code

1. Identify the exact game build, executable version, Unreal Engine version, and UE4SS version. Read the game's UE4SS log and available dumps instead of guessing from the title or another game's setup.
2. Record evidence for every class, function, property, enum, and object path used. Prefer the installed `CXXHeaderDump`, `UHTHeaderDump`, generated Lua type stubs, SDK output, and runtime logs. Treat generated declarations as leads; verify signatures and behavior against the running build when a feature depends on them.
3. Separate game behavior from mod behavior. Read existing configs, enabled mods, save locations, and loose or packed overrides before changing them. Back up files that a change will replace.
4. Make the smallest reversible change that covers the requested behavior. Keep the mod's source, installed copy, and release package synchronized.

## UE4SS workflow

- Confirm UE4SS loads before debugging a mod. Check `UE4SS.log`, the enabled-mod list, and the mod's load message. A script that never loaded cannot be debugged through its keybinds.
- Put Lua source in the mod's `Scripts` folder and enable the mod in the applicable mod list. Keep configuration overrides separate from Lua source and document their install location in the mod README.
- Use `UEHelpers` when it provides the needed player, controller, world, or object helper. Use `FindFirstOf` and `FindAllOf` for runtime object discovery, then validate each UObject before accessing it. Object instances can be absent, transient, replaced after a level change, or pending destruction.
- Use `RegisterHook` for reflected Unreal functions and keybind registration for user input. Schedule game-object operations with UE4SS's in-game-thread functions. Retry a hook only when the target function is not loaded yet, and stop retrying after a bounded startup window.
- Common helpers include `RegisterKeyBind`, `MakeActionHandle`, `RetriggerableExecuteInGameThreadWithDelay`, `ExecuteInGameThreadWithDelay`, `LoopInGameThreadWithDelay`, and `FindOrAddFName`. Check the installed shared type stubs for exact signatures. Some UE4SS installs also bundle optional keybind, console, and Blueprint-loading mods; inspect their enabled list before relying on them.
- Prefer reflected properties and functions over raw offsets or memory writes. If a native-only API is required, establish its ABI, lifetime, thread, and version constraints before using it.
- Keep toggle state explicit. Capture original values before changing them, apply the requested state to newly created actors while enabled, and restore the captured value when disabled. For scalar multipliers, write the neutral value explicitly instead of assuming removal restores it.
- Debounce key presses where repeated callbacks could toggle twice. Keep one-shot actions separate from persistent toggles and report the resulting state in the log or game UI.
- Keep loops short and bounded. Avoid scanning every object every frame; use lifecycle hooks or a modest interval, cache only valid objects, and refresh after level or actor replacement.

## Unreal and UE4SS quirks

- A successful Lua `pcall` means only that the call did not raise a Lua-visible error. It does not prove that Unreal accepted the value, that a Blueprint branch ran, or that pixels appeared on screen. Read back state and test the visible result.
- Static Blueprint libraries often require their class default object as the receiver. Resolve it from the exact reflected class and check the call result.
- UE4SS commonly exposes Unreal enums as numeric values in Lua. Confirm the enum declaration and value for the target build; never reuse an enum number from another property or game.
- Unreal strings and names are wrapper values, not always Lua strings. Convert them explicitly before using Lua string operations. `FText` is a distinct localized type; use the game's or engine's reflected conversion helper and verify that the call returns a usable value.
- Generated C++ headers, UHT headers, and Lua type stubs can disagree about return values or omit Blueprint implementation details. Treat them as evidence about reflected names and fields, not proof of runtime semantics.
- A Blueprint widget may exist without being visible or attached to a viewport. Check visibility, viewport membership, parent state, and the widget's display event separately.
- Generic movie-player settings and startup-movie flags do not necessarily control a game's own splash sequence. Launch cards may be static UMG images, a custom loading widget, a packed asset, or an external launcher screen. Trace the actual path before editing a movie list.
- `DefaultEngine.ini`, platform-specific engine configs, and runtime settings can override one another. Keep config edits narrow, inspect the merged settings when possible, and document exactly which setting controls the feature.
- A speed value may be produced by a movement modifier, animation, movement controller, or a third-party asset override. Read the full movement state before changing it; avoid writing a base speed when the game composes several modifiers.
- Save APIs can update checkpoints or active slots. Treat save testing as data-changing work, and do not write saves merely to test unrelated features.

## Useful tools and evidence

- **UE4SS log and console:** confirm load order, Lua errors, hook registration, and runtime diagnostics.
- **CXX and UHT dumps:** inspect reflected classes, fields, functions, and engine declarations for the installed build.
- **UE4SS SDK and shared Lua type stubs:** find callable wrappers and parameter shapes already available to mods.
- **Object and asset inspection:** discover live instances and compare their values before and after a feature is toggled.
- **Ghidra or another disassembler:** use when reflected evidence is insufficient and native behavior must be established. Record the binary version and the limits of the analysis.
- **Pack and asset tools:** inspect PAK or IoStore manifests before editing cooked assets. A packed widget override is a different delivery mechanism from a Lua script; document both when a mod uses both.
- **Version-control diffs and hashes:** confirm that source, installed script, and packaged files match. Keep logs, dumps, saves, and machine-local configuration out of commits.

## Mod layout and README requirements

Keep each mod in its own directory under `mods/`. Include its source, any required configuration or assets, and a README. The README must state:

- mod name, mod version, purpose, features, controls, and known limitations;
- game title, game version, and executable/build version;
- Unreal Engine version and UE4SS version;
- dependencies, installation, enablement, configuration, use, and removal steps;
- which files the mod changes and whether it writes saves or persistent settings;
- the evidence and test scope for compatibility claims.

Use exact version numbers when known. Write `unknown` when evidence is unavailable; do not infer a compatible range from one successful run. Update the top-level README and `mods/README.md` whenever a mod is added or removed.

## Code and documentation style

- Use readable Lua with small functions, descriptive names, consistent indentation, and comments that explain non-obvious engine behavior.
- Keep state transitions and restoration paths next to the code that applies them. Log failures with enough context to identify the object and operation, without dumping secrets or entire save payloads.
- Document controls and user-visible outcomes in the mod README. Keep setup details out of the game's in-game text unless they help the player make a choice.
- Keep repository content generic. Do not commit machine-specific paths, account details, tokens, private URLs, logs, dumps, save data, or references to the author's identity.
- Write concise, user-facing documentation. Keep internal process notes out of published files.
- Treat every README, guide, and command reference as documentation for public repo readers. Do not include conversation-derived narration, first-person or second-person references, requests/preferences from a chat, implementation work logs, or internal labels such as “possible future work” and “requested feature goals.” Keep internal backlog and design hypotheses outside the repo unless a public roadmap is explicitly requested.
- State observed behavior directly and factually. Use compact status labels such as `Verified`, `Not verified`, or `Does not work`; avoid subjective wording such as “looked fine,” “appeared off,” or “the user confirmed.” Do not include private live values from screenshots, logs, or examples.
- Put necessary procedures only in dedicated `Install`, `Use`, or `Remove` sections. Avoid one-off admonitions or conversational revert notes in feature descriptions. A removal step should name the file or setting to remove without addressing the reader personally.

## Testing and release

1. Run static checks that are available for the source language and inspect the complete diff.
2. Test each feature against the exact documented game and UE4SS versions. Check both enabling and disabling, actor respawn or level transition where relevant, and log output.
3. Ask before launching a game when launch could alter saves, settings, or other user data. Never claim an in-game result without a corresponding runtime check.
4. Package only intended mod files. Reopen or list the package and compare hashes with the source files. Keep the unfinished mod out of the public catalog until its README metadata and verification status are complete.
