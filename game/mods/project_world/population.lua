-- SPDX-License-Identifier: GPL-3.0-or-later
-- One-time mapgen population markers, processed only near loaded players.
local c=core
local entries={resident_marker="mobs_mc:villager",animal_marker_1="mobs_mc:sheep",animal_marker_2="mobs_mc:pig",animal_marker_3="mobs_mc:chicken"}
for suffix,mob in pairs(entries) do
    local name="project_world:"..suffix
    c.register_node(name,{description="Population marker",drawtype="airlike",paramtype="light",
        walkable=false,pointable=false,diggable=false,buildable_to=true,sunlight_propagates=true,
        groups={not_in_creative_inventory=1},drop=""})
    c.register_abm({label="Population: "..suffix,nodenames={name},interval=5,chance=1,catch_up=false,
        action=function(pos)
            if project_world.mode=="biotec" or not c.settings:get_bool("mobs_spawn",true) then return end
            if not c.registered_entities[mob] then return end
            local near=false
            for _,p in ipairs(c.get_connected_players()) do
                local q=p:get_pos()
                if q and vector.distance(q,pos)<48 then near=true; break end
            end
            if not near then return end
            local above=c.get_node_or_nil({x=pos.x,y=pos.y+1,z=pos.z})
            if not above or above.name~="air" then return end
            c.remove_node(pos)
            local entity=mcl_mobs.spawn(vector.new(pos),mob)
            if not entity then c.set_node(pos,{name=name}) end
        end})
end
