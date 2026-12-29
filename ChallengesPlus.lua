-- Challenges+
-- Stake chip on every challenge row (left click up, right click down, White to Gold).
-- Changing one changes them all.
-- The check shows if you've beaten it on that stake or higher.
-- This file just loads everything. core/ = shared stuff, challenges_custom/ = one file per challenge,
-- challenges_vanilla/ = only the vanilla challenges this mod changes.

CHP = {}
CHP.mod = SMODS.current_mod
CHP.config = CHP.mod.config

-- Our challenges in list order (#21 on)
local CHP_ORDER = {
   'canio', 'triboulet', 'yorick', 'chicot', 'perkeo',
   'heavenly', 'copycat', 'precision_deck', 'touch_move', 'poverty_deck',
   'wildride', 'magician', 'steel', 'gold', 'unique_deck',
   'cycle_deck', 'tetris_deck', 'boss_rush', 'legendary_deck', 'naneinf',
}
-- Other mods can slot ids in here to sit with ours
CHP.LIST_RANK = {}
for i, key in ipairs(CHP_ORDER) do CHP.LIST_RANK['c_chp_' .. key] = i end

-- Core: helpers, stake rules and UI the challenges use
assert(SMODS.load_file('core/Shared.lua'))()
assert(SMODS.load_file('core/ChallengeSaveData.lua'))() -- Last picked stake + best win per challenge
assert(SMODS.load_file('core/StatGuard.lua'))() -- Keeps challenge runs out of profile stats
assert(SMODS.load_file('core/StakeRules.lua'))() -- Engine only, each challenge file adds its own entry
assert(SMODS.load_file('core/BossTextInfoPopup.lua'))()
assert(SMODS.load_file('core/BossTextNoScoreWarning.lua'))()
assert(SMODS.load_file('core/ChallengeList.lua'))()
assert(SMODS.load_file('core/UI_JumpBackToCurrentCDeck.lua'))() -- QOL UI Improvement for restarting challenges
assert(SMODS.load_file('core/SellForZero.lua'))()

-- Vanilla challenges, in list order
assert(SMODS.load_file('challenges_vanilla/KnifesEdge.lua'))()
assert(SMODS.load_file('challenges_vanilla/Medusa.lua'))()
assert(SMODS.load_file('challenges_vanilla/Typecast.lua'))()
assert(SMODS.load_file('challenges_vanilla/BlastOff.lua'))()
assert(SMODS.load_file('challenges_vanilla/FiveCardDraw.lua'))()
assert(SMODS.load_file('challenges_vanilla/GoldenNeedle.lua'))()
assert(SMODS.load_file('challenges_vanilla/Jokerless.lua'))()

-- Our challenges, in list order
assert(SMODS.load_file('challenges_custom/Canio.lua'))()
assert(SMODS.load_file('challenges_custom/Triboulet.lua'))()
assert(SMODS.load_file('challenges_custom/Yorick.lua'))()
assert(SMODS.load_file('challenges_custom/Chicot.lua'))()
assert(SMODS.load_file('challenges_custom/Perkeo.lua'))()
assert(SMODS.load_file('challenges_custom/Heavenly.lua'))()
assert(SMODS.load_file('challenges_custom/Copycat.lua'))()
assert(SMODS.load_file('challenges_custom/Precision.lua'))()
assert(SMODS.load_file('challenges_custom/TouchMove.lua'))()
assert(SMODS.load_file('challenges_custom/Poverty.lua'))()
assert(SMODS.load_file('challenges_custom/WildRide.lua'))()
assert(SMODS.load_file('challenges_custom/Magician.lua'))()
assert(SMODS.load_file('challenges_custom/Steel.lua'))()
assert(SMODS.load_file('challenges_custom/Gold.lua'))()
assert(SMODS.load_file('challenges_custom/Unique.lua'))()
assert(SMODS.load_file('challenges_custom/Cycle.lua'))()
assert(SMODS.load_file('challenges_custom/Tetris.lua'))()
assert(SMODS.load_file('challenges_custom/BossRush.lua'))()
assert(SMODS.load_file('challenges_custom/LegendaryDeck.lua'))()
assert(SMODS.load_file('challenges_custom/Naneinf.lua'))()
