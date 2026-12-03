# UE4SS Mod Request Template

Copy the prompt below, fill in whatever you already know, and send it. Leave unknown fields blank; the assistant should inspect available evidence and ask only for details it cannot infer. Add more feature requests in later messages using the follow-up block at the end.

---

## Prompt to paste

Help me create and maintain a UE4SS mod for the game described below. Work with the installed game and UE4SS files when accessible. First inspect the installed build, UE4SS version, logs, dumps, enabled mods, and relevant assets. Ground class names, function signatures, object paths, and version claims in those files or runtime evidence. Mark anything still uncertain.

### Game and setup

- Game title:
- Store or edition, if relevant:
- Game installation folder (optional):
- Game executable (optional):
- UE4SS folder (optional):
- Game version or build (if known):
- Unreal Engine version (if known):
- UE4SS version (if known):
- Existing related mods or pak overrides (if known):

### What I want the mod to do

Describe the goal in plain language. I may add more features in follow-up messages.

- Main goal:
- Feature requests:
  - Feature:
  - Desired behavior:
  - Hotkey or activation method:
  - How to turn it off or restore the original state:
- User-visible feedback I want (on-screen text, sound, log, or none):
- Configuration options I want:

### Boundaries

- May the assistant launch the game to verify UE4SS startup? (yes/no; default no)
- May it enter gameplay or load a save? (yes/no; default no)
- May it create or overwrite saves? (yes/no; default no)
- May it change game configuration or packed files? (yes/no; default no)
- Other actions to avoid:

### Expected delivery

- Keep editable source files:
- Install the mod into the game now? (yes/no):
- Create a distributable archive? (yes/no):
- Include a README with controls, configuration, install/removal steps, and verified compatibility versions? (yes/no; default yes)
- License, if I have a preference:

Please keep changes reversible. Preserve unrelated files, report every file changed, and keep source, installed files, and archives synchronized. Do not claim a feature works until the relevant behavior has been verified. If launch permission is granted, follow the exact scope above, capture the needed log evidence, and close only the process started for that check.

---

## Follow-up feature request

Use this block to add a feature after the initial request. It can also be sent as ordinary prose.

- Feature to add or change:
- Desired behavior:
- Key or activation method:
- Toggle, one-shot, or hold behavior:
- Expected OFF/restore behavior:
- In-game status message or other feedback:
- Constraints or edge cases:
- May this feature require another game launch? (yes/no):

