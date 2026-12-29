-- Challenges+ / Touch Move
-- Touch Move: in a blind a selected card stays selected until it's played
-- or discarded, and selecting it draws a card once you let go of the mouse.
-- For Handy users, draws do not occur until mouse released
-- Some bosses needed to be slightly modified to work with this challenge

CHP.TOUCH_MOVE = {}
local S = CHP.TOUCH_MOVE

S.challenge = SMODS.Challenge{
   key = 'touch_move',
   loc_txt = {name = 'Touch Move'},
   rules = {
      custom = {
         {id = 'chp_touch_move'},
         {id = 'chp_touch_move_draw'},
      },
   },
   deck = {type = 'Challenge Deck'},
}

local function is_active() return CHP.is_custom_rule_active('chp_touch_move') end

-- only active while picking a hand in a blind
local function is_selecting_hand()
   return is_active() and G.STATE == G.STATES.SELECTING_HAND
end

-- Input is locked while extra cards come in
S.pending = 0
-- Draws earned but held until the select button is let go
S.owed = 0
-- Our draws still to land, for The Fish/The House
S.draws_left = 0

local function unlock()
   S.pending = 0
   S.lock_at = nil
   G.CONTROLLER.locks.chp_touch_move = nil
end

-- Left mouse or Handy's fast select key still down
local function select_held()
   -- Alt-tabbing mid-click counts as letting go
   if not love.window.hasFocus() then return false end
   if love.mouse.isDown(1) then return true end
   return Handy and Handy.controller and Handy.cc and Handy.cc.insta_highlight
      and Handy.controller.is_module_key_down(Handy.cc.insta_highlight) or false
end

-- Play/discard/consumables wait until owed cards are in hand
local function is_blocked()
   return S.owed > 0 and is_selecting_hand()
end

local function draw_owed()
   local n = S.owed
   S.owed = 0
   S.draws_left = S.draws_left + n
   S.pending = S.pending + n
   S.lock_at = G.TIMERS.REAL
   G.CONTROLLER.locks.chp_touch_move = true
   for _ = 1, n do
      draw_card(G.deck, G.hand, 90, 'up', false)
   end
   G.E_MANAGER:add_event(Event({func = function()
      S.pending = S.pending - n
      if S.pending <= 0 then
         unlock()
         S.draws_left = 0
      end
      return true
   end}))
end

-- The Serpent: our draws come out of the next play/discard's 3, so no more
-- than 3 per play/discard in total
-- "Can't deselect" is Cerulean Bell's forced_selection. chp_stuck marks cards
-- that already paid for their draw (Bell sets forced_selection too).
local function commit(card)
   card.ability.chp_stuck = true
   card.ability.forced_selection = true
   S.dirty = true
   if #G.deck.cards - S.pending - S.owed <= 0 then return end
   if CHP.is_boss_active('The Serpent') then
      if (G.GAME.chp_serpent_used or 0) >= 3 then return end
      G.GAME.chp_serpent_used = (G.GAME.chp_serpent_used or 0) + 1
   end
   S.owed = S.owed + 1
end

local chp_ref_add_to_highlighted = CardArea.add_to_highlighted
function CardArea:add_to_highlighted(card, silent)
   local ret = chp_ref_add_to_highlighted(self, card, silent)
   if self == G.hand and card and card.highlighted and not card.ability.chp_stuck and is_selecting_hand() then
      commit(card)
   end
   return ret
end

