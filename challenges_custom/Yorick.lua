-- Challenges+ / Yorick
-- Start with Yorick (Eternal), Ante X blind size.

SMODS.Challenge{
   key = 'yorick',
   loc_txt = {name = 'Yorick'},
   jokers = {
      {id = 'j_yorick', eternal = true},
   },
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
      },
   },
   deck = {type = 'Challenge Deck'},
}
