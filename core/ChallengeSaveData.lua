-- Challenges+ / ChallengeSaveData
-- Saved per profile in the mod config (not the run save): the last stake picked
-- (shared by every challenge), and the highest stake beaten per challenge.
-- Stakes are saved by key so modded stakes can't shift them.

-- Stake key -> its spot in the stake list ('stake_red' -> 2)
function CHP.stake_index(key)
   for i, v in ipairs(G.P_CENTER_POOLS.Stake) do
      if v.key == key then return i end
   end
end

-- Highest selectable stake (Gold)
function CHP.max_stake()
   return CHP.stake_index('stake_gold') or #G.P_CENTER_POOLS.Stake
end

-- One bucket per profile
function CHP.bucket(which)
   local p = 'p' .. (G.SETTINGS.profile or 1)
   CHP.config[which] = CHP.config[which] or {}
   CHP.config[which][p] = CHP.config[which][p] or {}
   return CHP.config[which][p]
end

function CHP.save_config()
   SMODS.save_mod_config(CHP.mod)
end

-- Stake all the chips are showing
function CHP.get_selected_stake()
   local idx = CHP.stake_index(CHP.bucket('last_stake').key)
   if not idx then return 1 end
   return math.min(idx, CHP.max_stake())
end

function CHP.set_selected_stake(index)
   CHP.bucket('last_stake').key = SMODS.stake_from_index(index)
   CHP.save_config()
end

-- Highest stake beaten (0 = never). A vanilla completion counts as White.
function CHP.get_best_stake(challenge_id)
   local best = CHP.stake_index(CHP.bucket('wins')[challenge_id]) or 0
   if G.PROFILES[G.SETTINGS.profile].challenge_progress.completed[challenge_id] then
      best = math.max(best, 1)
   end
   return best
end

-- which = bucket name, 'wins' by default (Naneinf tracks wins per deck in 'naneinf_wins')
function CHP.record_win(id, index, which)
   local wins = CHP.bucket(which or 'wins')
   if (CHP.stake_index(wins[id]) or 0) < index then
      wins[id] = SMODS.stake_from_index(index)
      CHP.save_config()
   end
end
