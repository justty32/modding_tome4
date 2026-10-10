-- 僅限拋棄式 scratch：生成世界與三層實戰區、擊殺所有敵人並消耗休息點；不適用使用者存檔。
-- 實際換層、Actor:move、地形 callback 與擊殺掉落；結尾回學院，再還原原區域座標。
local Map=require 'engine.Map'
local lib=_G.__magecraft
local p=game.player
local original={zone=game.zone.short_name,level=game.level.level,x=p.x,y=p.y,invulnerable=p.invulnerable,energy=p.energy.value}
local all,count=true,0
local function ck(name,ok) count=count+1 all=all and not not ok print(('[PROBE.MAGECRAFT_WORLD] %s = %s'):format(name,ok and 'PASS' or 'FAIL')) end
local function path(tx,ty)
local map=game.level.map
local queue,head,prev={{p.x,p.y}},1,{}
prev[p.x..':'..p.y]=false
while queue[head] do
local node=queue[head] head=head+1 local x,y=node[1],node[2]
if x==tx and y==ty then local out={} while node do table.insert(out,1,node) node=prev[node[1]..':'..node[2]] end return out end
for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
local nx,ny=x+d[1],y+d[2] local key=nx..':'..ny
if map:isBound(nx,ny) and prev[key]==nil and not map:checkAllEntities(nx,ny,'block_move',p) and not map(nx,ny,Map.ACTOR) then prev[key]=node queue[#queue+1]={nx,ny} end
end
end
end
local function walk(tx,ty)
local route=path(tx,ty) if not route then return false end
for i=2,#route do p.energy.value=game.energy_to_act p:move(route[i][1],route[i][2]) if p.x~=route[i][1] or p.y~=route[i][2] then return false end end
return p.x==tx and p.y==ty
end
local function stairs(x,y)
local g=game.level.map(x,y,Map.TERRAIN)
assert(walk(x,y),'stairs unreachable')
game:changeLevel(g.change_zone and g.change_level or game.level.level+g.change_level,g.change_zone,{direct_switch=true,auto_zone_stair=g.change_zone_auto_stairs})
end
local function objects()
local n=0 local map=game.level.map
for x=0,map.w-1 do for y=0,map.h-1 do n=n+map:getObjectTotal(x,y) end end
return n
end
local ok,err=xpcall(function()
p.invulnerable=1
lib.state.open(p)
game:changeLevel(1,'wilderness',{direct_switch=true})
local portal=game.level.map(29,17,Map.TERRAIN)
ck('world_portal',portal and portal.change_zone=='magecraft+academy')
local plain=game.zone:makeEntityByName(game.level,'terrain','PLAINS')
game.zone:addEntity(game.level,plain,'terrain',29,17)
game:triggerHook{'Game:changeLevel'}
portal=game.level.map(29,17,Map.TERRAIN)
ck('existing_world_migration',portal and portal.change_zone=='magecraft+academy')
p:move(29,16,true)
stairs(29,17)
ck('academy_arrival',game.zone.short_name=='magecraft+academy' and p.x==2 and p.y==9)
local services=0
for _,e in pairs(game.level.entities) do if e.can_talk and tostring(e.can_talk):find('magecraft+',1,true) then services=services+1 ck('service_access_'..services,path(e.x+1,e.y)~=nil) end end
ck('four_services',services==4)
ck('academy_exit_route',path(2,9)~=nil)
stairs(24,9)
for depth=1,3 do
ck('floor_'..depth,game.zone.short_name=='magecraft+leyline' and game.level.level==depth and p.x==2 and p.y==3)
ck('walkable_floor_'..depth,path(36,21)~=nil and path(15,20)~=nil)
local enemies,guardian={},false
for _,e in pairs(game.level.entities) do if e~=p and e.life and not e.dead and p:reactionToward(e)<0 then enemies[#enemies+1]=e guardian=guardian or e.magecraft_guardian==depth end end
ck('encounters_'..depth,#enemies>=7 and guardian)
ck('floor_loot_'..depth,objects()>=4)
local rest=game.level.map(15,20,Map.TERRAIN)
local enemy=enemies[1]
assert(enemy,'missing enemy')
enemy:move(16,20,true)
p.life=p.max_life*0.25 p:incOd(-p:getOd())
rest:on_move(15,20,p)
ck('rest_hostile_refused_'..depth,not game.level.magecraft_rest_used and p.life==p.max_life*0.25 and p:getOd()==0)
local before=objects()
for _,e in ipairs(enemies) do e:die(p) end
ck('enemy_drops_'..depth,objects()>before)
p.life=p.max_life*0.25 p:incOd(-p:getOd())
ck('walk_to_rest_'..depth,walk(15,20))
ck('rest_recovery_'..depth,game.level.magecraft_rest_used and p.life>=p.max_life*0.7 and p:getOd()>0)
p.life=p.max_life*0.25 p:incOd(-p:getOd())
assert(walk(14,20)) assert(walk(15,20))
ck('rest_once_'..depth,p.life==p.max_life*0.25 and p:getOd()==0)
stairs(36,21)
if depth==1 then
stairs(2,3)
ck('upstairs_return',game.level.level==1 and p.x==36 and p.y==21)
ck('rest_persists_reentry',game.level.magecraft_rest_used==true)
stairs(36,21)
end
end
ck('return_academy',game.zone.short_name=='magecraft+academy' and p.x==24 and p.y==9)
stairs(24,9)
ck('zone_reentry_rest_persists',game.level.magecraft_rest_used==true)
local remaining=0 for _,e in pairs(game.level.entities) do if e~=p and e.life and not e.dead and p:reactionToward(e)<0 then remaining=remaining+1 end end
ck('zone_reentry_no_refarm',remaining==0)
stairs(2,3)
stairs(2,9)
ck('return_wilderness',game.zone.short_name=='wilderness' and p.x==29 and p.y==17)
end,debug.traceback)
if not ok then ck('runtime',false) print('[PROBE.MAGECRAFT_WORLD] '..tostring(err)) end
p.invulnerable=original.invulnerable
p.energy.value=original.energy
local restored,restore_err=pcall(function() game:changeLevel(original.level,original.zone,{direct_switch=true}) p:move(original.x,original.y,true) end)
ck('restore_origin',restored and game.zone.short_name==original.zone)
if not restored then print('[PROBE.MAGECRAFT_WORLD] '..tostring(restore_err)) end
print(('[PROBE.MAGECRAFT_WORLD] overall = %s (%d checks)'):format(all and 'PASS' or 'FAIL',count))
assert(all,'magecraft world probe failed')
