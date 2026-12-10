local R=dofile("game/mods/project_world/waterfall_rules.lua")
local p={x=0,y=0,z=0}
local length=20
local bank,landing,unknown,source=false,false,false,false
local function inspect(q)
    if unknown and q.y==13 then return nil end
    if q.x==0 and q.z==0 then
        if q.y==0 and source then return {name="mcl_core:water_source",source=true} end
        if q.y>=0 and q.y<=length then return {name=R.flow} end
        if landing and q.y==-3 then return {name="stone",solid=true} end
    end
    if bank and q.x==1 and q.y==0 and q.z==0 then return {name="stone",solid=true} end
    return {name="air"}
end
assert(R.cut(p,inspect)==true)
length=19;assert(R.cut(p,inspect)==false)
length=20;bank=true;assert(R.cut(p,inspect)==false)
bank=false;landing=true;assert(R.cut(p,inspect)==false)
landing=false;source=true;assert(R.cut(p,inspect)==false)
source=false;unknown=true;assert(R.cut(p,inspect)==nil)
-- Simulated event and cleanup: no physical obstruction or repeated removal.
unknown=false
local cells={}
local node,abms,callback
core={registered_nodes={stone={walkable=true}},get_node_or_nil=function(q)
    local key=q.x..":"..q.y..":"..q.z
    return {name=cells[key] or inspect(q).name}
end,register_node=function(n,d) node=d end,register_abm=function(d) abms=abms or {};abms[#abms+1]=d end,
register_on_liquid_transformed=function(f) callback=f end,is_protected=function() return false end,
set_node=function(q,n) cells[q.x..":"..q.y..":"..q.z]=n.name end,
remove_node=function(q) cells[q.x..":"..q.y..":"..q.z]="air" end}
assert(loadfile("game/mods/project_world/waterfall_limit.lua"))({infernal=function()return false end},R)
assert(not node.walkable and node.buildable_to and not node.floodable and not node.pointable)
callback({p});assert(cells["0:0:0"]==R.sink)
abms[2].action(p);assert(cells["0:0:0"]==R.sink)
length=0;abms[2].action(p);assert(cells["0:0:0"]=="air")
print("Waterfall: 20 flowing nodes, safe landing, lakes, unloaded terrain, non-solid cutoff and cleanup passed")
