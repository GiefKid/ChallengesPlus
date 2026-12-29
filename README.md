# Challenges+

A [Steamodded](https://github.com/Steamodded/smods) mod for [Balatro](https://www.playbalatro.com/) that lets you play any challenge on any stake, and adds 20 new challenges (#21-40). Designed for players who'd like a little more content with the base game, without altering its balance very much.

## Main Features
- 20 New Challenges by GiefKid
- Stake chips now appear on every challenge row. Left/Right click any chip to cycle the stake up/down for all of them.
- The checkmark on each row is now tied to the highest stake you've beaten the challenge at.
- UI Improvements, with New Run now going straight back to that challenge in the list instead of clicking through a bunch of menus.
- Every challenge and every stake is unlocked and available immediately.
- Challenge runs don't impact your profile (usage, win stickers, discoveries, unlocks, high scores).
- Sell for Zero: Right click before round 1 to sell starting jokers/consumables for $0. If you've beaten a challenge at its stake or right click, a message appears.
- Money Panel Box Hover: Many challenges have a tooltip when hovering over your money, such as Poverty Deck or Tetris Deck, which give helpful information.

## Changes to vanilla challenges (#1-20)

By specific challenge:
- **#4 On a Knife's Edge**: Eternal Jokers can block the pinned Ceremonial Dagger, making the challenge trivial. The following adds a penalty:
  - Black Stake+: If an Eternal Joker blocks a Ceremonial Dagger slice, set money to $0.
    The following conditions must apply for money to get set to $0:
    - Ceremonial Dagger's slice activates
      - An Eternal Joker is in the second slot
      - A non-Eternal joker is in the third or later slot

- **#9 Medusa**: Some Jokers are too strong in this challenge, so I banned some after white stake:
  - Red Stake+: Stone Joker, Driver's License and Hologram are banned

- **#16 Blast Off**: This challenge is a little too difficult at higher stakes due to low hands and blue's -1 discard, so starting jokers and consumables have been added:
  - Red Stake+: Start with Satellite Joker
  - Green Stake+: 1x Total Negative High Priestess (use it for 2 Planets to grow Constellation's xMult, or sell it for money)
  - Purple Stake+: 2x Total Negative High Priestesses
  - Orange Stake+: Satellite is now Perishable
  - Gold Stake: Satellite is now a Rental

- **#17 Five-Card Draw**: Card Sharp makes this challenge a little too easy (it's one of the strongest jokers in Balatro anyway). For a greater challenge:
  - Red Stake+: Card Sharp is removed from the starting Jokers
  - Orange Stake+: Starting Joker is now Perishable

- **#18 Golden Needle**: The player needs a more reliable economy, so new starting jokers are given. I also banned "The Needle" since it's a boss that directly helps the player in this challenge (since you're already limited to 1 hand). Similarly, Hieroglyph directly helps the player, since you can't go below 1 starting hands, but the ante still gets subtracted. Legendary Joker Yorick makes this challenge trivial due to high number of discards allowed, so it is banned.
  - Red Stake+: "Yorick" Joker, "Hieroglyph"/"Petroglyph", and "The Needle" banned. Start with Delayed Gratification Joker (this encourages 1-shotting for money bonus)
  - Green Stake+: Start with Banner. (This helps the player survive, and is very strong in this challenge)
  - Orange Stake+: Banner is now Perishable (The player will need to reroll for another Banner later and cannot rely on it)

- **#20 Jokerless**: Since most stakes wouldn't have an impact in Jokerless, I altered the stakes at different levels.
  - Red Stake: Small Blind gives no reward money (unchanged)
  - Green Stake: Required score scales faster for each Ante. All hand types start at level 2.
  - Black Stake: All hand types revert to starting at level 1
  - Blue Stake: -1 Discard (unchanged)
  - Purple Stake: Required score scales faster for each Ante.  All hand types start at level 3
  - Orange Stake: All hand types start at level 2
  - Gold Stake: All hand types start at level 1. Start with 2 Hermits

  (To try Jokerless Gold Stake with no Hermits, use the Sell for Zero feature before round 1. I've yet to beat it without at least some assistance, so I'm curious if anyone can come up with a semi-reliable strategy!)


Bugfixes to get Challenges+ to work properly:
- Challenge rules would overwrite Blue Stake's -1 discard, even if the discard number was unchanged. A -1 discard applies properly to each challenge at Blue Stake and higher.
- **#11 Typecast**: Perishable Jokers did not become Eternal at Ante 4 -- Perishable sticker is now removed so that Eternal sticker can apply


### New challenges (#21-40)

- **#21 Canio**: X Ante Base Blind Size (X1, X2, X3...). Start with Eternal Canio.
- **#22 Triboulet**: X Ante Base Blind Size (X1, X2, X3...). Start with Eternal Triboulet.
- **#23 Yorick**: X Ante Base Blind Size (X1, X2, X3...). Start with Eternal Yorick.
- **#24 Chicot**: X Ante Base Blind Size (X1, X2, X3...). Start with Eternal Chicot.
- **#25 Perkeo**: X Ante Base Blind Size (X1, X2, X3...). Start with Eternal Perkeo.
- **#26 Heavenly Deck**: X2 Base Blind Size. Start with a Joker (Perishable on Orange Stake+). Less-Common Jokers now appear twice as often. Common Jokers are free. From [Decked Out](https://github.com/BBreuhh/Decked-Out).
- **#27 Copycat Deck**: Start with $10. When you obtain a Joker, all your other Jokers turn into it. From [Decked Out](https://github.com/BBreuhh/Decked-Out).
- **#28 Precision Deck**: Surplus score after completing a Blind is added to future Blinds. Winning a round by 1% or less is a Precision Clear, worth $1 more each time (up to $5). [Fantom's Preview Plus](https://github.com/GiefKid/Fantoms-Preview-Plus) recommended!
- **#29 Touch Move**: Selected cards can't be deselected during a Blind. However, selecting a card draws a card, allowing you to look ahead.
- **#30 Poverty Deck**: Start at -$300 with Eternal Vagabond and an Eternal Negative Credit Card. Escape Credit Card debt to win.
- **#31 Wild Ride**: X3 Base Blind Size. All cards start as Wild Cards. Start with Director's Cut and Retcon. Suit-debuff Boss Blinds (The Club, The Goad, The Head, The Window) can show up from Ante 2. Driver's License, Vampire and Ancient Joker are banned.
- **#32 Magician's Deck**: X5 Base Blind Size. All cards start as Lucky Cards. Driver's License and Vampire are banned.
- **#33 Steel Deck**: X Ante Base Blind Size (X1, X2, X3...). All cards start as Steel Cards.
- **#34 Gold Deck**: X Ante Squared Base Blind Size (X1, X4, X9...). All cards start as Gold Cards.
- **#35 Unique Deck**: Hand Types have limited uses, and slowly refresh at the end of each ante.
- **#36 Cycle Deck**: All 9 hand types must be played before a hand type can score again. Each completed cycle earns $1 more than the last ($1, $2, $3...). Hands automatically level up.
- **#37 Tetris Deck**: Hand Types are randomly selected, but automatically level up.
- **#38 Boss Rush**: Every Blind is a Boss Blind or Showdown Blind.
- **#39 Legendary Deck**: X Ante Cubed Base Blind Size (X1, X8, X27...). Start with all Legendary Jokers at half sell value.
- **#40 Naneinf**: Start with Perkeo on any deck you pick. Win by reaching a naneinf score; Ante 8 doesn't win.

## Installation

**Already have mods?** [Download Challenges+](https://github.com/GiefKid/ChallengesPlus/releases) and extract it into your Mods folder.

**New to modding Balatro? (Windows)**
1. Download [Lovely](https://github.com/ethangreen-dev/lovely-injector/releases/latest) (`lovely-x86_64-pc-windows-msvc.zip`).
2. In Steam, right click Balatro > Manage > Browse local files. Put `winmm.dll` from the zip in that folder.
3. Start Balatro once, then close it. This creates your Mods folder.
4. Press Windows+R, paste `%AppData%\Balatro\Mods` and press Enter to open it.
5. Download [Steamodded](https://github.com/Steamodded/smods/releases/latest) and [Challenges+](https://github.com/GiefKid/ChallengesPlus/releases) ("Source code (zip)" for both), and extract them into that folder.
6. Start Balatro. The new challenges are #21-40 in the Challenges+ tab.

If a mod doesn't show up, open its folder. If there's only another folder inside, move that one into Mods instead.

On Mac, Linux or Steam Deck, follow [Lovely's instructions](https://github.com/ethangreen-dev/lovely-injector#manual-installation) for steps 1-4.

## Requirements

- [Lovely](https://github.com/ethangreen-dev/lovely-injector) 0.9.0 or newer
- [Steamodded](https://github.com/Steamodded/smods) (SMODS) 26.829.0 or newer

## License

[GPL-3.0](LICENSE)
