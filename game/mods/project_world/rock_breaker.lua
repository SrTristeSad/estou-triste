-- SPDX-License-Identifier: GPL-3.0-or-later
local R=...
local c=core
local api=project_world.industrial
local name="project_world:rock_breaker"
local function facing(node)
    local d=c.facedir_to_dir(node.param2)
    return {x=-d.x,y=-d.y,z=-d.z}
end
local function allowed(pos,player)
    return player and player:is_player() and api.owned(pos,player:get_player_name())
end
local function fuel_ok(stack)
    local n=stack:get_name()
    return n=="mcl_core:coal_lump" or n=="mcl_core:charcoal_lump"
end
local function status(pos,message)
    local meta=c.get_meta(pos)
    local active=meta:get_int("enabled")==1
    meta:set_string("infotext","Mineradora automática — "..message)
    meta:set_string("formspec","formspec_version[4]size[11.8,10.1]"..
        "label[0.5,0.35;Mineradora automática de pedra]"..
        "label[0.5,1.0;Alcance: 8 blocos | 1 bloco a cada 2 s]"..
        "label[0.5,1.65;Combustível]list[context;fuel;0.5,2;1,1;]"..
        "label[2,1.65;Carga restante: "..meta:get_int("credit").."]"..
        "style[toggle;bgcolor=#A76D17]button[6.5,2;4.5,0.8;toggle;"..(active and "Desligar" or "Ligar").."]"..
        "label[0.5,3.35;Minério bruto — saída traseira]list[context;ore;0.5,3.7;4,1;]"..
        "label[6,3.35;Pedregulho — saídas laterais]list[context;stone;6,3.7;4,1;]"..
        "label[0.5,5.15;"..c.formspec_escape(message).."]"..
        "list[current_player;main;0.5,5.65;9,3;9]list[current_player;main;0.5,8.75;9,1;]"..
        "listring[context;fuel]listring[current_player;main]")
end
local function cycle(pos,node)
    local meta=c.get_meta(pos)
    local who=meta:get_string("owner")
    if meta:get_int("enabled")~=1 or not api.owned(pos,who) then return end
    local target,kind=R.target(pos,facing(node),function(p)
        if c.is_protected(p,who) then return nil,true end
        local n=c.get_node_or_nil(p)
        return n and n.name,false
    end)
    if not target then
        status(pos,({blocked="Área protegida ou descarregada.",obstacle="Obstáculo não minerável.",empty="Nenhuma rocha no alcance."})[kind])
        return
    end
    -- Only the two explicitly supported terrain nodes are removed.
    local old=c.get_node_or_nil(target)
    if not old then return end
    local item
    if kind=="ore" and old.name=="project_world:mineral_rock" then
        item=project_world.make_mineral_sample(old.param2)
        if not item then status(pos,"Perfil mineral inválido."); return end
    elseif kind=="stone" and old.name=="mcl_core:stone" then
        item=ItemStack("mcl_core:cobble")
    else return end
    local inv=meta:get_inventory()
    local fuel=inv:get_stack("fuel",1)
    local credit,consume=R.fuel(meta:get_int("credit"),fuel_ok(fuel))
    if credit==nil then status(pos,"Sem combustível."); return end
    if not inv:room_for_item(kind,item) then status(pos,"Saída cheia: "..(kind=="ore" and "minério" or "pedregulho").."."); return end
    if c.is_protected(target,who) then return end
    -- No yielding between the capacity check, terrain removal and inventory commit.
    c.remove_node(target)
    local after=c.get_node_or_nil(target)
    if not after or after.name~="air" then status(pos,"Não foi possível quebrar a rocha."); return end
    local rest=inv:add_item(kind,item)
    if not rest:is_empty() then c.add_item(pos,rest) end
    if consume>0 then fuel:take_item(consume); inv:set_stack("fuel",1,fuel) end
    meta:set_int("credit",credit)
    meta:set_int("mined",meta:get_int("mined")+1)
    status(pos,"Extraídos: "..meta:get_int("mined").." blocos.")
end
local steel="default_stone.png^[colorize:#626e78:135"
c.register_node(name,{
    description="Mineradora automática de pedra (broca na face dourada)",
    tiles={steel,steel,steel,steel,steel,"default_stone.png^[colorize:#c8a04e:170"},
    paramtype2="facedir",
    groups={pickaxey=1,building_block=1,material_stone=1},
    _mcl_hardness=3,_mcl_blast_resistance=6,
    on_construct=function(pos)
        local inv=c.get_meta(pos):get_inventory()
        inv:set_size("fuel",1); inv:set_size("ore",4); inv:set_size("stone",4)
        status(pos,"Desligada.")
    end,
    after_place_node=function(pos,player)
        if player and player:is_player() then c.get_meta(pos):set_string("owner",player:get_player_name()) end
    end,
    can_dig=function(pos,player)
        local meta=c.get_meta(pos)
        local inv=meta:get_inventory()
        return allowed(pos,player) and meta:get_int("enabled")==0 and inv:is_empty("fuel") and inv:is_empty("ore") and inv:is_empty("stone")
    end,
    allow_metadata_inventory_put=function(pos,list,index,stack,player)
        return allowed(pos,player) and list=="fuel" and fuel_ok(stack) and stack:get_count() or 0
    end,
    allow_metadata_inventory_take=function(pos,list,index,stack,player)
        return allowed(pos,player) and stack:get_count() or 0
    end,
    allow_metadata_inventory_move=function() return 0 end,
    on_receive_fields=function(pos,formname,fields,player)
        if fields.toggle and allowed(pos,player) then
            local meta=c.get_meta(pos)
            local enabled=1-meta:get_int("enabled")
            meta:set_int("enabled",enabled)
            status(pos,enabled==1 and "Ligada." or "Desligada.")
        end
    end,
})
c.register_abm({label="Mineradora de pedra",nodenames={name},interval=2,chance=1,catch_up=false,action=cycle})
-- Extend the existing solid logistics adapter, preserving all other machines.
local previous_source=api.solid_source
function api.solid_source(pos,destination)
    local node=c.get_node_or_nil(pos)
    if not node or node.name~=name then return previous_source(pos,destination) end
    if not destination then return c.get_meta(pos):get_inventory(),{"ore","stone"} end
    local d=facing(node)
    local dot=(destination.x-pos.x)*d.x+(destination.y-pos.y)*d.y+(destination.z-pos.z)*d.z
    if dot>0 then return nil end -- drilling face
    return c.get_meta(pos):get_inventory(),{dot<0 and "ore" or "stone"}
end
local previous_sink=api.solid_sink
function api.solid_sink(pos,stack)
    local node=c.get_node_or_nil(pos)
    if not node or node.name~=name then return previous_sink(pos,stack) end
    if fuel_ok(stack) then return c.get_meta(pos):get_inventory(),"fuel" end
end
c.register_craft({output=name,recipe={
    {"mcl_core:iron_ingot","mcl_tools:pick_iron","mcl_core:iron_ingot"},
    {"mcl_copper:copper_ingot","project_world:crusher","mcl_copper:copper_ingot"},
    {"mcl_core:cobble","mcl_core:iron_ingot","mcl_core:cobble"},
}})
