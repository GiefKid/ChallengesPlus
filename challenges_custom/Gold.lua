-- Challenges+ / Gold
-- Start with an all Gold deck, X Ante Squared blind size.
-- The only considered ban/forced perishable is Golden Ticket,
-- harsh blind size I think it's fine to leave as is

SMODS.Challenge{
   key = 'gold',
   loc_txt = {name = 'Gold Deck'},
   jokers = {},
   rules = {
      custom = {
         {id = 'chp_score_x_ante_squared'},
         {id = 'chp_gold_deck'},
      },
   },
   deck = {
      cards = CHP.full_enhanced_deck('m_gold'),
      type = 'Challenge Deck',
   },
   restrictions = {banned_cards = CHP.enhanced_deck_bans()},
}
