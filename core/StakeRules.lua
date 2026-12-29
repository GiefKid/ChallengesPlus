-- Challenges+ / StakeRules
-- Per-challenge tweaks to the stake ladder, for challenges where a stake
-- fights the challenge's gimmick. Everything not listed runs stock stakes.
-- Each challenge file adds its own entry: CHP.STAKE_RULES[challenge id] = {...}
-- Thresholds (from) mean that stake and up. custom_id = its Custom Rules line.
--
-- Entry shapes:
--   hand_levels = {stake_white = 1, ...}       exact level per stake
--   banned_cards / remove_starting_jokers / perishable_from / rental_from
--     = {from, keys, custom_id}                 perishable_from: foil = true for Foil copies only
--   joker_bonus = {{from, id, custom_id}, ...}
--   consumable_bonus = {id, edition, tiers = {{from, extra, custom_id}, ...}}
--   gold_help = {consumables, custom_id}        Gold Stake only
--   perish_tally_override = {from, keys, rounds, custom_id}
--   custom_notice = {from, until, custom_ids}, or a list of them (text only)

CHP.STAKE_RULES = {}

-- Vanilla left-aligns the Custom Rules rows, which looks off with several short lines
function CHP.center_custom_rules_box(res)
   local root_c = res and res.nodes and res.nodes[1]
   local custom_box = root_c and root_c.nodes and root_c.nodes[1] and root_c.nodes[1].nodes and root_c.nodes[1].nodes[2]
   if custom_box and custom_box.nodes then
      for _, row in ipairs(custom_box.nodes) do
         if row.config then row.config.align = 'cm' end
      end
   end
end


local function stake_level(key)
   return G.P_STAKES[key] and G.P_STAKES[key].stake_level
end

-- Is stake (pool index) at or above the stake named key?
local function is_stake_reached(key, stake)
   local level = key and stake_level(key)
   return level and stake >= level
end

local function is_in_list(list, key)
   for _, k in ipairs(list) do
      if k == key then return true end
   end
   return false
end

-- Rules for the challenge being played
local function rules()
   return G.GAME.challenge and CHP.STAKE_RULES[G.GAME.challenge]
end

local function challenge_discards_entry(challenge)
   for _, v in ipairs(challenge.rules and challenge.rules.modifiers or {}) do
      if v.id == 'discards' then return v end
   end
end

-- Extra copies from consumable_bonus. Each tier is a total, not added on top.
local function consumable_bonus_extra_at(r, stake)
   local extra = 0
   for _, tier in ipairs(r.consumable_bonus and r.consumable_bonus.tiers or {}) do
      if is_stake_reached(tier.from, stake) and tier.extra > extra then extra = tier.extra end
   end
   return extra
end

