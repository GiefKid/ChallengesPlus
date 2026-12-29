-- Challenges+ / Poverty (internal key poverty_deck)
-- Poverty Deck: start at -$300 with an Eternal Negative Credit Card and Vagabond.
-- Debt grows 25% every Boss and interest is always paid at max. Win by beating
-- an Ante 8+ Boss while not in debt.

CHP.POVERTY = {}
local P = CHP.POVERTY

local DEBT_PCT = 0.25
local CREDIT_LIMIT = 1000
local HERMIT_DOLLARS = 20
local WIN_ANTE = 8
-- What a rolled Economy Tag turns into (Handy/Garbage only from Ante 2, like vanilla)
local MONEY_TAGS = {'tag_investment', 'tag_skip', 'tag_handy', 'tag_garbage'}

local function is_active() return CHP.is_custom_rule_active('chp_poverty') end

-- Credit Card interest on this much debt, rounded down
local function interest(dollars)
   return math.floor(-dollars * DEBT_PCT)
end

-- Rental Joker fees this round that haven't come off G.GAME.dollars yet
local rent_pending = 0

P.challenge = SMODS.Challenge{
   key = 'poverty_deck',
   loc_txt = {name = 'Poverty Deck'},
   rules = {
      custom = {
         {id = 'chp_poverty'},
         {id = 'chp_poverty_win'},
         {id = 'chp_poverty_no_win'},
         {id = 'chp_poverty_credit'},
         {id = 'chp_poverty_hermit'},
         {id = 'chp_poverty_interest'},
      },
      modifiers = {
         {id = 'dollars', value = -300},
      },
   },
   jokers = {
      {id = 'j_credit_card', edition = 'negative', eternal = true},
      {id = 'j_vagabond', eternal = true},
   },
   consumeables = {
      {id = 'c_devil'},
      {id = 'c_devil'},
   },
   restrictions = {
      banned_cards = {
         {id = 'j_bull'},
         {id = 'j_bootstraps'},
         {id = 'c_wraith'},
      },
      -- shown as banned, but really it's swapped for a money tag (get_next_tag_key)
      banned_tags = {
         {id = 'tag_economy'},
      },
      banned_other = {
         {id = 'bl_ox', type = 'blind'},
      },
   },
   deck = {type = 'Challenge Deck'},

   -- Boss beaten: the win check, then 25% debt interest. Rental Joker fees
   -- haven't come off yet, so they're counted first. The -$ pops up on the Credit Card.
   calculate = function(self, context)
      if not (context.end_of_round and not context.individual and not context.repetition) then return end
      local rent = rent_pending
      rent_pending = 0
      if context.game_over or not context.beat_boss then return end
      -- wait for the round eval so all the round's money is in
      if G.GAME.round_resets.ante >= WIN_ANTE then
         CHP.win_on_round_eval(function() return G.GAME.dollars >= 0 end)
      end
      local dollars = G.GAME.dollars + (G.GAME.dollar_buffer or 0) - rent
      if dollars >= 0 then return end
      local amount = interest(dollars)
      if amount <= 0 then return end
      local card
      for _, j in ipairs(G.jokers.cards) do
         if j.ability.name == 'Credit Card' then card = j break end
      end
      return {dollars = -amount, message_card = card}
   end,
}

local chp_ref_calculate_rental = Card.calculate_rental
function Card:calculate_rental()
   if is_active() and self.ability.rental then
      rent_pending = rent_pending + G.GAME.rental_rate
   end
   return chp_ref_calculate_rental(self)
end

-- To make sure interest always maxes out, I temporarily set user money to $100,
-- cash-out screen calculates interest, then revert users money (nothing changes in UI).
-- $100 is Money Tree's cap, but interest matches whatever voucher the user owns
local chp_ref_evaluate_round = G.FUNCS.evaluate_round
G.FUNCS.evaluate_round = function(...)
   if not is_active() then return chp_ref_evaluate_round(...) end
   local real = G.GAME.dollars
   G.GAME.dollars = 100
   chp_ref_evaluate_round(...)
   G.GAME.dollars = real
end

