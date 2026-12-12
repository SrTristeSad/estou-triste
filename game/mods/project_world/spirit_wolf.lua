-- SPDX-License-Identifier: GPL-3.0-or-later
-- A persistent spectral companion: damage disperses its body, not its soul.
local A,storage,R=...
local c=core
local name="project_world:spirit_wolf"
local saved=c.deserialize(storage:get_string("spirit_wolves_pending"),true)
local pending=type(saved)=="table" and saved or {}
local live=setmetatable({},{__mode="v"})
local zero={x=0,y=0,z=0}
local normal="project_spirit_wolf.png"
local tame="project_spirit_wolf_tame.png"
local function persist() storage:set_string("spirit_wolves_pending",c.serialize(pending)) end
local function new_id()
    local n=storage:get_int("spirit_wolf_serial")+1
    storage:set_int("spirit_wolf_serial",n)
    return tostring(n)
end
local function valid_pos(p) return type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" and type(p.z)=="number" end
local function open(p)
    local n=c.get_node_or_nil(p)
    local d=n and c.registered_nodes[n.name]
    return n and (n.name=="air" or (n.name~="ignore" and d and d.walkable==false
        and (not d.liquidtype or d.liquidtype=="none") and (d.damage_per_second or 0)<=0
        and (d.drowning or 0)<=0 and ((d.groups or {}).igniter or 0)<=0 and ((d.groups or {}).fire or 0)<=0))
end
local function stand(x,y,z,actor)
    local floor={x=x,y=y,z=z}
    local n=c.get_node_or_nil(floor)
    local d=n and c.registered_nodes[n.name]
    if not d or not d.walkable or (d.liquidtype and d.liquidtype~="none") or (d.damage_per_second or 0)>0 or n.name=="mcl_nether:magma" then return end
    local p={x=x,y=y+1,z=z}
    if open(p) and open(vector.offset(p,0,1,0)) and not c.is_protected(p,actor or "") then return p end
end
local function near(p,actor,radius,hell)
    if not valid_pos(p) then return end
    local x,y,z=math.floor(p.x+.5),math.floor(p.y+.5),math.floor(p.z+.5)
    for r=0,radius do
        for dx=-r,r do for dz=-r,r do
            if math.max(math.abs(dx),math.abs(dz))==r then
                for dy=1,-5,-1 do
                    local q=stand(x+dx,y+dy,z+dz,actor)
                    if q and (not hell or A.infernal(q.y)) then return q end
                end
            end
        end end
    end
end
local function particles(p)
    if not p then return end
    c.add_particlespawner({amount=16,time=.35,minpos=vector.offset(p,-.35,0,-.35),maxpos=vector.offset(p,.35,.9,.35),minvel={x=-.5,y=.3,z=-.5},maxvel={x=.5,y=1.1,z=.5},minexptime=.4,maxexptime=1.1,minsize=1,maxsize=3,texture="mobs_mc_wolf.png^[resize:8x8^[colorize:#8CEAFF:220",glow=10})
end
local function animate(self,mode)
    if self.animation==mode then return end
    self.animation=mode
    local f=mode=="walk" and {x=1,y=41} or mode=="sit" and {x=45,y=45}
        or mode=="bite" and {x=46,y=66} or {x=0,y=0}
    self.object:set_animation(f,mode=="walk" and 40 or mode=="bite" and 30 or 15,0.1,mode~="bite")
end
local function stop(self,mode)
    local v=self.object:get_velocity() or zero
    self.object:set_velocity({x=0,y=v.y,z=0});animate(self,mode or "stand")
end
local function disperse(self)
    if self.vanished or not self.spirit_id then return end
    self.vanished=true
    local p=self.object:get_pos()
    pending[self.spirit_id]=R.record(self,os.time())
    persist() -- Write before removal; the pending record owns the identity.
    live[self.spirit_id]=nil
    particles(p)
    if self.owner~="" then
        local owner=c.get_player_by_name(self.owner)
        if owner then c.chat_send_player(self.owner,"O lobo espiritual se dissipou. Retornara em 30 segundos.") end
    end
    self.object:remove()
end
local function activate(self,data)
    local d=data~="" and c.deserialize(data,true) or nil
    if type(d)~="table" then d={} end
    self.spirit_id=type(d.id)=="string" and d.id or new_id()
    self.owner=type(d.owner)=="string" and d.owner or ""
    self.home=valid_pos(d.home) and d.home or self.object:get_pos()
    self.stay=d.stay==true
    self.feed=tonumber(d.feed) or 0
    self.feeder=type(d.feeder)=="string" and d.feeder or ""
    self.clock=0;self.attack=0;self.wander=0;self.vanished=false
    local prev=live[self.spirit_id]
    if (prev and prev~=self and prev.object:get_pos()) or (pending[self.spirit_id] and not d.reviving) then
        self.vanished=true;self.object:remove();return
    end
    live[self.spirit_id]=self
    self.object:set_hp(R.max_hp)
    self.object:set_armor_groups({fleshy=100})
    self.object:set_acceleration({x=0,y=-9.81,z=0})
    self.object:set_properties({textures={self.owner~="" and tame or normal}})
    animate(self,self.stay and "sit" or "stand")
    if d.reviving then
        pending[self.spirit_id]=nil;persist();particles(self.object:get_pos())
    end
