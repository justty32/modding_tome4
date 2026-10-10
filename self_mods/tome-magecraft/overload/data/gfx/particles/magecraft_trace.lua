-- A moving luminous front: visual feedback only, never delays game damage.
local c=color or {1,1,1}
local dx=(tx or 0)*(tile_w or 64)
local dy=(ty or 0)*(tile_h or 64)
local frame=0
return {generator=function()
 local t=frame/12
 return {life=10,trail=1,size=4,sizev=-.2,sizea=0,
 x=dx*t+rng.float(-2,2),xv=0,xa=0,y=dy*t+rng.float(-2,2),yv=0,ya=0,
 dir=0,dirv=0,dira=0,vel=0,velv=0,vela=0,
 r=c[1],rv=0,ra=0,g=c[2],gv=0,ga=0,b=c[3],bv=0,ba=0,a=.9,av=-.08,aa=0}
end},function(self)
 if frame<=12 then self.ps:emit(10); frame=frame+1 end
end,160
