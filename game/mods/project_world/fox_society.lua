-- SPDX-License-Identifier: GPL-3.0-or-later
local storage,Food=...
local c=core
local S={}
local prefix="project_world:"
local shard=prefix.."spirit_shard"
local fruit=prefix.."spirit_fruit"
local block=prefix.."spirit_block"
local sword=prefix.."spirit_sword"
local armor={"helmet","chestplate","leggings","boots"}
local tint="^[multiply:#82C6E9"
c.register_craftitem(shard,{description="Fragmento espiritual",inventory_image="default_diamond.png"..tint})
c.register_craftitem(fruit,{description="Fruta espiritual",inventory_image="default_apple.png^[multiply:#79AFFF",
    on_place=c.item_eat(6),on_secondary_use=c.item_eat(6),groups={food=2,eatable=6},_mcl_saturation=4})
c.register_node(block,{description="Bloco espiritual",tiles={"mcl_nether_glowstone.png^[multiply:#67B9E8"},
    light_source=11,groups={pickaxey=1,building_block=1},_mcl_hardness=1.5,_mcl_blast_resistance=6})
c.register_tool(sword,{description="Espada espiritual",inventory_image="default_tool_diamondsword.png"..tint,
    groups={weapon=1,sword=1,combat_weapon=1,enchantability=12},
    tool_capabilities={full_punch_interval=.8,max_drop_level=0,groupcaps={},
        damage_groups={fleshy=8},punch_attack_uses=700}})
local titles={head="Capacete espiritual",torso="Peitoral espiritual",legs="Calças espirituais",feet="Botas espirituais"}
local textures={}
for _,slot in ipairs({"head","torso","legs","feet"}) do
    local el=mcl_armor.elements[slot]
    textures[slot]="mcl_armor_"..el.name.."_diamond.png"..tint
end
mcl_armor.register_set({name="spiritual",descriptions=titles,textures=textures,
    durability=340,enchantability=12,points={head=3,torso=7,legs=5,feet=3},toughness=1,
    sound_equip="mcl_armor_equip_diamond",sound_unequip="mcl_armor_unequip_diamond"})
for _,el in pairs(mcl_armor.elements) do
    c.override_item(prefix..el.name.."_spiritual",{inventory_image="mcl_armor_inv_"..el.name.."_diamond.png"..tint})
end
local jobs={
    {need=4,reward={sword},text="Derrote fantasmas lamentadores e traga 4 fragmentos espirituais."},
    {need=6,reward={prefix.."helmet_spiritual",prefix.."boots_spiritual"},text="Traga 6 fragmentos para receber capacete e botas."},
    {need=8,reward={prefix.."chestplate_spiritual",prefix.."leggings_spiritual"},text="Traga 8 fragmentos para completar sua armadura espiritual."},
}
local trades={{need=1,reward={fruit.." 3"},text="3 frutas espirituais"},{need=2,reward={block.." 4"},text="4 blocos espirituais"}}
if Food then trades[3]={need=1,reward={Food.food.." 2"},text="2 cogumelos espirituais",food=2} end
S.roles={"merchant","quest","resident","guard","violent"}
S.labels={merchant="Comerciante",quest="Ancião",resident="Morador",guard="Guarda",violent="Arisco"}
function S.hash(s)
    local h=17;for i=1,#s do h=(h*131+s:byte(i))%2147483647 end;return h
