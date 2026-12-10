-- SPDX-License-Identifier: GPL-3.0-or-later
local G,P=...
local c=core
local metals={"iron","copper","gold","nickel"}
local images={iron="default_steel_ingot.png",copper="mcl_copper_ingot.png",gold="default_gold_ingot.png",nickel="default_steel_ingot.png^[colorize:#8e9d88:45"}
local ingots={iron="mcl_core:iron_ingot",copper="mcl_copper:copper_ingot",gold="mcl_core:gold_ingot",nickel="project_world:nickel_ingot"}
local prefix="project_world:"
local tiers={
    {name="separator",label="Separador mineral",efficiency=40,seconds=4},
    {name="refinery",label="Refinaria mineral",efficiency=85,seconds=3},
}
local function nine(item)
    return {{item,item,item},{item,item,item},{item,item,item}}
end
c.register_craftitem(ingots.nickel,{description="Lingote de níquel",inventory_image=images.nickel})
for _,metal in ipairs(metals) do
    local grain=prefix..metal.."_grain"
    local pellet=prefix..metal.."_pellet"
    c.register_craftitem(grain,{
        description="Grânulo de "..G.labels[metal].." (1 unidade)",
        inventory_image="default_flint.png^[colorize:"..({iron="#b7bdc3",copper="#c17a44",gold="#e6be40",nickel="#8e9d88"})[metal]..":180",
        stack_max=99,
    })
    c.register_craftitem(pellet,{description="Pelota de "..G.labels[metal].." (9 unidades)",inventory_image=images[metal].."^[resize:8x8"})
    c.register_craft({output=pellet,recipe=nine(grain)})
    c.register_craft({output=ingots[metal],recipe=nine(pellet)})
end
c.register_craftitem(prefix.."tailings",{
    description="Rejeito mineral",
    inventory_image="default_gravel.png^[colorize:#78634c:65",
    stack_max=1,
})
local function read_mass(stack)
    if stack:get_name()==prefix.."raw_ore" then
        return G.profile(stack:get_meta():get_int("profile"))
    elseif stack:get_name()==prefix.."tailings" then
        return P.decode(stack:get_meta():get_string("mass"))
    end
