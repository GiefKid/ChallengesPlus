-- Challenges+ / Chicot
-- Start with Chicot (Eternal), Ante X blind size.

SMODS.Challenge{
   key = 'chicot',
   loc_txt = {name = 'Chicot'},
   jokers = {
      {id = 'j_chicot', eternal = true},
   },
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
      },
   },
   deck = {type = 'Challenge Deck'},
}
