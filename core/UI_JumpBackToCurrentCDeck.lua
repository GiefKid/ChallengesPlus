-- Challenges+ / UI_JumpBackToCurrentCDeck
-- New Run after a challenge run goes straight back to that challenge in the
-- list (right page, row selected, description open) instead of the run setup
-- tabs. Covers game over, the win screen and the pause menu's New Run.

-- The page cycle's args table. change_challenge_list_page only swaps the page
-- contents, so the "Page X/Y" label has to be set by hand.
local function find_cycle_args(node)
   if not node then return nil end
   if node.config and node.config.ref_table and node.config.ref_table.options then
      return node.config.ref_table
   end
   for _, child in pairs(node.children or {}) do
      local found = find_cycle_args(child)
      if found then return found end
   end
end

-- challenge_list queues a "reset to page 1" event that can get stuck behind
-- leftover events (e.g. after a win) and fire after our jump. Skip it for the
-- menu we opened. Its args have no options table, real page clicks do.
local skip_reset_for = nil
local chp_ref_change_page = G.FUNCS.change_challenge_list_page
G.FUNCS.change_challenge_list_page = function(args)
   if skip_reset_for and args and args.cycle_config and not args.cycle_config.options
      and args.cycle_config.current_option == 1 and not args.chp_jump then
      local ours = skip_reset_for == G.OVERLAY_MENU
      skip_reset_for = nil
      if ours then return end
   end
   return chp_ref_change_page(args)
end

-- is_game_over: no way back (no_esc), only true for a real game over.
function CHP.open_challenge_list_at(challenge_id, is_game_over)
   G.OVERLAY_MENU:remove()
   G.OVERLAY_MENU = nil

   G.E_MANAGER:add_event(Event({
      blockable = false,
      blocking = false,
      func = function()
         unlock_notify()
         return true
      end
   }))

   G.E_MANAGER:add_event(Event({
      blockable = false,
      blocking = false,
      func = function()
         if #G.E_MANAGER.queues.unlock > 0 or G.OVERLAY_MENU then return end
         G.SETTINGS.paused = true
         G.FUNCS.overlay_menu({definition = G.UIDEF.challenge_list(is_game_over)})
         G.OVERLAY_MENU.config.no_esc = is_game_over or nil

         -- Look it up after challenge_list, which re-sorts G.CHALLENGES
         local idx = get_challenge_int_from_id(challenge_id)
         if idx <= 0 then return true end
         local page = math.floor((idx - 1) / G.CHALLENGE_PAGE_SIZE)
         skip_reset_for = G.OVERLAY_MENU

         G.E_MANAGER:add_event(Event({
            blockable = false,
            blocking = false,
            func = function()
               if not G.OVERLAY_MENU then return true end
               G.FUNCS.change_challenge_list_page({cycle_config = {current_option = page + 1}, chp_jump = true})

               -- Pass the real row button so it gets the red "chosen" pointer
               local ch_list = G.OVERLAY_MENU:get_UIE_by_ID('challenge_list')
               local page_box = ch_list and ch_list.config.object
               local row_but = page_box and page_box.get_UIE_by_ID and page_box:get_UIE_by_ID(idx)
               G.FUNCS.change_challenge_description(row_but or {config = {id = idx}})

               local cycle_args = find_cycle_args(G.OVERLAY_MENU:get_UIE_by_ID('challenge_page'))
               if cycle_args then
                  cycle_args.current_option = page + 1
                  cycle_args.current_option_val = cycle_args.options[page + 1]
               end
               return true
            end
         }))
         return true
      end
   }))
end

local function current_challenge()
   local id = G.GAME.challenge
   return id and get_challenge_int_from_id(id) > 0 and id or nil
end

-- Game over / win screen New Run. Only game over is a dead end; after a win
-- you can still back out.
local chp_ref_notify_then_setup_run = G.FUNCS.notify_then_setup_run
function G.FUNCS.notify_then_setup_run(e)
   local id = e and e.config and e.config.id
   local challenge = (id == 'from_game_over' or id == 'from_game_won') and current_challenge()
   if challenge then return CHP.open_challenge_list_at(challenge, id == 'from_game_over') end
   return chp_ref_notify_then_setup_run(e)
end

-- Pause menu New Run. The run is still live here, so always escapable.
local chp_ref_setup_run = G.FUNCS.setup_run
function G.FUNCS.setup_run(e)
   local challenge = e and e.config and e.config.id == 'restart_button' and current_challenge()
   if challenge then return CHP.open_challenge_list_at(challenge, false) end
   return chp_ref_setup_run(e)
end
