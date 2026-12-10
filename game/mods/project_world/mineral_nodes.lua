-- SPDX-License-Identifier: GPL-3.0-or-later
local G=...
local c=core
local function sample(id)
    if not G.profile(id) then return nil end
    local stack=ItemStack("project_world:raw_ore")
    stack:get_meta():set_int("profile",id)
    stack:get_meta():set_string("description","Rocha mineral bruta")
    return stack
end
c.register_craftitem("project_world:raw_ore",{
    description="Rocha mineral bruta",
    inventory_image="default_stone.png^[colorize:#a58e72:45",
    stack_max=64,
    on_use=function(stack,user)
        if user and user:is_player() then
            c.chat_send_player(user:get_player_name(),"Use o prospector para analisar jazidas. A rocha bruta ainda precisa de processamento.")
        end
        return stack
    end,
})
c.register_node("project_world:mineral_rock",{
    description="Rocha mineral",
    tiles={"default_stone.png^[colorize:#a58e72:45"},
    groups={pickaxey=1,building_block=1,material_stone=1,not_in_creative_inventory=1},
    _mcl_hardness=2,
    _mcl_blast_resistance=6,
    drop="project_world:raw_ore",
    preserve_metadata=function(pos,oldnode,oldmeta,drops)
        local stack=sample(oldnode.param2)
        if stack then
            for _,drop in ipairs(drops) do
                if drop:get_name()=="project_world:raw_ore" then
                    drop:get_meta():from_table(stack:get_meta():to_table())
                end
            end
        end
    end,
})
c.register_craftitem("project_world:prospector",{
    description="Prospector geológico",
    inventory_image="default_stick.png^[colorize:#d7b16d:80",
    stack_max=1,
    on_use=function(stack,user,pointed)
        if not user or not user:is_player() or pointed.type~="node" then return stack end
        local node=c.get_node(pointed.under)
        local message=node.name=="project_world:mineral_rock" and G.describe(node.param2) or "Nenhuma jazida mineral detectada neste bloco."
        c.chat_send_player(user:get_player_name(),message)
        return stack
    end,
})
c.register_craft({
    output="project_world:prospector",
    recipe={{"mcl_core:cobble","mcl_core:cobble"},{"mcl_core:stick","mcl_core:stick"}}
})
project_world.geology=G
project_world.make_mineral_sample=sample
