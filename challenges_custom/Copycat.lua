-- Challenges+ / Copycat
-- Copycat Deck from Decked Out mod. Getting a Joker turns all your other
-- Jokers into copies of it (edition and stickers too), one at a time.
-- Start with $10 for a little more consistency

-- New Jokers that showed up mid-transform. Each one turns the rest into copies
-- of itself once the current one finishes. nil when nothing's going on. Kept
-- out of G.GAME so it's never saved, or a loaded run could softlock on load.
local queue = nil

local function copy_to_all(source)
   local key = source.config.center.key
   local edition = source.edition
   local stickers = {}
   for _, sticker in pairs(SMODS.Stickers) do
      stickers[sticker.key] = source.ability[sticker.key]
   end

   local targets = {}
   for i = #G.jokers.cards, 1, -1 do
      if G.jokers.cards[i] ~= source then table.insert(targets, G.jokers.cards[i]) end
   end

   local function finish()
      if #queue > 0 then
         copy_to_all(table.remove(queue, 1))
      else
         queue = nil
         G.CONTROLLER.locks.chp_copycat = nil
      end
   end

   if #targets == 0 then
      G.E_MANAGER:add_event(Event({trigger = 'after', delay = 0.15 * G.SETTINGS.GAMESPEED, func = function() finish() return true end}))
      return
   end

   for i, card in ipairs(targets) do
      G.E_MANAGER:add_event(Event({
         trigger = 'after',
         delay = 0.15 * G.SETTINGS.GAMESPEED,
         func = function()
            -- so calculate below doesn't treat these as new Jokers
            -- preventing infinite recursion if the player has multiple Jokers
            G.GAME.chp_copycat_setting = true
            card:set_ability(key)
            card:set_edition(edition)
            for _, sticker in pairs(SMODS.Stickers) do
               sticker:apply(card, stickers[sticker.key])
            end
            card:set_cost()
            G.GAME.chp_copycat_setting = nil
            card:juice_up(0.3, 0.5)
            if i == #targets then finish() end
            return true
         end
      }))
   end
end

SMODS.Challenge{
   key = 'copycat',
   loc_txt = {name = 'Copycat Deck'},
   jokers = {},
   rules = {
      custom = {
         {id = 'chp_copycat_transform'},
         {id = 'chp_start_money'},
         {id = 'chp_decked_out_credit'},
      },
      modifiers = {
         {id = 'dollars', value = 10},
      },
   },
   deck = {type = 'Challenge Deck'},
   calculate = function(self, context)
      if context.card_added and context.card.ability.set == 'Joker' and not G.GAME.chp_copycat_setting then
         if queue then
            table.insert(queue, context.card)
         else
            queue = {}
            G.CONTROLLER.locks.chp_copycat = true
            copy_to_all(context.card)
         end
      end
   end,
}

-- Safety net: a run ending mid-transform would leave queue set,
-- causing copying to stop functioning until game restart
local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   queue = nil
   return chp_ref_start_run(self, args)
end

-- Escape key skips user interactivity locks, so no pausing mid-transform
local chp_ref_options = G.FUNCS.options
G.FUNCS.options = function(...)
   if queue then return end
   return chp_ref_options(...)
end
