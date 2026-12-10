-- SPDX-License-Identifier: GPL-3.0-or-later
local R=...
local c=core
local api=project_world.industrial
local prefix="project_world:"
local robot=prefix.."worker_robot"
local oil=prefix.."wood_oil"
local marker=prefix.."work_marker"
local function allowed(pos,player)
    return player and player:is_player() and api.owned(pos,player:get_player_name())
end
local function tooldef(stack,group)
    local def=c.registered_tools[stack:get_name()]
    return def and def._mcl_diggroups and def._mcl_diggroups[group]
end
local function accepted_tool(stack)
    return tooldef(stack,"pickaxey") or tooldef(stack,"axey")
end
local function status(pos,message)
    local meta=c.get_meta(pos)
    local target=c.string_to_pos(meta:get_string("target"))
    local active=meta:get_int("enabled")==1
    meta:set_string("infotext","Robô trabalhador — "..message)
    meta:set_string("formspec","formspec_version[4]size[11.8,11.4]"..
        "label[0.5,0.35;Robô trabalhador]"..
        "label[0.5,0.95;Alvo: "..c.formspec_escape(target and c.pos_to_string(target,0) or "não definido").."]"..
        "label[0.5,1.55;Ferramenta]list[context;tool;0.5,1.9;1,1;]"..
        "label[2.7,1.55;Óleo de madeira]list[context;fuel;2.7,1.9;1,1;]"..
        "label[4.5,2.2;Carga: "..meta:get_int("credit").."]"..
        "style[toggle;bgcolor=#A76D17]button[7.2,1.9;4.1,0.8;toggle;"..(active and "Desligar" or "Ligar").."]"..
        "label[0.5,3.25;Mochila — 18 espaços]list[context;backpack;0.5,3.6;9,2;]"..
        "label[0.5,5.95;"..c.formspec_escape(message).."]"..
        "list[current_player;main;0.5,6.8;9,3;9]list[current_player;main;0.5,10;9,1;]"..
        "listring[context;backpack]listring[current_player;main]")
end
local function task(node)
    local n=node.name
    if n=="mcl_core:stone" or n=="mcl_core:cobble" then
        return "pickaxey",ItemStack("mcl_core:cobble")
    elseif n==prefix.."mineral_rock" then
        return "pickaxey",project_world.make_mineral_sample(node.param2)
    elseif c.get_item_group(n,"tree")>0 and c.get_item_group(n,"axey")>0 then
        return "axey",ItemStack(n)
    end
