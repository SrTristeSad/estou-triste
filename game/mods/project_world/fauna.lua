-- SPDX-License-Identifier: GPL-3.0-or-later
-- Supplemental native animals in existing and new V5 worlds, no terrain writes.
local G,B,seed,storage,R=...
local c=core
if not R.allowed(project_world.mode) then return end
local function node(x,y,z)
    local p={x=x,y=y,z=z}
    local n=c.get_node_or_nil(p)
    return n and n.name,p
end
local function support(x,y,z)
    local name,p=node(x,y,z)
    local def=name and c.registered_nodes[name]
    return def and def.walkable and (not def.liquidtype or def.liquidtype=="none")
        and (def.damage_per_second or 0)==0 and not c.is_protected(p,"")
end
local function clear(x,y,z)
    local name,p=node(x,y,z)
    return name=="air" and not c.is_protected(p,"")
end
local function candidate(a,x,z,player_pos,players)
    local dx,dz=x-a.x,z-a.z
    if dx*dx+dz*dz>(a.radius*.70)^2 then return end
    if a.settlement and math.abs(dx)<=25 and math.abs(dz)<=23 then return end
    local bottom,top=G.column(a,x,z)
    if not bottom or top-bottom<4 then return end
    -- Actual terrain, not a guessed position inside a hill or a lake.
    local name=node(x,top,z)
    if not R.surface(name) then return end
    local p={x=x,y=top+1,z=z}
    if not R.in_range(player_pos,p) or not clear(x,p.y,z) or not clear(x,p.y+1,z) then return end
    for _,q in ipairs(players) do
        if vector.distance(q,p)<12 then return end
    end
    for ox=-1,1 do for oz=-1,1 do
        if not support(x+ox,top,z+oz) then
            if not support(x+ox,top-1,z+oz) or not clear(x+ox,top,z+oz) then return end
        end
    end end
    if not support(x,top,z) then return end
    for _,obj in ipairs(c.get_objects_inside_radius(p,2)) do
        if obj:get_pos() then return end
    end
    return p
end
local function count_near(p,mob)
    local total,same=0,0
    for _,obj in ipairs(c.get_objects_inside_radius(p,28)) do
        local e=obj:get_luaentity()
        if e and e.is_mob and e.type=="animal" then
            total=total+1
            if e.name==mob then same=same+1 end
        end
    end
    return total,same
end
local clock,round=0,0
c.register_globalstep(function(dt)
    clock=clock+dt
    if clock<8 then return end
    clock=0;round=round+1
    if not c.settings:get_bool("mobs_spawn",true) then return end
    local players={}
    for _,pl in ipairs(c.get_connected_players()) do
        local p=pl:get_pos()
        if p and pl:get_hp()>0 then players[#players+1]=p end
    end
    local spawned=0
    local visited={}
    for _,p in ipairs(players) do
        if p.y>=250 and p.y<=395 then
            local lo={x=p.x-36,y=p.y-12,z=p.z-36}
            local hi={x=p.x+36,y=p.y+12,z=p.z+36}
            for _,a in ipairs(G.intersections(seed,project_world.mode,lo,hi,true)) do
                local id=a.x..":"..a.z
                if a.region=="habitavel" and not visited[id] then
                    visited[id]=true
                    a.terrain_v3=true
                    B.prepare(G,a,seed)
                    for i,g in ipairs(R.groups(a)) do
                        local mob="mobs_mc:"..g[1]
                        local key=R.key(a,i)
                        if storage:get_int(key)<g[2] and c.registered_entities[mob] then
                            for attempt=1,24 do
                                local h=G.hash(seed..":"..id..":"..round..":"..i..":"..attempt)
                                local width=a.radius*2+1
                                local x=a.x+h%width-a.radius
                                local z=a.z+G.hash("z:"..h)%width-a.radius
                                local q=candidate(a,x,z,p,players)
                                if q then
                                    local total,same=count_near(q,mob)
                                    if total<14 and same<g[2]+2 then
                                        local obj=mcl_mobs.spawn(vector.new(q),mob)
                                        if obj then
                                            storage:set_int(key,storage:get_int(key)+1)
                                            spawned=spawned+1
                                            if spawned>=2 then return end
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)