-- Every frame: catch selections that skip add_to_highlighted (Handy's select
-- all), unmark cards back in hand unselected, and reselect stuck cards after a
-- load. Play/discard clear forced_selection a frame early, so the mark stays
-- while the card is still selected or it would draw again.
local chp_ref_cardarea_update = CardArea.update
function CardArea:update(dt)
   chp_ref_cardarea_update(self, dt)
   if self ~= G.hand or not is_active() then return end
   for _, card in ipairs(self.cards) do
      if card.ability.chp_stuck and not card.ability.forced_selection and not card.highlighted then
         card.ability.chp_stuck = nil
      end
   end
   if not is_selecting_hand() then return end
   for _, card in ipairs(self.highlighted) do
      if not card.ability.chp_stuck then commit(card) end
   end
   local changed = false
   for _, card in ipairs(self.cards) do
      if card.ability.chp_stuck and not card.highlighted and #self.highlighted < self.config.highlighted_limit then
         self.highlighted[#self.highlighted + 1] = card
         card:highlight(true)
         changed = true
      end
   end
   if changed then self:parse_highlighted() end
end

-- For visual effect why deselect does not occur, clicking a stuck card just shakes it
local chp_ref_card_click = Card.click
function Card:click()
   local stuck = self.area == G.hand and self.highlighted and self.ability.chp_stuck
   chp_ref_card_click(self)
   if stuck and self.highlighted and is_selecting_hand() then self:juice_up(0.3, 0.3) end
end

-- copy_card copies the whole ability table, so a copy (Cryptid, DNA) would come
-- in already marked and wouldn't cost a draw. Keep whatever the target had.
local chp_ref_copy_card = copy_card
function copy_card(other, new_card, ...)
   local had_stuck = new_card and new_card.ability.chp_stuck
   local had_forced = new_card and new_card.ability.forced_selection
   local card = chp_ref_copy_card(other, new_card, ...)
   if is_active() then
      card.ability.chp_stuck = had_stuck
      card.ability.forced_selection = had_forced
   end
   return card
end

-- The Fish: extra cards come in face down, then stay down after a play and flip
-- up after a discard. Its prepped flag only lives through the refill, so fake it.
-- The House: only its opening hand is face down, so fake a hand played.
local chp_ref_stay_flipped = Blind.stay_flipped
function Blind:stay_flipped(area, card, from_area)
   if S.draws_left > 0 and area == G.hand then
      S.draws_left = S.draws_left - 1
      if self.name == 'The Fish' then
         local was = self.prepped
         self.prepped = true
         local ret = chp_ref_stay_flipped(self, area, card, from_area)
         self.prepped = was
         if ret and card then card.ability.chp_fish_down = true end
         return ret
      elseif self.name == 'The House' then
         local round = G.GAME.current_round
         local was = round.hands_played
         round.hands_played = was + 1
         local ret = chp_ref_stay_flipped(self, area, card, from_area)
         round.hands_played = was
         return ret
      end
   end
   return chp_ref_stay_flipped(self, area, card, from_area)
end

local function resolve_fish()
   if CHP.is_boss_active('The Fish') and not G.GAME.blind.prepped then
      for _, card in ipairs(G.hand.cards) do
         if card.ability.chp_fish_down and card.facing == 'back' then
            card.ability.wheel_flipped = nil
            G.E_MANAGER:add_event(Event({trigger = 'after', delay = 0.15, func = function()
               card:flip()
               play_sound('card1')
               return true
            end}))
         end
      end
   end
   for _, card in ipairs(G.playing_cards) do
      card.ability.chp_fish_down = nil
   end
end

-- Serpent refill only draws what's left of its 3
local chp_ref_draw_card = draw_card
function draw_card(from, to, ...)
   if S.serpent_allow and from == G.deck and to == G.hand then
      if S.serpent_allow <= 0 then return end
      S.serpent_allow = S.serpent_allow - 1
   end
   return chp_ref_draw_card(from, to, ...)
end

-- Extra cards go on the end of the hand, so sort again on the refill after a
-- play/discard (it usually draws nothing, so vanilla wouldn't sort)
local chp_ref_draw_from_deck_to_hand = G.FUNCS.draw_from_deck_to_hand
G.FUNCS.draw_from_deck_to_hand = function(e)
   if not is_active() then return chp_ref_draw_from_deck_to_hand(e) end
   resolve_fish()
   -- same check vanilla uses for the Serpent refill
   if CHP.is_boss_active('The Serpent') and G.STATE == G.STATES.DRAW_TO_HAND
         and (G.GAME.current_round.hands_played > 0 or G.GAME.current_round.discards_used > 0) then
      S.serpent_allow = math.max(math.min(#G.deck.cards, 3) - (G.GAME.chp_serpent_used or 0), 0)
   end
   G.GAME.chp_serpent_used = nil
   local ret = chp_ref_draw_from_deck_to_hand(e)
   S.serpent_allow = nil
   G.E_MANAGER:add_event(Event({func = function()
      G.hand:sort()
      return true
   end}))
   return ret
end

-- Grey out Play/Discard/Use while draws are owed. Mouse, controller and Handy
-- keybinds all press the real button.
local function grey_out(e)
   if is_blocked() then
      e.config.colour = G.C.UI.BACKGROUND_INACTIVE
      e.config.button = nil
   end
end

local chp_ref_can_play = G.FUNCS.can_play
G.FUNCS.can_play = function(e)
   chp_ref_can_play(e)
   grey_out(e)
end

local chp_ref_can_discard = G.FUNCS.can_discard
G.FUNCS.can_discard = function(e)
   chp_ref_can_discard(e)
   grey_out(e)
end

local chp_ref_can_use_consumeable = Card.can_use_consumeable
function Card:can_use_consumeable(...)
   if is_blocked() then return false end
   return chp_ref_can_use_consumeable(self, ...)
end

-- Backstop for anything that presses these directly
local function swallow(e)
   if not is_blocked() then return false end
   if e then e.disable_button = nil end
   return true
end

local chp_ref_play_cards_from_highlighted = G.FUNCS.play_cards_from_highlighted
G.FUNCS.play_cards_from_highlighted = function(e, ...)
   if swallow(e) then return end
   return chp_ref_play_cards_from_highlighted(e, ...)
end

local chp_ref_discard_cards_from_highlighted = G.FUNCS.discard_cards_from_highlighted
G.FUNCS.discard_cards_from_highlighted = function(e, ...)
   if swallow(e) then return end
   return chp_ref_discard_cards_from_highlighted(e, ...)
end

local chp_ref_use_card = G.FUNCS.use_card
G.FUNCS.use_card = function(e, ...)
   if e.config.ref_table.area == G.consumeables and swallow(e) then return end
   return chp_ref_use_card(e, ...)
end

local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)
   if S.owed > 0 and is_selecting_hand() and not select_held() then draw_owed() end
   -- Never leave input locked. If the unlock event gets lost nothing can be
   -- clicked, not even the pause menu.
   if S.lock_at and G.TIMERS.REAL - S.lock_at > 3 then unlock() end
   -- Save once the new cards are in, so stuck cards (and what they drew) survive
   -- a reload instead of rolling back to the round start
   if S.dirty and S.owed == 0 and S.pending == 0 and is_selecting_hand() then
      S.dirty = nil
      save_run()
      -- write now, not on the 30s timer
      G.FILE_HANDLER.force = true
   end
end

-- queued events get wiped on a new run or the main menu
local function reset()
   unlock()
   S.owed = 0
   S.draws_left = 0
   S.dirty = nil
end

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   reset()
   return chp_ref_start_run(self, args)
end

local chp_ref_main_menu = Game.main_menu
function Game:main_menu(change_context)
   reset()
   return chp_ref_main_menu(self, change_context)
end
