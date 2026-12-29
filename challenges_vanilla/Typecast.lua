-- Challenges+ / Typecast (vanilla #11)
-- No changes other than a bugfix: Vanilla's Card:set_eternal function
-- does nothing on a Perishable Joker, so these joker's couldn't become eternal
-- When Ante 4 boss round begins, remove the Perishable sticker. It is done
-- at the start of the round, because otherwise a Joker with 1/5 rounds remaining
-- could be debuffed and then become eternal, so I wanted it
-- to be clear to the player that the Joker will survive.

local chp_ref_select_blind = G.FUNCS.select_blind
G.FUNCS.select_blind = function(e)
   local ante = G.GAME.modifiers.set_eternal_ante
   if ante and G.GAME.round_resets.ante == ante and G.GAME.blind_on_deck == 'Boss' then
      for _, v in ipairs(G.jokers.cards) do
         v.ability.perishable = nil
         v.ability.perish_tally = nil
      end
   end
   return chp_ref_select_blind(e)
end
