local G=dofile("game/mods/project_world/geometry.lua")
local V=dofile("game/mods/project_world/fox_villages.lua")
local R=dofile("game/mods/project_world/spiritual_fox_rules.lua")
assert(R.form("fox",4,false,true,false)=="human")
assert(R.form("fox",4,false,false,false)=="fox")
assert(R.form("human",7,false,true,false)=="human")
assert(R.form("human",9,false,true,false)=="fox")
assert(R.form("human",2,true,true,false)=="fox")
assert(R.form("human",2,false,true,true)=="fox")
assert(not R.allowed("oneblock") and R.allowed("survival"))
assert(R.identity({x=1,y=2,z=3})=="fox:1:2:3")
local count=0
for _,a in ipairs(G.intersections("42","survival",{x=-1800,y=-20,z=-1800},{x=1800,y=120,z=1800},true)) do
    V.prepare(G,a,"42")
    if a.fox_village then
        count=count+1;local v=a.fox_village
        local plan={}
        V.decorate(a,function(x,y,z,n)
            assert(V.reserved(a,x,z),"building outside terrace")
            assert(G.column(a,x,z),"building in void")
            assert(math.abs(x-a.x)>4 or math.abs(z-a.z)>4,"lava interference")
            plan[x..":"..y..":"..z]=n
        end)
        local residents=0
        for _,n in pairs(plan) do if n=="project_world:fox_resident_marker" then residents=residents+1 end end
        assert(residents==4)
        for _,h in ipairs(v.homes) do
            local x,z=a.x+h.x,a.z+h.z
            local b,t=V.column(a,x,z,G.column(a,x,z))
            assert(b and t==v.floor)
            assert(plan[x..":"..(t+2)..":"..z]=="air")
            local door=h.z<0 and 2 or -2
            assert(plan[x..":"..(t+1)..":"..(z+door)]=="air")
        end
        assert(not V.reserved(a,a.x,a.z))
    end
end
assert(count>0,"no fox villages")
print("Spiritual fox: form hysteresis, threat, mode and identity; "..count.." villages, four supported homes each and lava preserved")

-- Fleeing never prefers a destination closer to danger or outside home range.
local origin={x=0,y=0,z=0};local danger={x=2,y=0,z=0}
local a={x=-3,y=0,z=0};local b={x=-5,y=0,z=0}
local ranked=R.escape_candidates(origin,danger,origin,{a,b,{x=1,y=0,z=0},{x=-12,y=0,z=0}},8)
assert(#ranked==2 and ranked[1].pos==b and ranked[2].pos==a)

-- A local witness may warn nearby village members, never distant villages.
local sender={pos={x=0,y=0,z=0},home={x=0,y=0,z=0}}
local receiver={pos={x=5,y=0,z=0},home={x=10,y=0,z=0}}
local danger={x=4,y=0,z=0}
assert(R.can_warn(sender,receiver,danger,8))
assert(not R.can_warn(sender,receiver,danger,4))
receiver.pos.x=20;assert(not R.can_warn(sender,receiver,danger,14))
receiver.pos.x=5;receiver.home.x=40;assert(not R.can_warn(sender,receiver,danger,50))

-- A warning alone or a distant enemy cannot start a flight.
assert(R.fear_time("resident",false,0,.25,nil)==0)
assert(R.fear_time("resident",false,0,.25,7)==0)
assert(R.fear_time("resident",false,0,.25,6)==5)
assert(R.fear_time("resident",false,5,1,nil)==4)
assert(R.fear_time("resident",false,4,5,nil)==0)
assert(R.fear_time("guard",false,0,.25,2)==0)
assert(R.fear_time("violent",false,0,.25,2)==0)
assert(R.fear_time("resident",true,0,.25,2)==0)
local home={x=0,y=36,z=0}
local first,idx=R.patrol_point(home,0,function(q)return q.x~=6 end)
assert(first.x==4 and first.z==4 and idx==2)
local second,next_idx=R.patrol_point(home,idx,function()return true end)
assert(second.x==0 and second.z==6 and next_idx==3)
assert(not R.patrol_point(home,idx,function()return false end))
