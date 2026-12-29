-- Challenges+ / Tetris
-- Tetris Deck: each hand has a random poker hand you have to play, and you see
-- the next one coming. Anything else scores 0 and the queue moves on anyway.
-- Rolls are similar to NES style over the whole blind: a hand already seen during blind
-- gets one re-roll, so it's still possible for duplicates but less likely.

CHP.TETRIS = {}
local T = CHP.TETRIS

-- Hands that can't come up before this ante
local MIN_ANTE = {['Four of a Kind'] = 2, ['Straight Flush'] = 3}

local function is_active() return CHP.is_custom_rule_active('chp_tetris_hands') end

local function current() return G.GAME.chp_tetris and G.GAME.chp_tetris.current end

-- Regular hands only, in G.handlist order
local function pool()
   -- ante 0 or lower (Hieroglyph etc.) uses the ante 1 pool
   local ante = math.max(G.GAME.round_resets.ante, 1)
   local list = {}
   for _, hand in ipairs(G.handlist) do
      if CHP.is_regular_hand(hand) and ante >= (MIN_ANTE[hand] or 1) then list[#list + 1] = hand end
   end
   return list
end

-- seen = hands already up this blind (current, next, played, skipped)
local function roll(seen)
   local list = pool()
   local hand = list[pseudorandom('chp_tetris', 1, #list)]
   if seen[hand] then hand = list[pseudorandom('chp_tetris', 1, #list)] end
   return hand
end

local function roll_next()
   local s = G.GAME.chp_tetris
   s.next = roll(s.seen)
   s.seen[s.next] = true
end

-- The next hand moves up. Its replacement waits until we know if this hand beat
-- the blind, unless now is set.
local function advance(now)
   local s = G.GAME.chp_tetris
   s.current, s.next = s.next, nil
   if now then roll_next() end
end

local function hand_name(hand) return localize(hand, 'poker_hands') end
-- Money tooltip lines. Colors go in here, a v_dictionary string with {C:} only
-- gives back its first chunk ("PLAY:", no hand name)
local function this_text(hand) return '{C:blue}' .. localize('chp_tetris_play') .. '{} [' .. hand_name(hand) .. ']' end
local function next_text(hand) return '{C:red}' .. localize('chp_tetris_next_label') .. '{} [' .. hand_name(hand) .. ']' end

T.popup = CHP.new_popup()

-- End of round and new run flashes are a bit shorter
local SHORT_FLASH = 2
local function flash(dur)
   T.popup.flash, T.popup.flash_dur, T.unlocked = G.TIMERS.REAL, dur, nil
end

-- PLAY in the Hands blue, NEXT in the Discards red, hand names lined up after.
-- Plain blue gets muddy on the green felt background, so I lightened it a bit.
local PLAY_BLUE = lighten(G.C.BLUE, 0.35)
-- After a sell, SKIP in orange under them, until a play or discard.
-- Hides when cards are picked, same as the sell tip.
local function hand_rows(s)
   local rows = {
      {name = localize('chp_tetris_play'), value = '[' .. hand_name(s.current) .. ']', colour = PLAY_BLUE},
      {name = localize('chp_tetris_next_label'), value = '[' .. hand_name(s.next) .. ']', colour = G.C.RED},
   }
   if s.skipped and (T.popup.flash or CHP.is_nothing_selected()) then
      rows[3] = {name = localize('chp_tetris_skip_label'), value = '[' .. hand_name(s.skipped) .. ']', colour = G.C.FILTER}
   end
   return rows
end

-- Once a run: tell them selling skips the hand, until they play or discard with
-- a Joker or consumable they could sell
local function should_sell_tip_show()
   if G.GAME.chp_tetris.sell_tip_done then return false end
   for _, joker in ipairs(G.jokers and G.jokers.cards or {}) do
      if not joker.ability.eternal then return true end
   end
   return G.consumeables and #G.consumeables.cards > 0 or false
end

local function set_sell_tip_done()
   if is_active() and G.GAME.chp_tetris and should_sell_tip_show() then G.GAME.chp_tetris.sell_tip_done = true end
end

T.challenge = SMODS.Challenge{
   key = 'tetris_deck',
   loc_txt = {name = 'Tetris Deck'},
   rules = {
      custom = {
         {id = 'chp_tetris_hands'},
         {id = 'chp_tetris_skip'},
         {id = 'chp_tetris_skip_2'},
         {id = 'chp_tetris_nes'},
         {id = 'chp_tetris_ante'},
         {id = 'chp_auto_level'},
         {id = 'chp_tetris_secret'},
         {id = 'chp_tetris_hand_size'},
      },
      modifiers = {
         {id = 'hand_size', value = 10},
      },
   },
   -- 2 Lovers are given in beginning to skip a bad hand, help create wild cards
   -- or slightly help player economy.Otherwise, user could get bad opening luck
   consumeables = {
      {id = 'c_lovers'},
      {id = 'c_lovers'},
   },
   restrictions = {
      banned_other = {
         {id = 'bl_mouth', type = 'blind'},
         {id = 'bl_needle', type = 'blind'},
      },
   },
   deck = {type = 'Challenge Deck'},
   -- Show this hand and the next for a bit at round start, and after a win
   -- while the deck gets put back
   calculate = function(self, context)
      if context.first_hand_drawn then
         flash()
      elseif context.end_of_round and not context.individual and not context.repetition
         and (not context.game_over or SMODS.saved) then -- Mr. Bones save counts as a win
         -- New blind, new seen list. Ante hasn't gone up yet after a boss,
         -- so a newly unlocked hand can't be the very next one.
         local s = G.GAME.chp_tetris
         s.seen, s.skipped = {[s.current] = true}, nil
         if not s.next then roll_next() end
         flash(SHORT_FLASH)
         -- boss beaten: name any hand the next ante adds to the pool
         if context.beat_boss then
            local ante = G.GAME.round_resets.ante + 1
            for _, hand in ipairs(G.handlist) do
               if MIN_ANTE[hand] == ante then
                  T.unlocked = T.unlocked or {}
                  T.unlocked[#T.unlocked + 1] = hand
               end
            end
         end
      end
   end,
}

-- The required hand, or any secret hand. The warning's own line is left blank,
-- the popup puts the colored PLAY/NEXT rows there.
CHP.add_zero_check(function(hand)
   if is_active() and current() and hand ~= current() and CHP.is_regular_hand(hand) then
      return ' '
   end
end)

local chp_ref_evaluate_play = G.FUNCS.evaluate_play
G.FUNCS.evaluate_play = function(e)
   if not is_active() or not G.GAME.chp_tetris then return chp_ref_evaluate_play(e) end
   set_sell_tip_done()
   G.GAME.chp_tetris.skipped = nil
   local ret = chp_ref_evaluate_play(e)
   -- after, or the debuff check in there would see the next hand
   advance()
   return ret
end

local chp_ref_discard = G.FUNCS.discard_cards_from_highlighted
G.FUNCS.discard_cards_from_highlighted = function(...)
   set_sell_tip_done()
   if is_active() and G.GAME.chp_tetris then G.GAME.chp_tetris.skipped = nil end
   return chp_ref_discard(...)
end

-- Selling anything mid round skips to the next hand, so the player can
-- choose to give up a different resource instead of a hand
local chp_ref_sell_card = Card.sell_card
function Card:sell_card(...)
   if is_active() and G.GAME.chp_tetris and G.STATE == G.STATES.SELECTING_HAND
      and (self.area == G.jokers or self.area == G.consumeables) then
      set_sell_tip_done()
      G.GAME.chp_tetris.skipped = current()
      advance(true)
      flash()
      -- redo the won't-score warning for the new hand
      G.hand:parse_highlighted()
   end
   return chp_ref_sell_card(self, ...)
end

-- PLAY/NEXT on the flash, with nothing picked, and in the blank line of our
-- won't-score warning
local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)

   local s = is_active() and G.GAME.chp_tetris
   -- blind not beaten: roll the next hand once we're back to picking cards
   if s and not s.next and self.STATE == self.STATES.SELECTING_HAND then roll_next() end

   local lines, names, y, colours, layout = nil, nil, nil, {}, nil
   if s and G.play and s.current and s.next then
      local sell_tip = should_sell_tip_show() and not T.unlocked and CHP.is_nothing_selected()
      if sell_tip then
         lines, y, layout = {localize('chp_tetris_sell_tip'), localize('chp_tetris_sell_tip_2'), localize('chp_tetris_sell_tip_3')}, CHP.POPUP_Y.second, 'sell_tip'
      elseif T.popup:flashing(G.boss_throw_hand) then
         names, y = hand_rows(s), CHP.POPUP_Y.second
         for _, hand in ipairs(T.unlocked or {}) do
            lines = lines or {}
            lines[#lines + 1] = localize{type = 'variable', key = 'chp_tetris_unlocked', vars = {hand_name(hand)}}
            colours[#lines] = G.C.FILTER
         end
      elseif CHP.is_nothing_selected() or (self.STATE == self.STATES.SELECTING_HAND and CHP.own_warning()) then
         names, y = hand_rows(s), CHP.POPUP_Y.second
      end
      -- hand names change width, so a new pair gets a new box
      if names then layout = s.current .. '#' .. s.next end
   end
   T.popup:show((lines or names) and {lines = lines, names = names, y = y, colours = colours,
      layout = layout, left = true, name_scale = 0.6, names_right = true})
end

-- Hovering the money: this hand and the next, same text as the popup
CHP.add_money_box_tooltip(function()
   local s = is_active() and G.GAME.chp_tetris
   if not (s and s.current) then return end
   return {text = {this_text(s.current), s.next and next_text(s.next) or nil}}
end)

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   T.unlocked = nil
   local ret = chp_ref_start_run(self, args)
   -- a loaded run already has its queue
   if is_active() and not G.GAME.chp_tetris then
      local s = {seen = {}}
      G.GAME.chp_tetris = s
      s.current = roll(s.seen)
      s.seen[s.current] = true
      roll_next()
      -- new run: show the first two hands, like a loaded save does
      T.popup.flash_load, T.popup.flash_dur = true, SHORT_FLASH
   end
   return ret
end
