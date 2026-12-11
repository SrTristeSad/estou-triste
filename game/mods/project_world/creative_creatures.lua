-- SPDX-License-Identifier: GPL-3.0-or-later
-- A dedicated catalog reachable from the native creative Mobs tab.
-- Existing egg IDs are reused. Never change reproductive eggs.
local R,A=...
local c=core
local form="project_world:creature_catalog"
local patched={}
local catalog={}
local F=c.formspec_escape
local function creative(p)
    return p and p:is_player() and c.is_creative_enabled(p:get_player_name())
end
local function say(p,s)
    c.chat_send_player(p:get_player_name(),s)
end
local function blocked(e)
    return R.blocked(e,project_world.mode,c.settings:get_bool("only_peaceful_mobs",false))
end
-- The warrior had an entity but no corresponding item.
if c.registered_entities["project_world:skeleton_sword"] and not c.registered_items["project_world:skeleton_sword"] then
    mcl_mobs.register_egg("project_world:skeleton_sword","Esqueleto guerreiro","#A6ADB5","#D3C58E",0)
end
local function prepare()
    catalog=R.available(c.registered_items,c.registered_entities)
    for _,entry in ipairs(catalog) do
        local e=entry
        local id=e[1]
        local def=c.registered_items[id]
        if not patched[id] and def.on_place then
            local old=def.on_place
            local groups=table.copy(def.groups or {})
            -- VoxeLibre dispensers bypass on_place for spawn_egg items.
            -- Catalog eggs use a separate group; normal dispensing only drops the item.
            groups.spawn_egg=nil
            groups.project_creative_egg=1
            c.override_item(id,{
                description="Ovo de invocação - "..e[3],
                inventory_image="(spawn_egg.png^[multiply:"..e[5]..")^(spawn_egg_overlay.png^[multiply:"..e[6]..")",
                groups=groups,
                on_place=function(stack,p,pointed)
                    if not creative(p) then return stack end
                    local why=blocked(e)
                    if why then say(p,why);return stack end
                    if not pointed or pointed.type~="node" or not pointed.above then return stack end
                    if (e[2]=="project_world:weeping_ghost" or e[2]=="project_world:spiritual_fox")
                        and not A.infernal(pointed.above.y) then
                        say(p,"Esta criatura deve ser invocada no Inferno.");return stack
                    end
                    if c.is_protected(pointed.above,p:get_player_name()) then return stack end
                    return old(stack,p,pointed) or stack
                end,
            })
            patched[id]=true
        end
    end
end
-- Prepare already registered items before native inventory lists are built.
prepare()
local regions={}
local function show(p,region,status)
    if not creative(p) then return end
    region=math.max(1,math.min(3,tonumber(region) or 1))
    regions[p:get_player_name()]=region
    local entries=R.available(c.registered_items,c.registered_entities,region)
    local fs={"formspec_version[6]size[12.8,10.25]","bgcolor[#232A26;true]",
        "style_type[label;textcolor=#F5F4EA]","style_type[button;bgcolor=#45564A;textcolor=#FFFFFF]",
        "label[.55,.45;Criaturas do Base3D]","label[.55,.91;Clique em um ovo para adicioná-lo ao inventário.]"}
    for i,title in ipairs(R.regions) do
        local button="project_creatures_region_"..i
        if i==region then fs[#fs+1]="style["..button..";bgcolor=#70934E]" end
        fs[#fs+1]="button["..(.55+(i-1)*3.95)..",1.32;3.8,.75;"..button..";"..F(title).."]"
    end
    for i,e in ipairs(entries) do
        local x=.55+((i-1)%2)*6.05
        local y=2.3+math.floor((i-1)/2)*.88
        local field="project_creatures_get_"..i
        fs[#fs+1]="item_image_button["..x..","..y..";.79,.79;"..e[1]..";"..field..";]"
        fs[#fs+1]="button["..(x+.88)..","..y..";4.92,.79;"..field.."_text;"..F(e[3]).."]"
    end
    if #entries==0 then fs[#fs+1]="label[.55,2.7;Nenhuma criatura disponível nesta região.]" end
    fs[#fs+1]="label[.55,8.73;"..F(status or "Ovos de invocação: uso exclusivo no Criativo.").."]"
    fs[#fs+1]="button_exit[4.35,9.23;4.1,.72;project_creatures_close;Fechar]"
    c.show_formspec(p:get_player_name(),form,table.concat(fs))
end
c.register_on_mods_loaded(function()
    -- project_dragons depends on project_world and registers its items later.
    prepare()
    local original=mcl_inventory.set_creative_formspec
    if type(original)~="function" then
        c.log("warning","[project_world] Inventario Criativo nativo indisponivel")
        return
    end
    mcl_inventory.set_creative_formspec=function(p,...)
        original(p,...)
        if creative(p) then
            local fs=p:get_inventory_formspec()
            local updated=R.insert_button(fs)
            if updated and updated~=fs then p:set_inventory_formspec(updated) end
        end
    end
end)
c.register_on_player_receive_fields(function(p,formname,fields)
    if formname=="" and fields.project_creatures_open then
        if creative(p) then show(p,regions[p:get_player_name()] or 1) end
        return true
    end
    if formname~=form then return end
    if not creative(p) or fields.quit or fields.project_creatures_close then return true end
    for i=1,3 do if fields["project_creatures_region_"..i] then show(p,i);return true end end
    local region=regions[p:get_player_name()] or 1
    local entries=R.available(c.registered_items,c.registered_entities,region)
    for i,e in ipairs(entries) do
        local field="project_creatures_get_"..i
        if fields[field] or fields[field.."_text"] then
            local why=blocked(e)
            if why then show(p,region,why);return true end
            if not patched[e[1]] then show(p,region,"Ovo indisponível nesta versão.");return true end
            local inv=p:get_inventory()
            local stack=ItemStack(e[1])
            if not inv:room_for_item("main",stack) then show(p,region,"Inventário cheio.");return true end
            local remainder=inv:add_item("main",stack)
            show(p,region,remainder:is_empty() and ("Adicionado: "..e[3]) or "Inventário cheio.")
            return true
        end
    end
    return true
end)
c.register_on_leaveplayer(function(p) regions[p:get_player_name()]=nil end)
