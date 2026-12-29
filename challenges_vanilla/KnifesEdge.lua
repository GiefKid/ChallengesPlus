-- Challenges+ / KnifesEdge (vanilla #4, On a Knife's Edge)
-- Eternals show up at Black Stake and can block the pinned Ceremonial Dagger,
-- so from Black an Eternal blocking it costs all your money.
-- Otherwise, this exploit makes the challenge easier than the original!

CHP.STAKE_RULES.c_knife_1 = {
   custom_notice = {
      from = 'stake_black',
      custom_ids = {'chp_dagger_eternal_penalty_rule_1', 'chp_dagger_eternal_penalty_rule_2'},
   },
}

-- Only when there's some other Joker it could have sliced
local function punish_dagger_block(card, context)
   if G.GAME.challenge ~= 'c_knife_1' then return end
   if not (context.setting_blind and not context.blueprint and not card.getting_sliced) then return end
   if card.ability.name ~= 'Ceremonial Dagger' then return end
   local my_pos
   for i = 1, #G.jokers.cards do
      if G.jokers.cards[i] == card then my_pos = i break end
   end
   local target = my_pos and G.jokers.cards[my_pos + 1]
   if not (target and not target.getting_sliced and SMODS.is_eternal(target, card)) then return end
   for _, other in ipairs(G.jokers.cards) do
      if other ~= card and other ~= target and not SMODS.is_eternal(other, card) then
         ease_dollars(-G.GAME.dollars, true) -- same as The Ox
         return
      end
   end
end

local chp_ref_calculate_joker = Card.calculate_joker
function Card:calculate_joker(context)
   punish_dagger_block(self, context)
   return chp_ref_calculate_joker(self, context)
end
