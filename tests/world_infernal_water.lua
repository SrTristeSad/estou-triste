local A=dofile("game/mods/project_world/altitude.lua")
local nodes,callbacks={},{}
local function key(p) return p.x..":"..p.y..":"..p.z end
core={
    get_node_or_nil=function(p) return nodes[key(p)] end,
    remove_node=function(p) nodes[key(p)]={name="air"} end,
    register_on_liquid_transformed=function(f) callbacks.liquid=f end,
    register_on_placenode=function(f) callbacks.place=f end,
    register_abm=function(d) callbacks.abm=d end,
}
assert(loadfile("game/mods/project_world/infernal_water.lua"))(A)
local function p(y) return {x=0,y=y,z=0} end
local function put(y,name) nodes[key(p(y))]={name=name} end
local function name(y) return nodes[key(p(y))].name end
put(121,"mcl_core:water_flowing")
put(120,"mcl_core:water_flowing")
put(119,"mcl_core:water_source")
put(118,"mcl_core:lava_source")
callbacks.liquid({p(121),p(120),p(119),p(118),p(117)})
assert(name(121)=="mcl_core:water_flowing")
assert(name(120)=="air" and name(119)=="air")
assert(name(118)=="mcl_core:lava_source")
put(36,"mcl_core:water_source")
callbacks.abm.action(p(36))
assert(name(36)=="air")
put(320,"mcl_core:water_source")
callbacks.abm.action(p(320))
assert(name(320)=="mcl_core:water_source")
put(40,"mcl_core:water_source")
callbacks.place(p(40),nodes[key(p(40))])
assert(name(40)=="air")
assert(callbacks.abm.max_y==120)
print("Infernal water: boundary, source, flow, lava and upper pools passed")
