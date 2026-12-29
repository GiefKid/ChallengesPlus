-- Challenges+ / Canio
-- Start with Canio (Eternal), Ante X blind size.

-- Canio's card key is vanilla's typo, j_caino,
-- game crashes if you try to use j_canio, so we accept the typo too.
SMODS.Challenge{
   key = 'canio',
   loc_txt = {name = 'Canio'},
   jokers = {
      {id = 'j_caino', eternal = true},
   },
   rules = {
      custom = {
         {id = 'chp_score_x_ante'},
      },
   },
   deck = {type = 'Challenge Deck'},
}
