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
local generation=config:get("generation_version")
local infernal_v9=generation=="9"
local infernal_v8=generation=="8" or infernal_v9
local fox_world=generation=="7" or infernal_v8
local lakes=infernal_v8 and dofile(path.."/infernal_lakes.lua") or nil
local organic=generation=="6" or fox_world
local villages=fox_world and dofile(path.."/fox_villages.lua") or nil
local modern=generation=="2" or generation=="3" or generation=="4" or generation=="5" or organic
local natural_water=generation=="3" or generation=="4" or generation=="5" or organic
local caves=(generation=="4" or generation=="5" or organic) and dofile(path.."/caves.lua") or nil
local biomes=(generation=="5" or organic) and dofile(path.."/biomes.lua") or nil
local forest=organic and dofile(path.."/organic_forest.lua") or nil
local G=dofile(path..(modern and "/geometry.lua" or "/geometry_legacy.lua"))
local fragments=natural_water and assert(loadfile(path.."/fragments_v3.lua"))(dofile(path.."/hydrology.lua"),caves,biomes,forest) or dofile(path.."/fragments.lua")
local regional=dofile(path.."/regional.lua")
local altitude=dofile(path.."/altitude.lua")
local seed=tostring(c.get_mapgen_setting("seed"))
local storage=c.get_mod_storage()
local hardcore=config:get_bool("hardcore",false)
project_world={mode=mode,creative=creative,hardcore=hardcore,domestication=mode~="biotec",hostile_life=mode=="biotec"}
assert(loadfile(path.."/atmosphere.lua"))(altitude)
assert(loadfile(path.."/infernal_water.lua"))(altitude)
assert(loadfile(path.."/waterfall_limit.lua"))(altitude,dofile(path.."/waterfall_rules.lua"))
dofile(path.."/population.lua")
if biomes then assert(loadfile(path.."/fauna.lua"))(G,biomes,seed,storage,dofile(path.."/fauna_rules.lua")) end
assert(loadfile(path.."/infernal_skeletons.lua"))(altitude)
assert(loadfile(path.."/spirit_wolf.lua"))(altitude,storage,dofile(path.."/spirit_wolf_rules.lua"))
assert(loadfile(path.."/weeping_ghost.lua"))(altitude,dofile(path.."/weeping_ghost_rules.lua"))
local spirit_food=assert(loadfile(path.."/spirit_food.lua"))(altitude,storage,dofile(path.."/spirit_food_rules.lua"))
local fox_society=assert(loadfile(path.."/fox_society.lua"))(storage,spirit_food)
assert(loadfile(path.."/spiritual_fox.lua"))(altitude,dofile(path.."/spiritual_fox_rules.lua"),storage,fox_society,spirit_food)
assert(loadfile(path.."/dangerous_mobs.lua"))(altitude,dofile(path.."/dangerous_rules.lua"))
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
assert(loadfile(path.."/oneblock_node.lua"))(oneblock,storage,mode)
-- project_dragons registers the same legacy Emberscale entity name itself.
-- Its independent spawner handles all three species when installed.
if not c.get_modpath("project_dragons") then
    local dragon_rules=dofile(path.."/dragon_rules.lua")
    assert(loadfile(path.."/dragon.lua"))(dragon_rules)
end
assert(loadfile(path.."/creative_creatures.lua"))(dofile(path.."/creative_creature_rules.lua"),altitude)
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
        set(0,320,0,oneblock.node(storage:get_int("oneblock_count")))
        return changed,true
    end
    for _,a in ipairs(G.intersections(seed,mode,lo,hi,biomes~=nil,infernal_v8)) do
        if lakes then lakes.prepare(G,a,seed) end
        if villages then villages.prepare(G,a,seed,infernal_v9) end
        if biomes then biomes.prepare(G,a,seed) end
        if natural_water then fragments.prepare(G,a,seed) end
        if caves then caves.prepare(G,a,seed) end
        local mat=materials[a.region]
        for z=math.max(lo.z,a.z-a.radius),math.min(hi.z,a.z+a.radius) do
            for x=math.max(lo.x,a.x-a.radius),math.min(hi.x,a.x+a.radius) do
                local bottom,top=regional.column(G,a,x,z)
                if lakes then bottom,top=lakes.column(a,x,z,bottom,top) end
                if villages then bottom,top=villages.column(a,x,z,bottom,top) end
                if modern then bottom,top=fragments.column(G,a,x,z,bottom,top) end
                if bottom then
                    for y=math.max(lo.y,bottom),math.min(hi.y,top) do
                        local material=y==top and mat[1] or (y>=top-3 and mat[2] or mat[3])
                        material=regional.material(seed,a,x,y,z,top,material)
                        if lakes then material=lakes.material(a,x,y,z,material) end
                        if villages then material=villages.material(a,x,y,z,material) end
                        if biomes then material=biomes.material(G,a,x,y,z,top,material) end
                        if modern then material=fragments.material(seed,a,x,y,z,top,material) end
                        if caves and caves.carved(a,x,y,z) then material="air" end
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
        if a.fox_village or a.lava_lake then
            regional.decorate(seed,G,a,function(x,y,z,n,p)
                if not (villages and villages.reserved(a,x,z)) and not (lakes and lakes.at(a,x,z)) then set(x,y,z,n,p) end
            end)
            if a.fox_village then villages.decorate(a,set) end
        else regional.decorate(seed,G,a,set) end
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
dofile(path.."/creative_powers.lua")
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