local chp_ref_get_next_tag_key = get_next_tag_key
function get_next_tag_key(append)
   local key = chp_ref_get_next_tag_key(append)
   if key ~= 'tag_economy' or not is_active() or G.FORCE_TAG then return key end
   local pool = {}
   for _, k in ipairs(MONEY_TAGS) do
      local tag = G.P_TAGS[k]
      if tag and not G.GAME.banned_keys[k]
         and (not tag.min_ante or G.GAME.round_resets.ante >= tag.min_ante) then
         pool[#pool + 1] = k
      end
   end
   if not pool[1] then return key end
   return pseudorandom_element(pool, pseudoseed('chp_poverty_tag' .. (append or '')))
end

-- Credit Card goes down to -$1000 instead of -$20
local chp_ref_set_ability = Card.set_ability
function Card:set_ability(center, initial, delay_sprites)
   local ret = chp_ref_set_ability(self, center, initial, delay_sprites)
   if is_active() and self.ability.name == 'Credit Card' then
      self.ability.extra = CREDIT_LIMIT
   end
   return ret
end

-- The Hermit: Gives a flat $20, since in debt it would always give $0.
local chp_ref_use_consumeable = Card.use_consumeable
function Card:use_consumeable(area, copier)
   if not (is_active() and self.ability.name == 'The Hermit' and not self.debuff) then
      return chp_ref_use_consumeable(self, area, copier)
   end
   stop_use()
   if not copier then set_consumeable_usage(self) end
   local used_tarot = copier or self
   G.E_MANAGER:add_event(Event({trigger = 'after', delay = 0.4, func = function()
      play_sound('timpani')
      used_tarot:juice_up(0.3, 0.5)
      ease_dollars(HERMIT_DOLLARS, true)
      return true end }))
   delay(0.6)
end

SMODS.Consumable:take_ownership('hermit', {
   loc_vars = function(self, info_queue, card)
      if is_active() then
         return {key = 'c_hermit_chp_poverty', vars = {HERMIT_DOLLARS}}
      end
      -- no card when it's shown as an info tooltip
      return {vars = {card and card.ability.extra or self.config.extra}}
   end,
}, true)

-- Which challenge the challenge list is showing, so the preview's Credit Card
-- gets the American Credit Card text too (otherwise it shows vanilla text)
local previewing
local chp_ref_challenge_description = G.UIDEF.challenge_description
function G.UIDEF.challenge_description(_id, daily, is_row)
   local challenge = G.CHALLENGES[_id]
   previewing = challenge and challenge.id
   return chp_ref_challenge_description(_id, daily, is_row)
end

local function is_previewing()
   return previewing == P.challenge.id and G.OVERLAY_MENU and not G.OVERLAY_MENU.REMOVED
      and G.OVERLAY_MENU:get_UIE_by_ID('challenge_area')
end

-- "American Credit Card", -$1000, only in Poverty Deck or its preview
SMODS.Joker:take_ownership('credit_card', {
   loc_vars = function(self, info_queue, card)
      if is_active() or is_previewing() then
         return {key = 'j_credit_card_chp_poverty', vars = {CREDIT_LIMIT}}
      end
      return {vars = {card and card.ability.extra or self.config.extra}}
   end,
}, true)

-- Short localize for the debt lines
local function loc(key, vars) return localize{type = 'variable', key = key, vars = vars or {}} end

-- Debt after the next Boss's interest, or the win goal once out of debt
local function debt_lines()
   if G.GAME.dollars < 0 then
      local total = -G.GAME.dollars + interest(G.GAME.dollars)
      return {loc('chp_poverty_tooltip'),
         '{C:red}' .. loc('chp_poverty_tooltip_amount', {total}) .. '{}' .. loc('chp_poverty_tooltip_when')}
   end
   local win = G.GAME.round_resets.ante > WIN_ANTE and loc('chp_poverty_tooltip_win_next')
      or loc('chp_poverty_tooltip_win_ante', {WIN_ANTE})
   return {loc('chp_poverty_tooltip_paid'), win}
end

CHP.add_money_box_tooltip(function()
   if is_active() then return {text = debt_lines()} end
end)

-- No Ante 8 win (the win_ante function is in Shared.lua)
CHP.NO_ANTE8_WIN.chp_poverty = true

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   local ret = chp_ref_start_run(self, args)
   -- Economy Tag stays in the pool so its rolls can be swapped
   if is_active() then G.GAME.banned_keys.tag_economy = nil end
   return ret
end
