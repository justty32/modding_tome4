-- Non-movement scene steps.
return function(D)
 local Dialog = require "engine.ui.Dialog"
 local Chat = require "engine.Chat"
 local function held(st, s, fallback)
  local ms = st.ms or fallback
  return not ms or D.now() - (s.t_enter or 0) >= ms
 end
 D.handlers.camera = {enter=function(self, st)
  local x, y = self:pos(st.to)
  if x and game.level and game.level.map then game.level.map:centerViewAround(x, y) end
 end}
 D.handlers.say = {enter=function(self, st, s)
  s.blocked = true
  local text, dlg = st.text or "", nil
  local npc = self:actor(st.who)
  if npc then
   local ch = Chat.new("director+_line", npc, game.player, {__director_text=text, __director_answer=st.answer or "（繼續）"})
   ch:invoke("line"); dlg = game.dialogs and game.dialogs[#game.dialogs]
  else
   dlg = Dialog:simplePopup(st.name or "旁白", text)
  end
  if not self:resumeOnClose(s, dlg) then self:dbg("say dialog failed: %s", text); game.log("%s", text) end
 end}
 D.handlers.log = {enter=function(self, st)
  local a = self:actor(st.who)
  local name = (a and a.name) or st.name or ""
  local text = st.text or ""
  game.log("%s", name ~= "" and ("#LIGHT_GREEN#%s#WHITE#：%s"):format(name, text) or text)
 end}
 D.handlers.banner = {enter=function(self, st)
  if game.bignews then game.bignews:saySimple(st.big_time or 120, "%s", st.text or "") end
 end, tick=function(_, st, s) return held(st, s) and "done" or "running" end}
 D.handlers.wait = {tick=function(_, st, s) return held(st, s, 500) and "done" or "running" end}
 D.handlers.fx = {enter=function(self, st)
  local x, y = self:pos(st.at)
  if not x or not game.level or not game.level.map then return end
  local r, args = st.radius or 1, {}
  for k, v in pairs(st.args or {}) do args[k] = v end
  if args.radius == nil then args.radius = r end
  game.level.map:particleEmitter(x, y, r, st.particle, args)
 end}
 D.handlers.chat = {enter=function(self, st, s)
  local ch = Chat.new(st.chat, self:actor(st.who) or game.player, game.player)
  s.blocked = true; ch:invoke(st.id); self:resumeOnClose(s, game.dialogs and game.dialogs[#game.dialogs])
 end}
 D.handlers.fn = {enter=function(self, st, s) if st.fn then st.fn(self, s) end end}
 D.handlers.release = {enter=function(self) self:finish() end}
end
