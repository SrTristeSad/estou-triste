-- SPDX-License-Identifier: GPL-3.0-or-later
-- Oneblock uses the native tool groups and distinct phases; its anchor never
-- disappears. An incorrect tool consumes the stone phase without an item.
local M,storage,mode=...
local c=core
local anchor={x=0,y=320,z=0}
local variants={
    dirt={name="project_world:oneblock",description="Terra",tiles={"default_dirt.png"},groups={handy=1,shovely=1},hardness=0.5},
    wood={description="Madeira",tiles={"default_tree.png"},groups={handy=1,axey=1},hardness=2},
    sapling={description="Muda",tiles={"default_sapling.png"},groups={handy=1},hardness=0.3},
    stone={description="Pedra",tiles={"default_stone.png"},groups={pickaxey=1},hardness=1.5},
    ore={description="Rocha mineral",tiles={"default_stone.png^[colorize:#a58e72:45"},groups={pickaxey=1},hardness=2},
    water={description="Água",tiles={"mcl_core_water_source_animation.png^[verticalframe:16:0"},groups={handy=1},hardness=0.5},
    lava={description="Lava",tiles={"mcl_core_lava_source_animation.png^[verticalframe:16:0"},groups={handy=1},hardness=0.5},
}
local function refresh(pos)
    local n=storage:get_int("oneblock_count")
    local expected=M.node(n)
    if c.get_node(pos).name~=expected then c.swap_node(pos,{name=expected}) end
    c.get_meta(pos):set_string("infotext","Bloco Único: "..variants[M.kind(n)].description.." | "..n.." blocos quebrados")
end
local function dig(pos,node,digger)
    if mode~="oneblock" or pos.x~=anchor.x or pos.y~=anchor.y or pos.z~=anchor.z then return end
    if not digger or not digger:is_player() or c.is_protected(pos,digger:get_player_name()) then return end
    local n=storage:get_int("oneblock_count")
    if node.name~=M.node(n) then refresh(pos); return end
    local wield=digger:get_wielded_item()
    local tool=c.registered_tools[wield:get_name()]
    local groups=tool and tool._mcl_diggroups or {}
    local creative=c.is_creative_enabled(digger:get_player_name())
    local collect=M.can_collect(n,groups.pickaxey,creative)
    local kind=M.kind(n)
    local diggroup=(kind=="stone" or kind=="ore") and groups.pickaxey or
        (kind=="wood" and groups.axey or (kind=="dirt" and groups.shovely))
    if collect then
        local reward,profile=M.reward(n)
        local stack=profile and project_world.make_mineral_sample(profile) or ItemStack(reward)
        if not stack or stack:is_empty() or not c.registered_items[stack:get_name()] then return end
        local inv=digger:get_inventory()
        if not inv:room_for_item("main",stack) then
            c.chat_send_player(digger:get_player_name(),"Inventário cheio. Libere espaço.")
            return
        end
        inv:add_item("main",stack)
    else
        c.chat_send_player(digger:get_player_name(),"Pedra quebrada sem coleta: use uma picareta.")
    end
    if not creative and diggroup and diggroup.uses and diggroup.uses>0 then
        wield:add_wear_by_uses(diggroup.uses)
        digger:set_wielded_item(wield)
    end
    storage:set_int("oneblock_count",n+1)
    refresh(pos)
end
local names={}
for kind,d in pairs(variants) do
    local name=d.name or "project_world:oneblock_"..kind
    d.groups.not_in_creative_inventory=1
    names[#names+1]=name
    c.register_node(name,{description="Bloco Único - "..d.description,tiles=d.tiles,
        groups=d.groups,_mcl_hardness=d.hardness,_mcl_blast_resistance=3600000,
        drop="",diggable=true,on_blast=function() end,on_dig=dig})
end
c.register_lbm({name="project_world:oneblock_phase_sync",nodenames=names,run_at_every_load=true,
    action=function(pos)
        if mode=="oneblock" and pos.x==0 and pos.y==320 and pos.z==0 then refresh(pos) end
    end})
