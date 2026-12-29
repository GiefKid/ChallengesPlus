-- Challenges+ / Shared
-- Helpers the challenge files use. Loaded first.
-- Saved stake chip / best win per challenge is in ChallengeSaveData.lua.

---------- Basics ----------

-- Is this custom rule on in the current run? flag = the rule's id, like 'chp_cycle_hands'.
-- Returns the rule's value if it has one, which counts as true.
function CHP.is_custom_rule_active(flag)
   return G.STAGE == G.STAGES.RUN and G.GAME.modifiers[flag]
end

-- True for the 9 regular hands, false for the
-- secret ones (Five of a Kind, Flush House, Flush Five)
function CHP.is_regular_hand(hand)
   local def = SMODS.PokerHands[hand]
   return def and def.visible ~= false
end

-- True if any of these cards is face down. Cycle and Unique pass the selected
-- cards, so hints aren't accidentally given out (vanilla shows ???? there too).
function CHP.is_face_down(cards)
   for _, card in ipairs(cards) do
      if card.facing == 'back' then return true end
   end
   return false
end

-- This boss is up and not disabled (Chicot, Luchador)
function CHP.is_boss_active(name)
   return G.GAME.blind.name == name and not G.GAME.blind.disabled
end

-- What got played and if it scores. Call it before evaluate_play uses the hand up.
function CHP.played_hand()
   local text, _, poker_hands = G.FUNCS.get_poker_hand_info(G.play.cards)
   return text, text ~= 'NULL' and not G.GAME.blind:debuff_hand(G.play.cards, poker_hands, text, true)
end

---------- Challenge setup ----------

-- Blind size: chp_score_mult is a flat X, chp_score_x_ante is X the Ante.
-- Hooked here so Precision's carry (added later) doesn't get multiplied.
local chp_ref_get_blind_amount = get_blind_amount
function get_blind_amount(ante)
   local amount = chp_ref_get_blind_amount(ante)
   local mods = G.GAME.modifiers
   if mods.chp_score_mult then amount = math.floor(amount * mods.chp_score_mult) end
   if mods.chp_score_x_ante and ante > 1 then amount = math.floor(amount * ante) end
   if mods.chp_score_x_ante_squared and ante > 1 then amount = math.floor(amount * ante ^ 2) end
   return amount
end

-- Enhanced decks (Wild Ride, Magician, Steel, Gold)

