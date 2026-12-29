-- Challenges+ / SellForZero
-- Right click anywhere before round 1 to make a challenge's starting Jokers and
-- consumables sell for $0 (or back). Text in the middle says so once you've
-- beaten the challenge at this stake.

local S = {}

local chp_ref_set_cost = Card.set_cost
function Card:set_cost()
   chp_ref_set_cost(self)
   if self.ability.chp_sell_zero then
      self.sell_cost = 0
      self.sell_cost_label = 0
   end
end

-- Eternals can't be sold anyway, so they're left out unless all is set
local function starting_cards(all)
   local list = {}
   if not (G.jokers and G.consumeables and G.GAME.challenge and G.GAME.round == 0) then return list end
   for _, area in ipairs({G.jokers, G.consumeables}) do
      for _, card in ipairs(area.cards) do
         if card.ability.chp_start and (all or not card.ability.eternal) then list[#list + 1] = card end
      end
   end
   return list
end

-- Yellow $ pop under the card, same as vanilla money pops.
-- Only the first one shakes the screen and plays the sound.
local function pop_cost(cards)
   for i, card in ipairs(cards) do
      card_eval_status_text(card, 'extra', nil, nil, nil, {
         message = localize('$') .. card.sell_cost, colour = G.C.MONEY,
         instant = true, sound = 'coin3', volume = i == 1 and 1 or 0, no_juice = i > 1,
      })
      if i > 1 then card:juice_up(0.6, 0.1) end
   end
end

local function set_sellable_for_zero(cards, zero)
   for _, card in ipairs(cards) do
      card.ability.chp_sell_zero = zero or nil
      card:set_cost()
   end
end

-- Queued after StakeRules' event, so bonus/removed Jokers are already sorted out
local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   local is_new_run = not (args and args.savetext)
   local ret = chp_ref_start_run(self, args)
   if is_new_run and G.GAME.challenge then
      G.E_MANAGER:add_event(Event({
         trigger = 'immediate',
         func = function()
            for _, area in ipairs({G.jokers, G.consumeables}) do
               for _, card in ipairs(area.cards) do card.ability.chp_start = true end
            end
            -- Text only shows once you've beaten this stake (or right clicked)
            G.GAME.chp_sell_zero_text = CHP.get_best_stake(G.GAME.challenge) >= (G.GAME.stake or 1) or nil
            return true
         end
      }))
   end
   return ret
end

-- Put sell values back when the first round starts
local chp_ref_new_round = new_round
function new_round()
   local cards = starting_cards(true)
   local zeroed = {}
   for _, card in ipairs(cards) do
      if card.ability.chp_sell_zero then zeroed[#zeroed + 1] = card end
   end
   set_sellable_for_zero(cards, false)
   for _, card in ipairs(cards) do card.ability.chp_start = nil end
   -- Left at $0 without selling, so show the price coming back
   pop_cost(zeroed)
   chp_ref_new_round()
end

local function can_toggle()
   return G.STAGE == G.STAGES.RUN and G.STATE == G.STATES.BLIND_SELECT
      and not G.SETTINGS.paused and not G.OVERLAY_MENU and starting_cards()[1] ~= nil
end

local chp_ref_queue_R = Controller.queue_R_cursor_press
function Controller:queue_R_cursor_press(x, y)
   if not self.locks.frame and can_toggle() then
      local cards = starting_cards()
      set_sellable_for_zero(cards, not cards[1].ability.chp_sell_zero)
      G.GAME.chp_sell_zero_text = true
      play_sound('coin2')
      pop_cost(cards)
      return
   end
   return chp_ref_queue_R(self, x, y)
end

-- Notice text, styled like the boss "Hand will not score" warning. Waits for
-- our deck popups and vanilla's play area text to go first.
local function remove_text()
   if S.text then S.text:remove() end
   S.text, S.zero = nil, nil
end

local function line(text, scale)
   return {n = G.UIT.R, config = {align = 'cm'}, nodes = {
      {n = G.UIT.O, config = {object = DynaText({scale = scale, string = text, maxw = 12, colours = {G.C.WHITE},
         float = true, shadow = true, silent = true, pop_in = 0, pop_in_rate = 6})}},
   }}
end

local chp_ref_update = Game.update
function Game:update(dt)
   chp_ref_update(self, dt)
   local blocked = CHP.is_popup_visible() or CHP.is_play_area_busy() or G.deck_preview
   local cards = G.GAME.chp_sell_zero_text and can_toggle() and not blocked and starting_cards() or {}
   if not cards[1] then
      if S.text then remove_text() end
      return
   end
   local zero = cards[1].ability.chp_sell_zero and true or false
   -- Jokers, consumables, or both
   local jokers, consumables
   for _, card in ipairs(cards) do
      if card.area == G.jokers then jokers = true else consumables = true end
   end
   local what = jokers and consumables and 'items' or jokers and 'jokers' or 'consumables'
   if S.text and (S.text.REMOVED or S.zero ~= zero or S.what ~= what) then remove_text() end
   if not S.text then
      S.zero, S.what = zero, what
      S.text = UIBox{
         definition = {n = G.UIT.ROOT, config = {align = 'cm', colour = G.C.CLEAR, padding = 0.2}, nodes = {
            line(localize('chp_sell_zero_' .. what), 0.5),
            line(localize(zero and 'chp_sell_zero_revert' or 'chp_sell_zero_set'), 0.4),
         }},
         config = {align = 'cm', offset = {x = 0, y = -1}, major = G.play},
      }
      S.text.attention_text = true
      S.text.states.collide.can = false
   end
end
