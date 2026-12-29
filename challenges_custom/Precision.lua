-- Challenges+ / Precision
-- Precision Deck: score over the requirement and that excess gets added flat
-- to every blind after it. Skipping adds 5% of the skipped blind's score.
-- Landing within 1% is a Precision Clear: pays $1, then $2, etc. up to $5 max.

CHP.PRECISION = {}
local PR = CHP.PRECISION

local SKIP_PCT = 0.05
local MAX_BONUS = 5
local BONUS_PCT = 0.01

local function is_active() return CHP.is_custom_rule_active('chp_precision') end

local function state()
   G.GAME.chp_precision = G.GAME.chp_precision or {excess = 0}
   return G.GAME.chp_precision
end

-- Running total added to every blind: excess score plus skip bonuses
local function excess()
   return G.GAME.chp_precision and G.GAME.chp_precision.excess or 0
end

-- Finished blinds keep the score they had (cleared each ante)
local function locked()
   local s = state()
   local ante = G.GAME.round_resets.blind_ante
   if not s.locked or s.locked.ante ~= ante then s.locked = {ante = ante} end
   return s.locked
end

local function blind_mult(type)
   local key = G.GAME.round_resets.blind_choices[type]
   return key and G.P_BLINDS[key] and G.P_BLINDS[key].mult or 0
end

-- Which blind a bare get_blind_amount call is about: the next one not done
local function next_type()
   local states = G.GAME.round_resets.blind_states or {}
   for _, t in ipairs({'Small', 'Big', 'Boss'}) do
      if states[t] ~= 'Defeated' and states[t] ~= 'Skipped' then return t end
   end
   return 'Boss'
end

-- Most a blind can be beaten by and still be a Precision Clear
function PR.max_excess(chips)
   return math.floor(chips * BONUS_PCT)
end

PR.challenge = SMODS.Challenge{
   key = 'precision_deck',
   loc_txt = {name = 'Precision Deck'},
   rules = {
      custom = {
         {id = 'chp_precision'},
         {id = 'chp_precision_skip'},
         {id = 'chp_precision_bonus'},
         {id = 'chp_precision_bonus_up'},
      },
   },
   deck = {type = 'Challenge Deck'},
   -- Round over: lock this blind's score and add any overshoot to the excess.
   calculate = function(self, context)
      if not (context.end_of_round and not context.individual and not context.repetition) then return end
      local blind = G.GAME.blind
      if (blind.chips or 0) <= 0 then return end
      local s = state()
      locked()[G.GAME.blind_on_deck or next_type()] = blind.chips
      local extra = G.GAME.chips - blind.chips
      if extra > 0 then s.excess = s.excess + extra end
   end,
   -- Precision Clear gets its own cash out row
   calc_dollar_bonus = function(self)
      local blind = G.GAME.blind
      if (blind.chips or 0) <= 0 then return end
      local extra = G.GAME.chips - blind.chips
      if extra < 0 or extra > PR.max_excess(blind.chips) then return end
      local s = state()
      local pay = math.min(MAX_BONUS, 1 + (s.clears or 0))
      s.clears = (s.clears or 0) + 1
      -- "#" added here, the loc parser eats a # next to a #1#
      return pay, {text = localize('chp_precision_clear') .. ' #' .. s.clears}
   end,
}

local chp_ref_get_blind_amount = get_blind_amount

-- What a blind slot should show: vanilla plus excess, or its locked score
local function required(type, mult)
   local lock = locked()[type]
   if lock then return lock end
   mult = mult or blind_mult(type)
   local rr = G.GAME.round_resets
   return chp_ref_get_blind_amount(rr.blind_ante or rr.ante) * mult * G.GAME.starting_params.ante_scaling + excess()
end

-- Everything that shows a blind's score (vanilla, and calculation mods like Fantom's Preview)
-- works it out as get_blind_amount(ante) * mult * scaling, so add the excess here pre-divided:
-- it comes out flat after their multiply. ctx says which blind when we know it.
local ctx
function get_blind_amount(ante)
   local amt = chp_ref_get_blind_amount(ante)
   if not is_active() then return amt end
   local rr = G.GAME.round_resets
   if ante ~= rr.ante and ante ~= rr.blind_ante then return amt end
   local type = ctx and ctx.type or next_type()
   local mult = ctx and ctx.mult or blind_mult(type)
   local scaling = G.GAME.starting_params.ante_scaling or 1
   if not mult or mult == 0 or scaling == 0 then return amt end
   local diff = required(type, mult) - amt * mult * scaling
   if diff == 0 then return amt end
   return amt + diff / (mult * scaling)
