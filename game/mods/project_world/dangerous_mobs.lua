-- SPDX-License-Identifier: GPL-3.0-or-later
-- Regional enemies use native assets and combat; no extra per-mob globalstep.
local A,R=...
local c=core
local ids={}
local order={"cave","infernal","cosmic"}
for _,region in ipairs(order) do
    local s=R.species[region]
    local base=mcl_mobs.registered_mobs[s.base]
    if base then
        local d=table.copy(base)
        d.description=s.title
        d.initial_properties=table.copy(base.initial_properties)
        d.initial_properties.hp_min=s.hp
        d.initial_properties.hp_max=s.hp
        d.damage=s.damage
        d.passive=false
        d.docile_by_day=false
        d.attack_type="dogfight"
        d.fear_height=4
        d.group_attack=false
        d.can_spawn=function(p)
            return region~="infernal" and p and R.region(A,p)==region and R.allowed(project_world.mode,region)
        end
        if region=="cave" then
            d.visual_size={x=1.15,y=1.15}
            d.initial_properties.collisionbox={-.78,-.01,-.78,.78,1.02,.78}
            d.spawnbox={-1.15,-.01,-1.15,1.15,1.02,1.15}
            d.head_eye_height=.9
            d.textures={{"mobs_mc_cave_spider.png^(mobs_mc_spider_eyes.png^[makealpha:0,0,0)"}}
            -- Native cave spider's on_spawn resets the visual to baby scale
            -- and creates a separate eye entity; the baked eyes suffice.
            d.on_spawn=function() return true end
            d.on_die=nil
            d.run_velocity=2.6
            d.reach=2.2
            d.dealt_effect={name="poison",level=1,dur=5}
        elseif region=="infernal" then
            -- Native jumping combat remains, but avoid deliberate cliff drops.
            d.fear_height=1
            d.visual_size={x=9.375,y=9.375}
            d.initial_properties.collisionbox={-.76,-.01,-.76,.76,1.5,.76,rotate=true}
            d.spawnbox={-.76,-.01,-.76,.76,1.5,.76}
            d.reach=2.1
            d.jump_height=5
            d.fire_resistant=true
            d.lava_damage=0;d.fire_damage=0;d.fire_damage_resistant=true
            -- Do not multiply into additional entities when killed.
            d.on_corpse_remove=nil;d.spawn_small_alternative=nil
        else
            d.visual_size={x=4.5,y=4.5}
            d.initial_properties.collisionbox={-.30,-.01,-.30,.30,.44,.30}
            d.textures={{"mobs_mc_endermite.png^[colorize:#8B62DA:95"}}
            d.walk_velocity=1.2;d.run_velocity=2.8;d.reach=1.3
            d.drops={}
        end
        mcl_mobs.register_mob(s.id,d)
        ids[s.id]=region
        mcl_mobs.register_egg(s.id,s.title,region=="infernal" and "#542017" or "#302743",
            region=="infernal" and "#ff972a" or "#b18ce5",0)
    else
        c.log("warning","[project_world] Mob base ausente: "..s.base)
    end
end
local function inspect(p)
    local n=c.get_node_or_nil(p)
    if not n or n.name=="ignore" then return end
    local def=c.registered_nodes[n.name]
    return {name=n.name,solid=def and def.walkable==true or false,protected=c.is_protected(p,"")}
end
local function candidate(p,region,players)
    local x=math.floor(p.x+.5)+math.random(-25,25)
    local z=math.floor(p.z+.5)+math.random(-25,25)
    local y=math.floor(p.y+.5)
    for dy=6,-10,-1 do
        local q={x=x,y=y+dy,z=z}
        if R.region(A,q)==region and R.distance_ok(p,q) then
            local floor=c.get_node_or_nil({x=x,y=q.y-1,z=z})
            if floor and R.floor(region,floor.name) and R.site(region,q,inspect,
                region=="cave" and c.get_node_light(q) or nil) then
                local safe=true
                for _,other in ipairs(players) do
                    if vector.distance(other,q)<10 then safe=false;break end
                end
                if safe and #c.get_objects_inside_radius(q,2)==0 then return q end
            end
        end
    end
end
local clock=0
c.register_globalstep(function(dt)
    clock=clock+dt
    if clock<10 then return end
    clock=0
    if c.settings:get_bool("only_peaceful_mobs",false) or not c.settings:get_bool("mobs_spawn",true) then return end
    local players={}
    for _,pl in ipairs(c.get_connected_players()) do
        local p=pl:get_pos()
        if p and pl:get_hp()>0 then players[#players+1]=p end
    end
    local spawned=0
    for _,p in ipairs(players) do
        local region=R.region(A,p)
        local s=region and R.species[region]
        if s and region~="infernal" and R.allowed(project_world.mode,region) and c.registered_entities[s.id] then
            local count,total=0,0
            for _,obj in ipairs(c.get_objects_inside_radius(p,36)) do
                local e=obj:get_luaentity()
                if e and e.state~="die" then
                    if e.name==s.id then count=count+1 end
                    if e.type=="monster" or ids[e.name] then total=total+1 end
                end
            end
            if count<s.cap and total<8 then
                for i=1,12 do
                    local q=candidate(p,region,players)
                    if q and mcl_mobs.spawn(vector.new(q),s.id) then
                        spawned=spawned+1
                        if spawned>=2 then return end
                        break
                    end
                end
            end
        end
    end
end)
