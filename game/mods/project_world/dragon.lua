-- SPDX-License-Identifier: GPL-3.0-or-later
-- First native flying animal. Original procedural mount-sized model; no boss,
-- portal, crystals, explosion or terrain destruction logic.
local R=...
local c=core
local name="project_world:dragon"
local function dist(a,b) return vector.distance(a,b) end
local function eligible(p)
    return p and p:is_player() and p:get_hp()>0 and not c.is_creative_enabled(p:get_player_name())
end
local function open(pos)
    local n=c.get_node_or_nil(pos)
    return n and n.name=="air"
end
local function clear(pos)
    for _,d in ipairs({{0,0,0},{1,0,0},{-1,0,0},{0,0,1},{0,0,-1},{0,1,0},{0,-1,0}}) do
        if not open({x=pos.x+d[1],y=pos.y+d[2],z=pos.z+d[3]}) then return false end
    end
    return true
end
local function visible(a,b) return c.line_of_sight(a,b) end
local function target(self,pos)
    if project_world.mode~="biotec" then
        local p=self.provoked and c.get_player_by_name(self.provoked)
        local q=eligible(p) and p:get_pos()
        if q and self.anger>0 and R.can_target(project_world.mode,false,true,dist(pos,q)) then return p end
        return nil
    end
    local best,range=nil,R.detection
    for _,p in ipairs(c.get_connected_players()) do
        local q=eligible(p) and p:get_pos()
        if q then
            local d=dist(pos,q)
            if d<=range and R.can_target("biotec",false,false,d) and visible(pos,{x=q.x,y=q.y+1,z=q.z}) then
                best,range=p,d
            end
        end
    end
    return best
end
local function pose(self,name)
    if self.pose==name then return end
    self.pose=name
    local frames={fly={x=1,y=25},rest={x=26,y=27},walk={x=28,y=48}}
    self.object:set_animation(frames[name],name=="walk" and 20 or 24,0.15,true)
end
-- Ground checks use the body footprint, not the full span of the wings.
local function ground_at(x,z,y)
    for gy=math.floor(y)+1,math.floor(y)-13,-1 do
        local p={x=math.floor(x+0.5),y=gy,z=math.floor(z+0.5)}
        local node=c.get_node_or_nil(p)
        local def=node and c.registered_nodes[node.name]
        if def and def.walkable and (def.liquidtype==nil or def.liquidtype=="none") then
            local safe=true
            for dx=-1,1 do for dz=-1,1 do
                local base=c.get_node_or_nil({x=p.x+dx,y=gy,z=p.z+dz})
                local bd=base and c.registered_nodes[base.name]
                if not bd or not bd.walkable or (bd.liquidtype and bd.liquidtype~="none") then safe=false end
                for dy=1,2 do if not open({x=p.x+dx,y=gy+dy,z=p.z+dz}) then safe=false end end
            end end
            if safe then return {x=p.x,y=gy+1.21,z=p.z} end
            return nil
        end
    end
