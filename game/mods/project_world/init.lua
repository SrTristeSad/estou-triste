-- SPDX-License-Identifier: GPL-3.0-or-later
local c=core
local path=c.get_modpath(c.get_current_modname())
local config=Settings(c.get_worldpath().."/project_world.conf")
local mode=config:get("mode")
if not mode then return end -- do not alter existing legacy worlds
local valid={survival=true,solitary=true,oneblock=true,biotec=true,creative=true}
assert(valid[mode],"Unknown project world mode")
assert(c.get_mapgen_setting("mg_name")=="singlenode","Project world must use singlenode")
local creative=config:get_bool("creative",mode=="creative")
if mode=="creative" then mode="survival" end
local modern=config:get("generation_version")=="2"
local G=dofile(path..(modern and "/geometry.lua" or "/geometry_legacy.lua"))
local fragments=dofile(path.."/fragments.lua")
local regional=dofile(path.."/regional.lua")
local altitude=dofile(path.."/altitude.lua")
local seed=tostring(c.get_mapgen_setting("seed"))
local storage=c.get_mod_storage()
local hardcore=config:get_bool("hardcore",false)
project_world={mode=mode,creative=creative,hardcore=hardcore,domestication=mode~="biotec",hostile_life=mode=="biotec"}
assert(loadfile(path.."/atmosphere.lua"))(altitude)
assert(loadfile(path.."/infernal_water.lua"))(altitude)
dofile(path.."/population.lua")
assert(loadfile(path.."/infernal_skeletons.lua"))(altitude)
local geology=dofile(path.."/geology.lua")
assert(loadfile(path.."/mineral_nodes.lua"))(geology)
local processing=assert(loadfile(path.."/processing.lua"))(geology)
local metallurgy=dofile(path.."/metallurgy.lua")
assert(loadfile(path.."/machines.lua"))(geology,processing,metallurgy)
local logistics=dofile(path.."/logistics.lua")
assert(loadfile(path.."/transport.lua"))(geology,metallurgy,logistics)
local mining=dofile(path.."/mining.lua")
assert(loadfile(path.."/rock_breaker.lua"))(mining)
local tree_rules=dofile(path.."/tree_rules.lua")
assert(loadfile(path.."/tree_felling.lua"))(tree_rules)
local worker_rules=dofile(path.."/worker_rules.lua")
assert(loadfile(path.."/worker_robot.lua"))(worker_rules)
local oneblock=dofile(path.."/oneblock.lua")
c.register_node("project_world:oneblock",{
    description="Bloco Único",tiles={"default_stone.png^[colorize:#b5a16c:65"},
    groups={handy=1,pickaxey=1},_mcl_hardness=0.5,_mcl_blast_resistance=3600000,
    drop="",diggable=true,on_blast=function() end,
    on_dig=function(pos,node,digger)
        if mode~="oneblock" or pos.x~=0 or pos.y~=320 or pos.z~=0 then return end
        if not digger or not digger:is_player() or c.is_protected(pos,digger:get_player_name()) then return end
        local n=storage:get_int("oneblock_count")
        local reward,profile=oneblock.reward(n)
        local item=profile and project_world.make_mineral_sample(profile) or ItemStack(reward)
        if not item or item:is_empty() or not c.registered_items[item:get_name()] then return end
        local inv=digger:get_inventory()
        if not inv:room_for_item("main",item) then
            c.chat_send_player(digger:get_player_name(),"Inventário cheio. Libere espaço.")
            return
        end
        inv:add_item("main",item)
        storage:set_int("oneblock_count",n+1)
        c.get_meta(pos):set_string("infotext","Bloco Único — "..(n+1).." coletas")
        -- Never remove the anchor: one safe block is always present.
    end,
})
local materials={
    habitavel={"mcl_core:dirt_with_grass","mcl_core:dirt","mcl_core:stone"},
    cosmica={"mcl_end:end_stone","mcl_end:end_stone","mcl_end:end_stone"},
    infernal={"mcl_nether:netherrack","mcl_nether:netherrack","mcl_nether:netherrack"},
}
local ids={}
local function id(name)
    if not ids[name] then ids[name]=c.get_content_id(name) end
    return ids[name]
