-- Challenges+ / Naneinf
-- Start with Perkeo on a deck you pick (deck picker at the bottom). Ante 8 doesn't
-- win, only a naneinf score triggers a win instantly. Keyed off the chp_win_naneinf modifier.

CHP.NANEINF = SMODS.Challenge{
   key = 'naneinf',
   loc_txt = {name = 'Naneinf'},
   jokers = {
      {id = 'j_perkeo'},
   },
   rules = {
      custom = {
         {id = 'chp_win_naneinf'},
         {id = 'chp_win_naneinf_ante8'},
      },
   },
   deck = {type = 'Ghost Deck'},
}

-- Show the picked deck in the Deck tab
local chp_ref_challenge_description_tab = G.UIDEF.challenge_description_tab
function G.UIDEF.challenge_description_tab(args)
   if G.CHALLENGES[args._id] == CHP.NANEINF then CHP.naneinf_apply_deck() end
   return chp_ref_challenge_description_tab(args)
end

-- Talisman keeps counting past the normal limit (1.8e308), so anything over it counts too
local LIMIT = 1.7976931348623157e308
local function is_naneinf(n)
   return n ~= n or n > LIMIT or n < -LIMIT
end

-- No Ante 8 win (the win_ante stuff is in Shared.lua)
CHP.NO_ANTE8_WIN.chp_win_naneinf = true

local function naneinf_hand()
   return CHP.is_custom_rule_active('chp_win_naneinf') and G.GAME.blind and is_naneinf(G.GAME.chips)
end

-- NaN never beats the blind (the round runs out of hands and you lose), and
-- inf only wins the round, so we simulate the run win ourselves.
-- End the round now; end_round below does the rest.
-- In Ante 39, A NaN/inf blind can't be beaten at all, so that one wins on the spot.
local chp_ref_update_hand_played = Game.update_hand_played
function Game:update_hand_played(dt)
   if naneinf_hand() then
      if not (G.GAME.blind.chips < math.huge) then
         -- the blind is NaN too and can't be beaten, win on the spot
         if not G.GAME.won then
            G.GAME.won = true
            G.GAME.win_notified = true
            G.GAME.round_scores.hand.amt = math.huge
            win_game()
         end
      elseif G.GAME.current_round.hands_left > 0 then
         G.GAME.chp_naneinf_hands_left = G.GAME.current_round.hands_left
         G.GAME.current_round.hands_left = 0
      end
   end
   return chp_ref_update_hand_played(self, dt)
end

-- end_round and evaluate_round both compare chips to the blind, so swap in a
-- number that beats it. Best Hand shows naneinf (math.huge prints that way).
local chp_ref_end_round = end_round
function end_round()
   local naneinf = naneinf_hand()
   if naneinf then
      G.GAME.chips = G.GAME.blind.chips or 0
      if G.GAME.chp_naneinf_hands_left then
         G.GAME.current_round.hands_left = G.GAME.chp_naneinf_hands_left
         G.GAME.chp_naneinf_hands_left = nil
      end
      G.GAME.round_scores.hand.amt = math.huge
   end
   chp_ref_end_round()
   if naneinf then CHP.win_on_round_eval() end
end

-- Fixes vanilla nil crash when loading an Ante 39+ save (NaN blind)
local chp_ref_blind_load = Blind.load
function Blind:load(blindTable)
   local ret = chp_ref_blind_load(self, blindTable)
   if self.chips == nil and type(self.chip_text) == 'string' and self.chip_text:find('nan') then
      self.chips = 0/0
   end
   return ret
end

-- Per deck wins. The row check still uses the normal challenge win.
local chp_ref_win_game = win_game
function win_game()
   chp_ref_win_game()
   if CHP.is_custom_rule_active('chp_win_naneinf') and G.GAME.selected_back_key then
      CHP.record_win(G.GAME.selected_back_key.key, G.GAME.stake or 1, 'naneinf_wins')
   end
end

-- Deck name reads "Plasma Deck (Naneinf)" in the run's deck view and the
-- Continue tab. loc_name isn't saved, so it's redone each time.
local function tag_deck_name(back)
   back.loc_name = back.loc_name .. ' (' .. localize(CHP.NANEINF.id, 'challenge_names') .. ')'
   back.chp_name, back.chp_name_center = back.loc_name, back.effect.center
end

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   local ret = chp_ref_start_run(self, args)
   if G.GAME.challenge == CHP.NANEINF.id then tag_deck_name(G.GAME.selected_back) end
   return ret
