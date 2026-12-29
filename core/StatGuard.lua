-- Challenges+ / StatGuard
-- Keeps all challenge runs (vanilla and modded too) out of user's profile:
-- usage counts, win stickers and high scores.
-- Either writes to a throwaway profile table or blocks the write entirely,
-- depending on the stat.

local function is_in_challenge()
   return G.GAME and G.GAME.challenge
end

-- Our current wrapper for each global, so reinstalling doesn't stack them
local wrapped = {}

local function wrap(name, build)
   local current = _G[name]
   if not current or wrapped[name] == current then return end
   wrapped[name] = build(current)
   _G[name] = wrapped[name]
end

-- Profile-only writers: skip during a challenge
local function block(name)
   wrap(name, function(ref)
      return function(...)
         if is_in_challenge() then return end
         return ref(...)
      end
   end)
end

-- These also write G.GAME stats that jokers read (Fortune Teller etc.), so run
-- them with a throwaway profile table instead of skipping
local function scratch(name, field)
   wrap(name, function(ref)
      return function(...)
         local profile = G.PROFILES[G.SETTINGS.profile]
         if not is_in_challenge() then return ref(...) end
         local real = profile[field]
         profile[field] = {}
         ref(...)
         profile[field] = real
      end
   end)
end

-- high_scores entries are {amt = n} tables, so copy one level deeper
local function copy_scores(t)
   local c = {}
   for k, v in pairs(t) do
      c[k] = {}
      for k2, v2 in pairs(v) do c[k][k2] = v2 end
   end
   return c
end

local function install_guards()
   block('set_joker_usage')
   block('set_joker_win')
   block('set_joker_loss')
   block('set_deck_usage')
   block('set_deck_win')
   block('set_deck_loss')
   block('set_voucher_usage')

   scratch('set_consumeable_usage', 'consumeable_usage')
   scratch('set_hand_usage', 'hand_usage')

   -- Compare against a copy of the real scores and throw it away. COMP off so
   -- nothing gets sent to the leaderboard, and no "High Score!" badge.
   wrap('check_and_set_high_score', function(ref)
      return function(score, amt)
         local profile = G.PROFILES[G.SETTINGS.profile]
         if not is_in_challenge() then return ref(score, amt) end
         local real, comp = profile.high_scores, G.SETTINGS.COMP
         profile.high_scores = copy_scores(real)
         G.SETTINGS.COMP = nil
         ref(score, amt)
         profile.high_scores = real
         G.SETTINGS.COMP = comp
         if G.GAME.round_scores[score] then G.GAME.round_scores[score].high_score = nil end
      end
   end)
end

-- Install on starting or loading any run (including non-challenge runs)
-- but guards only trigger if is_in_challenge() returns true.
local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   install_guards()
   return chp_ref_start_run(self, args)
end
