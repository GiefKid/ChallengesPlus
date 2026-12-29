-- Challenges+ / ChallengeList
-- Challenge list: our order, stake chip + check on each row, start run on the
-- chosen stake, record wins.

-- Challenge list order: vanilla, ours, then other mods'
local chp_ref_challenge_list = G.UIDEF.challenge_list
function G.UIDEF.challenge_list(...)
   local groups = {{}, {}, {}}
   for _, c in ipairs(G.CHALLENGES) do
      local g = 3
      if not c.mod then g = 1
      elseif c.mod == CHP.mod or CHP.LIST_RANK[c.id] then g = 2 end
      table.insert(groups[g], c)
   end
   local pos = {}
   for i, c in ipairs(groups[2]) do pos[c] = i end
   table.sort(groups[2], function(a, b)
      local ra, rb = CHP.LIST_RANK[a.id] or 1000 + pos[a], CHP.LIST_RANK[b.id] or 1000 + pos[b]
      return ra < rb
   end)
   local i = 0
   for _, list in ipairs(groups) do
      for _, c in ipairs(list) do
         i = i + 1
         G.CHALLENGES[i] = c
      end
   end
   return chp_ref_challenge_list(...)
end

-- Every challenge is unlocked, no 5 deck wins or beating earlier ones needed
function SMODS.challenge_is_unlocked(challenge, k)
   return true
end

-- Vanilla hides the whole Challenges tab until you've won with 5 decks. Open
-- it anyway. Nothing gets saved to the profile.
local chp_ref_challenges = G.UIDEF.challenges
function G.UIDEF.challenges(...)
   local profile = G.PROFILES[G.SETTINGS.profile]
   local res
   if profile.challenges_unlocked or profile.all_unlocked then
      res = chp_ref_challenges(...)
   else
      profile.challenges_unlocked = 0
      res = chp_ref_challenges(...)
      profile.challenges_unlocked = nil
   end
   CHP.add_info_button(res)
   return res
end

-- Round "i" button after the Challenges+ title, opens our Mods menu page
local function find_title_row(node)
   for _, child in ipairs(node.nodes or {}) do
      if child.n == G.UIT.T and child.config.text == localize('k_challenge_mode') then return node end
      local found = find_title_row(child)
      if found then return found end
   end
end

function CHP.add_info_button(t)
   local row = find_title_row(t)
   if not row then return end
   local size = 0.4
   -- spacer on the left keeps the title centered
   table.insert(row.nodes, 1, {n = G.UIT.C, config = {minw = size, minh = size}})
   row.nodes[#row.nodes + 1] = {n = G.UIT.C, config = {align = 'cm', minw = size, minh = size, r = size / 2,
      colour = G.C.BLUE, button = 'chp_open_mod_info', hover = true, shadow = true}, nodes = {
      {n = G.UIT.T, config = {text = 'i', scale = 0.35, colour = G.C.UI.TEXT_LIGHT, shadow = true}},
   }}
end

-- Back on our page goes to the Challenges tab instead of the Mods list
local info_from_challenges = false
G.FUNCS.chp_open_mod_info = function(e)
   G.FUNCS.openModUI_ChallengesPlus(e)
   info_from_challenges = true
end

local chp_ref_mods_button = G.FUNCS.mods_button
G.FUNCS.mods_button = function(e)
   if info_from_challenges then
      info_from_challenges = false
      return G.FUNCS.setup_run({config = {id = 'challenge_list'}})
   end
   return chp_ref_mods_button(e)
end

local chp_ref_exit_overlay_menu = G.FUNCS.exit_overlay_menu
G.FUNCS.exit_overlay_menu = function(...)
   info_from_challenges = false
   return chp_ref_exit_overlay_menu(...)
end

-- Check sprites for the current page, by challenge index
CHP.check_sprites = {}

-- Challenge list UI: stake chip + stake-aware check

-- Chip tooltip: what each stake adds over the last
CHP.STAKE_LABELS = {
   'Base Difficulty',
   'No Small Blind Reward',
   'Ante Up',
   'Eternal Jokers',
   '-1 Discard',
   'Ante Up x2',
   'Perishable Jokers',
   'Rental Jokers',
}

