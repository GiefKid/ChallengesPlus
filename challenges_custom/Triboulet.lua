-- Challenges+ / Triboulet
-- Start with Triboulet (Eternal), Ante X blind size.

SMODS.Challenge{
   key = 'triboulet',
   loc_txt = {name = 'Triboulet'},
   jokers = {
      {id = 'j_triboulet', eternal = true},
   },
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
      },
   },
   deck = {type = 'Challenge Deck'},
}
