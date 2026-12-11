-- SPDX-License-Identifier: GPL-3.0-or-later
-- One persistent entity in two forms; no delete/recreate during transformation.
local A,R,storage,S,Food=...
local c=core
local name="project_world:spiritual_fox"
local marker="project_world:fox_resident_marker"
local forms={
    fox={mesh="project_spirit_fox.obj",collisionbox={-.32,0,-.45,.32,.75,.45},
        selectionbox={-.4,0,-.65,.4,.85,.65}},
    human={mesh="project_spirit_human.obj",collisionbox={-.32,0,-.32,.32,1.78,.32},
        selectionbox={-.4,0,-.4,.4,1.85,.4}},
}
local function valid(p) return p and p.y>=-24 and A.infernal(p.y) end
local function node(p) local n=c.get_node_or_nil(p);return n and n.name end
local function solid(p)
    local n=node(p);local d=n and c.registered_nodes[n]
    return d and d.walkable and (not d.liquidtype or d.liquidtype=="none") and (d.damage_per_second or 0)==0 and n~="mcl_nether:magma"
end
local function open(p) return node(p)=="air" end
local function passable(p)
    local n=node(p)
    return R.passable(n,n and c.registered_nodes[n])
end
local cell=R.nav_cell
local function room(p,form)
    local q=cell(p)
    return valid(q) and passable(q) and (form=="fox" or passable(vector.offset(q,0,1,0)))
end
local function stand(p,form)
    local q=cell(p)
    return room(q,form) and solid(vector.offset(q,0,-1,0)) and not c.is_protected(q,"")
end
local sword_entity="project_world:guard_sword_visual"
c.register_entity(sword_entity,{
    initial_properties={physical=false,pointable=false,collide_with_objects=false,static_save=false,visual="wielditem",
        wield_item="project_world:spirit_sword",textures={"project_world:spirit_sword"},visual_size={x=.45,y=.45},glow=4},
    on_step=function(self,dt) if not self.object:get_attach() then self.object:remove() end end,
})
local function sword_visual(self)
    if self.role=="guard" and self.form=="human" then
        if self.sword and self.sword:get_pos() then return end
        local pos=self.object:get_pos()
        if not pos then return end
        self.sword=c.add_entity(pos,sword_entity)
        if self.sword then self.sword:set_attach(self.object,"",{x=3.1,y=7.5,z=-1},{x=0,y=0,z=-35}) end
    elseif self.sword then self.sword:remove();self.sword=nil end
end
local function set_form(self,form)
    if self.form==form then return end
    self.form=form
    self.route=nil;self.route_clock=0;self.nav_progress=nil;self.nav_stuck=0
    local d=forms[form]
    self.object:set_properties({mesh=form=="human" and ("project_spirit_human_"..self.variant..".obj") or "project_spirit_fox_refined.obj",collisionbox=d.collisionbox,selectionbox=d.selectionbox,
        textures={"project_spirit_fox_variant_"..self.variant..".png"},nametag=form=="human" and self.resident_name or "",
        nametag_color="#E6D3B4"})
    sword_visual(self)
end
local function stop(self)
    local v=self.object:get_velocity() or {y=0}
    self.object:set_velocity({x=0,y=v.y,z=0})
end
local function nearest(self,p,players)
    local near,dist=nil,math.huge
    for _,pl in ipairs(players) do
        local q=pl:get_pos()
        if q and pl:get_hp()>0 and valid(q) and (project_world.mode~="biotec" or not c.is_creative_enabled(pl:get_player_name())) then
            local d=R.distance(p,q)
            if d<dist and d<=12 and c.line_of_sight(vector.offset(p,0,.4,0),vector.offset(q,0,1,0)) then near=pl;dist=d end
        end
    end
    return near,dist
end
local function leash(self) return self.role=="guard" and 14 or R.leash end
local function safe_path(self,from,goal)
    local route=c.find_path(from,goal,18,1,1,"A*_noprefetch")
    if R.safe_route(route,goal,self.home,leash(self),function(q)return stand(q,self.form) end) then
        return route
    end
