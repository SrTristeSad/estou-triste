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

-- Movement: the center of a walkable node is half a block above the
-- entity feet. Advancing to the next node must use horizontal distance
-- and the expected floor height, not raw three-dimensional distance.
local q={x=1,y=36,z=0}
assert(R.same_cell(R.nav_cell({x=1,y=35.5,z=0}),q))
assert(R.waypoint_reached({x=1.1,y=35.5,z=0},q))
assert(not R.waypoint_reached({x=1.4,y=35.5,z=0},q))
assert(not R.waypoint_reached({x=1,y=34.5,z=0},q))
assert(not R.waypoint_reached({x=1,y=36.5,z=0},q))
local route={{x=0,y=36,z=0},q,{x=2,y=37,z=0}}
assert(R.route_index({x=1,y=35.5,z=0},route,2)==3)
assert(R.route_index({x=2,y=35.5,z=0},route,3)==3)
assert(R.route_index({x=2,y=36.5,z=0},route,3)==4)
assert(R.safe_route(route,route[3],home,8,function()return true end))
assert(not R.safe_route(route,route[3],home,8,function(p)return p.x~=1 end))
assert(not R.safe_route(route,route[3],home,8,function(p)return p.y~=37 end))
assert(not R.safe_route(route,q,home,8,function()return true end))
assert(not R.safe_route({route[1],{x=3,y=36,z=0}},{x=3,y=36,z=0},home,8,function()return true end))
assert(not R.safe_route({route[1],{x=1,y=34,z=0}},{x=1,y=34,z=0},home,8,function()return true end))
assert(not R.same_cell(q,{x=2,y=36,z=0}))
print("Spiritual fox: foot-level waypoint advancement, one-block slopes and safe route validation passed")

-- Safe passage through harmless plants; no liquid/fire/unloaded shortcuts.
assert(R.passable("air"))
assert(R.passable("project_world:spirit_mushroom_3",{walkable=false,liquidtype="none"}))
assert(not R.passable("ignore",{walkable=false}))
assert(not R.passable("water",{walkable=false,liquidtype="source"}))
assert(not R.passable("fire",{walkable=false,groups={igniter=1}}))
assert(not R.passable("hazard",{walkable=false,damage_per_second=2}))
assert(not R.passable("solid",{walkable=true}))
assert(not R.passable("unknown"))
assert(R.grounded({y=35.5},{y=36}) and not R.grounded({y=36.5},{y=36}))
assert(R.can_notice_ghost("resident",5,10,8))
assert(not R.can_notice_ghost("resident",7,2,8))
assert(not R.can_notice_ghost("guard",5,15,14))
assert(R.can_notice_ghost("guard",11,12,14))
assert(not R.can_notice_ghost("violent",1,1,8))
print("Spiritual fox: harmless plants, ground checks and direct threat perception passed")