local function stake_chip_node(k, index)
   return {n = G.UIT.C, config = {align = "cm", padding = 0.05, minw = 0.6}, nodes = {
      {n = G.UIT.C, config = {
         id = 'chp_chip_' .. k,
         chp_stake_chip = true,
         align = "cm", minh = 0.5, minw = 0.5, r = 0.1, emboss = 0.05,
         colour = G.C.BLACK, hover = true, shadow = true,
         button = 'chp_cycle_stake',
         tooltip = {
            title = CHP.STAKE_LABELS[index] or '',
            text = {},
         },
      }, nodes = {
         {n = G.UIT.O, config = {id = 'chp_chipsprite_' .. k, object = get_stake_sprite(index, 0.4), can_collide = false}},
      }},
   }}
end

-- Green box with a check, or an empty black box. Also used by Naneinf's deck picker.
function CHP.check_box(beaten, id)
   local sprite = Sprite(0, 0, 0.4, 0.4, G.ASSET_ATLAS["icons"], {x = 1, y = 0})
   sprite.states.drag.can = false
   sprite.states.visible = beaten

   return {n = G.UIT.C, config = {align = "cm", padding = 0.05, minw = 0.6}, nodes = {
      {n = G.UIT.C, config = {id = id, minh = 0.4, minw = 0.4, emboss = 0.05, r = 0.1,
                              colour = beaten and G.C.GREEN or G.C.BLACK}, nodes = {
         {n = G.UIT.O, config = {object = sprite, can_collide = false}},
      }},
   }}, sprite
end

local function check_node(k, challenge, index)
   local node, sprite = CHP.check_box(CHP.get_best_stake(challenge.id) >= index, 'chp_check_' .. k)
   CHP.check_sprites[k] = sprite
   return node
end


