-- SPDX-License-Identifier: GPL-3.0-or-later
-- A spectral enemy freezes when any living player has a clear view.
local A,R=...
local c=core
local name="project_world:weeping_ghost"
local zero={x=0,y=0,z=0}
local function eligible(p)
    return p and p.y>=-24 and A.infernal(p.y)
end
local function loaded(p)
    local n=c.get_node_or_nil(p)
    return n and n.name~="ignore"
end
local function visible(a,b) return c.line_of_sight(a,b) end
local function snapshot(p)
    local q=p:get_pos()
    if not q or p:get_hp()<=0 then return end
    local props=p:get_properties()
    local eye=vector.offset(q,0,props.eye_height or 1.625,0)
    if p.get_eye_offset then
        local offset=p:get_eye_offset()
        if offset then
            local yaw=p:get_look_horizontal()
            eye=vector.offset(eye,(offset.x*math.cos(yaw)-offset.z*math.sin(yaw))/10,
                offset.y/10,(offset.x*math.sin(yaw)+offset.z*math.cos(yaw))/10)
        end
    end
    return {eye=eye,look=p:get_look_dir(),alive=true,player=p,
        attackable=eligible(q) and not c.is_creative_enabled(p:get_player_name()) and not c.is_protected(q,"")}
end
local function stop(self)
    self.object:set_velocity(zero)
    self.object:set_acceleration(zero)
end
local function step(self,dt)
    local p=self.object:get_pos()
    if not p then return end
    if not eligible(p) then self.object:remove();return end
    self.cooldown=math.max(0,(self.cooldown or 0)-dt)
    self.home=self.home or vector.new(p)
    local players={}
    -- Evaluate observation every server entity step; no delayed chase timer.
    for _,pl in ipairs(c.get_connected_players()) do
        local q=pl:get_pos()
        if q and R.distance(p,q)<=R.range+2 then
            local s=snapshot(pl)
            if s then players[#players+1]=s end
        end
    end
    -- Nearby residents are prey, not observers: the player gaze rule is unchanged.
    self.resident_scan=(self.resident_scan or 0)-dt
    if self.resident_scan<=0 then
        self.resident_scan=.5;self.residents={}
        for _,obj in ipairs(c.get_objects_inside_radius(p,16)) do
            local e=obj:get_luaentity()
            if e and e.name=="project_world:spiritual_fox" then self.residents[#self.residents+1]=obj end
        end
    end
    for _,obj in ipairs(self.residents or {}) do
        local q=obj:get_pos()
        if q and obj:get_hp()>0 and eligible(q) and not c.is_protected(q,"") then
            players[#players+1]={eye=vector.offset(q,0,.7,0),look=zero,observer=false,alive=true,attackable=true,player=obj}
        end
    end
    local center=vector.offset(p,0,.7,0)
    local action,target=R.decide(center,vector.offset(self.home,0,.7,0),players,visible,self.prey)
    if target then self.prey=target.player elseif action~="freeze" then self.prey=nil end
    self.frozen=action=="freeze"
    if action=="freeze" or action=="idle" then stop(self);return end
    if action=="attack" then
        stop(self)
        if self.cooldown<=0 then
            self.cooldown=1.5
            local q=target.player:get_pos()
            if q and eligible(q) and not c.is_protected(q,"") then
                target.player:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=R.damage}},R.direction(center,target.eye))
            end
        end
        return
    end
    local dest=action=="return" and self.home or vector.offset(target.eye,0,-.7,0)
    local distance=R.distance(p,dest)
    local speed=math.min(R.speed,distance/math.max(dt,.05))
    local function clear(dir)
        local length=speed*math.max(dt,.15)
        -- Sample the segment as well as the endpoint; a lag spike must not
        -- allow crossing a protected or unloaded map cell.
        local count=math.max(1,math.ceil(length/.4))
        for i=1,count do
            local q=vector.add(p,vector.multiply(dir,length*i/count))
            local head=vector.offset(q,0,1,0)
            if not eligible(q) or not eligible(head) or not loaded(q) or not loaded(head)
                or c.is_protected(q,"") or c.is_protected(head,"") or R.distance(self.home,q)>R.leash+1 then return false end
        end
        return true
    end
    local dir=R.flight_direction(p,dest,clear)
    if not dir then stop(self);return end
    self.object:set_velocity(vector.multiply(dir,speed))
    if math.abs(dir.x)+math.abs(dir.z)>.01 then self.object:set_yaw(c.dir_to_yaw(dir)) end
