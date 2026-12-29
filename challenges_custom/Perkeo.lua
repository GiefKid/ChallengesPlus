-- Challenges+ / Perkeo
-- Start with Perkeo (Eternal), Ante X blind size.

SMODS.Challenge{
   key = 'perkeo',
   loc_txt = {name = 'Perkeo'},
   jokers = {
      {id = 'j_perkeo', eternal = true},
   },
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
      },
   },
   deck = {type = 'Challenge Deck'},
}
