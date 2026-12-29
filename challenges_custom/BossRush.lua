-- Challenges+ / BossRush
-- Boss Rush: every blind is a Boss. Small and Big get normal Bosses, the third a
-- Showdown, and every 8th Ante is all Showdowns. SMODS types blinds
-- by slot, so the Ante still only goes up after the third blind.

CHP.BOSS_RUSH = {}
local BR = CHP.BOSS_RUSH

local SLOTS = {'Small', 'Big', 'Boss'}
-- Same scaling as the normal Small/Big/Boss
local SLOT_MULT = {Small = 1, Big = 1.5, Boss = 2}

local function is_active() return CHP.is_custom_rule_active('chp_boss_rush') end

BR.RULES = {
   {id = 'chp_boss_rush'},
   {id = 'chp_boss_rush_showdown'},
   {id = 'chp_boss_rush_ante8'},
   {id = 'chp_boss_rush_skip'},
   {id = 'chp_boss_rush_perishable'},
}

BR.challenge = SMODS.Challenge{
   key = 'boss_rush',
   loc_txt = {name = 'Boss Rush'},
   rules = {custom = BR.RULES},
   deck = {type = 'Challenge Deck'},
}

-- Wall (4) is 2x its slot, Violet Vessel (6) is 3x
local function slot_mult(blind, slot)
   return (SLOT_MULT[slot] or 2) * blind.mult / 2
end

-- Matador and Chicot always come Perishable (any stake, any source). Rental can
-- still roll normally
CHP.ALWAYS_PERISH.chp_boss_rush = {j_matador = true, j_chicot = true}

local chp_ref_get_new_blind = SMODS.get_new_blind

-- Normal vanilla pick (least seen first)
-- Showdown occurs on the third blind, and every 8th Ante is all Showdowns
-- No Vessel in Ante 1 and never "The Pillar" in small blind slot
local function pick_boss(slot)
   local ante = G.GAME.round_resets.ante
   local showdown = slot == 'Boss' or (ante % 8 == 0 and ante >= 2)
   local saved = {}
   local function ban(key)
      saved[key] = G.GAME.banned_keys[key] or false
      G.GAME.banned_keys[key] = true
   end
   if ante <= 1 then ban('bl_final_vessel') end
   if slot == 'Small' then ban('bl_pillar') end
   local is_showdown_ante = SMODS.is_showdown_ante
   SMODS.is_showdown_ante = function() return showdown end

   local key = chp_ref_get_new_blind('boss')

   SMODS.is_showdown_ante = is_showdown_ante
   for k, was in pairs(saved) do G.GAME.banned_keys[k] = was or nil end
   return key
end

function SMODS.get_new_blind(blind_type, ...)
   if not is_active() then return chp_ref_get_new_blind(blind_type, ...) end
   return pick_boss(blind_type == 'small' and 'Small' or blind_type == 'big' and 'Big' or 'Boss')
end