end
c.register_entity(name,{
    initial_properties={hp_max=40,physical=true,collide_with_objects=false,
        collisionbox={-0.48,-0.70,-0.91,0.48,0.78,0.91},selectionbox={-0.65,-0.70,-1.10,0.65,1.42,1.58},
        visual="mesh",mesh="project_dragon.b3d",textures={"project_dragon.png"},
        visual_size={x=1,y=1},static_save=true,pointable=true},
    on_activate=function(self,data)
        local saved=data~="" and c.deserialize(data,true) or nil
        self.home=type(saved)=="table" and saved.home or self.object:get_pos()
        self.provoked=nil;self.anger=0;self.attack_clock=0;self.phase=0;self.tick=0
        self.object:set_armor_groups({fleshy=100})
        self.object:set_acceleration({x=0,y=0,z=0})
        self.object:set_animation({x=1,y=25},24,0,true)
        self.pose="fly"; self.land_clock=0; self.ground_clock=0; self.state="air"
    end,
    get_staticdata=function(self) return c.serialize({home=self.home}) end,
    on_punch=function(self,puncher)
        if eligible(puncher) then self.provoked=puncher:get_player_name();self.anger=R.retaliation_seconds end
    end,
    on_step=function(self,dt)
        local pos=self.object:get_pos()
        if not pos then return end
        self.anger=math.max(0,self.anger-dt)
        self.attack_clock=self.attack_clock+dt
        self.phase=self.phase+dt*0.45
        self.tick=self.tick+dt
        if self.tick<0.2 then return end
        self.tick=0
        local p=target(self,pos)
        self.land_clock=self.land_clock+0.2
        if p and self.state~="air" then
            self.state="air";self.landing=nil;self.land_clock=0
            pose(self,"fly")
        end
        if not p and self.state=="air" and self.land_clock>=35 then
            self.land_clock=0
            self.landing=ground_at(pos.x,pos.z,pos.y)
            if self.landing then self.state="landing" end
        end
        if self.state=="landing" then
            local g=self.landing
            if not g or not ground_at(g.x,g.z,g.y-1) then self.state="air";self.landing=nil
            elseif dist(pos,g)<0.35 then
                self.object:set_pos(g); self.object:set_velocity({x=0,y=0,z=0})
                self.state="ground";self.ground_clock=0;pose(self,"rest");return
            else
                local dir=vector.direction(pos,g)
                self.object:set_velocity(vector.multiply(dir,math.min(2,dist(pos,g)*3)))
                return
            end
        end
        if self.state=="ground" then
            self.ground_clock=self.ground_clock+0.2
            if self.ground_clock>=12 then
                self.state="air";self.land_clock=0;pose(self,"fly")
                self.object:set_velocity({x=0,y=3,z=0});return
            end
            if self.ground_clock>4 and self.ground_clock<9 then
                local yaw=self.object:get_yaw() or 0
                local dx,dz=math.sin(yaw),math.cos(yaw)
                local g=ground_at(pos.x+dx*1.4,pos.z+dz*1.4,pos.y-1)
                if g and math.abs(g.y-pos.y)<0.35 then
                    pose(self,"walk")
                    self.object:set_velocity({x=dx*0.7,y=0,z=dz*0.7});return
                end
            end
            pose(self,"rest");self.object:set_velocity({x=0,y=0,z=0});return
        end
        pose(self,"fly")
        local dest
        if p then
            local q=p:get_pos()
            if not q then return end
            dest={x=q.x,y=q.y+1.1,z=q.z}
            local d=dist(pos,dest)
            if R.attack_ready(d,self.attack_clock,visible(pos,dest)) then
                p:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=R.damage}},vector.direction(pos,dest))
                self.attack_clock=0
            end
            if d<2.8 then dest={x=pos.x,y=pos.y+2.5,z=pos.z} end
        else
            dest={x=self.home.x+math.cos(self.phase)*12,y=self.home.y+math.sin(self.phase*0.6)*3,z=self.home.z+math.sin(self.phase)*12}
        end
        local dir=vector.direction(pos,dest)
        local speed=p and 7 or 4
        local ahead=vector.add(pos,vector.multiply(dir,2.2))
        if not clear(ahead) then
            local up={x=pos.x,y=pos.y+2.2,z=pos.z}
            if clear(up) then dir={x=0,y=1,z=0};speed=3
            else self.object:set_velocity({x=0,y=0,z=0});return end
        end
        self.object:set_velocity(vector.multiply(dir,speed))
        if math.abs(dir.x)+math.abs(dir.z)>0.01 then self.object:set_yaw(math.atan2(dir.x,dir.z)) end
    end,
})
-- Creative spawn item for testing without waiting for a rare encounter.
c.register_craftitem("project_world:dragon_egg",{
    description="Ovo de teste - Dragão",inventory_image="mobs_mc_spawn_icon_dragon.png",stack_max=1,
    on_place=function(stack,user,pointed)
        if not user or not user:is_player() or not c.is_creative_enabled(user:get_player_name()) or pointed.type~="node" then return stack end
        local pos=vector.offset(pointed.above,0,3,0)
        if clear(pos) and not c.is_protected(pos,user:get_player_name()) then c.add_entity(pos,name) end
        return stack
    end,
})
-- Rare encounters in loaded habitável areas; no force-loading the void.
-- At most one naturally spawned dragon per 160x160 cell per world.
local storage=c.get_mod_storage()
local elapsed=0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt
    if elapsed<15 then return end
    elapsed=0
    if project_world.mode=="oneblock" or not c.settings:get_bool("mobs_spawn",true) then return end
    if project_world.mode=="biotec" and c.settings:get_bool("only_peaceful_mobs",false) then return end
    for _,p in ipairs(c.get_connected_players()) do
        local q=p:get_pos()
        if q and q.y>240 and q.y<420 and math.random(1,10)==1 then
            local cell="dragon:"..math.floor(q.x/160)..":"..math.floor(q.z/160)
            if storage:get_int(cell)==0 then
                local nearby=false
                for _,obj in ipairs(c.get_objects_inside_radius(q,100)) do
                    local e=obj:get_luaentity()
                    if e and e.name==name then nearby=true;break end
                end
                if not nearby then
                    for _=1,5 do
                        local x,z=math.floor(q.x)+math.random(-30,30),math.floor(q.z)+math.random(-30,30)
                        local dx,dz=x-q.x,z-q.z
                        if dx*dx+dz*dz>=225 then
                            for y=math.floor(q.y)+12,math.floor(q.y)-20,-1 do
                                local n=c.get_node_or_nil({x=x,y=y,z=z})
                                if n and n.name=="mcl_core:dirt_with_grass" then
                                    local pos={x=x,y=y+8,z=z}
                                    if clear(pos) and not c.is_protected(pos,"") and c.add_entity(pos,name) then
                                        storage:set_int(cell,1)
                                        break
                                    end
                                end
                            end
                            if storage:get_int(cell)==1 then break end
                        end
                    end
                end
            end
        end
    end
end)
