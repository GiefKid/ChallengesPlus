-- Challenges+ / FiveCardDraw (vanilla #17)
-- Card Sharp snowballs off the repeated hands, but i think
-- it becomes too easy when the user starts with such a strong joker.
-- I removed it as a starter for Red Stake+.

CHP.STAKE_RULES.c_five_card_1 = {
   remove_starting_jokers = {from = 'stake_red', keys = {'j_card_sharp'}, custom_id = 'chp_five_card_no_sharp'},
   perishable_from = {from = 'stake_orange', keys = {'j_joker'}, custom_id = 'chp_five_card_perish_orange'},
}
