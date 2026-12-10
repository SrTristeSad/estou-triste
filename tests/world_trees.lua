local P=dofile("game/mods/project_world/tree_rules.lua")
local map={}
local function put(x,y,z,kind,name,placed,protected)
    map[x..":"..y..":"..z]={kind=kind,name=name,placed=placed,protected=protected}
end
local function inspect(p) return map[p.x..":"..p.y..":"..p.z] or {kind="other"} end
for y=0,5 do put(0,y,0,"log","oak") end
put(0,6,0,"leaf","leaves")
put(1,5,0,"log","oak")
put(1,6,0,"leaf","leaves")
local logs=P.plan({x=0,y=2,z=0},inspect)
assert(#logs==5)
for _,p in ipairs(logs) do assert(p.y>=2) end
put(1,5,0,"log","oak",true)
assert(not P.plan({x=0,y=2,z=0},inspect))
put(1,5,0,"log","oak",false,true)
assert(not P.plan({x=0,y=2,z=0},inspect))
put(1,5,0,"log","oak")
put(1,1,0,"log","oak")
assert(not P.plan({x=0,y=2,z=0},inspect))
put(1,1,0,"other")
put(0,2,0,"log","oak",true)
assert(not P.plan({x=0,y=2,z=0},inspect))
put(0,2,0,"log","oak")
put(0,6,0,"other")
put(1,6,0,"other")
assert(not P.plan({x=0,y=2,z=0},inspect))
print("Tree felling: upper section, branches, placed wood, protected logs and canopy checks passed")
