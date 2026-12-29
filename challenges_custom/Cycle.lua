-- Challenges+ / Cycle
-- Cycle Deck: every main poker hand scores once per cycle, a used one scores 0.
-- Once they've all scored the cycle starts over. Secret hands always score.
-- The 1st finished cycle pays $1, the 2nd $2, and so on.

CHP.CYCLE = {}
local C = CHP.CYCLE

local function is_active() return CHP.is_custom_rule_active('chp_cycle_hands') end

local function state()
   G.GAME.chp_cycle = G.GAME.chp_cycle or {used = {}}
   return G.GAME.chp_cycle
end

local function is_used(hand)
   return CHP.is_regular_hand(hand) and state().used[hand] or false
end

-- Regular hands not used yet this cycle, strongest first
local function left()
   local list = {}
   for _, hand in ipairs(G.handlist) do
      if CHP.is_regular_hand(hand) and not state().used[hand] then list[#list + 1] = hand end
   end
   return list
end

local function main_count()
   local n = 0
   for _, hand in ipairs(G.handlist) do
      if CHP.is_regular_hand(hand) then n = n + 1 end
   end
   return n
end

-- Marks a hand used. Returns true if that finished the cycle
local function spend(hand)
   if not CHP.is_regular_hand(hand) then return false end
   local s = state()
   s.used[hand] = true
   if #left() == 0 then
      -- all used: start a new cycle and count this one (also the $ payout)
      s.used = {}
      s.done = (s.done or 0) + 1
      return true
   end
   return false
end

C.popup = CHP.new_popup()

C.challenge = SMODS.Challenge{
   key = 'cycle_deck',
   loc_txt = {name = 'Cycle Deck'},
   rules = {
      custom = {
         {id = 'chp_cycle_hands'},
         {id = 'chp_cycle_hands_2'},
         {id = 'chp_cycle_money'},
         {id = 'chp_auto_level'},
         {id = 'chp_cycle_secret'},
      },
      modifiers = {
         {id = 'hand_size', value = 8},
      },
   },
   consumeables = {
      {id = 'c_lovers'},
      {id = 'c_lovers'},
   },
   restrictions = {
      banned_other = {
         {id = 'bl_mouth', type = 'blind'},
      },
   },
   deck = {type = 'Challenge Deck'},
   -- round start: show the hands left for a bit
   calculate = function(self, context)
      if context.first_hand_drawn then C.popup.flash = G.TIMERS.REAL end
   end,
}

-- If any selected card is face down, no hand name is given.
-- You could still use some deduction due to the warning appearing/not appearing,
-- but that already exists in vanilla, so I figured leaving it in was fine.
CHP.add_zero_check(function(hand, cards)
   if not (is_active() and is_used(hand)) then return nil end
   if cards and CHP.is_face_down(cards) then return localize('chp_cycle_used_hidden') end
   return localize{type = 'variable', key = 'chp_cycle_used', vars = {localize(hand, 'poker_hands')}}
end)

local chp_ref_evaluate_play = G.FUNCS.evaluate_play
G.FUNCS.evaluate_play = function(e)
   if not is_active() then return chp_ref_evaluate_play(e) end
   local text, scores = CHP.played_hand()
   local ret = chp_ref_evaluate_play(e)
   -- after, or the debuff check in there would see it already used.
   -- Cycle done: popup, and pay $1 for the first cycle, $2 the second...
   if scores and spend(text) then
      C.popup.play = {localize('chp_cycle_done'), localize{type = 'variable', key = 'chp_cycle_reset', vars = {main_count()}}}
      play_sound('chips1', 0.8, 0.5)
      ease_dollars(state().done)
   end
   G.E_MANAGER:add_event(Event({func = function()
      C.popup.play = nil
      return true
   end}))
   return ret
end

local function left_names()
   local names = {}
   for i, hand in ipairs(left()) do names[i] = '[' .. localize(hand, 'poker_hands') .. ']' end
   return names
end

-- Hovering over the money box: the hands left this cycle, laid out like the boss text
-- (4 or less in one column, more in two, strongest first down column 1)
local function money_box_tooltip()
   local names = left_names()
   local per_col = #names > 4 and math.ceil(#names / 2) or #names
   local cols = {}
   for i, name in ipairs(names) do
      local c = math.ceil(i / per_col)
      local align = #names <= 4 and 'cm' or c == 1 and 'cl' or 'cr'
      cols[c] = cols[c] or {n = G.UIT.C, config = {align = 't' .. align:sub(2), padding = 0.03}, nodes = {}}
      table.insert(cols[c].nodes, {n = G.UIT.R, config = {align = align}, nodes = {
         {n = G.UIT.T, config = {text = name, scale = 0.35, colour = G.C.UI.TEXT_DARK}}}})
   end
   local nodes = {}
   for c, col in ipairs(cols) do
      if c > 1 then nodes[#nodes + 1] = {n = G.UIT.C, config = {minw = 0.3}, nodes = {}} end
      nodes[#nodes + 1] = col
   end
   return {n = G.UIT.R, config = {align = 'cm', padding = 0.05}, nodes = nodes}
end

CHP.add_money_box_tooltip(function()
   if not is_active() then return end
   return {text = {localize('chp_cycle_left')}, filler = {func = money_box_tooltip}}
end)

-- "Cycle complete!" after the last hand, the hands left when nothing's picked
-- (and for a bit at round start or on load), or just the names under the
-- won't-score warning
local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)

   local spec
   if is_active() and G.play then
      local flashing = C.popup:flashing(G.boss_throw_hand)
      if C.popup.play then
         spec = {lines = C.popup.play, y = CHP.POPUP_Y.top}
      elseif (flashing or CHP.is_nothing_selected()) and #left() < main_count() then
         -- Skipped with every hand left (too long to fit). Title on the warning's
         -- second line so the names sit where they do under it.
         spec = {lines = {localize('chp_cycle_left')}, names = left_names(), y = CHP.POPUP_Y.second}
      elseif self.STATE == self.STATES.SELECTING_HAND and CHP.own_warning() then
         spec = {names = left_names(), y = CHP.POPUP_Y.under}
      end
   end
   C.popup:show(spec)
end
