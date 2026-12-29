-- Challenges+ / Magician
-- Start with an all Lucky deck, but 5X blind size.

SMODS.Challenge{
   key = 'magician',
   loc_txt = {name = "Magician's Deck"},
   jokers = {},
   rules = {
      custom = {
         {id = 'chp_score_mult', value = 5},
         {id = 'chp_magician_deck'},
      },
   },
   deck = {
      cards = CHP.full_enhanced_deck('m_lucky'),
      type = 'Challenge Deck',
   },
   restrictions = {banned_cards = CHP.enhanced_deck_bans()},
}
