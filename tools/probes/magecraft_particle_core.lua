-- Renderer lifecycle test on the current real map. Rerun with 'after' to verify expiry.
local V=dofile('/data-magecraft/lib/visuals.lua')
local a=game.player
local stage=ARG1
local function output(name,yes) print('[PROBE.MAGECRAFT_PARTICLE_CORE] '..name..' = '..(yes and 'PASS' or 'FAIL')) end
if stage=='after' then
 local t=assert(_G.__magecraft_particle_core)
 for i,p in ipairs(t.finite) do output('finite_expired_'..i,not p.ps or not p.ps:isAlive()) end
 output('persistent_positive_control_alive',t.ground.ps:isAlive())
 output('actor_attached_alive',t.aura.ps:isAlive() and a.__particles[t.aura])
 V.removeGround(t.ground)
 V.detach(a,t.aura)
 output('ground_renderer_killed',not t.ground.ps)
 output('actor_detached',not a.__particles[t.aura])
else
 local t={finite={}}
 _G.__magecraft_particle_core=t
 for _,element in ipairs{'fire','water','earth','air','ether','imaginary'} do
  t.finite[#t.finite+1]=assert(V.emit(a,'burst',element,a.x,a.y,{radius=1,silent=true}))
 end
 t.finite[#t.finite+1]=assert(V.trace(a,'air',a.x+2,a.y))
 t.finite[#t.finite+1]=assert(V.emit(a,'cast','ether',a.x,a.y,{silent=true}))
 for i,p in ipairs(t.finite) do output('real_renderer_created_'..i,p.ps and p.def~='dummy') end
 t.ground=assert(V.ground(a,'danger','fire',a.x,a.y,1))
 t.aura=assert(V.attach(a,'chant','water'))
 local found=false
 for _,p in ipairs(game.level.map.particles) do if p==t.ground then found=true end end
 output('map_owns_ground',found)
 output('actor_owns_aura',a.__particles[t.aura])
end
