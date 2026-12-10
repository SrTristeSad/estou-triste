local R=dofile("game/mods/project_world/fauna_rules.lua")
local p={x=0,y=321,z=0}
assert(R.allowed("survival") and R.allowed("solitary"))
assert(not R.allowed("oneblock") and not R.allowed("biotec"))
for _,b in ipairs({"plains","forest","jungle","taiga","desert"}) do
    local a={biome=b,x=100,z=-200}
    local groups=R.groups(a)
    assert(#groups>=2)
    for i,g in ipairs(groups) do
        assert(g[2]>=2 and g[2]<=3)
        assert(R.key(a,i)=="fauna_v1:100:-200:"..i)
    end
end
assert(R.groups({starter=true})[1][1]=="cow")
assert(R.surface("mcl_core:sand") and not R.surface("mcl_core:water_source"))
assert(R.in_range(p,{x=12,y=321,z=0}))
assert(not R.in_range(p,{x=11,y=321,z=0}))
assert(not R.in_range(p,{x=20,y=305,z=0}))
assert(not R.in_range(p,{x=37,y=321,z=0}))

-- Mock engine: flat loaded terrain, persistent counters and spawn failures.
local callback
local counters={}
local spawned={}
local blocked=false
local unloaded=false
local fail_spawn=false
local mode="survival"
local G={column=function() return 300,320 end,
    intersections=function() return {{x=0,z=0,y=320,radius=32,region="habitavel",starter=true}} end,
    hash=function(s) local h=17;for i=1,#s do h=(h*131+s:byte(i))%2147483647 end;return h end}
local B={prepare=function(_,a) a.biome="plains" end}
local S={get_int=function(_,k) return counters[k] or 0 end,set_int=function(_,k,v) counters[k]=v end}
vector={new=function(q) return {x=q.x,y=q.y,z=q.z} end,
    distance=function(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end}
local pl={get_pos=function() return p end,get_hp=function() return 20 end}
core={register_globalstep=function(f) callback=f end,settings={get_bool=function() return true end},
    get_connected_players=function() return {pl} end,
    get_node_or_nil=function(q)
        if unloaded then return nil end
        return {name=q.y<=320 and "mcl_core:dirt_with_grass" or "air"}
    end,
    registered_nodes={["mcl_core:dirt_with_grass"]={walkable=true}},
    registered_entities={["mobs_mc:cow"]={},["mobs_mc:rabbit"]={}},
    is_protected=function() return blocked end,
    get_objects_inside_radius=function() return {} end}
mcl_mobs={spawn=function(q,mob) if fail_spawn then return false end;assert(R.in_range(p,q));spawned[#spawned+1]=mob;return {} end}
project_world={mode=mode}
local load=assert(loadfile("game/mods/project_world/fauna.lua"))
load(G,B,"42",S,R)
assert(callback)
blocked=true;for i=1,5 do callback(8) end;assert(#spawned==0 and next(counters)==nil)
blocked=false;unloaded=true;for i=1,5 do callback(8) end;assert(#spawned==0)
unloaded=false;fail_spawn=true;for i=1,5 do callback(8) end;assert(#spawned==0 and next(counters)==nil)
fail_spawn=false
for i=1,30 do local n=#spawned;callback(8);assert(#spawned-n<=2) end
assert(#spawned==4 and counters["fauna_v1:0:0:1"]==2 and counters["fauna_v1:0:0:2"]==2)
load(G,B,"42",S,R);for i=1,30 do callback(8) end;assert(#spawned==4)
project_world.mode="biotec";callback=nil;load(G,B,"42",S,R);assert(callback==nil)
print("Fauna: five biome groups, persistent quotas, protected and unloaded terrain, failed spawn retry, BioTec exclusion passed")
