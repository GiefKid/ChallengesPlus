-- Challenges+ / Heavenly
-- Heavenly Deck from Decked Out mod. The original just upped the odds of
-- Uncommon/Rare Jokers. Here the base blind size is 2X since the Joker pool is
-- stronger, but pricier Jokers make runs less consistent, so the now rarer
-- Commons (40%) cost nothing but sell for nothing.

SMODS.Challenge{
   key = 'heavenly',
   loc_txt = {name = 'Heavenly Deck'},
   jokers = {
      {id = 'j_joker'},
   },
   rules = {
      custom = {
         -- hidden, chp_heavenly_blind_size has the wording
         {id = 'chp_score_mult', value = 2, no_ui = true},
         {id = 'chp_heavenly_rarity'},
         {id = 'chp_heavenly_free_commons'},
         {id = 'chp_heavenly_blind_size'},
         -- Orange Stake perishable line goes above the divider
         {id = 'chp_divider', stake_rules_before = true},
         {id = 'chp_heavenly_common_odds'},
         {id = 'chp_heavenly_uncommon_odds'},
         {id = 'chp_heavenly_rare_odds'},
         {id = 'chp_decked_out_credit'},
      },
   },
   deck = {type = 'Challenge Deck'},
}

-- Starting Joker goes Perishable once the shop has them
CHP.STAKE_RULES.c_chp_heavenly = {
   perishable_from = {from = 'stake_orange', keys = {'j_joker'}, custom_id = 'chp_heavenly_perish_orange'},
}

-- New Shop rarity: Common 40%, Uncommon 50%, Rare 10% (Uncommon and Rare chances are doubled)
local chp_ref_get_current_pool = get_current_pool
function get_current_pool(_type, _rarity, _legendary, _append)
   local rarity
   if _type == 'Joker' and not _rarity and not _legendary and CHP.is_custom_rule_active('chp_heavenly_rarity') then
      local roll = pseudorandom('rarity' .. G.GAME.round_resets.ante .. (_append or ''))
      rarity = (roll > 0.90 and 'Rare') or (roll > 0.40 and 'Uncommon') or 'Common'
   end
   return chp_ref_get_current_pool(_type, rarity or _rarity, _legendary, _append)
end

-- Free Commons: they only cost their edition's extra (Foil $2 etc.) and sell
-- for half that. Vanilla already worked the extra out into extra_cost.
local chp_ref_set_cost = Card.set_cost
function Card:set_cost()
   chp_ref_set_cost(self)
   if CHP.is_custom_rule_active('chp_heavenly_free_commons') and self.ability.set == 'Joker' and self.config.center.rarity == 1 and not self.ability.rental then
      local extra = self.edition and self.extra_cost or 0
      -- same rounding and Clearance Sale/Liquidation discount as vanilla prices
      local cost = extra > 0 and math.max(1, math.floor((extra + 0.5) * (100 - G.GAME.discount_percent) / 100)) or 0
      self.sell_cost = (cost > 0 and math.max(1, math.floor(cost / 2)) or 0) + (self.ability.extra_value or 0)
      -- We have to reapply any coupon tags if player used one to get the cost back to $0
      self.cost = self.ability.couponed and 0 or cost
      self.sell_cost_label = self.facing == 'back' and '?' or self.sell_cost
   end
end
