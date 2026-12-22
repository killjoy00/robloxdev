# Star/Run writing guidelines

For every word a player can see: battle messages, menus, upgrade cards, signs in the Starport, results, errors, the Roblox page and announcements. Developer docs, code comments and test output are exempt.

Write like a player telling a friend how the game works. Many of our players are kids on phones, so short and plain wins.

## Cut first

Before you reword a line, ask if it needs to exist.

- Don't repeat what's already on screen. If the button says LAUNCH CONVOY, the text above it doesn't need "The captain launches the convoy." If a ship is on the screen with a SELECT button, it doesn't need "Unlocked".
- Don't describe a menu inside the menu. The buttons already say what's there.
- Don't say the same thing twice in different words: a heading and its first line, a title and its tag, a card and its hint.
- Don't list everything that *won't* happen. "Nothing here is saved" beats "No Cores, unlocks, rival changes or checkpoints."
- Don't reassure people about things they weren't worried about.
- If deleting a line loses nothing, delete it.

Keep a line if it tells the player what to do, what something costs, what they'll lose, or whether their progress is saved.

## Voice

- Say what to do or what happened. "Tap Aegis now", "Beam blocked", "You cleared World 2".
- Use everyday words and contractions. Talk to the player as "you".
- Use real numbers when they help someone choose: "Guns do 28% more damage. You take 28% more hull damage."
- Explain a rule once, where it matters. Don't explain it again on every screen.
- No hype and no filler: "unleash", "unlock your potential", "epic journey", "immersive", "seamless", "dive into". Don't swap them for softer versions.
- Don't congratulate players for ordinary actions.
- Don't write a rhythm of dramatic fragments. "Your choices decide whether it survives" is a trailer voice, not a person.

## Punctuation

- Don't join two phrases with a slash. "HARVESTER / EVACUATION ALERT" is a label maker talking. Write "Harvester incoming" or use two lines.
- Slashes are fine between numbers: 80/100, World 2/4.
- No em dashes. Use a period, a comma or a colon.
- A middle dot (·) can separate short facts in a row: "Level 6 · 42 kills · 3:10".
- Capitals are for titles and buttons. Sentences use normal case.

## Use one name for each thing

| Say | Don't say | Notes |
| --- | --- | --- |
| World | sector, stage | The four campaign worlds. |
| Endless sector | bonus sector, escalation sector, depth | Endless only. |
| Run | flight, campaign flight, expedition | "First Flight" is the name of the training run. |
| Convoy | cooperative expedition, crew, raid, queue | The 2 to 4 player mode. |
| Convoy captain | commander, flagship | The player who starts it and picks shared upgrades. |
| Ability | active, skill, counter | You tap these. |
| Weapon, guns | automatic weapon, weapon system | These fire by themselves. Use Weapon in headings and "guns" in descriptions. |
| Upgrade | draft, install | What you pick during a run. |
| Hangar upgrade | permanent specialization | What you buy with Cores and keep. |
| Ship | chassis, hull | Hull is only the health bar. |
| Paint | livery, finish, style | What a ship looks like. |
| Save and exit, saved run | suspend, checkpoint, flight state | |
| Reward | payout, settlement, grant, receipt | |
| Resume | recover | Unless the pilot is really being rescued. |

Product and badge names keep their exact names: Starport Paint Collection, First Sector, Sector Champion.

## Keep the machinery out

Players should never see how the game works inside. Don't use: receipt, settled, checkpoint, RNG, seed, UTC, profile, server record, session, encoded, verified, sync pending, proc, no-save mode, budget, standardized, eligible.

| Instead of | Write |
| --- | --- |
| Your build, RNG, route and combat state are preserved. | You'll pick up right where you left off. |
| Purchase not confirmed. Retry the same receipt. | We couldn't save that purchase. Try again. You won't be charged twice. |
| Requesting verified global records... | Loading scores... |
| DAILY / 2026-12-22 UTC | DAILY · DEC 22 |
| Convoy settlement saved. Team records and Cores credited. | Cores saved. |

## In battle

The player has about a second to read it.

- Put the action first and keep it under about 40 characters: "Flak stops these missiles", "Break the vents".
- Name the ability or thing on screen, not a category. "Tap Aegis now", not "Use a defensive counter".
- Only tell a player to use an ability they have.
- Say what happened once. If the hull bar drops and flashes, a banner isn't needed too.
- Don't show the names we use for enemy waves unless they help the player react.

## Upgrades, ships and pilots

- Say what changes, in the order a player cares about: the benefit, then the catch.
- Short sentences, not a list joined with semicolons.
- Use the same words for the same stat everywhere: "guns do 15% more damage", "abilities recharge 15% faster", "repair 20 hull".
- Say "this run" when it doesn't last. Hangar upgrades are permanent, so say that once in the Hangar.
- Check the number against the code before you change the sentence around it.

## Saving, errors and money

- Say what failed and what to do next. "We couldn't save. Try again."
- Never say something is saved, bought or earned until the game knows it is.
- If progress won't be saved, say so before the player starts, in plain words.
- Always show a price and what it buys before the player taps.
- Say once that paint and outfits don't change combat. Never hint that paying makes you stronger.

## Story and jokes

The rival captains are the model: specific, odd and short. "Keeps a dead houseplant on the dashboard for luck." is good because nobody else would have written it.

- A detail beats a mood. Skip "a mysterious signal from beyond".
- Station signs and landing captions can have some flavor, but one line is plenty.
- Never let a joke hide something the player needs to know.

## The Roblox page

- Say what you do in the game in the first sentence.
- Only list things that are in the live game.
- No keyword stuffing, no fake urgency and no promises about future updates.

## Before merging

1. Read it out loud. Would you say it to a friend who's playing? If not, rewrite it.
2. Try deleting it. If nobody would miss it, leave it out.
3. Look at the whole screen, not just the string. Check for repeats between the title, text, cards, hints and buttons.
4. Check it on a small phone. Shorter text is better than smaller text.
5. Check the loading, empty, error, locked and maxed versions too.
6. Search for the same idea on other screens and make them match.
7. If a test checks exact text, update the test to the new words. Don't loosen what it checks.
