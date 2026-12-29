-- Challenges+ / WildRide
-- All Wild cards, 3X blind size. Suit debuff bosses can't show up on Ante 1
-- I have a warning when this boss type is coming, since it can debuff the whole deck
-- The user has access to Retcon, so they pay to skip the boss
-- I could consider making the user purchase the two vouchers at the shop first.

-- A Wild deck is every suit, so these would debuff all of it.
CHP.WILDRIDE_BANNED_BOSSES = {
   {id = 'bl_club'},
   {id = 'bl_goad'},
   {id = 'bl_window'},
   {id = 'bl_head'},
}

-- Ancient Joker banned, since it is a guaranteed 7.6X
CHP.WILDRIDE_BANNED_JOKERS = CHP.enhanced_deck_bans{{id = 'j_ancient'}}

local function is_active()
   return CHP.is_custom_rule_active('chp_wildride_bosses')
end

SMODS.Challenge{
   key = 'wildride',
   loc_txt = {name = 'Wild Ride'},
   jokers = {},
   vouchers = {{id = 'v_directors_cut'}, {id = 'v_retcon'}},
   rules = {
      custom = {
         {id = 'chp_score_mult', value = 3},
         {id = 'chp_wildride_deck'},
         {id = 'chp_wildride_bosses'},
      },
   },
   deck = {
      cards = CHP.full_enhanced_deck('m_wild'),
      type = 'Challenge Deck',
   },
   restrictions = {banned_cards = CHP.WILDRIDE_BANNED_JOKERS},
}

-- Ban the four bosses just while Ante 1's boss gets picked
local function with_ante1_ban(fn, ...)
   if not (is_active() and G.GAME.round_resets.ante <= 1) then return fn(...) end
   local saved = {}
   for _, b in ipairs(CHP.WILDRIDE_BANNED_BOSSES) do
      -- false, not nil, or the ban never gets undone (whoops)
      saved[b.id] = G.GAME.banned_keys[b.id] or false
      G.GAME.banned_keys[b.id] = true
   end
   local boss = fn(...)
   for key, was in pairs(saved) do G.GAME.banned_keys[key] = was or nil end
   return boss
end

-- Reroll Boss still uses get_new_boss
local chp_ref_get_new_boss = get_new_boss
function get_new_boss()
   return with_ante1_ban(chp_ref_get_new_boss)
end

-- The ante's actual boss comes from SMODS.get_new_blind
local chp_ref_get_new_blind = SMODS.get_new_blind
function SMODS.get_new_blind(blind_type)
   if blind_type ~= 'boss' then return chp_ref_get_new_blind(blind_type) end
   return with_ante1_ban(chp_ref_get_new_blind, blind_type)
end

-- The upcoming boss's key if it's a suit debuff one
local function suit_boss()
   local key = G.GAME.round_resets.blind_choices.Boss
   for _, b in ipairs(CHP.WILDRIDE_BANNED_BOSSES) do
      if b.id == key then return key end
   end
end

-- Warn on the blind select screen, since that's where the boss can be rerolled
local function is_warning()
   return is_active() and G.STATE == G.STATES.BLIND_SELECT and G.blind_select and suit_boss()
end

-- Outline on the boss's card and the reroll button, fading through the suits.
-- High contrast suit colors, the normal Spades and Clubs are too dark here.
local OUTLINE = SMODS.Gradient{
   key = 'wildride_suits',
   colours = {G.C.SO_2.Spades, G.C.SO_2.Hearts, G.C.SO_2.Clubs, G.C.SO_2.Diamonds},
   cycle = 4,
}
local OUTLINE_WIDTH = 2.5
local BUTTON_OUTLINE_WIDTH = 1.5

-- Same fade for the word, with a lighter purple so it's readable on the card
local WORD_FADE = SMODS.Gradient{
   key = 'wildride_word',
   colours = {HEX('9B84FF'), G.C.SO_2.Hearts, G.C.SO_2.Clubs, G.C.SO_2.Diamonds},
   cycle = 4,
}

-- Same order as OUTLINE
local SUITS = {'Spades', 'Hearts', 'Clubs', 'Diamonds'}
local word = {text = 'Wild', colour = {1, 1, 1, 1}}

-- "Wild" fades through the suits. The boss's suit shows for the second its color
-- is up, and stays that one color.
local function update_word(boss)
   local i = math.floor(G.TIMERS.REAL + 0.5) % 4 + 1
   local suit = SUITS[i]
   local is_boss_suit = suit == G.P_BLINDS[boss].debuff.suit
   word.text = is_boss_suit and localize(suit, 'suits_singular') or 'Wild'
   local colour = is_boss_suit and WORD_FADE.colours[i] or WORD_FADE
   for c = 1, 4 do word.colour[c] = colour[c] end
end

-- The first line of the description on a blind's card, nil if it's not there
local function first_desc_line(node)
   for _, i in ipairs{1, 3, 1, 1, 2, 1} do
      node = node and node.nodes and node.nodes[i]
   end
   return node
end

-- "All Spade cards" -> "All Wild cards" on the boss's card
local chp_ref_blind_choice = create_UIBox_blind_choice
function create_UIBox_blind_choice(type, run_info)
   local t = chp_ref_blind_choice(type, run_info)
   if type ~= 'Boss' or run_info or not (is_active() and suit_boss()) then return t end
   local line = first_desc_line(t)
   if line then
      local function text(config)
         config.scale, config.shadow = 0.32, true
         config.colour = config.colour or G.C.WHITE
         return {n = G.UIT.T, config = config}
      end
      line.nodes = {
         text{text = 'All '},
         text{ref_table = word, ref_value = 'text', colour = word.colour},
         text{text = ' cards'},
      }
   end
   return t
end

-- The game calls this every frame. Only outlined while it can be pressed.
local chp_ref_reroll_boss_button = G.FUNCS.reroll_boss_button
G.FUNCS.reroll_boss_button = function(e)
   chp_ref_reroll_boss_button(e)
   if not is_active() then return end
   local show = is_warning() and e.config.button
   e.config.outline = show and BUTTON_OUTLINE_WIDTH or nil
   e.config.outline_colour = show and OUTLINE or nil
end

local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)
   if not is_warning() then return end
   update_word(suit_boss())
   -- set every frame, vanilla clears it when the next blind comes up.
   -- A reroll builds a new card, so it never needs removing.
   local boss = G.blind_select_opts.boss
   local border = boss and not boss.REMOVED and boss.UIRoot.children[1].children[1]
   if border then border.config.outline, border.config.outline_colour = OUTLINE_WIDTH, OUTLINE end
end
