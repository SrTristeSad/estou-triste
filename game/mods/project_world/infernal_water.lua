-- SPDX-License-Identifier: GPL-3.0-or-later
-- Water cannot cross the infernal boundary. No solid barrier is placed.
-- Native liquid reactions above the boundary remain unchanged.
local A=...
local c=core
local water={["mcl_core:water_source"]=true,["mcl_core:water_flowing"]=true}
local function evaporate(pos)
    if not A.infernal(pos.y) then return false end
    local n=c.get_node_or_nil(pos)
    if not n or not water[n.name] then return false end
    c.remove_node(pos)
    return true
end
-- Immediately remove newly transformed liquid nodes, when supported by Luanti.
if c.register_on_liquid_transformed then
    c.register_on_liquid_transformed(function(positions)
        for _,pos in ipairs(positions) do evaporate(pos) end
    end)
end
c.register_on_placenode(function(pos,newnode)
    if water[newnode.name] then evaporate(pos) end
end)
-- Also handles water placed by buckets/mods and water from older saves.
-- Only matching water nodes in active mapblocks are visited.
c.register_abm({
    label="Evaporacao infernal",
    nodenames={"mcl_core:water_source","mcl_core:water_flowing"},
    min_y=-31000,max_y=A.infernal_max,
    interval=1,chance=1,catch_up=false,
    action=evaporate,
})
