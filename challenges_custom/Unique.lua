-- Challenges+ / Unique
-- Unique Deck: every poker hand has a few uses, a hand with none left scores 0.
-- Beating a Boss gives every hand +1 (secret ones too), unused uses carry over.
-- First play of each hand type pays $1 (once per run).

CHP.UNIQUE = {}
local U = CHP.UNIQUE

local STARTING_USES = 4 -- Starting uses per hand. Could be 5, but felt it was too easy
local BONUS_USES = 1 -- Uses earned after boss is beaten.
local MONEY = 1 -- per new hand type, once per run

local function is_active() return CHP.is_custom_rule_active('chp_unique_start') end

-- Lives in G.GAME so it saves with the run
local function state()
   G.GAME.chp_unique = G.GAME.chp_unique or {bonus = {}, used = {}}
   return G.GAME.chp_unique
end

local function remaining(hand)
   local s = state()
   return G.GAME.modifiers.chp_unique_start + (s.bonus[hand] or 0) - (s.used[hand] or 0)
end

-- "N Pair hands remaining", or just "N hands remaining" without a hand.
-- The won't-score warning leaves the name out, since it can show with face down cards.
local function left_text(n, hand)
   if not hand then
      return localize{type = 'variable', key = 'chp_unique_hands_left', vars = {n}}
   end
   return localize{type = 'variable', key = n == 1 and 'chp_unique_hand_left' or 'chp_unique_hands_left_named',
      vars = {n, localize(hand, 'poker_hands')}}
end

-- red at 1 or less, orange at 3 or less
local function uses_colour(n)
   return n <= 1 and G.C.RED or n <= 3 and G.C.ORANGE or nil
end

U.challenge = SMODS.Challenge{
   key = 'unique_deck',
   loc_txt = {name = 'Unique Deck'},
   rules = {
      custom = {
         {id = 'chp_unique_start', value = STARTING_USES},
         {id = 'chp_unique_money'},
         {id = 'chp_unique_hands_2', value = BONUS_USES},
      },
   },
   deck = {type = 'Challenge Deck'},
   -- Boss beaten or saved by Mr. Bones: +1 to every hand
   calculate = function(self, context)
      if not (context.end_of_round and context.beat_boss and not context.individual and not context.repetition) then return end
      if context.game_over and not SMODS.saved then return end
      local s = state()
      for _, hand in ipairs(G.handlist) do
         s.bonus[hand] = (s.bonus[hand] or 0) + BONUS_USES
      end
      U.bonus = {t = G.TIMERS.REAL, msg = localize{type = 'variable', key = 'chp_unique_ante_bonus', vars = {BONUS_USES}}}
   end,
}

CHP.add_zero_check(function(hand)
   if is_active() and remaining(hand) <= 0 then return left_text(0) end
end)

-- If any selected card is face down, no hand name is given.
-- You could still use some deduction due to the warning appearing/not appearing,
-- but that already exists in vanilla, so I figured leaving it in was fine.
local chp_ref_parse_highlighted = CardArea.parse_highlighted
function CardArea:parse_highlighted()
   local ret = chp_ref_parse_highlighted(self)
   if self == G.hand then
      U.hint_hand = nil
      if is_active() and #self.highlighted > 0 and not CHP.is_face_down(self.highlighted) then
         local text = G.FUNCS.get_poker_hand_info(self.highlighted)
         if text ~= 'NULL' then U.hint_hand = text end
      end
   end
   return ret
end

U.popup = CHP.new_popup()

-- Only a hand that scores uses one up. The count ticks down halfway through.
local chp_ref_evaluate_play = G.FUNCS.evaluate_play
G.FUNCS.evaluate_play = function(e)
   if not is_active() then return chp_ref_evaluate_play(e) end
   local text, scores = CHP.played_hand()

   -- $1 the first time each hand type gets played, once per run
   if text ~= 'NULL' and CHP.is_custom_rule_active('chp_unique_money') then
      local s = state()
      s.paid = s.paid or {}
      if not s.paid[text] then
         s.paid[text] = true
         ease_dollars(MONEY)
      end
   end

   if scores then
      local before = remaining(text)
      U.popup.play = {text = left_text(before, text), n = before}
      G.E_MANAGER:add_event(Event({trigger = 'after', delay = 0.5, blocking = false, func = function()
         if U.popup.play then
            U.popup.play = {text = left_text(before - 1, text), n = before - 1}
            U.popup:pulse()
            play_sound('chips1', 0.8, 0.5)
         end
         return true
      end}))
   end

   local ret = chp_ref_evaluate_play(e)

   -- after, or the debuff check in there would see it already spent
   if scores then
      local s = state()
      s.used[text] = (s.used[text] or 0) + 1
   end
   G.E_MANAGER:add_event(Event({func = function()
      U.popup.play = nil
      return true
   end}))
   return ret
end