-- Full 52 card deck, every card with this enhancement
function CHP.full_enhanced_deck(enhancement)
   local cards = {}
   for _, s in ipairs({'S', 'H', 'D', 'C'}) do
      for _, r in ipairs({'2', '3', '4', '5', '6', '7', '8', '9', 'T', 'J', 'Q', 'K', 'A'}) do
         cards[#cards + 1] = {s = s, r = r, e = enhancement}
      end
   end
   return cards
end

-- Banned on every enhanced deck, plus extra:
-- Driver's License (free X3),
-- Vampire (grows too easily and mass-removes enhancements)
function CHP.enhanced_deck_bans(extra)
   local out = {{id = 'j_drivers_license'}, {id = 'j_vampire'}}
   for _, v in ipairs(extra or {}) do out[#out + 1] = v end
   return out
end

-- Jokers that always come Perishable while a challenge is running (any stake,
-- any source). CHP.ALWAYS_PERISH[flag] = {j_key = true, ...}
CHP.ALWAYS_PERISH = {}
local chp_ref_create_card = create_card
function create_card(...)
   local card = chp_ref_create_card(...)
   if card and G.STAGE == G.STAGES.RUN then
      for flag, keys in pairs(CHP.ALWAYS_PERISH) do
         if G.GAME.modifiers[flag] and keys[card.config.center.key] then
            card:set_eternal(false)
            card:set_perishable(true)
         end
      end
   end
   return card
end

---------- Blinds and winning ----------

-- Rebuild one blind on the blind select screen, same as vanilla's Boss reroll.
-- no_slide = build it where the old one was instead of sliding it in. (Precision Deck uses this version)
function CHP.rebuild_blind(slot, no_slide)
   local key = string.lower(slot)
   local old = G.blind_select_opts[key]
   local par = old.parent
   local x, y = no_slide and old.T.x or par.T.x, no_slide and old.T.y or 0
   old:remove()
   local box = UIBox{
      T = {x, y, 0, 0},
      definition = {n = G.UIT.ROOT, config = {align = 'cm', colour = G.C.CLEAR}, nodes = {
         UIBox_dyn_container({create_UIBox_blind_choice(slot)}, false, get_blind_main_colour(slot),
            slot == 'Boss' and mix_colours(G.C.BLACK, get_blind_main_colour(slot), 0.8) or nil),
      }},
      config = {align = 'bmi', offset = {x = 0, y = G.ROOM.T.y + 9}, major = par, xy_bond = 'Weak'},
   }
   G.blind_select_opts[key] = box
   par.config.object = box
   box:recalculate()
   box.parent = par
   box.alignment.offset.y = 0
end

-- Win once the round eval screen is up, same as vanilla's ante 8 win.
-- Used by Poverty Deck and Naneinf Deck for custom win conditions.
-- check (optional) is asked again at that point.
-- Return true = delete event, return nothing to keep event queued on next frame.
function CHP.win_on_round_eval(check)
   G.E_MANAGER:add_event(Event({
      trigger = 'immediate',
      blocking = false,
      blockable = false,
      func = function()
         -- Not on cash out yet, check again next frame
         if G.STATE ~= G.STATES.ROUND_EVAL then return end
         -- Already won, or the win condition failed
         if G.GAME.won then return true end
         if check and not check() then return true end
         -- Win
         G.GAME.won = true
         if not G.GAME.win_notified then
            G.GAME.win_notified = true
            win_game()
         end
         return true
      end,
   }))
end

---------- No Ante 8 win ----------

-- Rule ids that turn off the Ante 8 win (Poverty, Naneinf). win_ante = 99 turns
-- it off, but win_ante also sets the Showdown boss cadence (ante % win_ante), so
-- put that back to every 8 antes.
CHP.NO_ANTE8_WIN = {}
local MAX_ANTE = 99
local SHOWDOWN_ANTE = 8

local function is_ante8_win_disabled()
   for flag in pairs(CHP.NO_ANTE8_WIN) do
      if G.GAME.modifiers[flag] then return true end
   end
end

-- SMODS picks the boss through this
local chp_ref_is_showdown_ante = SMODS.is_showdown_ante
function SMODS.is_showdown_ante()
   if is_ante8_win_disabled() then
      local ante = G.GAME.round_resets.ante
      return ante % SHOWDOWN_ANTE == 0 and ante > 0
   end
   return chp_ref_is_showdown_ante()
end

-- Reroll Boss still goes through vanilla's get_new_boss
local chp_ref_get_new_boss = get_new_boss
function get_new_boss()
   if not is_ante8_win_disabled() then return chp_ref_get_new_boss() end
   G.GAME.win_ante = SHOWDOWN_ANTE
   local ret = chp_ref_get_new_boss()
   G.GAME.win_ante = MAX_ANTE
   return ret
end

local chp_ref_start_run_ante8 = Game.start_run
function Game:start_run(args)
   local ret = chp_ref_start_run_ante8(self, args)
   if is_ante8_win_disabled() then G.GAME.win_ante = MAX_ANTE end
   return ret
end

---------- Money box tooltip ----------

-- Hovering the money box in the HUD shows a tooltip. A challenge adds a function that
-- returns the tooltip table (on_demand_tooltip style), or nil when it's not running.
CHP.money_box_tooltips = {}
function CHP.add_money_box_tooltip(f) CHP.money_box_tooltips[#CHP.money_box_tooltips + 1] = f end

-- The HUD is rebuilt every run, so hook the money box up each time:
-- run our func on it every frame and let it be hovered
local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   local ret = chp_ref_start_run(self, args)
   local box = G.HUD:get_UIE_by_ID('dollar_text_UI').parent
   box.config.func = 'chp_money_box_tooltip'
   box.states.collide.can = true
   return ret
end

-- Every frame on the money box: show the first challenge tooltip that isn't nil
function G.FUNCS.chp_money_box_tooltip(e)
   local tip
   for _, f in ipairs(CHP.money_box_tooltips) do
      tip = f()
      if tip then break end
   end
   if tip then
      e.config.on_demand_tooltip = tip
      -- off to the right, centered runs off the left edge
      local pop = e.children.h_popup
      if pop then pop:set_alignment({major = e, type = 'cr', offset = {x = 0.1, y = 0}}) end
   elseif e.config.on_demand_tooltip then
      -- clear h_popup too or the old one can get stuck on screen
      e.config.on_demand_tooltip = nil
      e.config.h_popup = nil
   end
end
