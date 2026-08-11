-- Frame-driven scene lifecycle.  It never spends player energy or advances turns.
return function(D)
 function D:play(id, opts)
  opts = opts or {}
  if self.cur and not self.cur.ended then return nil, "已有演出進行中" end
  local def = self.scenes[id]
  if not def then return nil, ("未知的 scene: %s"):format(tostring(id)) end
  if not game or not game.player or not game.level then return nil, "遊戲尚未就緒" end
  local p = game.player
  self.cur = {id=id, def=def, steps=def.steps, idx=1, entered=false, ticks=0,
   cast=opts.cast or {}, blocked=false, ended=false, spawned={}, puppets={}, opts=opts,
   start_turn=game.turn, old_invuln=p.invulnerable}
  p.invulnerable = (p.invulnerable or 0) + 1
  if p.runStop then p:runStop("演出開始") end
  if p.restStop then p:restStop("演出開始") end
  self.cur.dialog = self:blocker(def.title or "演出中", opts.no_skip and "演出進行中……" or "按 Escape 跳過。", (not opts.no_skip) and function() D:skip() end or nil)
  self:dbg("play %s steps=%d turn=%d", id, #def.steps, game.turn)
  self:schedule()
  return true
 end
 function D:schedule()
  local s = self.cur
  if s and not s.ended and game then game:registerTimer(self.pump_interval, function() D:pump() end) end
 end
 function D:teardown(why)
  local s = self.cur
  if not s then return end
  s.ended = true
  for _, a in ipairs(s.puppets) do self:unpuppet(a) end
  if s.dialog then game:unregisterDialog(s.dialog); s.dialog = nil end
  local p = game.player
  if p then p.invulnerable = s.old_invuln end
  local spent = game.turn - (s.start_turn or game.turn)
  self:dbg("end %s reason=%s idx=%d/%d turns_spent=%d", s.id, why, s.idx, #s.steps, spent)
  if spent > 2 then self:dbg("WARN scene consumed %d turns", spent) end
  self.cur = nil
  if p and p.enoughEnergy and p:enoughEnergy() then game.paused = true end
  if s.def.on_end then local ok, err = pcall(s.def.on_end, s, why); if not ok then self:dbg("on_end error: %s", tostring(err)) end end
 end
 function D:finish() self:teardown("finish") end
 function D:skip() self:teardown("skip") end
 function D:abort(msg) self:dbg("abort: %s", tostring(msg)); self:teardown("abort") end
 function D:resume()
  local s = self.cur
  if not s or s.ended then return end
  s.blocked, s.idx, s.entered = false, s.idx + 1, false
  self:schedule()
 end
 function D:pump()
  local s = self.cur
  if not s or s.ended or s.blocked then return end
  local guard = 0
  while true do
   guard = guard + 1
   if guard > 200 then self:abort("pump 迴圈失控") return end
   local st = s.steps[s.idx]
   if not st then self:finish() return end
   local h = self.handlers[st.t]
   if not h then self:abort("未知的 step: " .. tostring(st.t)) return end
   if st.turns ~= nil then self:dbg("WARN turns ignored at step %d", s.idx); st.turns = nil end
   if not s.entered then
    s.entered, s.ticks, s.t_enter = true, 0, self.now()
    if h.enter then local ok, err = pcall(h.enter, self, st, s); if not ok then self:abort(tostring(err)) return end end
    if s.ended or s.blocked then return end
   end
   local r = "done"
   if h.tick then local ok, v = pcall(h.tick, self, st, s); if not ok then self:abort(tostring(v)) return end; r = v end
   if s.ended or s.blocked then return end
   if r == "running" then s.ticks = s.ticks + 1; self:schedule(); return end
   s.idx, s.entered = s.idx + 1, false
  end
 end
end