end
function S.profile(id,slot)
    local h=S.hash(id)
    local role=({[1]="merchant",[2]="quest",[3]=h%3==0 and "violent" or "resident",[4]="guard"})[slot] or S.roles[h%#S.roles+1]
    return {role=role,variant=(slot and slot>=1 and slot<=4) and slot or h%4+1,temper=h%3+1}
end
local sessions={}
local session_timeout=30000000 -- 30 seconds without an actual menu action
local F=c.formspec_escape
local function eligible(p,e)
    if not p or not e or not e.object or project_world.mode=="biotec"
        or e.role=="violent" or (e.ghost_memory_time or 0)>0 or e.object:get_hp()<=0 then return false end
    local q=e.object:get_pos();local pos=p:get_pos()
    return q and pos and p:get_hp()>0 and e.form=="human" and vector.distance(pos,q)<=5
        and c.line_of_sight(vector.offset(pos,0,1,0),vector.offset(q,0,1,0))
        and (e.threat or 0)<=0
end
-- Only a real, unexpired conversation can pause a villager's routine.
-- A standing player does not reserve an NPC indefinitely.
function S.interactor(e)
    local best,best_dist,best_name
    local now=c.get_us_time()
    for name,s in pairs(sessions) do
        if s.expires<=now then sessions[name]=nil
        elseif s.object==e.object then
            local p=c.get_player_by_name(name)
            if not eligible(p,e) then sessions[name]=nil
            else
                local d=vector.distance(p:get_pos(),e.object:get_pos())
                if not best_dist or d<best_dist or (d==best_dist and name<best_name) then
                    best,best_dist,best_name=p,d,name
                end
            end
        end
    end
    return best
end
function S.cancel(e)
    for name,s in pairs(sessions) do
        if s.object==e.object then sessions[name]=nil end
    end
end
local function key(e) return "project_fox_quest:"..e.resident_id end
local function stage(p,e) return p:get_meta():get_int(key(e))+1 end
local function exchange(p,offer)
    local inv=p:get_inventory()
    local price=ItemStack(shard.." "..offer.need)
    if not inv:contains_item("main",price) then return "Você não tem fragmentos suficientes." end
    -- Simulate full exchange in a copy of the main list; restore on any failure.
    local before=inv:get_list("main")
    local taken=inv:remove_item("main",price)
    if taken:get_count()~=offer.need then inv:set_list("main",before);return "Pagamento insuficiente." end
    for _,reward in ipairs(offer.reward) do
        if not inv:add_item("main",ItemStack(reward)):is_empty() then
            inv:set_list("main",before);return "Inventário cheio."
        end
    end
    return nil
end
local function show(p,e,status)
    if not eligible(p,e) then return end
    local role=e.role
    if role=="violent" then return end
    sessions[p:get_player_name()]={object=e.object,expires=c.get_us_time()+session_timeout}
    local f={"formspec_version[6]size[11,6.5]bgcolor[#263039;true]",
        "label[.5,.5;"..F(e.resident_name.." - "..(S.labels[role] or "Morador")).."]"}
    if role=="merchant" then
        f[#f+1]="label[.5,1.2;Aceito fragmentos espirituais em troca de mercadorias.]"
        for i,offer in ipairs(trades) do
            local y=1.8+(i-1)*1.2
            f[#f+1]="item_image[.5,"..y..";.8,.8;"..offer.reward[1].."]"
            local text=offer.text.." - "..offer.need.." fragmento(s)"
            if offer.food then text=text.." (à venda: "..Food.sellable(e)..")" end
            f[#f+1]="button[1.5,"..y..";9,.8;buy_"..i..";"..F(text).."]"
        end
    elseif role=="quest" then
        local n=stage(p,e);local offer=jobs[n]
        if offer then
            f[#f+1]="textarea[.5,1.15;10,2.1;;; "..F(offer.text).."]"
            f[#f+1]="button[.5,3.35;10,.9;deliver;Entregar fragmentos e receber recompensa]"
        else f[#f+1]="label[.5,1.5;Você concluiu minhas missões. Obrigado pela ajuda!]" end
    elseif role=="guard" then f[#f+1]="label[.5,1.5;Protejo esta aldeia. Não procure confusão.]"
    else f[#f+1]="label[.5,1.5;Cuidado com os fantasmas que rondam as ilhas.]"
    end
    f[#f+1]="label[.5,5.05;"..F(status or "").."]button_exit[3.75,5.6;3.5,.65;close;Fechar]"
    c.show_formspec(p:get_player_name(),"project_world:fox_society",table.concat(f))
end
S.interact=show
c.register_on_player_receive_fields(function(p,form,fields)
    if form~="project_world:fox_society" then return end
    local name=p:get_player_name();local session=sessions[name]
    if fields.quit or fields.close then sessions[name]=nil;return true end
    if not session or session.expires<=c.get_us_time() then sessions[name]=nil;return true end
    local obj=session.object
    local e=obj and obj:get_luaentity()
    if not eligible(p,e) then sessions[name]=nil;return true end
    local offer
    local n
    if e.role=="merchant" then
        if fields.buy_1 then offer=trades[1] elseif fields.buy_2 then offer=trades[2] elseif fields.buy_3 then offer=trades[3] end
    elseif e.role=="quest" and fields.deliver then n=stage(p,e);offer=jobs[n] end
    if offer then
        local err
        if offer.food and Food.sellable(e)<offer.food then err="Precisamos guardar comida para os moradores."
        else
            err=exchange(p,offer)
            if not err and offer.food then Food.sell(e,offer.food) end
        end
        if not err and n then p:get_meta():set_int(key(e),n) end
        show(p,e,err or "Concluído!")
    end
    return true
end)
c.register_on_leaveplayer(function(p)sessions[p:get_player_name()]=nil end)
return S
