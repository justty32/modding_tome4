-- Probe-facing helpers keep console snippets short and ASCII-only.
return function(D)
 function D.savedAI(a) return a and a.__director_ai_saved end
 function D.orphans()
  local out = {}
  for _, e in pairs((game.level and game.level.entities) or {}) do
   if e and e.__director_ai_saved ~= nil then out[#out + 1] = ("%s@%s,%s"):format(tostring(e.name), tostring(e.x), tostring(e.y)) end
  end
  return out
 end
 function D:report(tag)
  local say = function(fmt, ...) print(("[" .. (tag or "PROBE.DIRECTOR") .. "] " .. fmt):format(...)) end
  local names, count = {}, 0
  for id in pairs(self.scenes) do names[#names + 1] = id end
  for _ in pairs(self.handlers) do count = count + 1 end
  table.sort(names); say("scenes=%d (%s) handlers=%d", #names, table.concat(names, ","), count)
  local Player = require "mod.class.Player"; say("superload=%s game_director=%s", tostring(Player.__director_superload == true), tostring(game.director == self))
  local s = self.cur
  if s then say("playing=%s step=%d/%d ticks=%d blocked=%s turns_spent=%d", tostring(s.id), s.idx, #s.steps, s.ticks or -1, tostring(s.blocked), game.turn - (s.start_turn or game.turn)) else say("playing=none") end
  local orphan = self.orphans(); say("puppets_on_level=%d %s", #orphan, table.concat(orphan, " "))
  say("map_particles=%d paused=%s turn=%s dialogs=%d", game.level and #game.level.map.particles or -1, tostring(game.paused), tostring(game.turn), #(game.dialogs or {}))
 end
end
