-- Director state, actor lookup, puppets, and the input-blocking dialog.
return function(D)
 local Dialog = require "engine.ui.Dialog"
 local Textzone = require "engine.ui.Textzone"
 function D.dbg(fmt, ...) print((D.log_tag .. " " .. fmt):format(...)) end
 function D.now() return core.game.getTime() end
 function D.scene(id, def)
  assert(type(id) == "string", "scene id must be a string")
  assert(type(def) == "table" and def.steps, "scene needs steps")
  D.scenes[id] = def
 end
 function D:actor(tag)
  if not tag then return nil end
  if type(tag) == "table" then return tag end
  if tag == "player" then return game.player end
  local s = self.cur
  if s and s.cast[tag] then return s.cast[tag] end
  for _, e in pairs((game.level and game.level.entities) or {}) do
   if e and e.define_as == tag then if s then s.cast[tag] = e end return e end
  end
 end
 function D:pos(spec)
  if not spec then return nil end
  if type(spec) == "string" then local a = self:actor(spec); return a and a.x, a and a.y end
  if spec.x and spec.y then return spec.x, spec.y end
  if spec.dx or spec.dy then local p = game.player; return p.x + (spec.dx or 0), p.y + (spec.dy or 0) end
 end
 function D:puppet(a)
  if not a or a == game.player or a.__director_ai_saved ~= nil then return end
  a.__director_ai_saved, a.ai = a.ai or false, nil
 end
 function D:unpuppet(a)
  if not a or a.__director_ai_saved == nil then return end
  a.ai, a.__director_ai_saved = a.__director_ai_saved or nil, nil
 end
 function D.restoreAll()
  local n = 0
  for _, e in pairs((game and game.level and game.level.entities) or {}) do
   if e and e.__director_ai_saved ~= nil then e.ai, e.__director_ai_saved = e.__director_ai_saved or nil, nil; n = n + 1 end
  end
  if n > 0 then D.dbg("restoreAll restored %d puppets", n) end
  return n
 end
 function D:blocker(title, hint, on_skip)
  local d = Dialog.new(title or "演出中", 1, 1)
  d.absolute = true
  d:loadUI{{left = 3, top = 3, ui = Textzone.new{width = 260, auto_height = true, text = hint or "", can_focus = false}}}
  if on_skip then d.key:addBind("EXIT", on_skip) end
  d.force_y = 8 - math.min(0, d.frame.oy1 or 0)
  d:setupUI(true, true); d.__showup = nil; game:registerDialog(d)
  return d
 end
 function D:resumeOnClose(s, dlg)
  if not dlg then s.blocked = false return false end
  local old = dlg.unload
  dlg.unload = function(sd, ...) if old then old(sd, ...) end; D:resume() end
  return true
 end
end