end
local function cycle(pos)
    local meta=c.get_meta(pos)
    local who=meta:get_string("owner")
    if meta:get_int("enabled")~=1 or not api.owned(pos,who) then return end
    local target=c.string_to_pos(meta:get_string("target"))
    if not R.adjacent(pos,target) then status(pos,"Marque um bloco adjacente."); return end
    if c.is_protected(target,who) then status(pos,"Local protegido."); return end
    local node=c.get_node_or_nil(target)
    if not node or node.name=="ignore" then status(pos,"Aguardando área carregada."); return end
    if node.name=="air" or c.get_item_group(node.name,"liquid")>0 then status(pos,"Aguardando o próximo bloco."); return end
    local group,drop=task(node)
    if not group or not drop or drop:is_empty() then status(pos,"Material não permitido."); return end
    local inv=meta:get_inventory()
    local tool=inv:get_stack("tool",1)
    local fuel=inv:get_stack("fuel",1)
    -- Batch felling is all-or-nothing: simulate oil, tool wear and inventory
    -- before removing any log. If the tree is unsafe, retain single-block work.
    if group=="axey" then
        local logs=project_world.tree_plan(target,who)
        if logs then
            local def=tooldef(tool,group)
            if not def or not R.work(def,c.get_item_group(node.name,group),0,true,true) then status(pos,"Ferramenta inadequada."); return end
            local charged=project_world.tree_pay(tool,#logs,def.uses)
            if not charged then status(pos,"Machado sem durabilidade para a árvore."); return end
            local credit=meta:get_int("credit")
            local oil_count=fuel:get_name()==oil and fuel:get_count() or 0
            local used=0
            for i=1,#logs do
                local next_credit,consume=R.fuel(credit,oil_count>used)
                if next_credit==nil then status(pos,"Óleo insuficiente para a árvore."); return end
                credit=next_credit; used=used+consume
            end
            local leaves=project_world.tree_leaves(logs,target,who)
            local drops=project_world.tree_leaf_drops(leaves)
            for _,p in ipairs(logs) do drops[#drops+1]=ItemStack(c.get_node(p).name) end
            local list={}
            for i,s in ipairs(inv:get_list("backpack")) do list[i]=ItemStack(s) end
            for _,s in ipairs(drops) do
                local rest=ItemStack(s)
                for i=1,#list do
                    rest=list[i]:add_item(rest)
                    if rest:is_empty() then break end
                end
                if not rest:is_empty() then status(pos,"Mochila sem espaço para a árvore."); return end
            end
            -- Main thread, no asynchronous mutation between validation and commit.
            for _,p in ipairs(logs) do c.remove_node(p) end
            project_world.tree_clear_leaves(leaves,who)
            if used>0 then fuel:take_item(used); inv:set_stack("fuel",1,fuel) end
            meta:set_int("credit",credit)
            inv:set_stack("tool",1,charged)
            inv:set_list("backpack",list)
            meta:set_int("worked",meta:get_int("worked")+#logs)
            status(pos,charged:is_empty() and "Árvore coletada. Machado quebrou." or ("Árvore coletada: "..#logs.." troncos."))
            return
        end
    end
    local plan,reason=R.work(tooldef(tool,group),c.get_item_group(node.name,group),
        meta:get_int("credit"),fuel:get_name()==oil,inv:room_for_item("backpack",drop))
    if not plan then
        status(pos,({tool="Ferramenta ausente ou inadequada.",full="Mochila cheia.",fuel="Sem óleo de madeira."})[reason])
        return
    end
    -- All checks precede the world mutation; no yield or free successful job.
    c.remove_node(target)
    local after=c.get_node_or_nil(target)
    if not after or after.name~="air" then status(pos,"Não foi possível quebrar o bloco."); return end
    if plan.consume>0 then fuel:take_item(plan.consume); inv:set_stack("fuel",1,fuel) end
    meta:set_int("credit",plan.credit)
    tool:add_wear_by_uses(plan.uses)
    inv:set_stack("tool",1,tool)
    local leftover=inv:add_item("backpack",drop)
    if not leftover:is_empty() then c.add_item(pos,leftover) end
    meta:set_int("worked",meta:get_int("worked")+1)
    status(pos,tool:is_empty() and "Ferramenta quebrou. Substitua para continuar." or ("Blocos coletados: "..meta:get_int("worked")))
end
-- A node-backed humanoid prototype: body, head, arms, legs and visible backpack.
-- Its inventory and order are saved in node metadata; no wandering AI yet.
local steel="default_stone.png^[colorize:#778c96:135"
c.register_node(robot,{
    description="Robô trabalhador",tiles={steel,steel,steel,steel,"default_stone.png^[colorize:#8c6640:145",steel},
    drawtype="nodebox",paramtype="light",paramtype2="facedir",
    node_box={type="fixed",fixed={
        {-0.24,-0.14,-0.17,0.24,0.22,0.17}, -- torso
        {-0.20,0.23,-0.18,0.20,0.49,0.18}, -- head
        {-0.40,-0.19,-0.13,-0.26,0.20,0.13}, -- arm
        {0.26,-0.19,-0.13,0.40,0.20,0.13},
        {-0.23,-0.50,-0.16,-0.04,-0.16,0.16}, -- legs
        {0.04,-0.50,-0.16,0.23,-0.16,0.16},
        {-0.24,-0.16,0.17,0.24,0.24,0.38}, -- backpack on back
    }},
    groups={pickaxey=1,building_block=1},_mcl_hardness=2,_mcl_blast_resistance=6,
    on_construct=function(pos)
        local inv=c.get_meta(pos):get_inventory()
        inv:set_size("tool",1); inv:set_size("fuel",1); inv:set_size("backpack",18)
        status(pos,"Desligado. Use o marcador de trabalho.")
    end,
    after_place_node=function(pos,player)
        if player and player:is_player() then c.get_meta(pos):set_string("owner",player:get_player_name()) end
    end,
    can_dig=function(pos,player)
        local meta=c.get_meta(pos); local inv=meta:get_inventory()
        return allowed(pos,player) and meta:get_int("enabled")==0 and inv:is_empty("tool") and inv:is_empty("fuel") and inv:is_empty("backpack")
    end,
    allow_metadata_inventory_put=function(pos,list,i,stack,player)
        if not allowed(pos,player) then return 0 end
        if list=="tool" and accepted_tool(stack) then return 1 end
        if list=="fuel" and stack:get_name()==oil then return stack:get_count() end
        return 0
    end,
    allow_metadata_inventory_take=function(pos,list,i,stack,player)
        return allowed(pos,player) and stack:get_count() or 0
    end,
    allow_metadata_inventory_move=function() return 0 end,
    on_receive_fields=function(pos,formname,fields,player)
        if fields.toggle and allowed(pos,player) then
            local meta=c.get_meta(pos)
            meta:set_int("enabled",1-meta:get_int("enabled"))
            status(pos,meta:get_int("enabled")==1 and "Ligado." or "Desligado.")
        end
    end,
})
c.register_abm({label="Robô trabalhador",nodenames={robot},interval=2,chance=1,catch_up=false,action=cycle})
c.register_craftitem(marker,{
    description="Marcador de trabalho do robô",inventory_image="default_stick.png^[colorize:#d7b16d:100",stack_max=1,
    on_use=function(stack,user,pointed)
        if not user or not user:is_player() or not pointed or pointed.type~="node" then return stack end
        local pos=pointed.under
        local pmeta=user:get_meta()
        local who=user:get_player_name()
        local node=c.get_node_or_nil(pos)
        if node and node.name==robot then
            if allowed(pos,user) then
                pmeta:set_string("project_worker_selection",c.pos_to_string(pos,0))
                c.chat_send_player(who,"Robô selecionado. Marque o bloco ao lado dele.")
            end
            return stack
        end
        local selected=c.string_to_pos(pmeta:get_string("project_worker_selection"))
        local selected_node=selected and c.get_node_or_nil(selected)
        if not selected_node or selected_node.name~=robot or not allowed(selected,user) then
            c.chat_send_player(who,"Selecione primeiro seu robô."); return stack
        end
        if not R.adjacent(selected,pos) or c.is_protected(pos,who) then
            c.chat_send_player(who,"Escolha um bloco adjacente e desprotegido."); return stack
        end
        local meta=c.get_meta(selected)
        meta:set_string("target",c.pos_to_string(pos,0))
        status(selected,"Local de trabalho definido.")
        pmeta:set_string("project_worker_selection","")
        c.chat_send_player(who,"Local definido. O robô só trabalhará neste bloco.")
        return stack
    end,
})
c.register_craftitem(prefix.."wood_charge",{description="Madeira preparada para extração de óleo",inventory_image="default_wood.png^[colorize:#6b4a28:90"})
c.register_craftitem(oil,{description="Óleo de madeira",inventory_image="default_clay_lump.png^[colorize:#a76b1d:150",stack_max=64})
-- Existing furnace consumes its ordinary fuel: oil is never a free craft.
c.register_craft({type="shapeless",output=prefix.."wood_charge",recipe={"group:tree","mcl_core:stick"}})
c.register_craft({type="cooking",output=oil,recipe=prefix.."wood_charge",cooktime=8})
c.register_craft({output=robot,recipe={
    {"mcl_core:iron_ingot","mcl_copper:copper_ingot","mcl_core:iron_ingot"},
    {"mcl_core:iron_ingot","mcl_chests:chest","mcl_core:iron_ingot"},
    {"mcl_core:iron_ingot","","mcl_core:iron_ingot"},
}})
-- Use the native chest item in the recipe.
c.register_craft({output=marker,recipe={{"mcl_copper:copper_ingot"},{"mcl_core:stick"}}})