-- Hands the player can see, strongest first. Secret hands only once played.
local function shown_hands()
   local hands = {}
   for _, hand in ipairs(G.handlist) do
      local secret = SMODS.PokerHands[hand] and SMODS.PokerHands[hand].visible == false
      if secret and (G.GAME.hands[hand].played or 0) > 0 or not secret and G.GAME.hands[hand].visible then
         hands[#hands + 1] = hand
      end
   end
   return hands
end

-- Every hand you can see with its uses left, for the popup and the tooltip
local function uses_names()
   local names = {}
   for _, hand in ipairs(shown_hands()) do
      local n = remaining(hand)
      names[#names + 1] = {name = localize{type = 'variable', key = 'chp_unique_uses', vars = {localize(hand, 'poker_hands')}},
         value = n, colour = uses_colour(n)}
   end
   return names
end

-- Same list as the popup, 3 columns. Names and values each get their own
-- column so the values line up without measuring text.
local function money_box_tooltip()
   local names = uses_names()
   local per_col = math.ceil(#names / 3)
   local nodes = {}
   for c = 1, 3 do
      local name_col = {n = G.UIT.C, config = {align = 'tl'}, nodes = {}}
      local value_col = {n = G.UIT.C, config = {align = 'tr', padding = 0}, nodes = {}}
      for i = (c - 1) * per_col + 1, math.min(c * per_col, #names) do
         local v = names[i]
         local colour = v.colour or G.C.UI.TEXT_DARK
         table.insert(name_col.nodes, {n = G.UIT.R, config = {align = 'cl', padding = 0.02}, nodes = {
            {n = G.UIT.T, config = {text = v.name, scale = 0.35, colour = colour}}}})
         table.insert(value_col.nodes, {n = G.UIT.R, config = {align = 'cr', padding = 0.02}, nodes = {
            {n = G.UIT.T, config = {text = ' ' .. v.value, scale = 0.35, colour = colour}}}})
      end
      if #name_col.nodes > 0 then
         if c > 1 then nodes[#nodes + 1] = {n = G.UIT.C, config = {minw = 0.3}, nodes = {}} end
         nodes[#nodes + 1] = {n = G.UIT.C, config = {align = 'tl'}, nodes = {
            {n = G.UIT.R, config = {align = 'tl'}, nodes = {name_col, value_col}}}}
      end
   end
   return {n = G.UIT.R, config = {align = 'cm', padding = 0.05}, nodes = nodes}
end

-- Hovering the money box shows the uses left too, for when the list is hidden
CHP.add_money_box_tooltip(function()
   if not is_active() then return end
   return {text = {}, filler = {func = money_box_tooltip}}
end)

local function mouth_text(i)
   return localize{type = 'variable', key = 'chp_unique_mouth_' .. i, vars = {}}
end

-- In the vanilla boss warning's spot, never at the same time as it (that one
-- has the reason when a hand won't score)
local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)

   local lines, names, y, colours = {}, {}, CHP.POPUP_Y.top, nil
   if is_active() and G.play then
      local listing = U.popup:flashing()
      -- The Mouth locks you into one hand type, so warn what running out of uses
      -- means. Shows until the first hand is played.
      local mouth = CHP.is_boss_active('The Mouth') and G.GAME.current_round.hands_played == 0
         and not G.boss_throw_hand
      if U.bonus then
         U.bonus.t = CHP.hold_flash(U.bonus.t)
         if not U.bonus.t then U.bonus = nil end
      end
      if U.popup.play then
         lines[1], colours = U.popup.play.text, {uses_colour(U.popup.play.n)}
      elseif U.bonus then
         -- ante beaten, while the deck gets put back
         y = CHP.POPUP_Y.second
         lines[1] = U.bonus.msg
         if not U.bonus.pulsed and U.popup.box then
            U.popup:pulse()
            play_sound('chips1', 1.1, 0.5)
            U.bonus.pulsed = true
         end
      elseif self.STATE == self.STATES.SELECTING_HAND and U.hint_hand and not G.boss_throw_hand
         and #G.hand.highlighted > 0 then
         local n = remaining(U.hint_hand)
         lines[1], colours = left_text(n, U.hint_hand), {uses_colour(n)}
         if mouth then lines[2], lines[3] = mouth_text(1), mouth_text(2) end
      elseif listing or CHP.is_nothing_selected() then
         names, y = uses_names(), CHP.POPUP_Y.under
         -- second spot so it still waits for the vanilla boss text
         if mouth then lines, y = {mouth_text(1), mouth_text(2)}, CHP.POPUP_Y.second end
      end
   end

   -- 3 columns so the 9 hands fit as 3x3 (4 rows once secret hands show up)
   U.popup:show((#lines > 0 or #names > 0) and {lines = lines, colours = colours, names = names, cols = 3, y = y} or nil)
end

-- Out of uses: vanilla's "Hand will not score" warning shows "0 hands remaining"
-- on its second line. Make it red to match the popup's count (a boss's own
-- text stays white). SMODS updates that line every frame, so it's set here.
local chp_ref_update_blind_debuff_text = G.FUNCS.update_blind_debuff_text
G.FUNCS.update_blind_debuff_text = function(e)
   chp_ref_update_blind_debuff_text(e)
   if e.config.object and is_active() then
      e.config.object.colours = {CHP.own_warning() == left_text(0) and G.C.RED or G.C.WHITE}
   end
end

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   U.bonus, U.hint_hand = nil, nil
   return chp_ref_start_run(self, args)
end
