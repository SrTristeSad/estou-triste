local R=dofile("game/mods/project_world/weeping_ghost_rules.lua")
local pos={x=0,y=1,z=0}
local function p(x,look,attackable)
    return {eye={x=x,y=1,z=0},look={x=look,y=0,z=0},alive=true,attackable=attackable}
end
local visible=function()return true end
local wall=function()return false end
assert(R.decide(pos,pos,{p(10,-1,true)},visible)=="freeze")
assert(R.decide(pos,pos,{p(10,1,true)},visible)=="chase")
assert(R.decide(pos,pos,{p(10,-1,true)},wall)=="chase")
assert(R.decide(pos,pos,{p(10,1,true),p(-8,1,false)},visible)=="freeze")
assert(R.decide(pos,pos,{p(1,1,true)},visible)=="attack")
assert(R.decide(pos,pos,{p(1,1,true)},wall)=="chase")
assert(R.decide(pos,pos,{p(10,1,false)},visible)=="idle")
assert(R.decide(pos,{x=5,y=1,z=0},{},visible)=="return")
assert(R.decide(pos,pos,{p(33,-1,true)},visible)=="idle")
assert(not R.sees({x=0,y=1,z=8},{x=1,y=0,z=0},pos,visible))
print("Weeping ghost: observation, multiple players, occlusion, pursuit, attack, creative observer and return passed")

-- Target hysteresis never overrides observation or attackability.
local a,b={},{}
local first,second=p(10,1,true),p(8,1,true)
first.player=a;second.player=b
local action,target=R.decide(pos,pos,{first,second},visible,a)
assert(action=="chase" and target==first)
second.eye.x=5
local _,closer=R.decide(pos,pos,{first,second},visible,a)
assert(closer==second)
first.attackable=false
local _,eligible=R.decide(pos,pos,{first,second},visible,a)
assert(eligible==second)
first.look.x=-1
assert(R.decide(pos,pos,{first,second},visible,a)=="freeze")

local origin={x=0,y=0,z=0};local dest={x=5,y=0,z=0}
local straight=R.flight_direction(origin,dest,function()return true end)
assert(straight.x==1 and straight.z==0)
local alternate=R.flight_direction(origin,dest,function(v)return v.z>.1 end)
assert(alternate and alternate.z>0 and alternate.x>0)
assert(not R.flight_direction(origin,dest,function()return false end))
