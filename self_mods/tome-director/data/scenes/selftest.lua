-- Automated Director regression scenes.  Dialogue and skip checks live separately.
local D = rawget(_G, "__tome_director")
local T = {results={}, n_pass=0, n_fail=0}
D.__selftest = T
function T.reset() T.results, T.n_pass, T.n_fail = {}, 0, 0 end
function T.check(name, ok, detail)
 T.results[#T.results + 1] = {name=name, ok=ok and true or false, detail=detail}
 if ok then T.n_pass = T.n_pass + 1 else T.n_fail = T.n_fail + 1 end
 print(("[DIRECTOR.TEST] %s = %s%s"):format(name, ok and "PASS" or "FAIL", detail and (" (" .. tostring(detail) .. ")") or ""))
end
function T.summary() print(("[DIRECTOR.TEST] --- %d PASS / %d FAIL ---"):format(T.n_pass, T.n_fail)); print("[DIRECTOR.TEST] overall = " .. (T.n_fail == 0 and "PASS" or "FAIL")) end
local SLACK = 2
local DUMMY = {type="humanoid", subtype="human", name="測試演員", display='@', color=colors.WHITE,
 image="npc/humanoid_human_apprentice_mage.png", faction="allied-kingdoms", max_life=1000, life_rating=20,
 body={INVEN=10}, autolevel="warrior", level_range={1,nil}, exp_worth=0, no_drops=true, no_gold_drops=true,
 stats={str=10,dex=10,con=10}, ai="tactical", ai_state={talent_in=2}}
local function clear(s) for _, e in ipairs(s.spawned) do if e and not e.dead and e.x then e:die(nil) end end end
D.scene("selftest", {title="演出自我驗證", steps={
 {t="fn", fn=function(dir) T.reset(); T.check("scene.started", dir.cur and dir.cur.id == "selftest"); T.check("player.invulnerable", (game.player.invulnerable or 0) > 0) end},
 {t="spawn", tag="DUMMY", at={dx=4,dy=0}, entity=DUMMY},
 {t="fn", fn=function(dir,s) local a=dir:actor("DUMMY"); T.check("spawn.exists", a and a.x); T.check("puppet.ai_cleared", a and a.ai == nil); T.check("puppet.ai_saved", a and a.__director_ai_saved == "tactical"); s.sx,s.sy=a.x,a.y;s.zero=game.turn end},
 {t="camera", to="DUMMY"}, {t="log", who="DUMMY", text="自我驗證中。"}, {t="fx", at="DUMMY", particle="ball_earth", radius=1},
 {t="fn", fn=function(_,s) T.check("zerostep.no_turn_cost", game.turn == s.zero); T.check("fx.emitted", #game.level.map.particles > 0); s.waitturn,s.t0=game.turn,core.game.getTime() end},
 {t="wait", ms=700}, {t="fn", fn=function(_,s) T.check("wait.real_time_elapsed", core.game.getTime()-s.t0 >= 650); T.check("wait.no_turn_cost", game.turn == s.waitturn); s.walkturn=game.turn end},
 {t="walk", who="DUMMY", to="player", stop_at=1, timeout_ms=10000},
 {t="fn", fn=function(dir,s) local a,p=dir:actor("DUMMY"),game.player; local d=a and core.fov.distance(a.x,a.y,p.x,p.y) or 999; T.check("walk.arrived",d<=1);T.check("walk.actually_moved",a and (a.x~=s.sx or a.y~=s.sy));T.check("walk.no_turn_cost",game.turn==s.walkturn) end},
 {t="walk", who="DUMMY", to={x=0,y=0}, timeout_ms=1200, stuck_limit=999},
 {t="fn", fn=function(dir) T.check("walk.timeout_survived",dir.cur and not dir.cur.ended) end},
}, on_end=function(s, why)
 local a=s.cast.DUMMY; T.check("end.reason_finish",why=="finish",why);T.check("end.ai_restored",a and a.ai=="tactical");T.check("end.ai_flag_cleared",a and a.__director_ai_saved==nil);T.check("end.invuln_restored",game.player.invulnerable==s.old_invuln);T.check("end.director_cleared",D.cur==nil);T.check("end.scene_cost_no_turns",game.turn-(s.start_turn or game.turn)<=SLACK);clear(s);T.summary()
end})
