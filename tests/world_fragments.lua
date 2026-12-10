local G=dofile("game/mods/project_world/geometry.lua")
local F=dofile("game/mods/project_world/fragments.lua")
local function p(x,y,z) return {x=x,y=y,z=z} end
local lo,hi=p(-150,250,-150),p(150,385,150)
local islands=G.intersections("42","survival",lo,hi)
assert(islands[1].starter)
local nearby=0
for _,a in ipairs(islands) do if a.nearby then nearby=nearby+1 end end
assert(nearby==4) -- Bounds may also intersect a rare distant fragment.
assert(#G.intersections("42","solitary",lo,hi)==1)
assert(#G.intersections("42","oneblock",lo,hi)==0)
local map={}
F.decorate("42",G,islands[1],function(x,y,z,n) map[x..":"..y..":"..z]=n end,"survival")
assert(map["-6:320:6"]=="mcl_core:water_source")
assert(map["6:320:6"]=="mcl_core:lava_source")
assert(map["-2:319:6"]=="air" and map["0:320:6"]=="air")
assert(map["-9:321:-6"]=="mcl_core:tree")
local all=G.intersections("42","survival",p(-2400,230,-2400),p(2400,400,2400))
local large,settled,small=0,0,0
for _,a in ipairs(all) do
    if a.large then large=large+1; if a.settlement then settled=settled+1 end
    else small=small+1 end
end
assert(large>0 and small>large and settled>large/2)
local a={x=0,y=320,z=0,radius=70,depth=45,region="habitavel",large=true,settlement="ruins",shape=1}
local n={}
F.decorate("42",G,a,function(x,y,z,name) n[name]=(n[name] or 0)+1 end,"survival")
assert(n["mcl_core:wood"] and n["mcl_core:tree"] and not n["project_world:resident_marker"])
print("Fragments: starter pools, mixed vegetation, four neighboring islands, rare settlements passed")
