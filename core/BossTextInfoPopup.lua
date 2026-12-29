-- Challenges+ / BossTextInfoPopup
-- Info text in the boss text spot over the play area, styled like the vanilla boss warning.
-- Text changes update in place, the box only gets rebuilt when the layout changes.

-- First line goes on the vanilla warning's first line, its second line, or just under it
CHP.POPUP_Y = {top = -3.1, second = -2.6, under = -2.0}

-- How long the popup warnings show for
CHP.FLASH_TIME = 2.5

local Popup = {}
Popup.__index = Popup

-- Every popup from CHP.new_popup(), shown or hidden. A new run resets them all.
local popups = {}
-- True if this run was continued from a save. Popups flash their text once on
-- load, and ones created after the run starts check this so they do too.
local loaded

function CHP.new_popup()
   local popup = setmetatable({texts = {}, dynas = {}, line_dynas = {}, flash_load = loaded}, Popup)
   popups[#popups + 1] = popup
   return popup
end

-- Any of our popups up right now (SellForZero waits for them)
function CHP.is_popup_visible()
   for _, popup in ipairs(popups) do
      if popup.box then return true end
   end
   return false
end

function Popup:remove()
   if self.box then self.box:remove() end
   self.box, self.key, self.dynas, self.line_dynas = nil, nil, {}, {}
end

-- "to {C:attention}SKIP{} to the {C:red}NEXT{} hand type" -> {{text, colour}, ...}
local function colour_parts(line)
   local parts, colour, pos = {}, nil, 1
   for start, inner, stop in line:gmatch('(){([^}]*)}()') do
      if start > pos then parts[#parts + 1] = {text = line:sub(pos, start - 1), colour = colour} end
      colour = inner:match('^C:(%a+)') and loc_colour(inner:match('^C:(%a+)'))
      pos = stop
   end
   if pos <= #line then parts[#parts + 1] = {text = line:sub(pos), colour = colour} end
   return parts
end

function Popup:text_node(i, scale, colour, align, maxw)
   local dyna = DynaText({string = {{ref_table = self.texts, ref_value = i}}, scale = scale, maxw = maxw or 9,
      colours = {colour or G.C.WHITE}, float = true, shadow = true, silent = true, pop_in = 0, pop_in_rate = 6})
   self.dynas[#self.dynas + 1] = dyna
   return {n = G.UIT.R, config = {align = align or 'cm'}, nodes = {{n = G.UIT.O, config = {object = dyna}}}}
end

-- Lines first, then names: 4 or less in one column, more in two. cols = 3 makes
-- three left aligned columns, like a table. A name can be a table with a value
-- (lined up after the longest name) and a color for the name. left = true lines
-- the rows up on the left, name_scale sets their size, names_right right aligns
-- the names so their colons line up. Grows down from y.
function Popup:build(spec)
   local lines, names = spec.lines or {}, spec.names or {}
   local rows = {}
   self.line_dynas = {}
   for i = 1, #lines do
      if lines[i]:find('{', 1, true) then
         -- one colored span: DynaText colors the middle with prefix/suffix
         -- around it, so it floats like the other lines. Only the first span
         -- gets a color. The line is in the layout key, so it rebuilds on change.
         local entry, pre, post = {string = ''}, '', ''
         for _, part in ipairs(colour_parts(lines[i])) do
            if part.colour and not entry.colour then entry.string, entry.colour = part.text, part.colour
            elseif entry.colour then post = post .. part.text
            else pre = pre .. part.text end
         end
         entry.prefix, entry.suffix, entry.outer_colour = pre, post, G.C.WHITE
         local dyna = DynaText({string = {entry}, scale = 0.6, maxw = 9, colours = {G.C.WHITE},
            float = true, shadow = true, silent = true, pop_in = 0, pop_in_rate = 6})
         self.dynas[#self.dynas + 1] = dyna
         rows[i] = {n = G.UIT.R, config = {align = 'cm'}, nodes = {{n = G.UIT.O, config = {object = dyna}}}}
      else
         rows[i] = self:text_node(i, 0.6, spec.colours and spec.colours[i])
         self.line_dynas[i] = self.dynas[#self.dynas]
      end
   end
   local n = #names
   local three = spec.cols == 3
   local name_scale = spec.name_scale or 0.5
   local per_col = n > 4 and math.ceil(n / (three and 3 or 2)) or n
   if n > 0 then
      local cols, name_boxes = {}, {}
      for i = 1, n do
         local c = math.ceil(i / per_col)
         local align = spec.left and 'cl' or n <= 4 and 'cm' or (three or c == 1) and 'cl' or 'cr'
         cols[c] = cols[c] or {n = G.UIT.C, config = {align = 't' .. align:sub(2), padding = 0.05}, nodes = {}}
         -- narrower in three columns so a long hand name shrinks instead of spilling
         local colour = type(names[i]) == 'table' and names[i].colour or nil
         local name_align = type(names[i]) == 'table' and spec.names_right and 'cr' or align
         local node = self:text_node(#lines + i, name_scale, colour, name_align, three and 3.4 or nil)
         if type(names[i]) == 'table' then
            local box = {n = G.UIT.C, config = {align = name_align}, nodes = {node},
               w = self.dynas[#self.dynas].T.w}
            name_boxes[c] = name_boxes[c] or {}
            table.insert(name_boxes[c], box)
            node = {n = G.UIT.R, config = {align = 'cl'}, nodes = {
               box, {n = G.UIT.C, config = {align = 'cl'}, nodes = {self:text_node('v' .. i, name_scale, nil, 'cl')}},
            }}
         end
         table.insert(cols[c].nodes, node)
      end
      for _, boxes in pairs(name_boxes) do
         local w = 0
         for _, box in ipairs(boxes) do w = math.max(w, box.w) end
         for _, box in ipairs(boxes) do box.config.minw = w + 0.15 end
      end
      local nodes = {}
      for c, col in ipairs(cols) do
         if c > 1 then nodes[#nodes + 1] = {n = G.UIT.C, config = {minw = 0.4}, nodes = {}} end
         nodes[#nodes + 1] = col
      end
      rows[#rows + 1] = {n = G.UIT.R, config = {align = 'cm'}, nodes = nodes}
   end
   self.box = UIBox{
      definition = {n = G.UIT.ROOT, config = {align = 'cm', colour = G.C.CLEAR, padding = 0.2}, nodes = rows},
      config = {align = 'cm', offset = {x = 0, y = spec.y + (#lines + per_col - 1) * 0.3}, major = G.play},
   }
   self.box.attention_text = true
   self.box.states.collide.can = false
end

-- Vanilla text over the play area: the boss text at round start, "Not Allowed!",
-- Plasma's "Balanced". Dropped once its box is gone, or after 10s.
CHP.play_texts = {}
local chp_ref_attention_text = attention_text
function attention_text(args)
   local ret = chp_ref_attention_text(args)
   if args and args.major == G.play and not args.cover then
      args.chp_t = G.TIMERS.REAL
      CHP.play_texts[#CHP.play_texts + 1] = args
   end
   return ret
end

-- Something in-game blocks the play area: one of those texts, the boss text
-- about to show (block_play is set just before it), or cards (a hand, a Tarot)
function CHP.is_play_area_busy()
   for i = #CHP.play_texts, 1, -1 do
      local args = CHP.play_texts[i]
      if (args.AT and args.AT.REMOVED) or G.TIMERS.REAL - args.chp_t > 10 then table.remove(CHP.play_texts, i) end
   end
   return #CHP.play_texts > 0 or (G.GAME.blind and G.GAME.blind.block_play)
      or (G.play and #G.play.cards > 0) or false
end

-- Takes a flash's start time and returns the one to keep, nil once it's over.
-- While the play area is busy the timer keeps restarting, so the flash gets its
-- full time once it's clear. It has to be nil when done, or the next busy play
-- area (like a Tarot from a pack) would restart it. dur is the flash's duration
-- in seconds, FLASH_TIME if left out.
function CHP.hold_flash(t, dur)
   if not t or G.TIMERS.REAL - t >= (dur or CHP.FLASH_TIME) then return nil end
   if CHP.is_play_area_busy() or G.deck_preview then return G.TIMERS.REAL end
   return t
end

-- Ticks this popup's flash, true while it shows. A loaded save starts one,
-- cancel kills it (the won't-score warning wants the spot).
-- flash_dur sets a shorter (or longer) flash, nil for FLASH_TIME.
function Popup:flashing(cancel)
   if self.flash_load then self.flash, self.flash_load = G.TIMERS.REAL, nil end
   if cancel then self.flash = nil end
   self.flash = CHP.hold_flash(self.flash, self.flash_dur)
   return self.flash ~= nil
end

-- Picking cards with nothing picked yet
function CHP.is_nothing_selected()
   return G.STATE == G.STATES.SELECTING_HAND and not G.boss_throw_hand and #G.hand.highlighted == 0
end

-- The deck preview shows right over the play area, so hide the vanilla boss
-- warning too (challenges only)
local chp_ref_game_update = Game.update
function Game:update(dt)
   chp_ref_game_update(self, dt)
   if self.boss_warning_text and G.GAME.challenge then
      self.boss_warning_text.states.visible = not self.deck_preview
   end
end

local chp_ref_start_run = Game.start_run
function Game:start_run(args)
   CHP.play_texts = {}
   -- popup.play is whatever a deck shows while a played hand scores
   loaded = args and args.savetext and true or nil
   for _, popup in ipairs(popups) do
      popup:remove()
      popup.flash, popup.flash_load, popup.play, popup.flash_dur = nil, loaded, nil, nil
   end
   return chp_ref_start_run(self, args)
end

-- Call every frame with {lines, colours, names, cols, y}, or nil to hide it.
-- Below the top spot it hides while the play area is busy (the top spot is
-- above all that, like the vanilla warning). It all hides under the deck preview.
function Popup:show(spec)
   if spec and spec.y ~= CHP.POPUP_Y.top and CHP.is_play_area_busy() then spec = nil end
   if G.deck_preview then spec = nil end
   if not spec then return self:remove() end
   local lines, names = spec.lines or {}, spec.names or {}
   -- layout: a tag for text that needs a fresh box (a much longer line)
   local key = #lines .. '#' .. #names .. '#' .. spec.y .. '#' .. tostring(spec.cols) .. '#' .. tostring(spec.layout) .. '#' .. tostring(spec.names_right)
   for i = 1, math.max(#lines + #names, #self.texts) do
      local name = names[i - #lines]
      if type(name) == 'table' then
         -- different names, different widths, so rebuild
         key = key .. '#' .. name.name .. tostring(name.colour)
         self.texts[i], self.texts['v' .. (i - #lines)] = name.name, tostring(name.value)
      elseif lines[i] and lines[i]:find('{', 1, true) then
         key = key .. '#' .. lines[i]
      else
         self.texts[i] = lines[i] or name
      end
   end
   if key ~= self.key then
      self:remove()
      self:build(spec)
      self.key = key
      -- hidden its first frame, it only gets moved into place on the next one
      self.box.states.visible = false
   else
      self.box.states.visible = true
   end
   -- line colors change in place so a pulse in the same frame isn't lost
   for i, dyna in pairs(self.line_dynas) do
      dyna.colours = {spec.colours and spec.colours[i] or G.C.WHITE}
   end
end

-- Pops every line
function Popup:pulse()
   for _, dyna in ipairs(self.dynas) do dyna:pulse(0.4) end
end
