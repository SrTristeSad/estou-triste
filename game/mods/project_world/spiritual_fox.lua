-- SPDX-License-Identifier: GPL-3.0-or-later
-- One persistent entity in two forms; no delete/recreate during transformation.
local A,R,storage=...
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
local function cell(p) return {x=math.floor(p.x+.5),y=math.floor(p.y+.5),z=math.floor(p.z+.5)} end
local function room(p,form)
    local q=cell(p)
    return valid(q) and open(q) and (form=="fox" or open(vector.offset(q,0,1,0)))
end
local function stand(p,form)
    local q=cell(p)
    return room(q,form) and solid(vector.offset(q,0,-1,0)) and not c.is_protected(q,"")
end
local function set_form(self,form)
    if self.form==form then return end
    self.form=form
    local d=forms[form]
    self.object:set_properties({mesh=d.mesh,collisionbox=d.collisionbox,selectionbox=d.selectionbox,
        textures={"project_spirit_fox_atlas.png"},nametag=form=="human" and self.resident_name or "",
        nametag_color="#E6D3B4"})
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
local function move(self,p,target,speed)
    local dx,dz=target.x-p.x,target.z-p.z
    local len=math.sqrt(dx*dx+dz*dz)
    if len<.4 then stop(self);return end
    dx,dz=dx/len,dz/len
    local q={x=p.x+dx*.7,y=p.y,z=p.z+dz*.7}
    if not stand(q,self.form) or R.distance(self.home,q)>R.leash+1 then stop(self);return end
    local v=self.object:get_velocity() or {y=0}
    self.object:set_velocity({x=dx*speed,y=v.y,z=dz*speed})
    self.object:set_yaw(c.dir_to_yaw({x=dx,y=0,z=dz}))
end
local function step(self,dt)
    local p=self.object:get_pos()
    if not p then return end
    if not valid(p) then self.object:remove();return end
    self.clock=self.clock+dt;self.threat=math.max(0,self.threat-dt);self.attack=math.max(0,self.attack-dt)
    if self.clock<R.interval then return end
    self.clock=0
    local hostile=project_world.mode=="biotec"
    local target,dist=nearest(self,p,c.get_connected_players())
    local form=R.form(self.form,target and dist or nil,self.threat>0,room(p,"human"),hostile)
    set_form(self,form)
    if hostile and target then
        local q=target:get_pos()
        if R.distance(self.home,q)<=R.leash and not c.is_protected(q,"") then
            if dist<=1.5 then
                stop(self)
                if self.attack<=0 then
                    target:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=3}},vector.direction(p,q));self.attack=1.5
                end
            else move(self,p,q,3) end
            return
        end
    elseif self.threat>0 and target then
        local q=target:get_pos()
        move(self,p,{x=p.x+(p.x-q.x),y=p.y,z=p.z+(p.z-q.z)},3);return
    elseif self.form=="human" then stop(self);return end
    self.wander=self.wander-R.interval
    if self.wander<=0 or not self.dest then
        self.wander=3+math.random()*3
        self.dest=vector.offset(self.home,math.random(-4,4),0,math.random(-4,4))
        if not stand(self.dest,self.form) then self.dest=self.home end
    end
    move(self,p,self.dest,1.4)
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
        self.threat=0;self.clock=0;self.wander=0;self.attack=0
        self.object:set_armor_groups({fleshy=100})
        self.object:set_acceleration({x=0,y=-9.81,z=0})
        self.form=nil
        set_form(self,d.form=="human" and project_world.mode~="biotec" and room(self.object:get_pos(),"human") and "human" or "fox")
    end,
    get_staticdata=function(self) return c.serialize({id=self.resident_id,home=self.home,resident_name=self.resident_name,form=self.form}) end,
    on_step=step,
    on_punch=function(self) self.threat=10;set_form(self,"fox") end,
    on_rightclick=function(self,p)
        if self.form=="human" and project_world.mode~="biotec" and p and p:is_player() then
            c.chat_send_player(p:get_player_name(),self.resident_name..": Bem-vindo a nossa aldeia.")
        end
    end,
})
c.register_node(marker,{description="Morador espiritual (marcador)",drawtype="airlike",paramtype="light",
    walkable=false,pointable=false,diggable=false,buildable_to=true,sunlight_propagates=true,
    groups={not_in_creative_inventory=1},drop=""})
c.register_abm({label="Moradores das aldeias espirituais",nodenames={marker},interval=5,chance=1,catch_up=false,
    action=function(p)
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
        local obj=c.add_entity(p,name,c.serialize({id=id,home=p,form="fox"}))
        if obj then storage:set_int(id,1) else c.set_node(p,{name=marker}) end
    end})
c.register_craftitem("project_world:spiritual_fox_egg",{
    description="Ovo de teste - Raposa espiritual",inventory_image="project_spirit_fox_atlas.png",stack_max=1,
    on_place=function(stack,p,pointed)
        if p and p:is_player() and c.is_creative_enabled(p:get_player_name()) and pointed.type=="node"
            and stand(pointed.above,"fox") then c.add_entity(pointed.above,name) end
        return stack
    end})
