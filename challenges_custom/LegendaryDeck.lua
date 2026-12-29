-- Challenges+ / LegendaryDeck
-- Start with all 5 Legendaries, blinds X Ante^3, starting Jokers sell for half,
-- Pareidolia always Perishable.

-- Starting Jokers sell for half ($10 -> $5) via extra_value, same field Egg
-- and Gift Card use. A Legendary found later sells for the normal $10.
-- Vanilla calls apply on a new run, before it queues the starting Jokers,
-- so queue twice to land after them. Blind select already saved with $10 by
-- then, so save again or quitting right away brings $10 back.
function CHP.half_sell_start()
   G.E_MANAGER:add_event(Event({func = function()
      G.E_MANAGER:add_event(Event({func = function()
         for _, joker in ipairs(G.jokers.cards) do
            joker.ability.extra_value = (joker.ability.extra_value or 0) - math.floor(joker.sell_cost / 2)
            joker:set_cost()
         end
         save_run()
         return true
      end}))
      return true
   end}))
end

SMODS.Challenge{
   key = 'legendary_deck',
   apply = CHP.half_sell_start,
   loc_txt = {name = 'Legendary Deck'},
   rules = {
      custom = {
         {id = 'chp_score_x_ante_cubed'},
         {id = 'chp_start_sell_half'},
         {id = 'chp_legendary_pareidolia'},
      },
      modifiers = {},
   },
   jokers = {
      {id = 'j_caino'},
      {id = 'j_triboulet'},
      {id = 'j_yorick'},
      {id = 'j_chicot'},
      {id = 'j_perkeo'},
   },
   deck = {type = 'Challenge Deck'},
}

-- Pareidolia always Perishable (Shared.lua's hook, same as Boss Rush)
CHP.ALWAYS_PERISH.chp_legendary_pareidolia = {j_pareidolia = true}

-- Blind size X Ante^3 (1, 8, 27, 64...)
local chp_ref_get_blind_amount = get_blind_amount
function get_blind_amount(ante)
   local amount = chp_ref_get_blind_amount(ante)
   if G.GAME.modifiers.chp_score_x_ante_cubed and ante > 1 then
      amount = math.floor(amount * ante ^ 3)
   end
   return amount
end
