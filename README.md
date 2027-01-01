# Mindless Grind

**One button that learns how you play.** Press the same key again and again: Mindless Grind picks the next step, from buffs and pet to the target and the fight. It reads your talents, learns from your own fights, counts your kill streaks and hands you ready-made macros. For all nine classes in WoW Forever.

**Website and live demo:** https://bencepo.github.io/mindlessgrind/

> **This is a beta.** Tell me how it plays for you: your class, your build and what `/mindless debug` prints.

## What it does

- **The whole loop.** Not just a rotation: get ready, find a target, open, fight, next.
- **All nine classes, every talent tree.** It picks the priority list of your tree and adds the spells your talents bring. Respec, level up or change your weapon and it follows.
- **Learns from you.** Fight by hand for a while and it makes a list from your own spells and order. The data stays on your computer.
- **Learns your fights.** Damage over time and Hunter's Mark only when your enemies live long enough for them, Cleave and the like only when your last fights had several enemies at once (needs enemy nameplates).
- **Kill streaks.** Your kills in a row, a ring that runs down and a tone that climbs with every kill. Or your own sound, or none.
- **Ranks and a receipt.** Silly titles for your kills in total, and a receipt for every session.
- **Small hints.** Kills to your next level or best streak, and one hint when full bags, worn gear or little ammunition call for a vendor.
- **Macros for your class.** Ready-made macros for the spells you have learned: Pick Pocket before every rogue opener, Bloodrage with Battle Shout, one key for all your pet needs. A click puts one on your cursor, and a macro you change stays yours.
- **Made for each class.** Rogues choose: straight into the fight, or Stealth and Pick Pocket for junkboxes from level 20 or before every pull. Hunters and warlocks send their pet, druids fight as cat, bear or caster, casters fall back to the wand.
- **Out of the way.** A small round symbol shows the next spell and your key while you press, and fades when you stop. Size, opacity and colour are yours.

## How to use

- `/mindless macro` puts the macro on your cursor. Drop it on your action bar and press the key you already have there. A key of its own works too.
- `/mindless` or the minimap button opens the settings, with a switch for every spell and buff of your build.
- `/mindless macros` opens the macros for your class. Rogues switch Stealth with a click on the symbol or `/mindless stealth`.
- `/mindless test` shows a streak, `/mindless receipt` the receipt. Move the symbol in the game's Edit Mode or drag it.
- With [Bonanza](https://www.curseforge.com/wow/addons/bonanza) the settings open a list of farm spots for your level.

## Good to know

- One press of the loop casts at most one spell. The ready-made macros are ordinary game macros, some with two spells the game allows in one press. Nothing is cast, targeted or moved without your key press.
- Heals, shields and Mend Pet stay yours. In combat the game does not let addons read health or change a button, so the fight is a fixed priority list that cannot react to low health.
- You move and loot yourself. Do not use keyboard or mouse software that repeats the key for you.

## Feedback and bug reports

Found a bug or have an idea? [Open an issue](https://github.com/Bencepo/MindlessGrind/issues/new/choose), it takes a minute. No GitHub account? Comment on [CurseForge](https://www.curseforge.com/wow/addons/mindless-grind#comments). Every report gets read.

## More from Bencepo

All addons, live demos and guides: **https://bencepo.github.io**

Like the addons? Support them on Ko-fi: **https://ko-fi.com/bencepo**

## AI disclosure

The code was written with the help of an AI assistant (Claude). Bencepo designed the features, tests everything in game and maintains the addon.

## License

All rights reserved, see [LICENSE](LICENSE).
