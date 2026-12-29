-- Challenges+ / GoldenNeedle (vanilla #18)
-- Buffs: Start with some jokers to help with economy, 
--        which become perishable on higher stakes
-- Nerfs: Ban Hieroglyph/Petroglyph (free -1 ante since hands can't go < 1)
--        Ban The Needle, since it's an easier boss blind
-- Yorick and the glyph vouchers undo the discard gimmick, The Needle does
-- nothing with 1 hand already. Help ramps in from Red.

CHP.STAKE_RULES.c_golden_needle_1 = {
   banned_cards = {from = 'stake_red', keys = {'j_yorick', 'v_hieroglyph', 'v_petroglyph', 'bl_needle'}, custom_id = 'chp_golden_needle_bans'},
   joker_bonus = {
      {from = 'stake_red', id = 'j_delayed_grat', custom_id = 'chp_golden_needle_bonus_red'},
      {from = 'stake_green', id = 'j_banner', custom_id = 'chp_golden_needle_bonus_green'},
   },
   perishable_from = {from = 'stake_orange', keys = {'j_banner'}, custom_id = 'chp_golden_needle_perish_orange'},
}
