-- SPDX-License-Identifier: GPL-3.0-or-later
local A,R=...
local c=core
local flow,sink=R.flow,R.sink
-- Non-solid, non-floodable technical air. Unlike repeated remove_node on
-- flowing water, it prevents the native engine from refilling the same cell.
c.register_node(sink,{
    description="Limite de cachoeira (tecnico)",drawtype="airlike",
    paramtype="light",sunlight_propagates=true,walkable=false,pointable=false,
    diggable=false,buildable_to=true,floodable=false,liquidtype="none",
    groups={not_in_creative_inventory=1},drop="",is_ground_content=false
})
local function inspect(p)
    local n=c.get_node_or_nil(p)
    if not n or n.name=="ignore" then return nil end
    local def=c.registered_nodes[n.name]
    return {name=n.name,solid=def and def.walkable==true or false,
        source=n.name=="mcl_core:water_source"}
end
local function trim(p)
    local n=c.get_node_or_nil(p)
    if not n or n.name~=flow or A.infernal(p.y) or c.is_protected(p,"") then return false end
    if R.cut(p,inspect)==true then
        c.set_node(p,{name=sink})
        return true
    end
    return false
end
if c.register_on_liquid_transformed then
    c.register_on_liquid_transformed(function(positions)
        local candidates={}
        for _,p in ipairs(positions) do
            local n=c.get_node_or_nil(p)
            if n and n.name==flow then candidates[#candidates+1]=p end
        end
        -- Stop the highest overlong segment before the lower segments.
        table.sort(candidates,function(a,b) return a.y>b.y end)
        for _,p in ipairs(candidates) do trim(p) end
    end)
end
-- Migration of long waterfalls already saved; only active flow nodes.
c.register_abm({label="Limite de queda de agua",nodenames={flow},neighbors={"air"},
    interval=12,chance=1,catch_up=false,action=trim})
c.register_abm({label="Limpeza de fim de cachoeira",nodenames={sink},
    interval=5,chance=1,catch_up=false,action=function(p)
        if A.infernal(p.y) or R.cut(p,inspect)==false then c.remove_node(p) end
    end})
