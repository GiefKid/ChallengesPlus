-- Challenges+ / BlastOff (vanilla #16)
-- Hard to stay alive early on at higher stakes without some help, 
-- so challenge gets a Satellite and Negative High Priestesses
-- More info in the readme

CHP.STAKE_RULES.c_blast_off_1 = {
   joker_bonus = {
      {from = 'stake_red', id = 'j_satellite', custom_id = 'chp_blastoff_satellite_red'},
   },
   perishable_from = {from = 'stake_orange', keys = {'j_satellite'}, custom_id = 'chp_blastoff_satellite_perish_orange'},
   rental_from = {from = 'stake_gold', keys = {'j_satellite'}, custom_id = 'chp_blastoff_satellite_rental_gold'},
   consumable_bonus = {
      id = 'c_high_priestess',
      edition = 'negative',
      tiers = {
         {from = 'stake_green', extra = 1, custom_id = 'chp_blastoff_priestess_bonus_green'},
         {from = 'stake_purple', extra = 2, custom_id = 'chp_blastoff_priestess_bonus_purple'},
      },
   },
}