-- Edit vanilla's page instead of replacing it so other mods' row changes survive.
-- One row per challenge, so row i is challenge PAGE_SIZE*page + i.
local chp_ref_challenge_list_page = G.UIDEF.challenge_list_page
function G.UIDEF.challenge_list_page(_page)
   local t = chp_ref_challenge_list_page(_page)
   local index = CHP.get_selected_stake()
   CHP.check_sprites = {}

   for i, row in ipairs(t.nodes or {}) do
      local k = G.CHALLENGE_PAGE_SIZE * (_page or 0) + i
      local challenge = G.CHALLENGES[k]
      -- Locked rows stay plain. Vanilla row = {number, name, check}, skip anything else.
      if challenge and row.nodes and #row.nodes == 3 and SMODS.challenge_is_unlocked(challenge, k) then
         -- vanilla's check sprite never ends up in a UIBox, so remove it ourselves
         local box = row.nodes[3].nodes and row.nodes[3].nodes[1]
         local old = box and box.nodes and box.nodes[1]
         if old and old.config and old.config.object then old.config.object:remove() end
         row.nodes[#row.nodes] = check_node(k, challenge, index)
         table.insert(row.nodes, #row.nodes, stake_chip_node(k, index))
      end
   end

   return t
end

-- Redraw one row's chip and check in place (rebuilding the page would close
-- the description panel)
function CHP.refresh_row(k)
   if not G.OVERLAY_MENU then return end
   local index = CHP.get_selected_stake()

   local sprite_e = G.OVERLAY_MENU:get_UIE_by_ID('chp_chipsprite_' .. k)
   if sprite_e then
      if sprite_e.config.object then sprite_e.config.object:remove() end
      local new_sprite = get_stake_sprite(index, 0.4)
      new_sprite.states.collide.can = false -- don't steal hover from the chip button
      sprite_e.config.object = new_sprite
      new_sprite.ui_object_updated = true
      sprite_e.UIBox:recalculate()
   end

   local chip_e = G.OVERLAY_MENU:get_UIE_by_ID('chp_chip_' .. k)
   if chip_e then
      chip_e.config.tooltip = {title = CHP.STAKE_LABELS[index] or '', text = {}}
      -- Tooltips only rebuild on hover start
      if chip_e.states.hover.is then
         chip_e:stop_hover()
         chip_e:hover()
      end
   end

   local beaten = CHP.get_best_stake(G.CHALLENGES[k].id) >= index
   local check_e = G.OVERLAY_MENU:get_UIE_by_ID('chp_check_' .. k)
   if check_e then check_e.config.colour = beaten and G.C.GREEN or G.C.BLACK end
   if CHP.check_sprites[k] then CHP.check_sprites[k].states.visible = beaten end
end

-- Rebuild the open description panel when the stake changes. change_challenge_description
-- only rebuilds for a different challenge, and going through it would lose the
-- row highlight.
function CHP.refresh_description()
   if not G.OVERLAY_MENU then return end
   local desc_area = G.OVERLAY_MENU:get_UIE_by_ID('challenge_area')
   local k = desc_area and desc_area.config.oid
   if not G.CHALLENGES[k or 0] then return end -- nothing open

   local old, open = desc_area.config.object, nil
   for _, key in ipairs({'b_rules', 'b_restrictions', 'b_deck'}) do
      local b = old and old:get_UIE_by_ID('tab_but_' .. localize(key))
      if b and b.config.chosen then open = 'tab_but_' .. localize(key) end
   end
   if old then old:remove() end
   desc_area.config.object = UIBox{
      definition = G.UIDEF.challenge_description(k),
      config = {offset = {x = 0, y = 0}, align = 'cm', parent = desc_area}
   }

   -- it always opens on Rules, so switch back to the tab that was open
   local b = open and desc_area.config.object:get_UIE_by_ID(open)
   if b and not b.config.chosen then
      G.FUNCS.change_tab(b)
      for _, v in pairs(b.UIBox:get_group(nil, b.config.group)) do
         if v.config and v.config.choice then v.config.chosen = false end
      end
      b.config.chosen = true
   end
end

-- All chips share one stake, so every row on the page changes
function CHP.cycle(dir)
   local max = CHP.max_stake()
   local index = CHP.get_selected_stake() + dir
   if index > max then index = 1 end
   if index < 1 then index = max end

   CHP.set_selected_stake(index)
   for k in pairs(CHP.check_sprites) do CHP.refresh_row(k) end
   CHP.refresh_description()
   play_sound('cardSlide1', 1.2, 0.4)
end

G.FUNCS.chp_cycle_stake = function(e)
   CHP.cycle(1)
end

-- Right click on a chip. UI elements never get right clicks, so check what's hovered.
local chp_ref_queue_R = Controller.queue_R_cursor_press
function Controller:queue_R_cursor_press(x, y)
   if not self.locks.frame then
      local node = self.hovering.target or self.cursor_hover.target
      while node do
         if node.config and node.config.chp_stake_chip then
            CHP.cycle(-1)
            return
         end
         node = node.parent
      end
   end
   return chp_ref_queue_R(self, x, y)
end

-- Start the run on the chosen stake
G.FUNCS.start_challenge_run = function(e)
   local challenge = G.CHALLENGES[e.config.id]
   local stake = challenge and CHP.get_selected_stake() or 1
   if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
   G.FUNCS.start_run(e, {stake = stake, challenge = challenge})
end

-- Record the win. win_game's unlock/deck win block also runs for challenges when
-- SMODS' seeded_unlocks is on, so turn that off for the call.
local chp_ref_win_game = win_game
function win_game()
   local challenge_id = G.GAME.challenge
   local seeded_unlocks = SMODS.config.seeded_unlocks
   if challenge_id then SMODS.config.seeded_unlocks = false end
   chp_ref_win_game()
   SMODS.config.seeded_unlocks = seeded_unlocks
   if challenge_id then CHP.record_win(challenge_id, G.GAME.stake or 1) end
end

-- Continue tab: show the challenge's name instead of "Challenge Deck"
local chp_ref_check_back_name = G.FUNCS.RUN_SETUP_check_back_name
G.FUNCS.RUN_SETUP_check_back_name = function(e)
   local back = G.GAME.viewed_back
   local id = G.SAVED_GAME and G.SAVED_GAME.GAME and G.SAVED_GAME.GAME.challenge
   local name = id and back and back.name == 'Challenge Deck' and localize(id, 'challenge_names')
   if not name or name == 'ERROR' then return chp_ref_check_back_name(e) end
   local ref_get_name = back.get_name
   back.get_name = function() return name end
   chp_ref_check_back_name(e)
   back.get_name = ref_get_name
end

-- Steamodded 26.1223.0 doesn't pass the challenge to the deck view, so its button goes missing
local chp_ref_generate_UI_internals = Back.generate_UI_internals
if chp_ref_generate_UI_internals then
   function Back:generate_UI_internals(other, ui_scale, min_dims, challenge)
      if G.VIEWING_DECK and self == G.GAME.selected_back then challenge = challenge or G.GAME.challenge end
      return chp_ref_generate_UI_internals(self, other, ui_scale, min_dims, challenge)
   end
end