end
c.register_entity(name,{
    initial_properties={hp_max=R.health,physical=false,collide_with_objects=false,
        collisionbox={-.36,0,-.36,.36,1.4,.36},selectionbox={-.42,0,-.42,.42,1.45,.42},
        visual="mesh",mesh="project_weeping_ghost.obj",textures={"project_weeping_ghost.png"},
        visual_size={x=1,y=1},glow=5,use_texture_alpha=true,static_save=true,pointable=true},
    on_activate=function(self,data)
        local d=data~="" and c.deserialize(data,true) or nil
        self.home=type(d)=="table" and type(d.home)=="table" and d.home or self.object:get_pos()
        self.object:set_armor_groups({fleshy=100})
        self.cooldown=0;stop(self)
    end,
    get_staticdata=function(self) return c.serialize({home=self.home}) end,
    on_step=step,
    on_death=function(self,killer)
        local p=self.object:get_pos()
        if p and killer and killer:is_player() then c.add_item(p,"project_world:spirit_shard "..math.random(1,2)) end
    end,
})
local ground={["mcl_nether:netherrack"]=true,["mcl_nether:soul_sand"]=true,
    ["mcl_blackstone:blackstone"]=true,["mcl_blackstone:blackstone_polished"]=true,["mcl_blackstone:blackstone_brick_polished"]=true,["mcl_blackstone:basalt"]=true,
    ["mcl_crimson:crimson_nylium"]=true,["mcl_crimson:warped_nylium"]=true}
local function site(p)
    if not eligible(p) or not eligible(vector.offset(p,0,1,0)) then return false end
    local n=c.get_node_or_nil(vector.offset(p,0,-1,0))
    if not n or not ground[n.name] then return false end
    for dy=0,1 do
        local q=vector.offset(p,0,dy,0);local a=c.get_node_or_nil(q)
        if not a or a.name~="air" or c.is_protected(q,"") then return false end
    end
    return #c.get_objects_inside_radius(p,2)==0
end
c.register_craftitem("project_world:weeping_ghost_egg",{
    description="Ovo de teste - Fantasma lamentador",inventory_image="project_weeping_ghost.png",stack_max=1,
    on_place=function(stack,p,pointed)
        if p and p:is_player() and c.is_creative_enabled(p:get_player_name()) and pointed.type=="node"
            and site(pointed.above) then c.add_entity(pointed.above,name) end
        return stack
    end,
})
local clock=0
c.register_globalstep(function(dt)
    clock=clock+dt
    if clock<15 then return end
    clock=0
    if project_world.mode=="oneblock" or project_world.mode=="solitary"
        or c.settings:get_bool("only_peaceful_mobs",false) or not c.settings:get_bool("mobs_spawn",true) then return end
    local players=c.get_connected_players()
    for _,p in ipairs(players) do
        local q=p:get_pos()
        if eligible(q) and p:get_hp()>0 then
            local count=0
            for _,obj in ipairs(c.get_objects_inside_radius(q,40)) do
                local e=obj:get_luaentity()
                if e and e.name==name then count=count+1 end
            end
            if count<R.cap then
                for i=1,10 do
                    local x=math.floor(q.x+.5)+math.random(-26,26)
                    local z=math.floor(q.z+.5)+math.random(-26,26)
                    for dy=5,-10,-1 do
                        local pos={x=x,y=math.floor(q.y+.5)+dy,z=z}
                        local d=R.distance(q,pos)
                        if d>=14 and d<=28 and site(pos) then
                            local safe=true
                            for _,other in ipairs(players) do
                                local op=other:get_pos()
                                if op and R.distance(op,pos)<14 then safe=false;break end
                            end
                            if safe and c.add_entity(pos,name) then return end
                        end
                    end
                end
            end
        end
    end
end)
