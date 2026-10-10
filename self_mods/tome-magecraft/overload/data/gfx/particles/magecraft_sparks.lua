-- Finite geometric impact / healing / inward pull; no GLSL dependency.
local c=color or {1,1,1}
local k=kind or "hit"
local e=element or "ether"
local radius=radius or 1
local frame=0
local angle=0
return {generator=function()
 angle=angle+2.399963
 local a=angle
 local r=(radius+.25)*(tile_w or 64)
 local inward=k=="pull" or k=="interrupt"
 local heal=k=="heal"
 local x,y=0,0
 if inward then x,y=r*math.cos(a),r*math.sin(a) end
 if heal then x,y=rng.float(-r*.3,r*.3),rng.float(0,10); a=-math.pi/2 end
 if e=="earth" then a=math.floor(a/(math.pi/2))*(math.pi/2)+math.pi/4 end
 return {life=22,trail=1,size=e=="earth" and 5 or 3,sizev=-.05,sizea=0,
 x=x,xv=0,xa=0,y=y,yv=0,ya=0,dir=inward and a+math.pi or a,dirv=e=="air" and .08 or 0,dira=0,
 vel=heal and 1 or r/15,velv=-.015,vela=0,
 r=c[1],rv=0,ra=0,g=c[2],gv=0,ga=0,b=c[3],bv=0,ba=0,a=.85,av=-.035,aa=0}
end},function(self)
 if frame<8 then self.ps:emit(12); frame=frame+1 end
end,160
