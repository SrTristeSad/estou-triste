-- SPDX-License-Identifier: GPL-3.0-or-later
local G,P,M=...
local c=core
local prefix="project_world:"
local metals=M.metals
local colors={iron="#b7bdc3",copper="#c17a44",gold="#e6be40",nickel="#8e9d88"}
local images={iron="default_steel_ingot.png",copper="mcl_copper_ingot.png",gold="default_gold_ingot.png",nickel="default_steel_ingot.png^[colorize:#8e9d88:45"}
local ingots={iron="mcl_core:iron_ingot",copper="mcl_copper:copper_ingot",gold="mcl_core:gold_ingot",nickel=prefix.."nickel_ingot"}
local tiers={
    {name="crusher",label="Triturador",kind="crush",seconds=3,color="#71818b"},
    {name="separator",label="Separador mineral",kind="separate",efficiency=40,seconds=4,color="#a28c65"},
    {name="refinery",label="Separador avançado",kind="separate",efficiency=85,seconds=3,color="#5d8993"},
    {name="metallurgical_furnace",label="Forno metalúrgico",kind="melt",seconds=6,color="#b05b32"},
    {name="casting_machine",label="Fundição",kind="cast",seconds=4,color="#78816a"},
}
local solid={}
local machine_defs={}
local capacity=324
local function key(direction,metal) return "liquid_"..direction.."_"..metal end
c.register_craftitem(ingots.nickel,{description="Lingote de níquel",inventory_image=images.nickel})
for _,metal in ipairs(metals) do
    local grain=prefix..metal.."_grain"
    local pellet=prefix..metal.."_pellet"
    solid[grain]={metal=metal,unit=1}
    solid[pellet]={metal=metal,unit=9}
    c.register_craftitem(grain,{
        description="Concentrado de "..G.labels[metal].." (1 unidade)",
        inventory_image="default_flint.png^[colorize:"..colors[metal]..":180",stack_max=99,
    })
    -- Preserve legacy save items, but remove all direct ingot recipes.
    c.register_craftitem(pellet,{description="Pelota antiga de "..G.labels[metal].." (9 unidades)",inventory_image=images[metal],groups={not_in_creative_inventory=1}})
end
c.register_craftitem(prefix.."crushed_ore",{description="Rocha triturada",inventory_image="default_gravel.png^[colorize:#a58e72:65",stack_max=64})
c.register_craftitem(prefix.."tailings",{description="Rejeito mineral",inventory_image="default_gravel.png^[colorize:#78634c:65",stack_max=1})
c.register_craftitem(prefix.."crucible",{description="Cadinho refratário vazio",inventory_image="default_clay_lump.png^[colorize:#5c5953:65",stack_max=16})
c.register_craftitem(prefix.."molten_metal",{description="Cadinho de metal líquido",inventory_image="default_lava.png",stack_max=1,groups={not_in_creative_inventory=1}})
local function read_mass(stack)
    local name=stack:get_name()
    if name==prefix.."raw_ore" or name==prefix.."crushed_ore" then
        return G.profile(stack:get_meta():get_int("profile"))
    elseif name==prefix.."tailings" then
        return P.decode(stack:get_meta():get_string("mass"))
    end
