-- Challenges+ / Jokerless (vanilla #20)
-- Since most stakes don't actually do anything in Jokerless,
-- hands start at different levels as the ante score required increases.
-- See readme.

-- Exact per stake: Black/Blue/Orange/Gold already have their own perks to deal with
CHP.JOKERLESS_HAND_LEVELS = {
   stake_white  = 1,
   stake_red    = 1,
   stake_green  = 2,
   stake_black  = 1,
   stake_blue   = 1,
   stake_purple = 3,
   stake_orange = 2,
   stake_gold   = 1,
}

CHP.STAKE_RULES.c_jokerless_1 = {
   hand_levels = CHP.JOKERLESS_HAND_LEVELS,
   gold_help = {consumables = {'c_hermit', 'c_hermit'}, custom_id = 'chp_jokerless_hermit_gold'},
}