end
local function step(self,dt)
    if self.vanished then return end
    local p=self.object:get_pos()
    if not p then return end
    if self.object:get_hp()<R.max_hp or p.y< -25 then disperse(self);return end
    self.clock=self.clock+dt;self.attack=self.attack+dt
    if self.clock<.25 then return end
    local elapsed=self.clock;self.clock=0
    local player=self.owner~="" and c.get_player_by_name(self.owner)
    local target
    if self.stay then self.route=nil;self.route_goal=nil;stop(self,"sit");return end
    if player and player:get_hp()>0 then
        local q=player:get_pos()
        if q and vector.distance(p,q)>14 then
            local dest=near(q,self.owner,4,false)
            if dest then self.route=nil;self.route_goal=nil;self.object:set_pos(vector.offset(dest,0,-.5,0));self.object:set_velocity(zero);particles(dest);return end
        end
        if q and vector.distance(p,q)>2 then target=near(q,self.owner,2,false) end
    elseif self.owner~="" then
        stop(self,"sit");return
    elseif project_world.mode=="biotec" then
        local candidates={}
        for _,other in ipairs(c.get_connected_players()) do
            local q=other:get_pos()
            if q and other:get_hp()>0 and A.infernal(q.y) and not c.is_creative_enabled(other:get_player_name()) then
                local d=vector.distance(p,q)
                if d<12 and not c.is_protected(q,"") and c.line_of_sight(vector.offset(p,0,.4,0),vector.offset(q,0,.8,0)) then
                    candidates[#candidates+1]={actor=other,pos=q,distance=d}
                end
            end
        end
        local prey=R.choose_prey(candidates,self.prey)
        self.prey=prey and prey.actor or nil
        if prey then
            target=prey.pos
            if prey.distance<1.8 then
                self.object:set_yaw(c.dir_to_yaw(vector.direction(p,target)))
                if self.attack>=2 then
                    prey.actor:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=3}},vector.direction(p,target));self.attack=0
                    stop(self,"bite");return
                end
                stop(self,self.attack<.7 and "bite" or "stand");return
            end
        end
    else
        self.wander=self.wander+elapsed
        if self.wander>=5 then
            self.wander=0
            self.destination=near(vector.offset(self.home,math.random(-5,5),0,math.random(-5,5)),"",1,true)
        end
        target=self.destination
    end
    if target and vector.distance(p,target)>1 then
        local from=R.cell(p)
        local goal=near(target,self.owner,1,self.owner=="")
        self.route_clock=(self.route_clock or 0)-elapsed
        if goal then
            if not R.same_cell(goal,self.route_goal) or (not self.route and self.route_clock<=0) then
                if stand(from.x,from.y-1,from.z,self.owner) and R.grounded(p,from) then
                    self.route_clock=1.25;self.route_goal=goal;self.route_index=2
                    if R.same_cell(from,goal) then self.route={goal};self.route_index=1
                    else
                        local route=c.find_path(from,goal,20,1,1,"A*_noprefetch")
                        self.route=R.safe_route(route,goal,function(q)
                            return (self.owner~="" or A.infernal(q.y)) and stand(q.x,q.y-1,q.z,self.owner)
                        end) and route or nil
                    end
                else stop(self);return end
            end
            local dest=self.route and self.route[self.route_index]
            while dest and R.reached(p,dest) do
                self.route_index=self.route_index+1;dest=self.route[self.route_index]
            end
            if dest and (self.owner~="" or A.infernal(dest.y)) and stand(dest.x,dest.y-1,dest.z,self.owner) then
                if not self.progress_pos or vector.distance(p,self.progress_pos)>=.22 then
                    self.progress_pos=vector.new(p);self.stuck_time=0
                else self.stuck_time=(self.stuck_time or 0)+elapsed end
                if self.stuck_time>=1.5 then
                    self.route=nil;self.route_clock=0;self.stuck_time=0;self.progress_pos=nil
                    if self.owner=="" and project_world.mode~="biotec" then self.wander=5;self.destination=nil end
                    stop(self);return
                end
                local dx,dz=dest.x-p.x,dest.z-p.z
                local len=math.sqrt(dx*dx+dz*dz)
                local v=self.object:get_velocity() or zero
                local vy=v.y
                if dest.y>from.y and math.abs(vy)<.3 and R.grounded(p,from)
                    and stand(from.x,from.y-1,from.z,self.owner) then vy=5.1 end
                local speed=math.min(2.6,len/.30)
                if len>.06 then
                    self.object:set_velocity({x=dx/len*speed,y=vy,z=dz/len*speed})
                    self.object:set_yaw(c.dir_to_yaw({x=dx,y=0,z=dz}))
                    animate(self,"walk");return
                else self.object:set_velocity({x=0,y=vy,z=0});return end
            elseif dest then self.route=nil;self.route_clock=0
            elseif self.route and not R.reached(p,goal) then self.route=nil;self.route_clock=0 end
        else self.route=nil;self.route_goal=nil end
    else self.route=nil;self.route_goal=nil;self.progress_pos=nil;self.stuck_time=0 end
    stop(self)

