-- Challenges+ strings
return {
   descriptions = {
      Tarot = {
         -- Poverty.lua's flat Hermit
         c_hermit_chp_poverty = {
            name = "The Hermit",
            text = {
               "Gives {C:money}$#1#{}",
            },
         },
      },
      Joker = {
         -- Poverty.lua, shown in Poverty Deck and its challenge preview
         j_credit_card_chp_poverty = {
            name = "American Credit Card",
            text = {
               "Go up to",
               "{C:red}-$#1#{} in debt",
            },
         },
         -- BossRush.lua, shown only during Boss Rush
         j_campfire_chp_boss_rush = {
            name = "Campfire",
            text = {
               "This Joker gains {X:mult,C:white}X#1#{} Mult",
               "for each card {C:attention}sold{}, resets",
               "when {C:attention}Ante{} ends",
               "{C:inactive}(Currently {X:mult,C:white} X#2# {C:inactive} Mult)",
            },
         },
         j_rocket_chp_boss_rush = {
            name = "Rocket",
            text = {
               "Earn {C:money}$#1#{} at end of round",
               "Payout increases by {C:money}$#2#{}",
               "when {C:attention}Ante{} ends",
            },
         },
      },
      Other = {
         -- hover on "forced Perishable" (BossRush.lua, LegendaryDeck.lua)
         chp_forced_perishable = {
            name = "Forced Perishable",
            text = {
               "When Joker appears,",
               "{C:attention}Perishable{} is",
               "immediately applied",
            },
         },
      },
   },
   misc = {
      dictionary = {
         -- Run setup: Challenges tab + its header
         b_challenges = "Challenges+",
         k_challenge_mode = "Challenges+",
         -- Cycle.lua popup
         chp_cycle_done = "Cycle complete!",
         chp_cycle_used_hidden = "These hand types must be played first:",
         chp_cycle_left = "Hands left this cycle:",
         -- Precision.lua cash out row, the number goes on in code
         chp_precision_clear = "Precision Clear",
         -- SellForZero.lua
         chp_sell_zero_items = "For a greater challenge, sell items for $0 before round 1",
         chp_sell_zero_jokers = "For a greater challenge, sell Jokers for $0 before round 1",
         chp_sell_zero_consumables = "For a greater challenge, sell consumables for $0 before round 1",
         chp_sell_zero_revert = "(Start Round 1 or right click to revert sell value)",
         chp_sell_zero_set = "(Right click to set sell value to $0)",
         -- Tetris.lua popup labels
         chp_tetris_play = "PLAY:",
         chp_tetris_next_label = "NEXT:",
         chp_tetris_skip_label = "SKIP:",
         -- Tetris.lua, once a run
         chp_tetris_sell_tip = "In battle, sell a Joker/consumable",
         chp_tetris_sell_tip_2 = "to {C:attention}SKIP{} to the {C:red}NEXT{} hand type.",
         chp_tetris_sell_tip_3 = "(Selling in shop will NOT trigger a {C:attention}SKIP{})",
      },
      -- Popups and warnings (#1# style vars)
      v_dictionary = {
         -- Precision.lua: money tooltip
         chp_precision_tip_clears = "Precision Clears:",
         chp_precision_tip_total = "Total Excess Score:",
         chp_precision_tip_max = "Max Excess Allowed for Bonus:",
         -- Unique.lua
         chp_unique_hand_left = "#1# [#2#] hand remaining",
         chp_unique_hands_left_named = "#1# [#2#] hands remaining",
         -- no hand name, for the won't-score warning
         chp_unique_hands_left = "#1# hands remaining",
         -- The Mouth, until the first hand is played
         chp_unique_mouth_1 = "If the hand type played runs out of uses,",
         chp_unique_mouth_2 = "you can't score for the rest of the round!",
         -- hand + uses left, for the list when nothing's picked
         chp_unique_uses = "[#1#]",
         chp_unique_ante_bonus = "+#1# to all hand types",
         -- Cycle.lua
         chp_cycle_reset = "All #1# hands reset",
         chp_cycle_used = "These must be played before [#1#] can score again:",
         -- Tetris.lua
         chp_tetris_unlocked = "[#1#] can now be selected",
         -- Poverty.lua
         chp_poverty_tooltip = "Total Credit Card Debt after 25% Interest:",
         chp_poverty_tooltip_amount = "-$#1#",
         chp_poverty_tooltip_when = ", applied at end of Ante",
         chp_poverty_tooltip_paid = "No debt remaining.",
         chp_poverty_tooltip_win_ante = "Defeat the Ante #1# boss blind to win!",
         chp_poverty_tooltip_win_next = "Defeat the next boss blind to win!",
      },
      -- Custom Rules lines (rules.custom id X -> ch_c_X). One line per id,
      -- only the first line of each entry shows. Each challenge's block is in
      -- the same order its lines show in game.
      v_text = {
         ---------- Shared, used by more than one challenge ----------
         -- #1# is the multiplier
         ch_c_chp_score_mult = {
            "{C:red}X#1#{} Base {C:attention}Blind{} Size",
         },
         ch_c_chp_score_x_ante = {
            "{C:attention}Ante{} {C:red}X{} Base {C:attention}Blind{} Size ({C:red}X1{}, {C:red}X2{}, {C:red}X3{}...)",
         },
         -- Cycle, Tetris
         ch_c_chp_auto_level = {
            "Regular hand types auto level-up before scoring",
         },
         -- Heavenly, Copycat
         ch_c_chp_decked_out_credit = {
            "(from Decked Out, rebalanced by GiefKid)",
         },

         ---------- StakeRules.lua ----------
         -- Stake rule lines only show at the stake they apply to
         -- hand_levels, #1# is the level (Jokerless)
         ch_c_chp_hand_level_start = {
            "All hand types start at {C:attention}level #1#",
         },

         ---------- challenges_vanilla/KnifesEdge.lua ----------
         ch_c_chp_dagger_eternal_penalty_rule_1 = {
            "Black Stake+: If a Joker can be sliced but",
         },
         ch_c_chp_dagger_eternal_penalty_rule_2 = {
            "an {C:attention}Eternal{} Joker blocks it, set money to {C:money}$0{}",
         },

         ---------- challenges_vanilla/Medusa.lua ----------
         ch_c_chp_medusa_bans = {
            "Red Stake+: New {C:attention}Joker{} bans added",
         },

         ---------- challenges_vanilla/BlastOff.lua ----------
         ch_c_chp_blastoff_satellite_red = {
            "Red Stake+: Start with {C:attention}Satellite{}",
         },
         ch_c_chp_blastoff_satellite_perish_orange = {
            "Orange Stake+: {C:attention}Satellite{} is {C:attention}Perishable{}",
         },
         ch_c_chp_blastoff_satellite_rental_gold = {
            "Gold Stake: {C:attention}Satellite{} is {C:attention}Rental{}",
         },
         ch_c_chp_blastoff_priestess_bonus_green = {
            "Green Stake+: {C:attention}1x{} {C:dark_edition}Negative{} High Priestess",
         },
         ch_c_chp_blastoff_priestess_bonus_purple = {
            "Purple Stake+: {C:attention}2x{} {C:dark_edition}Negative{} High Priestess",
         },

         ---------- challenges_vanilla/FiveCardDraw.lua ----------
         ch_c_chp_five_card_no_sharp = {
            "Red Stake+: No more {C:attention}Card Sharp{} at start",
         },
         ch_c_chp_five_card_perish_orange = {
            "Orange Stake+: Starting {C:attention}Joker{} is {C:attention}Perishable{}",
         },

         ---------- challenges_vanilla/GoldenNeedle.lua ----------
         ch_c_chp_golden_needle_bans = {
            "Red Stake+: Bans {C:attention}Yorick{}, {C:attention}Hieroglyph{}, {C:attention}Petroglyph{}, {C:attention}The Needle{}",
         },
         ch_c_chp_golden_needle_bonus_red = {
            "Red Stake+: Start with {C:attention}Delayed Gratification{}",
         },
         ch_c_chp_golden_needle_bonus_green = {
            "Green Stake+: Start with {C:attention}Banner{}",
         },
         ch_c_chp_golden_needle_perish_orange = {
            "Orange Stake+: {C:attention}Banner{} is {C:attention}Perishable{}",
         },

         ---------- challenges_vanilla/Jokerless.lua ----------
         -- (chp_hand_level_start, StakeRules)
         ch_c_chp_jokerless_hermit_gold = {
            "Gold Stake: Start with {C:attention}2{} Hermits",
         },

         ---------- Canio.lua, Triboulet.lua, Yorick.lua, Chicot.lua, Perkeo.lua ----------
         -- (chp_score_x_ante, shared)

         ---------- Heavenly.lua ----------
         -- (chp_score_mult, hidden)
         ch_c_chp_heavenly_rarity = {
            "{C:green}Uncommon{} and {C:red}Rare{} Jokers more likely",
         },
         ch_c_chp_heavenly_free_commons = {
            "{C:blue}Common{} Jokers worth {C:money}$0{}, but are less likely",
         },
         ch_c_chp_heavenly_blind_size = {
            "{C:red}X2{} Base {C:attention}Blind{} Size",
         },
         -- StakeRules, Orange+
         ch_c_chp_heavenly_perish_orange = {
            "Orange Stake+: Starting {C:attention}Joker{} is {C:attention}Perishable{}",
         },
         ch_c_chp_divider = {
            "----------",
         },
         -- Plain colors for rarities, {C:common} etc. need Decked Out
         ch_c_chp_heavenly_common_odds = {
            "{C:blue}Common{}: 70% -> 40%",
         },
         ch_c_chp_heavenly_uncommon_odds = {
            "{C:green}Uncommon{}: 25% -> 50%",
         },
         ch_c_chp_heavenly_rare_odds = {
            "{C:red}Rare{}: 5% -> 10%",
         },
         -- (chp_decked_out_credit, shared)

         ---------- Copycat.lua ----------
         ch_c_chp_copycat_transform = {
            "All owned {C:attention}Jokers{} become the newly obtained {C:attention}Joker{}",
         },
         -- paired with a dollars modifier
         ch_c_chp_start_money = {
            "Start with {C:money}$10{}",
         },
         -- (chp_decked_out_credit, shared)

         ---------- Precision.lua ----------
         ch_c_chp_precision = {
            "Excess score is {C:red}added{} to every later blind",
         },
         ch_c_chp_precision_skip = {
            "Skipping adds {C:attention}5%{} of its score to later blinds",
         },
         ch_c_chp_precision_bonus = {
            "Beating a blind within {C:attention}1%{} earns a Precision Clear Bonus ({C:money}$1{})",
         },
         ch_c_chp_precision_bonus_up = {
            "Each Precision Clear increases that bonus by {C:money}$1{} (max {C:money}$5{})",
         },

         ---------- TouchMove.lua ----------
         ch_c_chp_touch_move = {
            "Selected cards {C:attention}cannot{} be deselected",
         },
         ch_c_chp_touch_move_draw = {
            "Selecting a card {C:attention}draws{} a card",
         },

         ---------- Poverty.lua (internal key poverty) ----------
         ch_c_chp_poverty = {
            "At the end of each Ante, debt grows by {C:red}25%{}",
         },
         ch_c_chp_poverty_win = {
            "Win: beat an {C:attention}Ante 8+{} Boss while not in debt",
         },
         ch_c_chp_poverty_no_win = {
            "You cannot win while money is less than {C:money}$0{}",
         },
         ch_c_chp_poverty_credit = {
            "{C:attention}American Credit Card{} allows up to {C:red}-$1000{} in debt",
         },
         ch_c_chp_poverty_hermit = {
            "{C:attention}The Hermit{} always gives {C:money}$20{}",
         },
         ch_c_chp_poverty_interest = {
            "Interest is always maxed out",
         },

         ---------- WildRide.lua ----------
         ch_c_chp_wildride_deck = {
            "All cards start as {C:attention}Wild{} Cards",
         },
         ch_c_chp_wildride_bosses = {
            "Suit-Debuff {C:attention}Boss Blinds{} appear starting in Ante {C:attention}2{}",
         },

         ---------- Magician.lua ----------
         -- (chp_score_mult, shared)
         ch_c_chp_magician_deck = {
            "All cards start as {C:attention}Lucky{} Cards",
         },

         ---------- Steel.lua ----------
         -- (chp_score_x_ante, shared)
         ch_c_chp_steel_deck = {
            "All cards start as {C:attention}Steel{} Cards",
         },

         ---------- Gold.lua ----------
         ch_c_chp_score_x_ante_squared = {
            "{C:red}X Ante Squared{} Base {C:attention}Blind{} Size ({C:red}X1{}, {C:red}X4{}, {C:red}X9{}...)",
         },
         ch_c_chp_gold_deck = {
            "All cards start as {C:attention}Gold{} Cards",
         },

         ---------- Unique.lua ----------
         ch_c_chp_unique_start = {
            "All hand types have limited uses, and start at {C:blue}#1#{}",
         },
         ch_c_chp_unique_money = {
            "First play of each hand type earns {C:money}$1{}",
         },
         ch_c_chp_unique_hands_2 = {
            "At end of {C:attention}Ante{}, all hand types gain {C:blue}+#1#{} use",
         },

         ---------- Cycle.lua ----------
         ch_c_chp_cycle_hands = {
            "A hand type cannot score again until",
         },
         ch_c_chp_cycle_hands_2 = {
            "all {C:attention}9{} regular hand types played",
         },
         ch_c_chp_cycle_money = {
            "Completing a cycle earns {C:money}$1{}, then {C:money}$2{}, then {C:money}$3{}...",
         },
         -- (chp_auto_level, shared)
         ch_c_chp_cycle_secret = {
            "{C:attention}Secret{} Hands always score (but no level-up)",
         },

         ---------- Tetris.lua ----------
         ch_c_chp_tetris_hands = {
            "Only the {C:blue}PLAY{} hand type scores, {C:red}NEXT{} shows in advance",
         },
         ch_c_chp_tetris_skip = {
            "Playing a hand or using a {C:attention}SKIP{} moves {C:red}NEXT{} to {C:blue}PLAY{}",
         },
         ch_c_chp_tetris_skip_2 = {
            "Use a {C:attention}SKIP{} by selling a Joker or consumable in battle",
         },
         ch_c_chp_tetris_nes = {
            "Repeat hand types are rerolled once, like NES Tetris",
         },
         ch_c_chp_tetris_ante = {
            "{C:attention}Four of a Kind{} / {C:attention}Straight Flush{} can't appear until Ante {C:attention}2{} / {C:attention}3{}",
         },
         -- (chp_auto_level, shared)
         ch_c_chp_tetris_secret = {
            "{C:attention}Secret{} Hands always score (but no level-up)",
         },
         -- paired with hand_size = 10
         ch_c_chp_tetris_hand_size = {
            "{C:attention}+2{} Hand Size",
         },

         ---------- BossRush.lua ----------
         ch_c_chp_boss_rush = {
            "Small and Big Blinds become {C:attention}Boss Blinds{}",
         },
         ch_c_chp_boss_rush_showdown = {
            "The third Blind of each Ante is a {C:attention}Showdown Blind{}",
         },
         ch_c_chp_boss_rush_ante8 = {
            "Every {C:attention}8th Ante{}, all Blinds are Showdown Blinds",
         },
         ch_c_chp_boss_rush_skip = {
            "Showdown Blinds cannot be skipped",
         },
         ch_c_chp_boss_rush_perishable = {
            "{C:attention}Matador{} and {C:attention}Chicot{} are {C:red,T:chp_forced_perishable}forced Perishable{}",
         },

         ---------- LegendaryDeck.lua ----------
         ch_c_chp_score_x_ante_cubed = {
            "{C:red}X Ante Cubed{} Base {C:attention}Blind{} Size ({C:red}X1{}, {C:red}X8{}, {C:red}X27{}...)",
         },
         ch_c_chp_start_sell_half = {
            "Starting {C:attention}Joker{} sell value is halved",
         },
         ch_c_chp_legendary_pareidolia = {
            "{C:attention}Pareidolia{} is {C:red,T:chp_forced_perishable}forced Perishable{}",
         },

         ---------- Naneinf.lua ----------
         ch_c_chp_win_naneinf = {
            "Win by scoring naneinf (>1.8e308)",
         },
         ch_c_chp_win_naneinf_ante8 = {
            "Defeating Ante 8 does NOT win this challenge",
         },
      },
   },
}
