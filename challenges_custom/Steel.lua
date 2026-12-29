-- Challenges+ / Steel
-- Start with an all Steel deck, Ante X blind size.
-- Steel Joker is banned as it's a free 11.4X mult

SMODS.Challenge{
   key = 'steel',
   loc_txt = {name = 'Steel Deck'},
   jokers = {},
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
         {id = 'chp_steel_deck'},
      },
   },
   deck = {
      cards = CHP.full_enhanced_deck('m_steel'),
      type = 'Challenge Deck',
   },
   restrictions = {banned_cards = CHP.enhanced_deck_bans{{id = 'j_steel_joker'}}},
}
