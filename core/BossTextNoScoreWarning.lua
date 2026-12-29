-- Challenges+ / BossTextNoScoreWarning
-- A hand Unique/Cycle/Tetris Deck zeroes gets the vanilla "Hand will not score"
-- boss warning, with the deck's reason as the second line. Also their auto level up.

local W = {checks = {}}

-- check(handname, cards) returns the warning text if that hand won't score.
-- cards is nil when it's just the hand name being asked about.
function CHP.add_zero_check(check)
   W.checks[#W.checks + 1] = check
end

local function zero_reason(handname, cards)
   if not handname or handname == 'NULL' then return nil end
   for _, check in ipairs(W.checks) do
      local text = check(handname, cards)
      if text then return text end
   end
end

-- Does one of our decks zero this hand right now
function CHP.is_hand_zeroed(hand)
   return zero_reason(hand) ~= nil
end

-- Our text if the warning showing is ours, not a boss's (The Psychic etc.)
function CHP.own_warning()
   return G.boss_throw_hand and W.warning or nil
end

-- chp_auto_level (Cycle and Tetris Deck): regular hands level up before they score.
function CHP.is_auto_leveled_up(hand)
   return CHP.is_custom_rule_active('chp_auto_level') and CHP.is_regular_hand(hand)
end

-- Before the jokers' own before effects, so it lands ahead of Space Joker.
-- SMODS skips context.before for a hand that won't score.
local chp_ref_calculate_context = SMODS.calculate_context
function SMODS.calculate_context(context, ...)
   -- check before, SMODS sets context.cardarea while it runs
   if context.before and not context.cardarea then
      local hand = context.scoring_name or G.GAME.last_hand_played
      if CHP.is_auto_leveled_up(hand) then SMODS.smart_level_up_hand(nil, hand, nil, 1) end
   end
   return chp_ref_calculate_context(context, ...)
end

-- On top of SMODS's own wrap so SMODS.debuff_text sticks, and outside the
-- disabled check so Chicot can't turn it off. Score previews call this too and
-- SMODS rewrites the text every call, so put ours back after them.
-- Ours wins over a boss's text (Tetris wrong hand + The Psychic shows ours).
local chp_ref_debuff_hand = Blind.debuff_hand
function Blind:debuff_hand(cards, hand, handname, check)
   local ret = chp_ref_debuff_hand(self, cards, hand, handname, check)
   if not CHP.in_sp then
      local text = zero_reason(handname, cards)
      if text then
         ret = true
         if W.parsing then W.parsed = text end
      end
   end
   local keep = W.parsing and W.parsed or (not W.parsing and G.boss_throw_hand and W.warning)
   if keep then
      SMODS.debuff_text = keep
      SMODS.hand_debuff_source = nil
   end
   return ret
end

-- The real selection goes through here, so that's what the warning is for
local chp_ref_parse_highlighted = CardArea.parse_highlighted
function CardArea:parse_highlighted()
   if self ~= G.hand then return chp_ref_parse_highlighted(self) end
   W.parsing, W.parsed = true, nil
   chp_ref_parse_highlighted(self)
   W.parsing = false
   W.warning = W.parsed
   -- New text swapped into the open warning while its letters are still popping
   -- in never finishes showing (The Psychic: pick 4 cards, then quickly a 5th).
   -- Close it so the game makes a fresh one.
   local text = G.boss_throw_hand and (SMODS.debuff_text or G.GAME.blind:get_loc_debuff_text()) or nil
   if text and W.shown and text ~= W.shown and G.boss_warning_text then
      G.boss_warning_text:remove()
      G.boss_warning_text = nil
   end
   W.shown = text
end

-- Fantom's Preview skips Blind:debuff_hand for some bosses (Hook, Arm, Ox,
-- disabled ones), so zero the hand there too, and add our auto level up where
-- it does Space Joker's
local function hook_fantoms()
   if W.fn_hooked or not (FN and FN.SIM and FN.SIM.simulate_blind_debuffs) then return end
   W.fn_hooked = true
   local chp_ref_simulate_blind_debuffs = FN.SIM.simulate_blind_debuffs
   FN.SIM.simulate_blind_debuffs = function(...)
      local ret = chp_ref_simulate_blind_debuffs(...)
      if not CHP.in_sp and CHP.is_hand_zeroed(FN.SIM.env and FN.SIM.env.scoring_name) then
         for _, k in ipairs({'min', 'exact', 'max'}) do
            if FN.SIM.running[k] then FN.SIM.running[k].chips = 0 end
         end
         return true
      end
      return ret
   end
   local chp_ref_simulate_joker_before_effects = FN.SIM.simulate_joker_before_effects
   FN.SIM.simulate_joker_before_effects = function(...)
      local name = FN.SIM.env and FN.SIM.env.scoring_name
      local hand = name and CHP.is_auto_leveled_up(name) and G.GAME.hands[name]
      if hand then
         FN.SIM.add_chips(hand.l_chips)
         FN.SIM.add_mult(hand.l_mult)
      end
      return chp_ref_simulate_joker_before_effects(...)
   end
end

-- ScorePreview's window shows the real score for hands we zero (Fantom's HUD
-- still shows 0). All its sims go through SP.with_blind.
-- (ScorePreview is a separate GiefKid mod, not out yet)
local function hook_score_preview()
   if W.sp_hooked or not (SP and SP.with_blind) then return end
   W.sp_hooked = true
   local chp_ref_with_blind = SP.with_blind
   SP.with_blind = function(...)
      local was = CHP.in_sp
      CHP.in_sp = true
      local ok, res = chp_ref_with_blind(...)
      CHP.in_sp = was
      return ok, res
   end
end

-- Both load after us, so hook them at run start
local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   hook_fantoms()
   hook_score_preview()
   W.warning, W.parsing, W.parsed, W.shown = nil, false, nil, nil
   return chp_ref_start_run(self, args)
end