end
local function move(self,p,target,speed,dt)
    local from,goal=cell(p),cell(target)
    -- Search only when necessary. An unreachable or airborne target gets
    -- a bounded set of nearby supported alternatives, never a direct dash.
    self.route_clock=(self.route_clock or 0)-dt
    local changed=not R.same_cell(goal,self.requested_goal)
    -- Keep an established route through a jump. Replan failed routes only
    -- on supported ground; a temporarily airborne start is not a dead end.
    if changed or (not self.route and self.route_clock<=0) then
        if not stand(from,self.form) or not R.grounded(p,from) then
            if changed then self.route=nil;self.requested_goal=nil;stop(self) end
            return
        end
        self.requested_goal=goal;self.route_clock=1.2
        self.route=nil;self.route_index=2
        local candidates={}
        local function offer(q)
            if stand(q,self.form) and R.distance(self.home,q)<=leash(self)+1 then
                candidates[#candidates+1]=q
            end
        end
        offer(goal)
        if #candidates==0 then
            for r=1,2 do
                for dx=-r,r do for dz=-r,r do
                    if math.max(math.abs(dx),math.abs(dz))==r then
                        for _,dy in ipairs({0,-1,1,-2,-3,-4}) do
                            local q=vector.offset(goal,dx,dy,dz)
                            if stand(q,self.form) and R.distance(self.home,q)<=leash(self)+1 then
                                candidates[#candidates+1]=q;break
                            end
                        end
                    end
                end end
            end
            table.sort(candidates,function(a,b)
                return R.distance(goal,a)+.25*R.distance(from,a)<R.distance(goal,b)+.25*R.distance(from,b)
            end)
        end
        self.goal=nil
        for i=1,math.min(4,#candidates) do
            local q=candidates[i]
            if R.same_cell(from,q) then
                self.goal=q;self.route={q};self.route_index=1;break
            end
            local route=safe_path(self,from,q)
            if route then self.goal=q;self.route=route;break end
        end
    end
    self.route_index=R.route_index(p,self.route,self.route_index or 2)
    local q=self.route and self.route[self.route_index]
    if not q then
        -- A completed route stays complete, unless knockback or another
        -- action displaced the resident from its destination.
        if self.route and self.goal and not R.waypoint_reached(p,self.goal) then
            self.route=nil;self.route_clock=0
        end
        self.nav_progress=nil;self.nav_stuck=0;stop(self);return
    end
    if not stand(q,self.form) or R.distance(self.home,q)>leash(self)+1 then
        stop(self);self.route=nil;self.route_clock=0;return
    end
    -- Compare movement over a window, not one tick at a time.
    if not self.nav_progress or R.distance(p,self.nav_progress)>=.22 then
        self.nav_progress=vector.new(p);self.nav_stuck=0
    else self.nav_stuck=(self.nav_stuck or 0)+dt end
    if self.nav_stuck>=1.5 then
        self.route=nil;self.route_clock=0;self.nav_progress=nil;self.nav_stuck=0
        self.escape_clock=0;self.wander=0;stop(self);return
    end
    local dx,dz=q.x-p.x,q.z-p.z
    local len=math.sqrt(dx*dx+dz*dz)
    local v=self.object:get_velocity() or {y=0}
    local vy=v.y
    -- Jump only from stable ground, never repeatedly in midair.
    if q.y>from.y and math.abs(vy)<.3 and stand(from,self.form)
        and R.grounded(p,from) then vy=5.1 end
    if len<.06 then
        self.object:set_velocity({x=0,y=vy,z=0});return
    end
    self.object:set_velocity({x=dx/len*math.min(speed,len/.28),y=vy,z=dz/len*math.min(speed,len/.28)})
    self.object:set_yaw(c.dir_to_yaw({x=dx,y=0,z=dz}))
end
local function flee(self,p,threat,dt)
    self.escape_clock=(self.escape_clock or 0)-dt
    if self.escape_clock<=0 or not self.escape_threat or R.distance(threat,self.escape_threat)>2 then
        local origin=cell(p)
        -- A mid-jump escape must not discard its established landing route.
        if not stand(origin,self.form) or not R.grounded(p,origin) then
            if self.escape_goal then move(self,p,self.escape_goal,2.8,dt)
            else stop(self) end
            return
        end
        self.escape_clock=1.5;self.escape_threat=vector.new(threat);self.escape_goal=nil
        self.route=nil;self.route_clock=0
        local choices={}
        for _,r in ipairs({3,5}) do
            for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}) do
                for _,dy in ipairs({0,1,-1}) do
                    local q=vector.offset(origin,d[1]*r,dy,d[2]*r)
                    if stand(q,self.form) then choices[#choices+1]=q;break end
                end
            end
        end
        if stand(self.home,self.form) then choices[#choices+1]=cell(self.home) end
        local ranked=R.escape_candidates(p,threat,self.home,choices,leash(self))
        -- A safe destination is not necessarily reachable across an island.
        for i=1,math.min(3,#ranked) do
            local q=ranked[i].pos
            local route=safe_path(self,origin,q)
            if route then
                self.escape_goal=q;self.route=route;self.route_index=2
                self.goal=q;self.requested_goal=cell(q);self.route_clock=1.2;break
            end
        end
    end
    if self.escape_goal then move(self,p,self.escape_goal,2.8,dt) else stop(self) end
end
local function step(self,dt)
    local p=self.object:get_pos()
    if not p then return end
    if not valid(p) then self.object:remove();return end
    self.clock=self.clock+dt;self.threat=math.max(0,self.threat-dt);self.attack=math.max(0,self.attack-dt)
    if self.clock<R.interval then return end
    dt=self.clock;self.clock=0
    if Food then Food.tick(self,dt) end
    local hostile=project_world.mode=="biotec"
    local target,dist=nearest(self,p,c.get_connected_players())
    local violent=self.role=="violent" or hostile
    local retaliate=self.role=="guard" and self.threat>0
    local attacker
    if self.threat>0 and self.attacker then
        local candidate=c.get_player_by_name(self.attacker)
        local q=candidate and candidate:get_pos()
        if q and candidate:get_hp()>0 and valid(q) and R.distance(p,q)<12
            and not c.is_creative_enabled(candidate:get_player_name())
            and c.line_of_sight(vector.offset(p,0,.5,0),vector.offset(q,0,.8,0)) then
            attacker=candidate
        end
    end
    -- An unrelated nearby player must not become a revenge target.
    if not violent and self.threat>0 then
        target=attacker;dist=attacker and R.distance(p,attacker:get_pos()) or math.huge
    end
    self.ghost_memory_time=R.fear_time(self.role,hostile,self.ghost_memory_time,dt,nil)
    self.warn_clock=math.max(0,(self.warn_clock or 0)-dt)
    local warning=self.ghost_warning
    if warning and warning.expires<=c.get_us_time() then self.ghost_warning=nil;warning=nil end
    local frightened=not hostile and self.role~="guard" and self.role~="violent" and self.ghost_memory_time>0
    local form=hostile and "fox" or (not frightened and room(p,"human") and (self.threat<=0 or retaliate) and "human" or "fox")
    if self.role=="resident" and not target and self.temper==1 then form="fox" end
    set_form(self,form)
    -- A guard prioritises ghosts over its routine. Civilians retreat from them.
    local ghost,gd=nil,12
    local nearby=c.get_objects_inside_radius(p,12)
    for _,obj in ipairs(nearby) do
        local e=obj:get_luaentity();local q=obj:get_pos()
        if e and e.name=="project_world:weeping_ghost" and q and obj:get_hp()>0 then
            local d=R.distance(p,q)
            if d<gd and R.can_notice_ghost(self.role,d,R.distance(self.home,q),leash(self))
                and c.line_of_sight(vector.offset(p,0,.7,0),vector.offset(q,0,.7,0)) then ghost=obj;gd=d end
        end
    end
    if ghost and not hostile then
        local q=ghost:get_pos()
        -- Only direct witnesses raise an alarm; no endless alarm relays.
        if self.warn_clock<=0 and self.role~="violent" and (self.role=="guard" or gd<=6) then
            self.warn_clock=2
            for _,obj in ipairs(nearby) do
                local ally=obj:get_luaentity();local ap=obj:get_pos()
                if ally and ally~=self and ally.name==name and ally.home and ap and obj:get_hp()>0
                    and ally.role=="guard" and R.can_warn({pos=p,home=self.home},{pos=ap,home=ally.home},q,leash(ally)) then
                    ally.ghost_warning={pos=vector.new(q),expires=c.get_us_time()+5000000}
                end
            end
        end
        if self.role=="guard" then
            S.cancel(self)
            -- A confirmed sighting supersedes an older reported location.
            self.ghost_warning=nil
            if self.form=="human" and gd<=2 and not c.is_protected(q,"") and c.line_of_sight(vector.offset(p,0,.7,0),vector.offset(q,0,.7,0)) then
                stop(self);self.object:set_yaw(c.dir_to_yaw(vector.direction(p,q)))
                if self.attack<=0 then
                    ghost:punch(self.object,1,{full_punch_interval=.8,damage_groups={fleshy=8}},vector.direction(p,q));self.attack=1.1
                end
            else move(self,p,q,2.6,dt) end
            return
        elseif gd<=6 and self.role~="violent" then
            self.ghost_memory=vector.new(q);self.ghost_memory_time=R.fear_time(self.role,hostile,self.ghost_memory_time,0,gd)
            S.cancel(self)
            if Food then Food.interrupt(self) end
            set_form(self,"fox");flee(self,p,q,dt);return
        end
    end
    -- Guards investigate a reported position, but attack only a visible ghost.
    if not hostile and self.role=="guard" and warning then
        if R.distance(p,warning.pos)>2 then S.cancel(self);move(self,p,warning.pos,2.4,dt);return end
        self.ghost_warning=nil
    end
    -- Flee only after personally seeing a ghost. Memory can extend an
    -- existing escape, but a warning alone never frightens a civilian.
    if frightened and self.ghost_memory then
        if Food then Food.interrupt(self) end
        set_form(self,"fox");flee(self,p,self.ghost_memory,dt);return
    end
    if (violent or retaliate) and target and not c.is_creative_enabled(target:get_player_name()) then
        local q=target:get_pos()
        if R.distance(self.home,q)<=leash(self) and not c.is_protected(q,"") then
            if dist<=1.65 and c.line_of_sight(vector.offset(p,0,.5,0),vector.offset(q,0,.8,0)) then
                stop(self)
                if self.attack<=0 then
                    target:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=4}},vector.direction(p,q));self.attack=1.4
                end
            else move(self,p,q,3,dt) end
            return
        end
    elseif self.threat>0 and target then
        local q=target:get_pos()
        if Food then Food.interrupt(self) end
        flee(self,p,q,dt);return
    end
    if not hostile and (self.role=="merchant" or self.role=="quest") then
        local customer=S.interactor(self)
        if customer then
            if Food then Food.interrupt(self) end
            stop(self);self.object:set_yaw(c.dir_to_yaw(vector.direction(p,customer:get_pos())));return
        end
    end
    if self.escape_goal or self.escape_threat then
        -- Never reuse an escape route as a subsequent farm/patrol route.
        self.route=nil;self.route_clock=0;self.nav_progress=nil;self.nav_stuck=0
    end
    self.escape_goal=nil;self.escape_threat=nil;self.escape_clock=0
    self.wander=self.wander-dt
    if self.role=="guard" then
        -- Resume the ordered patrol after investigating or fighting.
        if self.wander<=0 or not self.dest or R.waypoint_reached(p,cell(self.dest)) then
            self.wander=12
            self.dest,self.patrol_index=R.patrol_point(cell(self.home),self.patrol_index or 0,
                function(q)return stand(q,self.form) end)
            self.dest=self.dest or self.home
            self.route=nil;self.route_clock=0
        end
        move(self,p,self.dest,2,dt);return
    end
    -- Threat and interaction branches above always have priority over work.
    if Food and Food.work(self,p,dt,stand,move,stop) then return end
    if self.wander<=0 or not self.dest then
        self.wander=4+math.random()*5
        local radius=self.role=="resident" and 6 or 3
        self.dest=nil
        for i=1,10 do
            local q=vector.offset(self.home,math.random(-radius,radius),0,math.random(-radius,radius))
            if stand(q,self.form) then self.dest=q;break end
        end
        self.dest=self.dest or self.home
        self.route=nil;self.route_clock=0
    end
    move(self,p,self.dest,1.45,dt)
end
local names={"Aki","Haru","Sora","Yuki","Ren","Nami"}
local function next_id()
    local i=storage:get_int("spiritual_fox_serial")+1;storage:set_int("spiritual_fox_serial",i);return "test:"..i
end
local function label(id)
    local h=0;for i=1,#id do h=(h*31+id:byte(i))%2147483647 end
    return names[h%#names+1]
end
c.register_entity(name,{
    initial_properties={hp_max=R.hp,physical=true,collide_with_objects=false,stepheight=.6,
        collisionbox=forms.fox.collisionbox,selectionbox=forms.fox.selectionbox,
        visual="mesh",mesh=forms.fox.mesh,textures={"project_spirit_fox_atlas.png"},visual_size={x=1,y=1},
        glow=3,static_save=true,pointable=true},
    on_activate=function(self,data)
        local d=data~="" and c.deserialize(data,true) or nil
        if type(d)~="table" then d={} end
        self.resident_id=type(d.id)=="string" and d.id or next_id()
        self.home=type(d.home)=="table" and d.home or self.object:get_pos()
        self.resident_name=type(d.resident_name)=="string" and d.resident_name or label(self.resident_id)
        local profile=S.profile(self.resident_id,d.slot)
        self.role=d.role or profile.role;self.variant=math.max(1,math.min(4,tonumber(d.variant) or profile.variant));self.temper=d.temper or profile.temper
        self.threat=0;self.clock=0;self.wander=0;self.attack=0
        self.spores=math.max(0,math.min(2,tonumber(d.spores) or 2))
        self.carried_food=math.max(0,math.min(2,math.floor(tonumber(d.carried_food) or 0)))
        self.food_worker=Food and Food.can_farm(self,S.profile) or false
        self.meal_clock=math.max(0,math.min(119,tonumber(d.meal_clock) or 0))
        self.missed_meals=math.max(0,math.min(10,math.floor(tonumber(d.missed_meals) or 0)))
        if Food then Food.attach(self) end
        self.object:set_armor_groups({fleshy=100})
        self.object:set_acceleration({x=0,y=-9.81,z=0})
        self.form=nil
        set_form(self,d.form=="human" and project_world.mode~="biotec" and room(self.object:get_pos(),"human") and "human" or "fox")
    end,
    get_staticdata=function(self) return c.serialize({id=self.resident_id,home=self.home,resident_name=self.resident_name,form=self.form,role=self.role,variant=self.variant,temper=self.temper,spores=self.spores,meal_clock=self.meal_clock,carried_food=self.carried_food,missed_meals=self.missed_meals}) end,
    on_step=step,
    on_deactivate=function(self,removal)
        S.cancel(self)
        if Food then Food.detach(self,removal==true) end
        if self.sword then self.sword:remove();self.sword=nil end
    end,
    on_death=function(self)
        S.cancel(self)
        if Food then Food.detach(self,true) end
        if self.sword then self.sword:remove();self.sword=nil end
        local p=self.object:get_pos()
        if Food and p and (self.carried_food or 0)>0 then
            c.add_item(p,Food.food.." "..self.carried_food);self.carried_food=0
        end
    end,
    on_punch=function(self,p)
        -- A ghost hit must not bypass the direct-visual flight rule.
        if not p or not p:is_player() then return end
        self.threat=10;self.attacker=p:get_player_name()
        S.cancel(self)
        if Food then Food.interrupt(self) end
        if self.role~="guard" then set_form(self,"fox") end
    end,
    on_rightclick=function(self,p)
        if self.form=="human" and project_world.mode~="biotec" and p and p:is_player() then
            S.interact(p,self)
        end
    end,
})
c.register_node(marker,{description="Morador espiritual (marcador)",drawtype="airlike",paramtype="light",
    walkable=false,pointable=false,diggable=false,buildable_to=true,sunlight_propagates=true,
    groups={not_in_creative_inventory=1},drop=""})
c.register_abm({label="Moradores das aldeias espirituais",nodenames={marker},interval=5,chance=1,catch_up=false,
    action=function(p,n)
        if not R.allowed(project_world.mode) or not c.settings:get_bool("mobs_spawn",true)
            or (project_world.mode=="biotec" and c.settings:get_bool("only_peaceful_mobs",false)) then return end
        if not valid(p) or not solid(vector.offset(p,0,-1,0)) or not open(vector.offset(p,0,1,0)) then return end
        local near=false
        for _,pl in ipairs(c.get_connected_players()) do local q=pl:get_pos();if q and R.distance(q,p)<48 then near=true;break end end
        if not near then return end
        local id=R.identity(p)
        -- A successful marker is consumed; saved residents carry the same identity.
        if storage:get_int(id)==1 then c.remove_node(p);return end
        c.remove_node(p)
        local obj=c.add_entity(p,name,c.serialize({id=id,home=p,form="fox",slot=n and n.param2}))
        if obj then storage:set_int(id,1) else c.set_node(p,{name=marker,param2=n and n.param2 or 0}) end
    end})
c.register_craftitem("project_world:spiritual_fox_egg",{
    description="Ovo de teste - Raposa espiritual",inventory_image="project_spirit_fox_atlas.png",stack_max=1,
    on_place=function(stack,p,pointed)
        if p and p:is_player() and c.is_creative_enabled(p:get_player_name()) and pointed.type=="node"
            and stand(pointed.above,"fox") then c.add_entity(pointed.above,name) end
        return stack
    end})