end
local function make_residue(mass)
    local stack=ItemStack(prefix.."tailings")
    stack:get_meta():set_string("mass",P.encode(mass))
    local lines={"Rejeito mineral (unidades restantes)"}
    for _,k in ipairs(G.metals) do lines[#lines+1]=G.labels[k]..": "..mass[k] end
    stack:get_meta():set_string("description",table.concat(lines,"\n"))
    return stack
end
local function make_liquid(metal,amount)
    assert(M.valid_liquid(metal,amount))
    local stack=ItemStack(prefix.."molten_metal")
    local meta=stack:get_meta()
    meta:set_string("metal",metal)
    meta:set_int("amount",amount)
    meta:set_string("description","Metal líquido: "..G.labels[metal].." ("..amount.." unidades)")
    return stack
end
local function read_liquid(stack)
    if stack:get_name()~=prefix.."molten_metal" then return nil end
    local meta=stack:get_meta()
    local metal,amount=meta:get_string("metal"),meta:get_int("amount")
    if M.valid_liquid(metal,amount) then return metal,amount end
end
local function fuel_ok(stack)
    return stack:get_name()=="mcl_core:charcoal_lump" or stack:get_name()=="mcl_core:coal_lump"
end
local function allowed(pos,player)
    return player and player:is_player() and not c.is_protected(pos,player:get_player_name())
end
local function accept(tier,list,stack)
    local name=stack:get_name()
    if list=="fuel" then return fuel_ok(stack) and stack:get_count() or 0 end
    if list=="vessel" and (tier.kind=="melt" or tier.kind=="cast") then
        return name==prefix.."crucible" and stack:get_count() or 0
    end
    if list~="input" then return 0 end
    if tier.kind=="crush" then return name==prefix.."raw_ore" and read_mass(stack) and stack:get_count() or 0 end
    if tier.kind=="separate" then
        return (name==prefix.."crushed_ore" or name==prefix.."tailings") and read_mass(stack) and stack:get_count() or 0
    end
    if tier.kind=="melt" then return solid[name] and stack:get_count() or 0 end
    if tier.kind=="cast" then return read_liquid(stack) and stack:get_count() or 0 end
    return 0
end

-- Build a transaction using copies of every touched stack. Never consume inputs
-- until all outputs fit. The server event loop commits it without yielding.
local function plan(meta,tier,drain)
    local inv=meta:get_inventory()
    local changes,buffers={},{}
    local function slot(list,i)
        local key=list..":"..i
        if not changes[key] then changes[key]={list=list,i=i,stack=inv:get_stack(list,i)} end
        return changes[key].stack
    end
    local function output(list,i,stack)
        return slot(list,i):add_item(stack):is_empty()
    end
    local input=slot("input",1)
    local fuel=slot("fuel",1)
    local vessel=slot("vessel",1)
    local kind=tier.kind
    local network=meta:get_int("pipe_mode")==1
    if drain then
        if kind~="cast" then return nil,"Operação inválida." end
        if vessel:get_name()~=prefix.."crucible" then return nil,"Insira um cadinho vazio." end
        for _,metal in ipairs(metals) do
            local n=meta:get_int("buffer_"..metal)
            if M.valid_liquid(metal,n) then
                if not output("returned",1,make_liquid(metal,n)) then return nil,"Retire o cadinho de saída." end
                vessel:take_item(1)
                buffers[metal]=0
                return {changes=changes,buffers=buffers}
            end
        end
        return nil,"Não há metal líquido residual."
    end
    local pipe_metal,pipe_amount
    if kind=="cast" and network then
        for _,k in ipairs(metals) do
            local n=meta:get_int(key("in",k))
            if n>0 then pipe_metal=k; pipe_amount=math.min(n,M.vessel_capacity); break end
        end
        if not pipe_metal then return nil,"Aguardando metal líquido pela tubulação." end
    elseif accept(tier,"input",input)==0 then return nil,"Insira o material correto." end
    if not fuel_ok(fuel) then return nil,"Insira carvão mineral ou vegetal." end
    local used=1
    if kind=="crush" then
        local crushed=ItemStack(prefix.."crushed_ore")
        crushed:get_meta():set_int("profile",input:get_meta():get_int("profile"))
        if not output("output",1,crushed) then return nil,"Retire o material triturado." end
    elseif kind=="separate" then
        local result,err=P.plan(read_mass(input),tier.efficiency)
        if not result then return nil,err=="depleted" and "Nenhum metal recuperável neste estágio." or "Amostra inválida." end
        for i,metal in ipairs(metals) do
            local count=result.metals[metal]
            if count>0 and not output("output",i,ItemStack(prefix..metal.."_grain "..count)) then return nil,"Retire os concentrados acumulados." end
        end
        local total=0
        for _,k in ipairs(G.metals) do total=total+result.residue[k] end
        if total>0 and not output("residue",1,make_residue(result.residue)) then return nil,"Retire o rejeito anterior." end
    elseif kind=="melt" then
        local def=solid[input:get_name()]
        local result=assert(M.melt(def.metal,input:get_count(),def.unit))
        if network then
            local k=key("out",result.metal)
            local n=meta:get_int(k)+result.amount
            if n>capacity then return nil,"Reservatório do forno cheio." end
            buffers[k]=n
        else
            if vessel:get_name()~=prefix.."crucible" then return nil,"Insira um cadinho refratário vazio." end
            if not output("output",1,make_liquid(result.metal,result.amount)) then return nil,"Retire o cadinho de metal líquido." end
            vessel:take_item(1)
        end
        used=result.used
    elseif kind=="cast" then
        local metal,amount=pipe_metal,pipe_amount
        if not metal then metal,amount=read_liquid(input) end
        local result=M.cast(metal,amount,meta:get_int("buffer_"..metal))
        if not result then return nil,"Reserva líquida inválida." end
        local i
        for j,k in ipairs(metals) do if k==metal then i=j; break end end
        if result.ingots>0 and not output("output",i,ItemStack(ingots[metal].." "..result.ingots)) then return nil,"Retire os lingotes acumulados." end
        if network then
            local k=key("in",metal)
            buffers[k]=meta:get_int(k)-amount
            used=0
        elseif not output("returned",1,ItemStack(prefix.."crucible")) then return nil,"Retire os cadinhos vazios." end
        buffers[metal]=result.remaining
    end
    if used>0 then input:take_item(used) end
    fuel:take_item(1)
    return {changes=changes,buffers=buffers}
end
local function commit(meta,batch)
    local inv=meta:get_inventory()
    for _,entry in pairs(batch.changes) do inv:set_stack(entry.list,entry.i,entry.stack) end
    for k,v in pairs(batch.buffers) do meta:set_int(k:sub(1,7)=="liquid_" and k or "buffer_"..k,v) end
end
local function formspec(tier,meta,message)
    local f={"formspec_version[4]size[11.8,10.2]",
        "label[0.4,0.35;"..c.formspec_escape(tier.label)..(tier.efficiency and " - "..tier.efficiency.."%" or "").."]",
        "label[0.5,0.95;Entrada]list[context;input;0.5,1.3;1,1;]",
        "style[start;bgcolor=#A76D17]button[7.1,1.3;4.1,0.8;start;Processar]",
        "label[0.5,2.55;Saída]list[context;output;0.5,2.9;4,1;]",
        "label[0.5,5.25;"..c.formspec_escape(message).."]",
        "list[current_player;main;0.5,5.9;9,3;9]list[current_player;main;0.5,9;9,1;]",
        "listring[context;input]listring[current_player;main]"}
    f[#f+1]="label[2.5,0.95;Combustível]list[context;fuel;2.5,1.3;1,1;]"
    if tier.kind=="melt" or tier.kind=="cast" then f[#f+1]="label[4.6,0.95;Cadinho]list[context;vessel;4.6,1.3;1,1;]" end
    if tier.kind=="separate" then f[#f+1]="label[6,2.55;Rejeito]list[context;residue;6,2.9;1,1;]" end
    if tier.kind=="cast" then
        f[#f+1]="label[6,2.55;Cadinho de saída]list[context;returned;6,2.9;1,1;]"
        f[#f+1]="button[7.5,3;3.7,0.75;drain;Retirar sobra]"
        local values={}
        for _,k in ipairs(metals) do values[#values+1]=G.labels[k]..": "..meta:get_int("buffer_"..k) end
        f[#f+1]="label[0.5,4.65;Reserva líquida: "..c.formspec_escape(table.concat(values," | ")).."]"
    end
    f[#f+1]="button[7.1,0.3;4.1,0.65;auto;Automático: "..(meta:get_int("auto")==1 and "SIM" or "NÃO").."]"
    if tier.kind=="melt" or tier.kind=="cast" then
        f[#f+1]="button[7.1,2.15;4.1,0.65;pipe_mode;Tubulação: "..(meta:get_int("pipe_mode")==1 and "SIM" or "NÃO").."]"
        local v={}
        for _,k in ipairs(metals) do v[#v+1]=G.labels[k]..": "..meta:get_int(key(tier.kind=="melt" and "out" or "in",k)) end
        f[#f+1]="label[0.5,4.15;Rede: "..c.formspec_escape(table.concat(v," | ")).."]"
    end
    return table.concat(f)
end
local function status(pos,tier,message)
    local meta=c.get_meta(pos)
    meta:set_string("formspec",formspec(tier,meta,message))
    meta:set_string("infotext",tier.label.." — "..message)
end
local sizes={input=1,fuel=1,output=4,residue=1,vessel=1,returned=1}
local function ensure(pos,tier)
    local inv=c.get_meta(pos):get_inventory()
    for name,size in pairs(sizes) do if inv:get_size(name)<size then inv:set_size(name,size) end end
    status(pos,tier,"Pronto.")
end
for _,definition in ipairs(tiers) do
    local tier=definition
    machine_defs[prefix..tier.name]=tier
    c.register_node(prefix..tier.name,{
        description=tier.label,
        tiles={"default_stone.png^[colorize:"..tier.color..":105","default_stone.png^[colorize:#343e45:80","default_stone.png^[colorize:"..tier.color..":65"},
        groups={pickaxey=1,building_block=1,material_stone=1,project_industrial_machine=1},
        _mcl_hardness=3,_mcl_blast_resistance=6,
        on_construct=function(pos) ensure(pos,tier) end,
        after_place_node=function(pos,player) if player and player:is_player() then c.get_meta(pos):set_string("owner",player:get_player_name()) end end,
        can_dig=function(pos,player)
            if not allowed(pos,player) or c.get_node_timer(pos):is_started() then return false end
            local meta=c.get_meta(pos)
            for list in pairs(sizes) do if not meta:get_inventory():is_empty(list) then return false end end
            for _,k in ipairs(metals) do if meta:get_int("buffer_"..k)~=0 or meta:get_int(key("in",k))~=0 or meta:get_int(key("out",k))~=0 then return false end end
            return true
        end,
        allow_metadata_inventory_put=function(pos,list,i,stack,player)
            return allowed(pos,player) and accept(tier,list,stack) or 0
        end,
        allow_metadata_inventory_take=function(pos,list,i,stack,player)
            return allowed(pos,player) and stack:get_count() or 0
        end,
        allow_metadata_inventory_move=function(pos,from,fi,to,ti,count,player)
            if not allowed(pos,player) then return 0 end
            return math.min(count,accept(tier,to,c.get_meta(pos):get_inventory():get_stack(from,fi)))
        end,
        on_receive_fields=function(pos,formname,fields,player)
            if not allowed(pos,player) then return end
            local timer=c.get_node_timer(pos)
            if timer:is_started() then return end
            local meta=c.get_meta(pos)
            local owner=meta:get_string("owner")
            local name=player:get_player_name()
            if fields.auto or fields.pipe_mode then
                if owner~="" and owner~=name then return end
                if owner=="" then meta:set_string("owner",name) end
                if fields.auto then
                    meta:set_int("auto",1-meta:get_int("auto"))
                elseif tier.kind=="melt" or tier.kind=="cast" then
                    if meta:get_int("pipe_mode")==1 then
                        for _,k in ipairs(metals) do
                            if meta:get_int(key("in",k))>0 or meta:get_int(key("out",k))>0 then status(pos,tier,"Esvazie a rede antes de trocar de modo."); return end
                        end
                    end
                    meta:set_int("pipe_mode",1-meta:get_int("pipe_mode"))
                end
                status(pos,tier,"Configuração atualizada.")
                return
            end
            if fields.drain and tier.kind=="cast" then
                local meta=c.get_meta(pos)
                local batch,err=plan(meta,tier,true)
                if batch then commit(meta,batch); status(pos,tier,"Sobra retirada.") else status(pos,tier,err) end
            elseif fields.start then
                local batch,err=plan(c.get_meta(pos),tier)
                if not batch then status(pos,tier,err); return end
                status(pos,tier,"Processando...")
                timer:start(tier.seconds)
            end
        end,
        on_timer=function(pos)
            local meta=c.get_meta(pos)
            local batch,err=plan(meta,tier)
            if not batch then status(pos,tier,err); return false end
            commit(meta,batch)
            status(pos,tier,"Lote concluído.")
            return false
        end,
    })
    c.register_lbm({name=prefix.."industrial_v2_"..tier.name,nodenames={prefix..tier.name},run_at_every_load=false,
        action=function(pos) c.get_node_timer(pos):stop(); ensure(pos,tier) end})
end
-- Public logistics interface. All transfers are synchronous and bounded.
local api={metals=metals,capacity=capacity}
project_world.industrial=api
function api.machine(pos)
    local node=c.get_node_or_nil(pos)
    return node and machine_defs[node.name]
end
function api.owned(pos,owner)
    return owner~="" and c.get_node_or_nil(pos)~=nil and c.get_meta(pos):get_string("owner")==owner and not c.is_protected(pos,owner)
end
function api.fluid(pos,role,metal)
    local tier=api.machine(pos)
    if not tier or (role=="source" and tier.kind~="melt") or (role=="sink" and tier.kind~="cast") then return nil end
    local meta=c.get_meta(pos)
    if meta:get_int("pipe_mode")~=1 then return nil end
    local k=key(role=="source" and "out" or "in",metal)
    local n=meta:get_int(k)
    return {amount=n,capacity=capacity,set=function(amount)
        meta:set_int(k,amount)
        if not c.get_node_timer(pos):is_started() then status(pos,tier,"Rede conectada.") end
    end}
end
function api.solid_source(pos)
    local tier=api.machine(pos)
    if not tier then return nil end
    return c.get_meta(pos):get_inventory(),{"output","residue","returned"}
end
function api.solid_sink(pos,stack)
    local tier=api.machine(pos)
    if not tier then return nil end
    for _,list in ipairs({"input","fuel","vessel"}) do
        if accept(tier,list,stack)>0 then return c.get_meta(pos):get_inventory(),list end
    end
end
c.register_abm({label="Automação industrial",nodenames={"group:project_industrial_machine"},interval=2,chance=1,catch_up=false,
    action=function(pos,node)
        local meta=c.get_meta(pos)
        if meta:get_int("auto")~=1 or not api.owned(pos,meta:get_string("owner")) then return end
        local timer=c.get_node_timer(pos)
        local tier=machine_defs[node.name]
        if tier and not timer:is_started() then
            local batch=plan(meta,tier)
            if batch then status(pos,tier,"Processando automaticamente..."); timer:start(tier.seconds) end
        end
    end})
c.register_lbm({name=prefix.."casting_fuel_v1",nodenames={prefix.."casting_machine"},run_at_every_load=false,
    action=function(pos) status(pos,machine_defs[prefix.."casting_machine"],"Fundição: abasteça com carvão.") end})
local cobble,stick,iron="mcl_core:cobble","mcl_core:stick","mcl_core:iron_ingot"
local function craft(name,recipe) c.register_craft({output=prefix..name,recipe=recipe}) end
craft("crusher",{{cobble,stick,cobble},{cobble,"",cobble},{cobble,cobble,cobble}})
craft("separator",{{cobble,"",cobble},{stick,cobble,stick},{cobble,cobble,cobble}})
craft("refinery",{{iron,iron,iron},{iron,prefix.."separator",iron},{cobble,cobble,cobble}})
craft("metallurgical_furnace",{{cobble,cobble,cobble},{cobble,"mcl_core:charcoal_lump",cobble},{cobble,cobble,cobble}})
craft("casting_machine",{{cobble,"",cobble},{cobble,stick,cobble},{stick,cobble,stick}})
craft("crucible",{{cobble,"",cobble},{"",cobble,""}})