end
local function make_residue(mass)
    local stack=ItemStack(prefix.."tailings")
    stack:get_meta():set_string("mass",P.encode(mass))
    local lines={"Rejeito mineral (unidades restantes)"}
    for _,metal in ipairs(G.metals) do
        lines[#lines+1]=G.labels[metal]..": "..mass[metal]
    end
    stack:get_meta():set_string("description",table.concat(lines,"\n"))
    return stack
end
local function fuel_ok(stack)
    return stack:get_name()=="mcl_core:charcoal_lump" or stack:get_name()=="mcl_core:coal_lump"
end
local function allowed(pos,player)
    return player and player:is_player() and not c.is_protected(pos,player:get_player_name())
end
local function accept(list,stack)
    if list=="input" then return read_mass(stack) and stack:get_count() or 0 end
    if list=="fuel" then return fuel_ok(stack) and stack:get_count() or 0 end
    return 0
end
local function plan(inv,tier)
    local input=inv:get_stack("input",1)
    local mass=read_mass(input)
    if not mass then return nil,"Coloque uma rocha mineral ou um rejeito válido." end
    local fuel=inv:get_stack("fuel",1)
    if not fuel_ok(fuel) then return nil,"Insira carvão mineral ou vegetal." end
    local result,err=P.plan(mass,tier.efficiency)
    if not result then return nil,err=="depleted" and "Nenhum metal recuperável neste estágio." or "Amostra inválida." end
    local outputs={}
    for i,metal in ipairs(metals) do
        local current=inv:get_stack("output",i)
        local count=result.metals[metal]
        if count>0 then
            local new=ItemStack(prefix..metal.."_grain "..count)
            local left=current:add_item(new)
            if not left:is_empty() then return nil,"Retire os metais acumulados." end
        end
        outputs[i]=current
    end
    local residue
    local sum=0
    for _,k in ipairs(G.metals) do sum=sum+result.residue[k] end
    if sum>0 then
        if not inv:is_empty("residue") then return nil,"Retire o rejeito anterior." end
        residue=make_residue(result.residue)
    end
    return {outputs=outputs,residue=residue,input=input,fuel=fuel}
end
local function formspec(tier,status)
    return "formspec_version[4]size[11,9.3]"..
        "label[0.4,0.35;"..c.formspec_escape(tier.label).." - "..tier.efficiency.."%]"..
        "label[0.5,1.05;Rocha / rejeito]list[context;input;0.5,1.4;1,1;]"..
        "label[3.1,1.05;Combustível]list[context;fuel;3.1,1.4;1,1;]"..
        "style[start;bgcolor=#A76D17]button[5.15,1.4;5.25,0.8;start;Processar lote]"..
        "label[0.5,2.75;Ferro     Cobre     Ouro      Níquel]"..
        "list[context;output;0.5,3.15;4,1;]"..
        "label[6.7,2.75;Rejeito]list[context;residue;6.7,3.15;1,1;]"..
        "label[0.5,4.6;"..c.formspec_escape(status).."]"..
        "list[current_player;main;0.5,5.1;9,3;9]"..
        "list[current_player;main;0.5,8.1;9,1;]"..
        "listring[context;input]listring[current_player;main]"
end
local function status(pos,tier,message)
    local meta=c.get_meta(pos)
    meta:set_string("formspec",formspec(tier,message))
    meta:set_string("infotext",tier.label.." — "..message)
end
for _,definition in ipairs(tiers) do
    local tier=definition
    c.register_node(prefix..tier.name,{
        description=tier.label,
        tiles={"default_stone.png^[colorize:#616b75:85","default_stone.png^[colorize:#343e45:80","default_stone.png^[colorize:#8f7958:65"},
        groups={pickaxey=1,building_block=1,material_stone=1},
        _mcl_hardness=3,
        _mcl_blast_resistance=6,
        on_construct=function(pos)
            local inv=c.get_meta(pos):get_inventory()
            inv:set_size("input",1)
            inv:set_size("fuel",1)
            inv:set_size("output",4)
            inv:set_size("residue",1)
            status(pos,tier,"Pronto.")
        end,
        can_dig=function(pos,player)
            if not allowed(pos,player) then return false end
            local inv=c.get_meta(pos):get_inventory()
            return not c.get_node_timer(pos):is_started() and inv:is_empty("input") and inv:is_empty("fuel") and inv:is_empty("output") and inv:is_empty("residue")
        end,
        allow_metadata_inventory_put=function(pos,list,index,stack,player)
            return allowed(pos,player) and accept(list,stack) or 0
        end,
        allow_metadata_inventory_take=function(pos,list,index,stack,player)
            return allowed(pos,player) and stack:get_count() or 0
        end,
        allow_metadata_inventory_move=function(pos,from,fi,to,ti,count,player)
            if not allowed(pos,player) then return 0 end
            local stack=c.get_meta(pos):get_inventory():get_stack(from,fi)
            return math.min(count,accept(to,stack))
        end,
        on_receive_fields=function(pos,formname,fields,player)
            if not fields.start or not allowed(pos,player) then return end
            local timer=c.get_node_timer(pos)
            if timer:is_started() then return end
            local batch,err=plan(c.get_meta(pos):get_inventory(),tier)
            if not batch then status(pos,tier,err); return end
            status(pos,tier,"Processando...")
            timer:start(tier.seconds)
        end,
        on_timer=function(pos)
            local inv=c.get_meta(pos):get_inventory()
            -- Recheck every slot at completion. No fuel or ore consumed if blocked.
            local batch,err=plan(inv,tier)
            if not batch then status(pos,tier,err); return false end
            batch.input:take_item(1)
            batch.fuel:take_item(1)
            inv:set_stack("input",1,batch.input)
            inv:set_stack("fuel",1,batch.fuel)
            for i,stack in ipairs(batch.outputs) do inv:set_stack("output",i,stack) end
            if batch.residue then inv:set_stack("residue",1,batch.residue) end
            status(pos,tier,"Lote concluído.")
            return false
        end,
    })
end
c.register_craft({output=prefix.."separator",recipe={{"mcl_core:cobble","mcl_core:stick","mcl_core:cobble"},{"mcl_core:cobble","","mcl_core:cobble"},{"mcl_core:cobble","mcl_core:cobble","mcl_core:cobble"}}})
c.register_craft({output=prefix.."refinery",recipe={{"mcl_core:iron_ingot","mcl_core:iron_ingot","mcl_core:iron_ingot"},{"mcl_core:iron_ingot",prefix.."separator","mcl_core:iron_ingot"},{"mcl_core:cobble","mcl_core:cobble","mcl_core:cobble"}}})