end
c.register_entity(name,{
    initial_properties={hp_max=R.max_hp,physical=true,collide_with_objects=false,collisionbox={-.25,0,-.42,.25,.90,.42},selectionbox={-.30,0,-.70,.30,.94,.67},visual="mesh",mesh="project_spirit_wolf.b3d",textures={normal},visual_size={x=1,y=1},glow=3,use_texture_alpha=false,static_save=true,pointable=true,stepheight=.6},
    on_activate=activate,
    get_staticdata=function(self) return c.serialize({id=self.spirit_id,owner=self.owner,home=self.home,stay=self.stay,feed=self.feed,feeder=self.feeder}) end,
    on_punch=function(self,p,dt,caps,dir,damage)
        if R.damaged(damage) then disperse(self);return true end
        return true
    end,
    on_death=function(self) disperse(self) end,
    on_deactivate=function(self) if live[self.spirit_id]==self then live[self.spirit_id]=nil end end,
    on_step=step,
    on_rightclick=function(self,p)
        if self.vanished or not p or not p:is_player() then return end
        local actor=p:get_player_name();local stack=p:get_wielded_item()
        if self.owner=="" and stack:get_name()=="mcl_mobitems:bone" and R.can_tame(project_world.mode,self.owner,actor) then
            if self.feeder~=actor then self.feeder=actor;self.feed=0 end
            if not c.is_creative_enabled(actor) then stack:take_item(1);p:set_wielded_item(stack) end
            self.feed=self.feed+1
            if self.feed>=R.bones then
                self.owner=actor;self.stay=false
                self.object:set_properties({textures={tame}})
                c.chat_send_player(actor,"Lobo espiritual domesticado.")
                particles(self.object:get_pos())
            end
        elseif self.owner==actor and stack:is_empty() then
            self.stay=not self.stay
            c.chat_send_player(actor,self.stay and "Lobo: ficar." or "Lobo: seguir.")
        end
    end,
})
c.register_craftitem("project_world:spirit_wolf_egg",{
    description="Ovo de teste - Lobo espiritual",inventory_image="mobs_mc_spawn_icon_wolf.png^[colorize:#80DEFF:140",stack_max=1,
    on_place=function(stack,p,pointed)
        if p and p:is_player() and c.is_creative_enabled(p:get_player_name()) and pointed.type=="node" then
            local q=near(pointed.above,p:get_player_name(),2,false)
            if q then c.add_entity(q,name) end
        end
        return stack
    end,
})
local elapsed,spawnclock=0,0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt;spawnclock=spawnclock+dt
    if elapsed>=2 then
        elapsed=0
        local now=os.time()
        for id,d in pairs(pending) do
            if R.ready(d,now) then
                local owner=d.owner~="" and c.get_player_by_name(d.owner)
                local anchor=d.owner=="" and d.home or (owner and owner:get_hp()>0 and owner:get_pos())
                if anchor then
                    local q=near(anchor,d.owner,4,d.owner=="")
                    if q then
                        local record={id=id,owner=d.owner,home=d.home,stay=d.stay,feed=d.feed,feeder=d.feeder,reviving=true}
                        c.add_entity(q,name,c.serialize(record))
                    end
                end
            end
        end
    end
    if spawnclock<18 then return end
    spawnclock=0
    if project_world.mode=="oneblock" or project_world.mode=="solitary" or not c.settings:get_bool("mobs_spawn",true) then return end
    if project_world.mode=="biotec" and c.settings:get_bool("only_peaceful_mobs",false) then return end
    for _,p in ipairs(c.get_connected_players()) do
        local q=p:get_pos()
        if q and A.infernal(q.y) and math.random(1,4)==1 then
            local cell="spirit_wolf_spawn:"..math.floor(q.x/100)..":"..math.floor(q.z/100)
            if storage:get_int(cell)==0 then
                local present=false
                for _,obj in ipairs(c.get_objects_inside_radius(q,36)) do
                    local e=obj:get_luaentity()
                    if e and e.name==name then present=true;break end
                end
                if not present then
                    for i=1,6 do
                        local dest=near(vector.offset(q,math.random(-24,24),math.random(-3,8),math.random(-24,24)),"",2,true)
                        if dest and vector.distance(q,dest)>=10 and c.add_entity(dest,name) then storage:set_int(cell,1);break end
                    end
                end
            end
        end
    end
end)
