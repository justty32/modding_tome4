-- Owned loops must be detached by their effect/ground lifecycle; bursts stop.
local c=color or {1,1,1}
local k=kind or "cast"
local e=element or "ether"
local radius=radius or .65
local persistent=loop or false
local frame,index=0,0
local pi=math.pi
toback=k=="field" or k=="danger" or k=="ward"
return {generator=function()
 index=index+1
 local a=(index%48)/48*2*pi
 local r=radius*(tile_w or 64)
 local rot=frame*.025
 if e=="imaginary" then rot=-rot end
 if e=="earth" then r=r/(math.abs(math.cos(a))+math.abs(math.sin(a)))
 elseif e=="ether" then r=r*(.8+.2*math.cos(a*6))
 elseif e=="fire" then r=r*(.75+.25*math.cos(a*5))
 elseif e=="air" then r=r*(.65+.35*(index%12)/12) end
 if k=="summon" then r=r*(index%2==0 and 1 or .5); rot=rot*2 end
 if k=="blink" then r=r*(1-frame/20) end
 if k=="ward" then r=r*(index%2==0 and 1 or .85) end
 if k=="chant" then r=r*(.85+.15*math.sin(frame*.12)) end
 if k=="blade" then a=(index%20)/20*pi-pi/2; r=r*1.3 end
 if k=="danger" then r=(index%3==0) and r*(index%16)/16 or r end
 local x,y=r*math.cos(a+rot),r*math.sin(a+rot)
 local plume=k=="heat" or k=="burn"
 if plume then x,y=rng.float(-12,12),rng.float(-8,10) end
 if k=="mist" then x,y=rng.float(-r,r),rng.float(-r,r) end
 if k=="slow" then y=y*.35+10 end
 if k=="reinforce" then x=x*.6 end
 if k=="phase" or k=="weaken" then x=x*.55 end
 return {life=persistent and 12 or 20,trail=1,size=plume and 4 or 2.5,sizev=-.025,sizea=0,
 x=x,xv=0,xa=0,y=y,yv=plume and -1.2 or 0,ya=0,
 dir=a+rot+pi/2,dirv=0,dira=0,vel=k=="haste" and 1.2 or 0,velv=0,vela=0,
 r=c[1],rv=0,ra=0,g=c[2],gv=0,ga=0,b=c[3],bv=0,ba=0,a=.65,av=-.035,aa=0}
end},function(self)
 if persistent or frame<14 then self.ps:emit(persistent and 8 or 18); frame=frame+1 end
end,360
