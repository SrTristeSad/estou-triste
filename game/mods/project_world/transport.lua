-- SPDX-License-Identifier: GPL-3.0-or-later
local G,M,L=...
local c=core
local api=project_world.industrial
local prefix="project_world:"
local tank,pipe,pump,belt=prefix.."liquid_tank",prefix.."heat_pipe",prefix.."liquid_pump",prefix.."conveyor"
local capacity=810
local oil=prefix.."wood_oil"
local function fuel_plan(pos)
    local meta=c.get_meta(pos)
    local inv=meta:get_inventory()
    local credit=meta:get_int("oil_credit")
    local stack=inv:get_stack("fuel",1)
    if credit>0 then return function() meta:set_int("oil_credit",credit-1) end end
    if stack:get_name()~=oil then return nil end
    return function()
        stack:take_item(1); inv:set_stack("fuel",1,stack)
        meta:set_int("oil_credit",7)
    end
end
local function fuel_init(pos)
    local inv=c.get_meta(pos):get_inventory()
    if inv:get_size("fuel")<1 then inv:set_size("fuel",1) end
end
local directions={{x=1,y=0,z=0},{x=-1,y=0,z=0},{x=0,y=1,z=0},{x=0,y=-1,z=0},{x=0,y=0,z=1},{x=0,y=0,z=-1}}
local function plus(a,b) return {x=a.x+b.x,y=a.y+b.y,z=a.z+b.z} end
local function minus(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end
local function id(p) return p.x..","..p.y..","..p.z end
local function neighbors(p)
    local out={} for _,d in ipairs(directions) do out[#out+1]=plus(p,d) end
    return out
end
local function name(pos)
    local n=c.get_node_or_nil(pos)
    return n and n.name
end
local function owner(pos,player)
    if player and player:is_player() then c.get_meta(pos):set_string("owner",player:get_player_name()) end
end
local function access(pos,player)
    return player and player:is_player() and api.owned(pos,player:get_player_name())
end
local function tank_status(pos)
    local meta=c.get_meta(pos)
    local metal=meta:get_string("metal")
    local n=meta:get_int("amount")
    local label=n==0 and "Vazio" or ((G.labels[metal] or "?")..": "..n.." / "..capacity)
    meta:set_string("infotext","Tanque refratário — "..label)
    meta:set_string("formspec","formspec_version[4]size[11,8.9]label[0.5,0.4;"..c.formspec_escape(label).."]"..
        "label[0.5,1.1;Cadinho cheio/vazio]list[context;input;0.5,1.5;1,1;]"..
        "button[2.0,1.5;3,0.8;fill;Despejar]button[5.0,1.5;3,0.8;drain;Encher]"..
        "label[8.5,1.1;Saída]list[context;output;8.5,1.5;1,1;]"..
        "list[current_player;main;0.5,4;9,3;9]list[current_player;main;0.5,7;9,1;]")
end
local function tank_endpoint(pos,role,metal)
    local meta=c.get_meta(pos)
    local stored=meta:get_string("metal")
    local n=meta:get_int("amount")
    if n<0 or n>capacity or (n>0 and stored~=metal) or (role=="source" and n==0) then return nil end
    return {amount=n,capacity=capacity,set=function(amount)
        meta:set_int("amount",amount)
        meta:set_string("metal",amount==0 and "" or metal)
        tank_status(pos)
    end}
end
local function endpoint(pos,role,metal,who)
    if not api.owned(pos,who) then return nil end
    if name(pos)==tank then return tank_endpoint(pos,role,metal) end
    return api.fluid(pos,role,metal)
end
local function liquid_stack(metal,n)
    local stack=ItemStack(prefix.."molten_metal")
    local meta=stack:get_meta()
    meta:set_string("metal",metal); meta:set_int("amount",n)
    meta:set_string("description","Metal líquido: "..G.labels[metal].." ("..n.." unidades)")
    return stack
end
local function fill_or_drain(pos,fill)
    local meta=c.get_meta(pos)
    local inv=meta:get_inventory()
    local input=inv:get_stack("input",1)
    local output=inv:get_stack("output",1)
    local metal,amount
    if fill then
        if input:get_name()~=prefix.."molten_metal" then return end
        metal=input:get_meta():get_string("metal")
        amount=input:get_meta():get_int("amount")
        if not M.valid_liquid(metal,amount) then return end
        local ep=tank_endpoint(pos,"sink",metal)
        if not ep or ep.capacity-ep.amount<amount or not output:add_item(ItemStack(prefix.."crucible")):is_empty() then return end
        input:take_item(1)
        inv:set_stack("input",1,input); inv:set_stack("output",1,output)
        ep.set(ep.amount+amount)
    else
        if input:get_name()~=prefix.."crucible" then return end
        metal=meta:get_string("metal")
        amount=math.min(M.vessel_capacity,meta:get_int("amount"))
        if not M.valid_liquid(metal,amount) then return end
        local ep=tank_endpoint(pos,"source",metal)
        if not ep or not output:add_item(liquid_stack(metal,amount)):is_empty() then return end
        input:take_item(1)
        inv:set_stack("input",1,input); inv:set_stack("output",1,output)
        ep.set(ep.amount-amount)
    end
end
local stone="default_stone.png"
local metaltex=stone.."^[colorize:#76868e:130"
local common={pickaxey=1,building_block=1,material_stone=1}
c.register_node(tank,{description="Tanque refratário",tiles={metaltex},groups=common,_mcl_hardness=3,_mcl_blast_resistance=6,
    on_construct=function(pos)
        local inv=c.get_meta(pos):get_inventory()
        inv:set_size("input",1); inv:set_size("output",1); tank_status(pos)
    end,
    after_place_node=owner,
    can_dig=function(pos,player)
        local meta=c.get_meta(pos); local inv=meta:get_inventory()
        return access(pos,player) and meta:get_int("amount")==0 and inv:is_empty("input") and inv:is_empty("output")
    end,
    allow_metadata_inventory_put=function(pos,list,i,stack,player)
        local n=stack:get_name()
        return access(pos,player) and list=="input" and (n==prefix.."crucible" or n==prefix.."molten_metal") and stack:get_count() or 0
    end,
    allow_metadata_inventory_take=function(pos,list,i,stack,player) return access(pos,player) and stack:get_count() or 0 end,
    allow_metadata_inventory_move=function() return 0 end,
    on_receive_fields=function(pos,formname,fields,player)
        if access(pos,player) then
            if fields.fill then fill_or_drain(pos,true) elseif fields.drain then fill_or_drain(pos,false) end
        end
    end,
})
c.register_node(pipe,{description="Tubulação refratária",tiles={metaltex},groups=common,_mcl_hardness=2,_mcl_blast_resistance=6,
    drawtype="nodebox",paramtype="light",sunlight_propagates=true,
    node_box={type="connected",fixed={-0.19,-0.19,-0.19,0.19,0.19,0.19},
        connect_front={-0.19,-0.19,-0.5,0.19,0.19,-0.19},connect_back={-0.19,-0.19,0.19,0.19,0.19,0.5},
        connect_left={-0.5,-0.19,-0.19,-0.19,0.19,0.19},connect_right={0.19,-0.19,-0.19,0.5,0.19,0.19},
        connect_top={-0.19,0.19,-0.19,0.19,0.5,0.19},connect_bottom={-0.19,-0.5,-0.19,0.19,-0.19,0.19}},
    connects_to={pipe,pump,tank,prefix.."metallurgical_furnace",prefix.."casting_machine"},
    after_place_node=owner,can_dig=access,
})
local function directional_tiles(color)
    return {stone.."^[colorize:"..color..":120",metaltex,metaltex,metaltex,metaltex,stone.."^[colorize:#e0ac4a:150"}
end
-- Luanti returns the direction of the back face, not the marked front.
local function direction(node)
    local d=c.facedir_to_dir(node.param2)
    return {x=-d.x,y=-d.y,z=-d.z}
end
c.register_node(pump,{description="Bomba de metal líquido (saída na face dourada)",tiles=directional_tiles("#a26442"),paramtype2="facedir",groups=common,
    _mcl_hardness=3,_mcl_blast_resistance=6,
    after_place_node=owner,
    can_dig=function(pos,player) return access(pos,player) and c.get_meta(pos):get_inventory():is_empty("fuel") end,
    on_construct=function(pos)
        fuel_init(pos)
        local meta=c.get_meta(pos)
        meta:set_string("infotext","Bomba: abasteça com óleo de madeira")
        meta:set_string("formspec","formspec_version[4]size[11,8]label[0.5,0.5;Óleo de madeira]list[context;fuel;0.5,1;1,1;]list[current_player;main;0.5,3;9,3;9]list[current_player;main;0.5,6;9,1;]")
    end,
    allow_metadata_inventory_put=function(pos,list,i,stack,player) return access(pos,player) and list=="fuel" and stack:get_name()==oil and stack:get_count() or 0 end,
    allow_metadata_inventory_take=function(pos,list,i,stack,player) return access(pos,player) and stack:get_count() or 0 end,
    allow_metadata_inventory_move=function() return 0 end,
})
c.register_abm({label="Bombas industriais",nodenames={pump},interval=2,chance=1,catch_up=false,
    action=function(pos,node)
        local who=c.get_meta(pos):get_string("owner")
        if not api.owned(pos,who) then return end
        local d=direction(node)
        local spend=fuel_plan(pos)
        if not spend then return end
        local source_pos=minus(pos,d)
        local start=plus(pos,d)
        for _,metal in ipairs(M.metals) do
            local src=endpoint(source_pos,"source",metal,who)
            if src and src.amount>0 then
                local target=L.route(start,id,neighbors,function(p)
                    if id(p)==id(source_pos) or not api.owned(p,who) then return nil end
                    if name(p)==pipe then return "pipe" end
                    local dst=endpoint(p,"sink",metal,who)
                    if dst and dst.amount<dst.capacity then return "sink" end
                end,128)
                if target then
                    local dst=endpoint(target,"sink",metal,who)
                    local n=L.transfer(src.amount,dst.amount,dst.capacity,27)
                    if n>0 then src.set(src.amount-n); dst.set(dst.amount+n); spend(); return end
                end
            end
        end
    end,
})
local function belt_inventory(pos) return c.get_meta(pos):get_inventory() end
local function move(src,lists,dst,select_list)
    for _,list in ipairs(lists) do
        for i=1,src:get_size(list) do
            local stack=src:get_stack(list,i)
            if not stack:is_empty() and stack:get_name()~=prefix.."molten_metal" then
                local dest,target=select_list(stack)
                if dest and target then
                    local part=ItemStack(stack); part:set_count(math.min(8,stack:get_count()))
                    -- Only commit what actually fits; metadata is preserved.
                    local leftover=dest:add_item(target,part)
                    local moved=part:get_count()-leftover:get_count()
                    if moved>0 then stack:take_item(moved); src:set_stack(list,i,stack); return true end
                end
            end
        end
    end
    return false
end
c.register_node(belt,{description="Esteira industrial (saída na face dourada)",tiles=directional_tiles("#39444e"),paramtype2="facedir",
    groups=common,_mcl_hardness=2,_mcl_blast_resistance=6,after_place_node=owner,
    on_construct=function(pos)
        local meta=c.get_meta(pos); meta:get_inventory():set_size("cargo",1); fuel_init(pos)
        meta:set_string("infotext","Esteira industrial")
        meta:set_string("formspec","formspec_version[4]size[11,8]label[0.5,0.5;Carga da esteira]list[context;cargo;0.5,1;1,1;]label[3,0.5;Óleo de madeira]list[context;fuel;3,1;1,1;]list[current_player;main;0.5,3;9,3;9]list[current_player;main;0.5,6;9,1;]")
    end,
    can_dig=function(pos,player) return access(pos,player) and belt_inventory(pos):is_empty("cargo") and belt_inventory(pos):is_empty("fuel") end,
    allow_metadata_inventory_put=function(pos,list,i,stack,player) return access(pos,player) and ((list=="cargo" and stack:get_name()~=prefix.."molten_metal") or (list=="fuel" and stack:get_name()==oil)) and stack:get_count() or 0 end,
    allow_metadata_inventory_take=function(pos,list,i,stack,player) return access(pos,player) and stack:get_count() or 0 end,
    allow_metadata_inventory_move=function() return 0 end,
})
c.register_abm({label="Esteiras industriais",nodenames={belt},interval=1,chance=1,catch_up=false,
    action=function(pos,node)
        local who=c.get_meta(pos):get_string("owner")
        if not api.owned(pos,who) then return end
        local d=direction(node)
        local rear,front=minus(pos,d),plus(pos,d)
        local inv=belt_inventory(pos)
        local spend=fuel_plan(pos)
        if not spend then return end
        if api.owned(front,who) then
            local moved=move(inv,{"cargo"},nil,function(stack)
                if name(front)==belt then return belt_inventory(front),"cargo" end
                return api.solid_sink(front,stack)
            end)
            if moved then spend(); return end
        end
        if inv:is_empty("cargo") and api.owned(rear,who) and name(rear)~=belt then
            local src,lists=api.solid_source(rear,pos)
            if src and move(src,lists,inv,function() return inv,"cargo" end) then spend() end
        end
    end,
})
-- Migrate existing transport blocks without clearing their cargo.
c.register_lbm({name=prefix.."transport_fuel_v1",nodenames={pump,belt},run_at_every_load=false,
    action=function(pos,node)
        fuel_init(pos)
        local meta=c.get_meta(pos)
        if node.name==pump then
            meta:set_string("formspec","formspec_version[4]size[11,8]label[0.5,0.5;Óleo de madeira]list[context;fuel;0.5,1;1,1;]list[current_player;main;0.5,3;9,3;9]list[current_player;main;0.5,6;9,1;]")
        else
            meta:set_string("formspec","formspec_version[4]size[11,8]label[0.5,0.5;Carga da esteira]list[context;cargo;0.5,1;1,1;]label[3,0.5;Óleo de madeira]list[context;fuel;3,1;1,1;]list[current_player;main;0.5,3;9,3;9]list[current_player;main;0.5,6;9,1;]")
        end
    end})
local iron,cobble,copper="mcl_core:iron_ingot","mcl_core:cobble","mcl_copper:copper_ingot"
c.register_craft({output=pipe.." 6",recipe={{iron,iron,iron},{"","",""},{iron,iron,iron}}})
c.register_craft({output=tank,recipe={{iron,"",iron},{iron,"",iron},{cobble,iron,cobble}}})
c.register_craft({output=pump,recipe={{copper,iron,copper},{pipe,iron,pipe},{cobble,cobble,cobble}}})
c.register_craft({output=belt.." 4",recipe={{iron,cobble,iron},{cobble,cobble,cobble}}})
