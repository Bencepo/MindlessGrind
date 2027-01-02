# Notes for Claude

Mindless Grind: one-button grinding for all classes in WoW Forever (Lua 5.1). Author and rights holder: Bencepo. All rights reserved, no open-source license.

## Layout

- `Classes.lua`: per class the trees (anchor talents), buffs and one priority list per tree. New spells go here.
- `Talents.lua`: reads the build through C_Traits; `Talents.Spec()`, `Talents.Has(spellID)`, `Talents.Choose(tree)` (kept per character). `ns.Me()`: the key for everything kept per character. `ns.read()`, `ns.issecret()`: the guarded reader for all files.
- `Learn.lua`: notes the player's own harmful casts per kill (by hand and with the button apart) and turns them into a list (`Learn.Lines`). Local only; sharing between players needs consent (opt-in like Bonanza's Share.lua).
- `Loop.lua`: what a press does. `Loop.Expected()`: measured length of fights (enemy health / own damage), `PAYS`: seconds a slow spell needs. `Loop.Decide()` picks the step out of combat (reads only), `Loop.FightText()` builds the fixed fight macro, `Loop.Sync()` writes the character macro, `Loop.Pressed()` counts tries so the loop never gets stuck. `Loop.Next()`: guesses the next cast of the fight from the macro text and the player's own casts, `Loop.Draw()` puts it on the macro icon (`SetMacroSpell`, also in combat).
- `Kills.lua`: counts kills from three witnesses (`Loop` target died, `PARTY_KILL`, experience message); within a second the highest count of any witness wins. Streak, goals, tones (`Sounds/k01..k13.ogg`, G4 up one octave).
- `Symbol.lua`: the round symbol, display only, never a parent or anchor of the secure button, so it may change in combat. `Hint` stays until solved, `Note` is brief, `Touch` keeps it on screen.
- `Macros.lua`: helpful class macros (settings tab Macros), character macros named `MG <key>`, apart from the loop. Combinations only, no plain mouseover macros (Ben, Jan 2027). A macro the player edited is never touched.
- `MindlessGrind.lua`: invisible secure button, action bar detection (`ScanBars`, `Missing`), key capture, settings, events.
- `Libs/BencepoUI`: shared toolkit, the same file in every Bencepo addon (see TrinketDock's CLAUDE.md). `media/logo.png`: project logo, not packaged.
- `tests/`: `pip install lupa`, then `python3 tests/run.py` from the repo folder (mock of the game, all 27 trees, steps, learning, packs). The last line must read `3 OK`.

## Rules

- One press, one spell. Never automate input, movement or looting, never cast without a hardware event.
- In combat nothing can be changed: `PLAYER_REGEN_DISABLED` is the last moment to put the fight macro in place.
- Health, power and auras can be secret values: read them only through `read()`; never compare unchecked.
- The macro "Mindless" (character macro) is itself the action bar button. A `/click` macro cannot work: since 11.0.2 a macro may not click a button that runs a macro. Keep the name, players have it on their bars. 255 characters at most, lines are dropped from the end.
- `/castsequence ... , null`: the once-per-target spells, the last step never casts.
- Spells by rank 1 ID, names from the client.
- Looting is no step of the loop (Ben, Dec 2026). `Loop.Pack()`: average number of enemies at once, decides about `aoe` lines before the next fight.
- Eating and drinking with the button is not possible: the game hides the player's own health from addons, also out of combat (tested in game, Jan 2027).
- No heals, shields or Mend Pet in the loop: they stay the player's own (Ben, Dec 2026).
- English only. Settings in the BencepoUI window. Sketch first for design changes.
- `tools/taint_guard.py` and LuaLS must report zero findings. After a CHANGELOG edit run `python3 tools/whatsnew.py`.
- Release: rename `## Unreleased` to the version and push to `main`; the workflow tags, builds and uploads (secrets `CF_API_KEY`, `WAGO_API_TOKEN`, project IDs in the .toc). It reaches players right away: only after a test in the game and Ben's go.