end

-- Give the "Score at least" number an id so a skip can change just the text.
local function tag_amount(node)
   for _, v in ipairs(node.nodes or {}) do
      local n = v.nodes
      if n and n[2] and n[2].n == G.UIT.B and n[3] and n[3].n == G.UIT.T then
         n[3].config.id = 'chp_blind_amt'
         return true
      end
      if tag_amount(v) then return true end
   end
end

local function update_amount(t)
   local box = G.blind_select_opts[t:lower()]
   local e = box:get_UIE_by_ID('chp_blind_amt')
   if not e then return CHP.rebuild_blind(t, true) end
   local amt = math.floor(required(t) + 0.5)
   e.config.text = number_format(amt)
   e.config.scale = score_number_scale(0.9, amt)
   e.config.text_drawable = nil
   box:recalculate()
   e:juice_up()
end

-- Blind select screen and Run Info
local chp_ref_create_UIBox_blind_choice = create_UIBox_blind_choice
function create_UIBox_blind_choice(type, run_info)
   if not is_active() then return chp_ref_create_UIBox_blind_choice(type, run_info) end
   ctx = {type = type}
   local res = chp_ref_create_UIBox_blind_choice(type, run_info)
   ctx = nil
   tag_amount(res)
   return res
end

-- The real blind gets the same score (ctx tells get_blind_amount which blind)
local chp_ref_set_blind = Blind.set_blind
function Blind:set_blind(blind, reset, silent)
   if not (blind and is_active()) then return chp_ref_set_blind(self, blind, reset, silent) end
   ctx = {type = G.GAME.blind_on_deck or next_type(), mult = blind.mult}
   chp_ref_set_blind(self, blind, reset, silent)
   ctx = nil
   -- divide then multiply can leave 459.9999
   if (self.chips or 0) > 0 then
      self.chips = math.floor(self.chips + 0.5)
      self.chip_text = number_format(self.chips)
   end
end

-- Disabling The Wall / Violet Vessel cuts its score; cut the 4x/6x multiplier,
-- then add excess, then the blind is disabled.
local chp_ref_disable = Blind.disable
function Blind:disable(...)
   local before = self.chips
   local res = chp_ref_disable(self, ...)
   local c = excess()
   if is_active() and c > 0 and before and before > c and self.chips ~= before then
      self.chips = math.floor((before - c) * (self.chips / before) + c + 0.5)
      self.chip_text = number_format(self.chips)
   end
   return res
end

-- Skip: lock its score and add 5% of it to the excess, then update the numbers
-- on the blinds still on screen
local chp_ref_skip_blind = G.FUNCS.skip_blind
G.FUNCS.skip_blind = function(e)
   local add, skipped, score
   if is_active() and e and e.UIBox and e.UIBox:get_UIE_by_ID('tag_container') then
      skipped = G.GAME.blind_on_deck or 'Small'
      score = required(skipped)
      add = math.floor(score * SKIP_PCT + 0.5)
   end
   chp_ref_skip_blind(e)
   if skipped then
      locked()[skipped] = score
      state().excess = excess() + add
      for _, t in ipairs({'Big', 'Boss'}) do
         local st = G.GAME.round_resets.blind_states[t]
         if G.blind_select_opts and G.blind_select_opts[t:lower()] and (st == 'Select' or st == 'Upcoming') then
            update_amount(t)
         end
      end
   end
end

local function loc(key, vars) return localize{type = 'variable', key = key, vars = vars or {}} end

-- Score of the blind being played, or the next one's (for the bonus limit row)
local function target()
   local blind = G.GAME.blind
   if blind and blind.in_blind and blind.chips then return blind.chips end
   return math.floor(required(next_type()) + 0.5)
end

-- Clears, the excess so far, and how much over this blind (or the next one)
-- can go and still get the bonus. {name, value, colour}
local function stats()
   local s = state()
   return {
      {loc('chp_precision_tip_clears'), number_format(s.clears or 0), 'attention'},
      {loc('chp_precision_tip_total'), number_format(s.excess), 'red'},
      {loc('chp_precision_tip_max'), number_format(PR.max_excess(target())), 'attention'},
   }
end

-- Money box hover tooltip
CHP.add_money_box_tooltip(function()
   if not is_active() then return end
   local text = {}
   for i, row in ipairs(stats()) do
      text[i] = row[1] .. ' {C:' .. row[3] .. '}' .. row[2] .. '{}'
   end
   return {text = text}
end)