-- challenge.jokers with remove_starting_jokers taken out and joker_bonus added,
-- or nil if nothing changes. Used by the real run and the preview.
local function spliced_challenge_jokers(r, stake, had_jokers)
   local remove = r.remove_starting_jokers and is_stake_reached(r.remove_starting_jokers.from, stake)
      and r.remove_starting_jokers.keys
   local extra = {}
   for _, tier in ipairs(r.joker_bonus or {}) do
      if is_stake_reached(tier.from, stake) then extra[#extra + 1] = {id = tier.id} end
   end
   if not remove and #extra == 0 then return nil end
   local merged = {}
   for _, v in ipairs(had_jokers or {}) do
      if not (remove and is_in_list(remove, v.id)) then merged[#merged + 1] = v end
   end
   for _, v in ipairs(extra) do merged[#merged + 1] = v end
   return merged
end

local function hand_level_at(r, stake)
   local key = SMODS.stake_from_index(stake)
   return r.hand_levels and r.hand_levels[key] or 1
end

local function gold_help_at(r, stake)
   return stake == stake_level('stake_gold') and r.gold_help
end

local function fast_perish_at(r, stake)
   local o = r.perish_tally_override
   return o and is_stake_reached(o.from, stake) and o
end

-- Sticker perishable_from's Jokers. Only cards that aren't Perishable yet, so
-- a faster timer is set once and never reset.
local function stick_perishable(cards, r, stake)
   local p = r.perishable_from
   if not (p and is_stake_reached(p.from, stake)) then return end
   local fast = fast_perish_at(r, stake)
   for _, card in ipairs(cards) do
      local key = card.config.center.key
      if is_in_list(p.keys, key) and (not p.foil or card.edition and card.edition.foil)
         and not card.ability.eternal and not card.ability.perishable then
         card:set_perishable(true)
         if fast and card.ability.perishable and is_in_list(fast.keys, key) then
            card.ability.perish_tally = fast.rounds
         end
      end
   end
end

-- Sticker rental_from's Jokers
local function stick_rental(cards, r, stake)
   local p = r.rental_from
   if not (p and is_stake_reached(p.from, stake)) then return end
   for _, card in ipairs(cards) do
      if is_in_list(p.keys, card.config.center.key) and not card.ability.rental then
         card:set_rental(true)
      end
   end
end

-- The Rules tab builds its stats from get_starting_params, so the Blue Stake
-- discard shows there through this (a rules.modifiers entry would get
-- highlighted as a challenge change)
CHP.discards_display_override = nil
local chp_ref_get_starting_params = get_starting_params
function get_starting_params()
   local params = chp_ref_get_starting_params()
   if CHP.discards_display_override then params.discards = CHP.discards_display_override end
   return params
end

-- One-time grants and stickers only on a new run, never on a save resume
function CHP.apply_challenge_stake_rules(is_new_run)
   local r = rules()
   if not (r and is_new_run) then return end
   local stake = G.GAME.stake or 1

   local level = hand_level_at(r, stake)
   if level > 1 then
      for _, hand in ipairs(G.handlist) do
         level_up_hand(nil, hand, true, level - 1)
      end
   end

   -- add_joker directly, not in events, so a quick quit can't drop one
   local help = gold_help_at(r, stake)
   if help then
      for k, cid in ipairs(help.consumables or {}) do
         add_joker(cid, nil, k ~= 1)
      end
   end
   for i = 1, consumable_bonus_extra_at(r, stake) do
      add_joker(r.consumable_bonus.id, r.consumable_bonus.edition, i ~= 1)
   end

   stick_perishable(G.jokers.cards, r, stake)
   stick_rental(G.jokers.cards, r, stake)
end

-- Bans go in right after start_run, since it already picked the Ante 1
-- voucher. Re-pick it if it's banned. banned_keys is saved with the run.
local function apply_stake_bans()
   local r = rules()
   if not (r and r.banned_cards and is_stake_reached(r.banned_cards.from, G.GAME.stake or 1)) then return end
   for _, key in ipairs(r.banned_cards.keys) do
      G.GAME.banned_keys[key] = true
   end
   for _, key in ipairs(G.GAME.current_round.voucher or {}) do
      if G.GAME.banned_keys[key] then
         G.GAME.current_round.voucher = SMODS.get_next_vouchers()
         return
      end
   end
end

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   local is_new_run = not (args and args.savetext)
   -- Splice bonus/removed jokers into challenge.jokers so vanilla hands them
   -- out with the rest. G.GAME.stake isn't set yet here.
   local challenge = args and args.challenge
   local r = is_new_run and challenge and CHP.STAKE_RULES[challenge.id]
   local had_jokers = challenge and challenge.jokers
   local new_jokers = r and spliced_challenge_jokers(r, args.stake_choice or args.stake or 1, had_jokers)
   if new_jokers then challenge.jokers = new_jokers end

   local ret = chp_ref_start_run(self, args)

   if new_jokers then challenge.jokers = had_jokers end
   if is_new_run then apply_stake_bans() end

   -- The challenge's own discards modifier overwrites Blue Stake's -1
   if is_new_run and challenge and challenge_discards_entry(challenge)
      and is_stake_reached('stake_blue', G.GAME.stake) then
      G.GAME.round_resets.discards = G.GAME.round_resets.discards - 1
      G.GAME.current_round.discards_left = G.GAME.current_round.discards_left - 1
   end

   -- Starting jokers are still queued as events at this point, so wait for them
   G.E_MANAGER:add_event(Event({
      trigger = 'immediate',
      func = function()
         CHP.apply_challenge_stake_rules(is_new_run)
         return true
      end
   }))
   return ret
end

-- Previews

-- G.GAME and G.STAGE can still say RUN after New Run reopens the list, so the
-- run's stake is only used while viewing its challenge from inside the run
-- (is_row set). Not cleared after the call, since switching tabs rebuilds the
-- tab without going through challenge_description.
CHP.viewing_run = nil

function CHP.display_stake(challenge_id)
   if CHP.viewing_run == challenge_id and G.STAGE == G.STAGES.RUN and G.GAME.challenge == challenge_id then
      return G.GAME.stake or 1
   end
   return CHP.get_selected_stake()
end

-- banned_cards at this stake, split like a challenge's restrictions:
-- cards, and Boss Blinds (bl_ keys) for banned_other
local function extra_bans(r, stake)
   if not (r and r.banned_cards and is_stake_reached(r.banned_cards.from, stake)) then return nil end
   local cards, other = {}, {}
   for _, key in ipairs(r.banned_cards.keys) do
      if key:sub(1, 3) == 'bl_' then
         other[#other + 1] = {id = key, type = 'blind'}
      else
         cards[#cards + 1] = {id = key}
      end
   end
   return cards, other
end

-- real list plus extra, skipping ones already there
local function merge_bans(real, extra)
   if not extra[1] then return real end
   local merged, seen = {}, {}
   for _, v in ipairs(real or {}) do
      merged[#merged + 1] = v
      seen[v.id] = true
   end
   for _, v in ipairs(extra) do
      if not seen[v.id] then merged[#merged + 1] = v end
   end
   return merged
end

local function is_notice_active_at(notice, stake)
   return is_stake_reached(notice.from, stake) and not is_stake_reached(notice['until'], stake)
end

-- Extra Custom Rules lines at this stake, as {id, value} like rules.custom
local function extra_custom_rules(r, stake)
   if not r then return nil end
   local extra = {}
   local function add(id, value) extra[#extra + 1] = {id = id, value = value} end

   local level = hand_level_at(r, stake)
   if level > 1 then add('chp_hand_level_start', level) end

   if r.gold_help and r.gold_help.custom_id and gold_help_at(r, stake) then
      add(r.gold_help.custom_id)
   end
   for _, tier in ipairs(r.consumable_bonus and r.consumable_bonus.tiers or {}) do
      if tier.custom_id and is_stake_reached(tier.from, stake) then add(tier.custom_id) end
   end
   -- bans before the "start with" lines
   if r.banned_cards and r.banned_cards.custom_id and is_stake_reached(r.banned_cards.from, stake) then
      add(r.banned_cards.custom_id)
   end
   for _, tier in ipairs(r.joker_bonus or {}) do
      if tier.custom_id and is_stake_reached(tier.from, stake) then add(tier.custom_id) end
   end
   local rem = r.remove_starting_jokers
   if rem and rem.custom_id and is_stake_reached(rem.from, stake) then add(rem.custom_id) end

   local p = r.perishable_from
   if p and p.custom_id and is_stake_reached(p.from, stake) then add(p.custom_id) end

   local rent = r.rental_from
   if rent and rent.custom_id and is_stake_reached(rent.from, stake) then add(rent.custom_id) end

   local fast = fast_perish_at(r, stake)
   if fast and fast.custom_id then add(fast.custom_id) end

   if r.custom_notice then
      local notices = r.custom_notice[1] and r.custom_notice or {r.custom_notice}
      for _, notice in ipairs(notices) do
         if is_notice_active_at(notice, stake) then
            for _, cid in ipairs(notice.custom_ids) do add(cid) end
         end
      end
   end

   return extra[1] and extra
end

-- The preview splices below swap a field on the challenge, let vanilla build
-- the UI, then put the original back. G.CHALLENGES is what the run reads later.

-- Extra lines go at the end, or before a line marked stake_rules_before
local function with_extra_rules(challenge, extra, fn)
   local had_rules = challenge.rules
   challenge.rules = had_rules or {}
   local had_custom = challenge.rules.custom
   local merged, placed = {}, false
   for _, v in ipairs(had_custom or {}) do
      if v.stake_rules_before and not placed then
         for _, e in ipairs(extra) do merged[#merged + 1] = e end
         placed = true
      end
      merged[#merged + 1] = v
   end
   if not placed then
      for _, e in ipairs(extra) do merged[#merged + 1] = e end
   end
   challenge.rules.custom = merged
   local res = fn()
   challenge.rules.custom = had_custom
   challenge.rules = had_rules
   return res
end

-- Blue Stake's -1 discard on the Rules tab. A challenge with its own discards
-- entry gets that entry lowered, otherwise get_starting_params does it.
local function with_discard_reduction(challenge, stake, fn)
   if not is_stake_reached('stake_blue', stake) then return fn() end
   local entry = challenge_discards_entry(challenge)
   local had_modifiers = challenge.rules and challenge.rules.modifiers
   if entry then
      local merged = {}
      for _, v in ipairs(had_modifiers) do
         if v == entry then
            local copy = {}
            for key, val in pairs(v) do copy[key] = val end
            copy.value = v.value - 1
            v = copy
         end
         merged[#merged + 1] = v
      end
      challenge.rules.modifiers = merged
   else
      CHP.discards_display_override = (get_starting_params().discards or 0) - 1
   end
   local res = fn()
   CHP.discards_display_override = nil
   if entry then challenge.rules.modifiers = had_modifiers end
   return res
end

local chp_ref_challenge_description_tab = G.UIDEF.challenge_description_tab
function G.UIDEF.challenge_description_tab(args)
   local challenge = G.CHALLENGES[args._id]
   if not (challenge and challenge.id) then return chp_ref_challenge_description_tab(args) end
   local r = CHP.STAKE_RULES[challenge.id]
   local stake = CHP.display_stake(challenge.id)

   if args._tab == 'Rules' then
      local extra = extra_custom_rules(r, stake)
      local res = with_discard_reduction(challenge, stake, function()
         if extra then
            return with_extra_rules(challenge, extra, function() return chp_ref_challenge_description_tab(args) end)
         end
         return chp_ref_challenge_description_tab(args)
      end)
      CHP.center_custom_rules_box(res)
      return res
   end

   local had_restrictions = challenge.restrictions
   local real_cards = had_restrictions and had_restrictions.banned_cards
   local real_other = had_restrictions and had_restrictions.banned_other
   local cards, other
   if args._tab == 'Restrictions' then cards, other = extra_bans(r, stake) end
   -- these can be functions, which the UI can't show anyway
   if not cards or type(real_cards) == 'function' or type(real_other) == 'function' then
      return chp_ref_challenge_description_tab(args)
   end

   challenge.restrictions = had_restrictions or {}
   challenge.restrictions.banned_cards = merge_bans(real_cards, cards)
   challenge.restrictions.banned_other = merge_bans(real_other, other)
   local res = chp_ref_challenge_description_tab(args)
   challenge.restrictions.banned_cards = real_cards
   challenge.restrictions.banned_other = real_other
   challenge.restrictions = had_restrictions
   return res
end

-- gold_help and consumable_bonus for the Consumables preview
local function preview_consumable_bonus(r, stake)
   local extra = {}
   local help = gold_help_at(r, stake)
   for _, cid in ipairs(help and help.consumables or {}) do extra[#extra + 1] = {id = cid} end
   for i = 1, consumable_bonus_extra_at(r, stake) do
      extra[#extra + 1] = {id = r.consumable_bonus.id, edition = r.consumable_bonus.edition}
   end
   return extra[1] and extra
end

-- The Jokers preview's CardArea: row > joker column > white box > area
function CHP.preview_joker_card_area(res)
   local joker_col = res and res.nodes and res.nodes[1] and res.nodes[1].nodes and res.nodes[1].nodes[1]
   local wrapper = joker_col and joker_col.nodes and joker_col.nodes[2]
   local node = wrapper and wrapper.nodes and wrapper.nodes[1]
   return node and node.config.object
end

-- Bonus consumables, spliced jokers and Perishable stickers in the preview panels
local chp_ref_challenge_description = G.UIDEF.challenge_description
function G.UIDEF.challenge_description(_id, daily, is_row)
   local challenge = G.CHALLENGES[_id]
   CHP.viewing_run = is_row and challenge and challenge.id or nil
   local r = challenge and CHP.STAKE_RULES[challenge.id]
   if not r then return chp_ref_challenge_description(_id, daily, is_row) end
   local stake = CHP.display_stake(challenge.id)

   local had_consumeables, had_jokers = challenge.consumeables, challenge.jokers
   local extra = preview_consumable_bonus(r, stake)
   if extra then
      local merged = {}
      for _, v in ipairs(had_consumeables or {}) do merged[#merged + 1] = v end
      for _, v in ipairs(extra) do merged[#merged + 1] = v end
      challenge.consumeables = merged
   end
   challenge.jokers = spliced_challenge_jokers(r, stake, had_jokers) or had_jokers

   local res = chp_ref_challenge_description(_id, daily, is_row)

   challenge.consumeables, challenge.jokers = had_consumeables, had_jokers

   local area = CHP.preview_joker_card_area(res)
   if area then
      stick_perishable(area.cards, r, stake)
      stick_rental(area.cards, r, stake)
   end
   return res
end