end

-- Newer Steamodded doesn't use loc_name here, it looks the deck's name up again
local chp_ref_get_name = Back.get_name
function Back:get_name()
   if self.chp_name and self.chp_name_center == self.effect.center then return self.chp_name end
   return chp_ref_get_name(self)
end

local chp_ref_run_setup_option = G.UIDEF.run_setup_option
function G.UIDEF.run_setup_option(type)
   local ret = chp_ref_run_setup_option(type)
   if type == 'Continue' and G.SAVED_GAME and G.SAVED_GAME.GAME.challenge == CHP.NANEINF.id then
      tag_deck_name(G.GAME.viewed_back)
   end
   return ret
end

-- Deck picker: Play on Naneinf opens this first. Click a deck to start.
-- Green Check = beaten Naneinf with that deck on the picked stake or higher.

-- Hardcoded so modded decks stay out, but could change later.
local DECKS = {
   'b_red', 'b_blue', 'b_yellow', 'b_green',
   'b_black', 'b_magic', 'b_nebula', 'b_ghost',
   'b_abandoned', 'b_checkered', 'b_zodiac', 'b_painted',
   'b_anaglyph', 'b_plasma', 'b_erratic', 'b_challenge',
}

-- k = challenge index
local menu = {}

function CHP.naneinf_deck()
   local key = CHP.bucket('naneinf').deck
   return G.P_CENTERS[key] and key or 'b_ghost'
end

-- Point the challenge at the picked deck (Deck tab, start_run)
function CHP.naneinf_apply_deck()
   CHP.NANEINF.deck.type = G.P_CENTERS[CHP.naneinf_deck()].name
end

local function deck_best(key)
   return CHP.stake_index(CHP.bucket('naneinf_wins')[key]) or 0
end

function CHP.open_naneinf_select(k)
   menu.k = k
   local stake = CHP.get_selected_stake()

   local rows = {}
   for r = 0, 3 do
      local cells = {}
      for c = 1, 4 do
         local key = DECKS[r * 4 + c]
         cells[#cells + 1] = UIBox_button{button = 'chp_naneinf_pick', id = key,
            label = {localize{type = 'name_text', set = 'Back', key = key}},
            col = true, minw = 2.6, minh = 0.6, scale = 0.4}
         cells[#cells + 1] = (CHP.check_box(deck_best(key) >= stake))
      end
      rows[#rows + 1] = {n = G.UIT.R, config = {align = 'cm', padding = 0.05}, nodes = cells}
   end

   G.FUNCS.overlay_menu{definition = create_UIBox_generic_options{back_func = 'chp_naneinf_back', contents = {
      {n = G.UIT.C, config = {align = 'cm', padding = 0.1}, nodes = {
         {n = G.UIT.R, config = {align = 'cm', padding = 0.1}, nodes = {
            {n = G.UIT.T, config = {text = 'Select Deck (', scale = 0.6, colour = G.C.WHITE, shadow = true}},
            {n = G.UIT.O, config = {object = get_stake_sprite(stake, 0.5), can_collide = false}},
            {n = G.UIT.T, config = {text = 'Stake)', scale = 0.6, colour = G.C.WHITE, shadow = true}},
         }},
         {n = G.UIT.R, config = {align = 'cm', padding = 0.1, r = 0.1, colour = G.C.BLACK}, nodes = {
            {n = G.UIT.C, config = {align = 'cm'}, nodes = rows},
         }},
      }},
   }}}
end

-- Play opens the deck picker first
local chp_ref_start_challenge_run = G.FUNCS.start_challenge_run
G.FUNCS.start_challenge_run = function(e)
   if G.CHALLENGES[e.config.id] == CHP.NANEINF and not e.config.chp_deck_picked then
      return CHP.open_naneinf_select(e.config.id)
   end
   return chp_ref_start_challenge_run(e)
end

-- Clicking a deck starts the run with it (and remembers it for the description)
G.FUNCS.chp_naneinf_pick = function(e)
   CHP.bucket('naneinf').deck = e.config.id
   CHP.save_config()
   CHP.naneinf_apply_deck()
   G.FUNCS.start_challenge_run{config = {id = menu.k, chp_deck_picked = true}}
end

-- Back to the challenge list with Naneinf selected (UI_JumpBackToCurrentCDeck.lua)
G.FUNCS.chp_naneinf_back = function(e)
   CHP.open_challenge_list_at(CHP.NANEINF.id, false)
end
