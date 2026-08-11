-- Actor placement and A* walking.  Force movement is always preceded by collision checks.
return function(D)
 local Astar = require "engine.Astar"
 local function map() return game.level and game.level.map end
 local function step(a, x, y)
  local m = map()
  if not m or x < 0 or y < 0 or x >= m.w or y >= m.h or m:checkAllEntities(x, y, "block_move", a, true) then return false end
  return a:move(x, y, true) and true or false
 end
 local function free(x, y, a, radius)
  local m = map()
  if not m then return x, y end
  local function ok(cx, cy) return cx >= 0 and cy >= 0 and cx < m.w and cy < m.h and not m:checkAllEntities(cx, cy, "block_move", a, true) end
  if ok(x, y) then return x, y end
  for r = 1, radius or 6 do for dx = -r, r do for dy = -r, r do
   if (math.abs(dx) == r or math.abs(dy) == r) and ok(x + dx, y + dy) then return x + dx, y + dy end
  end end end
  return nil
 end
 local function relocate(a, x, y)
  local nx, ny = free(x, y, a)
  if nx then a:move(nx, ny, true) return true end
  return false
 end
 D.handlers.walk = {
  enter=function(_, _, s) s.__path, s.__stuck, s.__last_step = nil, 0, 0 end,
  tick=function(self, st, s)
   local a = self:actor(st.who); if not a or not a.x then return "done" end
   local tx, ty = self:pos(st.to); if not tx then return "done" end
   if core.fov.distance(a.x, a.y, tx, ty) <= (st.stop_at or 0) then return "done" end
   if self.now() - (s.t_enter or 0) >= (st.timeout_ms or 8000) then relocate(a, tx, ty); return "done" end
   if self.now() - (s.__last_step or 0) < (st.speed_ms or 150) then return "running" end
   s.__last_step = self.now()
   local m, path = map(), s.__path
   if path and path[1] and core.fov.distance(a.x, a.y, path[1].x, path[1].y) > 1 then path = nil end
   if not path or #path == 0 then
   local gx, gy = tx, ty
    if (st.stop_at or 0) > 0 or m:checkAllEntities(tx, ty, "block_move", a, true) then
     local fx, fy = free(tx, ty, a)
     if fx then gx, gy = fx, fy end
    end
    path = Astar.new(m, a):calc(a.x, a.y, gx, gy); s.__path = path
   end
   local moved = path and path[1] and step(a, path[1].x, path[1].y)
   if moved then table.remove(path, 1) end
   if not moved then
    local dx = tx > a.x and 1 or tx < a.x and -1 or 0; local dy = ty > a.y and 1 or ty < a.y and -1 or 0
    moved = step(a, a.x + dx, a.y + dy) or (dx ~= 0 and step(a, a.x + dx, a.y)) or (dy ~= 0 and step(a, a.x, a.y + dy)); s.__path = nil
   end
   s.__stuck = moved and 0 or s.__stuck + 1
   if s.__stuck >= (st.stuck_limit or 4) then relocate(a, tx, ty); return "done" end
   return "running"
  end,
 }
 D.handlers.spawn = {enter=function(self, st, s)
  local x, y = self:pos(st.at); if not x then self:abort("spawn 沒有有效座標") return end
  local a
  if st.entity then a = require("mod.class.NPC").new(st.entity); a:resolve(); a:resolve(nil, true)
  elseif st.define_as then a = game.zone:makeEntityByName(game.level, "actor", st.define_as) end
  if not a then self:abort("spawn 失敗: " .. tostring(st.define_as or st.tag)) return end
  if not st.exact then
   local nx, ny = free(x, y, a, st.search)
   if nx then x, y = nx, ny end
  end
  game.zone:addEntity(game.level, a, "actor", x, y); s.spawned[#s.spawned + 1] = a
  if st.tag then s.cast[st.tag] = a end
  if st.puppet ~= false then self:puppet(a); s.puppets[#s.puppets + 1] = a end
 end}
 D.handlers.puppet = {enter=function(self, st, s) local a = self:actor(st.who); if a then self:puppet(a); s.puppets[#s.puppets + 1] = a end end}
end
