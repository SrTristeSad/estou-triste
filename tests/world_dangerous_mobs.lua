local R=dofile("game/mods/project_world/dangerous_rules.lua")
local A=dofile("game/mods/project_world/altitude.lua")
local p={x=0,y=300,z=0}
assert(R.region(A,p)=="cave")
assert(R.region(A,{y=36})=="infernal")
assert(R.region(A,{y=1060})=="cosmic")
assert(not R.region(A,{y=500}))
assert(not R.allowed("oneblock","cave") and not R.allowed("solitary","cosmic"))
assert(R.allowed("solitary","cave") and R.allowed("biotec","infernal"))
assert(R.distance_ok(p,{x=10,y=300,z=0}) and not R.distance_ok(p,{x=9,y=300,z=0}))
local region="cave"
local blocked,unloaded,roof,void=false,false,true,false
local floor={cave="mcl_core:stone",infernal="mcl_nether:netherrack",cosmic="mcl_end:end_stone"}
local function inspect(q)
    if unloaded and q.x==0 and q.y==300 then return end
    if q.y==299 and not void then return {name=floor[region],solid=true} end
    if region=="cave" and q.y==304 and roof then return {name=floor.cave,solid=true} end
    return {name="air",protected=blocked}
end
assert(R.site("cave",p,inspect,4))
assert(not R.site("cave",p,inspect,8))
roof=false;assert(not R.site("cave",p,inspect,4));roof=true
blocked=true;assert(not R.site("cave",p,inspect,4));blocked=false
unloaded=true;assert(not R.site("cave",p,inspect,4));unloaded=false
void=true;assert(not R.site("cave",p,inspect,4));void=false
region="infernal";assert(R.site(region,p,inspect,nil))
region="cosmic";assert(R.site(region,p,inspect,nil))
-- Registration against mocked native definitions.
local defs,eggs,base={}, {}, {}
function table.copy(t) local a={};for k,v in pairs(t) do a[k]=type(v)=="table" and table.copy(v) or v end;return a end
for _,s in pairs(R.species) do
    base[s.base]={initial_properties={hp_min=8,hp_max=8,collisionbox={-.2,0,-.2,.2,.3,.2}},visual_size={x=1,y=1},on_corpse_remove=function()end}
end
local step
core={registered_entities=defs,register_globalstep=function(f)step=f end,
    log=function()end,settings={get_bool=function(_,k,d)return d end},get_connected_players=function()return{}end}
mcl_mobs={registered_mobs=base,register_mob=function(n,d)defs[n]=d end,register_egg=function(n)eggs[n]=true end}
project_world={mode="survival"}
assert(loadfile("game/mods/project_world/dangerous_mobs.lua"))(A,R)
for region,s in pairs(R.species) do
    assert(defs[s.id] and eggs[s.id])
    assert(defs[s.id].initial_properties.hp_max==s.hp and defs[s.id].damage==s.damage)
    assert(base[s.base].initial_properties.hp_max==8)
end
assert(not defs[R.species.infernal.id].on_corpse_remove)
assert(defs[R.species.cave.id].can_spawn(p))
assert(not defs[R.species.cosmic.id].can_spawn(p))
step(10)
print("Regional enemies: three native variants, altitude, safe cave roof, protection, no void spawns, eggs and base isolation passed")

assert(defs[R.species.infernal.id].fear_height==1)
assert(not defs[R.species.infernal.id].can_spawn({x=0,y=36,z=0}))