-- Rerolls redo only the upcoming blind (the one you'd play next), not the Boss slot
local chp_ref_reroll_boss = G.FUNCS.reroll_boss
G.FUNCS.reroll_boss = function(e)
   if not is_active() then return chp_ref_reroll_boss(e) end

   local slots = {}
   for _, slot in ipairs(SLOTS) do
      if G.GAME.round_resets.blind_states[slot] == 'Select' then slots[1] = slot break end
   end
   if not slots[1] then
      for _, slot in ipairs(SLOTS) do
         if G.GAME.round_resets.blind_states[slot] == 'Upcoming' then slots[1] = slot break end
      end
   end
   local function reroll_slots()
      for _, slot in ipairs(slots) do
         G.GAME.round_resets.blind_choices[slot] = SMODS.get_new_blind(string.lower(slot))
      end
   end

   G.GAME.round_resets.boss_rerolled = true
   if not G.from_boss_tag then ease_dollars(-10) end
   G.from_boss_tag = nil

   if not G.blind_select_opts then
      reroll_slots()
      for i = 1, #G.GAME.tags do
         if G.GAME.tags[i]:apply_to_run({type = 'new_blind_choice'}) then break end
      end
      return true
   end

   stop_use()
   G.CONTROLLER.locks.boss_reroll = true
   G.E_MANAGER:add_event(Event({
      trigger = 'immediate',
      func = function()
         play_sound('other1')
         for _, slot in ipairs(slots) do
            local opt = G.blind_select_opts[string.lower(slot)]
            if opt then
               opt:set_role({xy_bond = 'Weak'})
               opt.alignment.offset.y = 20
            end
         end
         return true
      end
   }))
   G.E_MANAGER:add_event(Event({
      trigger = 'after',
      delay = 0.3,
      func = function()
         reroll_slots()
         for _, slot in ipairs(slots) do
            if G.blind_select_opts[string.lower(slot)] then CHP.rebuild_blind(slot) end
         end
         G.E_MANAGER:add_event(Event({blocking = false, trigger = 'after', delay = 0.5, func = function()
            G.CONTROLLER.locks.boss_reroll = nil
            return true
         end}))
         save_run()
         for i = 1, #G.GAME.tags do
            if G.GAME.tags[i]:apply_to_run({type = 'new_blind_choice'}) then break end
         end
         return true
      end
   }))
end

-- Blind select shows the slot-scaled score
local chp_ref_create_UIBox_blind_choice = create_UIBox_blind_choice
function create_UIBox_blind_choice(type, run_info)
   local def = is_active() and G.P_BLINDS[G.GAME.round_resets.blind_choices[type or 'Small']]
   if not (def and def.boss) then return chp_ref_create_UIBox_blind_choice(type, run_info) end
   -- Showdowns can't be skipped (so all of every 8th Ante)
   local mult, unskippable = def.mult, def.unskippable
   def.mult = slot_mult(def, type or 'Small')
   if def.boss.showdown then def.unskippable = true end
   local res = chp_ref_create_UIBox_blind_choice(type, run_info)
   def.mult, def.unskippable = mult, unskippable
   return res
end

-- The real blind gets the same slot-scaled score
local chp_ref_set_blind = Blind.set_blind
function Blind:set_blind(blind, reset, silent)
   if not (is_active() and not reset and blind and blind.boss) then
      return chp_ref_set_blind(self, blind, reset, silent)
   end
   local mult = blind.mult
   blind.mult = slot_mult(blind, G.GAME.blind_on_deck)
   local res = chp_ref_set_blind(self, blind, reset, silent)
   blind.mult = mult
   return res
end

-- A Boss in the Small or Big slot
local function is_slot_boss(b)
   return is_active() and not b.boss and b.config.blind and b.config.blind.boss
end

-- Boss colors and boss music, by faking .boss just for the call
local chp_ref_change_colour = Blind.change_colour
function Blind:change_colour(...)
   if not is_slot_boss(self) then return chp_ref_change_colour(self, ...) end
   self.boss = true
   local res = chp_ref_change_colour(self, ...)
   self.boss = nil
   return res
end

local chp_ref_modulate_sound = modulate_sound
function modulate_sound(dt)
   local b = G.GAME and G.GAME.blind
   if not (b and b.in_blind and is_slot_boss(b)) then return chp_ref_modulate_sound(dt) end
   b.boss = true
   local res = chp_ref_modulate_sound(dt)
   b.boss = nil
   return res
end

-- Disabling a Boss ends the round if you're already past the new score.
-- Vanilla only checks the third blind (.boss), so this does Small/Big too.
local chp_ref_disable = Blind.disable
function Blind:disable(...)
   local ret = chp_ref_disable(self, ...)
   if is_slot_boss(self) and self.in_blind then
      G.E_MANAGER:add_event(Event({
         trigger = 'immediate',
         func = function()
            if G.GAME.chips - G.GAME.blind.chips >= 0 then
               G.STATE = G.STATES.NEW_ROUND
               G.STATE_COMPLETE = false
            end
            return true
         end
      }))
   end
   return ret
end

-- Luchador checks get_type() == 'Boss', so it'd only work on the third blind
-- This makes it work in the small and big blinds slots too.
local function as_boss_for_luchador(card, ref, ...)
   local b = G.GAME.blind
   if card.ability.name ~= 'Luchador' or not (b and b.in_blind and is_slot_boss(b)) then return ref(card, ...) end
   b.get_type = function() return 'Boss' end
   local ret, trig = ref(card, ...)
   b.get_type = nil
   return ret, trig
end

local chp_ref_calculate_joker = Card.calculate_joker
function Card:calculate_joker(...)
   return as_boss_for_luchador(self, chp_ref_calculate_joker, ...)
end

local chp_ref_generate_UIBox_ability_table = Card.generate_UIBox_ability_table
function Card:generate_UIBox_ability_table(...)
   return as_boss_for_luchador(self, chp_ref_generate_UIBox_ability_table, ...)
end

-- Campfire and Rocket say "when Ante ends" instead of "when Boss Blind is defeated",
-- since every blind is a Boss. Works the same, but text now is accurate.
SMODS.Joker:take_ownership('campfire', {
   loc_vars = function(self, info_queue, card)
      return {
         key = is_active() and 'j_campfire_chp_boss_rush' or nil,
         vars = {card.ability.extra, card.ability.x_mult},
      }
   end,
}, true)

SMODS.Joker:take_ownership('rocket', {
   loc_vars = function(self, info_queue, card)
      return {
         key = is_active() and 'j_rocket_chp_boss_rush' or nil,
         vars = {card.ability.extra.dollars, card.ability.extra.increase},
      }
   end,
}, true)