end
local function generate(vm,data,data2,emin,emax,area,lo,hi)
    local changed=false
    local function set(x,y,z,name,param2)
        if x>=lo.x and x<=hi.x and y>=lo.y and y<=hi.y and z>=lo.z and z<=hi.z then
            local i=area:index(x,y,z)
            data[i]=id(name)
            if data2 then data2[i]=param2 or 0 end
            changed=true
        end
    end
    if mode=="oneblock" then
        set(0,320,0,"project_world:oneblock")
        return changed,true
    end
    for _,a in ipairs(G.intersections(seed,mode,lo,hi)) do
        local mat=materials[a.region]
        for z=math.max(lo.z,a.z-a.radius),math.min(hi.z,a.z+a.radius) do
            for x=math.max(lo.x,a.x-a.radius),math.min(hi.x,a.x+a.radius) do
                local bottom,top=regional.column(G,a,x,z)
                if modern then bottom,top=fragments.column(G,a,x,z,bottom,top) end
                if bottom then
                    for y=math.max(lo.y,bottom),math.min(hi.y,top) do
                        local material=y==top and mat[1] or (y>=top-3 and mat[2] or mat[3])
                        material=regional.material(seed,a,x,y,z,top,material)
                        if modern then material=fragments.material(seed,a,x,y,z,top,material) end
                        local profile
                        if y<top-3 and regional.mineral_host(a,material) then
                            profile=geology.vein(seed,a,x,y,z)
                        end
                        if profile then
                            set(x,y,z,"project_world:mineral_rock",profile)
                        else
                            set(x,y,z,material)
                        end
                    end
                end
            end
        end
        regional.decorate(seed,G,a,set)
        if modern then fragments.decorate(seed,G,a,set,mode) end
        if a.starter and not modern then
            -- Two isolated renewable-fluid sources; no automatic ore creation.
            for _,pool in ipairs({{x=-7,z=-4,node="mcl_core:water_source"},{x=-7,z=4,node="mcl_core:lava_source"}}) do
                for dx=-1,1 do for dz=-1,1 do
                    set(pool.x+dx,320,pool.z+dz,"mcl_core:stone")
                    if dx==0 and dz==0 then set(pool.x,321,pool.z,pool.node)
                    else set(pool.x+dx,321,pool.z+dz,"mcl_core:stone") end
                end end
            end
            for y=321,325 do set(5,y,0,"mcl_core:tree") end
            for x=3,7 do for z=-2,2 do
                for y=324,326 do
                    if x~=5 or z~=0 or y==326 then set(x,y,z,"mcl_core:leaves") end
                end
            end end
        end
    end
    return changed,true
end
-- The upstream mapgen dispatcher is retained, but legacy generators are disabled
-- for project worlds by the packaging patch. Only this generator is active.
mcl_mapgen_core.register_generator("project_islands",generate,nil,1,true)
c.register_on_newplayer(function(player)
    player:set_pos(G.spawn)
end)
c.register_on_joinplayer(function(player)
    local desired=creative and "creative" or "survival"
    if mcl_gamemode.get_gamemode(player)~=desired then mcl_gamemode.set_gamemode(player,desired) end
end)
-- Hardcore state persists per player. Creative damage semantics still require testing.
if hardcore then
    c.register_on_prejoinplayer(function(name)
        if storage:get_int("dead:"..name)==1 then return "Hardcore: personagem eliminado neste mundo." end
    end)
    c.register_on_dieplayer(function(player)
        local name=player:get_player_name()
        storage:set_int("dead:"..name,1)
        c.after(0,function() c.kick_player(name,"Hardcore: morte permanente.") end)
    end)
end
-- Void recovery is not a free teleport; fall damage is lethal in survival modes.
local elapsed=0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt
    if elapsed<0.5 then return end
    elapsed=0
    for _,p in ipairs(c.get_connected_players()) do
        if p:get_pos().y < -25 and (not creative or hardcore) then p:set_hp(0,{type="set_hp"}) end
    end
end)
