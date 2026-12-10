-- SPDX-License-Identifier: GPL-3.0-or-later
-- Native meshes and animation; short territorial encounters, no terrain changes.
local R=...
local c=core
local function valid(p)
    return p and p:is_player() and p:get_pos() and p:get_hp()>0
        and not c.is_creative_enabled(p:get_player_name())
        and not (mcl_mobs.invis and mcl_mobs.invis[p:get_player_name()])
        and not c.is_protected(p:get_pos(),"")
end
local function reset(self)
    self:stand()
    self.attack=nil;self._aggro=nil;self._project_warning=nil
    self._project_warn_time=0;self._project_provoked=nil
    self.force_attack=false;self.timer=0
    if self.path then self.path.way=nil;self.path.last_seen_target_pos=nil;self.path.following=false end
end
local function home(self,p)
    self._project_territory=self._project_territory or vector.new(p)
    return self._project_territory
end
local function behavior(s,kind)
    return function(self,dt)
        local pos=self.object:get_pos()
        if not pos or self.state=="die" then return end
        local origin=home(self,pos)
        -- Native navigation runs only during a valid encounter.
        if self.state=="attack" then
            local t=self.attack
            if not valid(t) or not R.eligible(s,origin,pos,t:get_pos(),true) then
                reset(self)
                return false
            end
            return true
        end
        self._project_scan=(self._project_scan or 0)+dt
        if self._project_warning then
            local t=c.get_player_by_name(self._project_warning)
            local provoked=self._project_provoked==self._project_warning
            if not valid(t) or not R.eligible(s,origin,pos,t:get_pos(),provoked)
                or not self:target_visible(self.object,t) then
                self._project_warning=nil;self._project_warn_time=0
            else
                self:stand()
                self:turn_in_direction(t:get_pos().x-pos.x,t:get_pos().z-pos.z,5)
                self._project_warn_time=(self._project_warn_time or 0)+dt
                if self._project_warn_time>=s.warning then
                    self._project_warning=nil;self._project_warn_time=0
                    self:do_attack(t)
                    if self.state=="attack" then return true end
                end
                return false
            end
        end
        if self._project_scan>=.5 then
            self._project_scan=0
            local target,best=nil,math.huge
            for _,p in ipairs(c.get_connected_players()) do
                if valid(p) then
                    local q=p:get_pos()
                    local provoked=self._project_provoked==p:get_player_name()
                    local dist=R.distance(pos,q)
                    if dist<best and R.eligible(s,origin,pos,q,provoked)
                        and self:target_visible(self.object,p) then target=p;best=dist end
                end
            end
            if target then
                self._project_warning=target:get_player_name();self._project_warn_time=0
                self:mob_sound("random")
                self:stand()
                return false
            end
        end
        if kind=="golem" or R.distance(origin,pos)>=s.leash-3 then
            self:stand();return false
        end
        return true
    end
end
local function punch(s,kind)
    return function(self)
        local t=self.attack
        local p=self.object:get_pos()
        if not p or not valid(t) then return end
        local q=t:get_pos()
        if R.distance(p,q)>s.reach or not R.eligible(s,home(self,p),p,q,true)
            or not self:target_visible(self.object,t) then return end
        self:set_animation("punch")
        self:mob_sound("attack")
        t:punch(self.object,1,{full_punch_interval=1,damage_groups={fleshy=self.damage}},nil)
        if kind=="boar" and t:get_hp()>0 then t:add_velocity(R.push(p,q,4.5)) end
    end
end
local ids={}
for _,kind in ipairs({"boar","golem"}) do
    local s=R.species[kind]
    local base=mcl_mobs.registered_mobs[s.base]
    if base then
        local d=table.copy(base)
        d.description=s.title
        d.type="monster";d.spawn_class="hostile";d.passive=true
        d.attack_animals=false;d.attack_npcs=false;d.attacks_monsters=false
        d.group_attack=false;d.runaway=false;d.docile_by_day=false
        d.initial_properties=table.copy(base.initial_properties)
        d.initial_properties.hp_min=s.hp;d.initial_properties.hp_max=s.hp
        d.damage=s.damage;d.reach=s.reach;d.view_range=s.leash
        d.attack_type="dogfight";d.attack_frequency=kind=="boar" and 2 or 3
        d.fear_height=3
        d.order=nil;d.owner="";d.follow=nil;d.on_rightclick=nil
        d.on_pick_up=nil;d.pick_up=nil;d.replace_what=nil;d.replace_with=nil;d.on_replace=nil
        d.do_custom=behavior(s,kind);d.custom_attack=punch(s,kind)
        d.do_punch=function(self,hitter)
            if valid(hitter) then
                self._project_provoked=hitter:get_player_name()
                self._project_scan=.5
            end
            -- Return nil: the native damage and drops still execute.
        end
        d.can_spawn=function(p) return p and p.y>=240 and p.y<=395 and R.allowed(project_world.mode) end
        d.on_spawn=function(self) if self and self.object then home(self,self.object:get_pos()) end;return true end
        if kind=="boar" then
            -- Replace the hoglin conversion callback; the boar never becomes a zoglin.
            d.textures={{"extra_mobs_hoglin.png^[colorize:#73513C:125"}}
            d.walk_velocity=.8;d.run_velocity=3.8
            d.drops={{name="mcl_mobitems:porkchop",chance=1,min=1,max=3},
                {name="mcl_mobitems:leather",chance=2,min=1,max=1}}
        else
            d.textures={{"mobs_mc_iron_golem.png^[colorize:#77746D:180"}}
            d.walk_velocity=.5;d.run_velocity=1.1;d.knock_back=false
            d.armor={fleshy=75};d.drops={{name="mcl_core:cobble",chance=1,min=2,max=5},
                {name="mcl_core:iron_ingot",chance=5,min=1,max=1}}
        end
        mcl_mobs.register_mob(s.id,d)
        mcl_mobs.register_egg(s.id,s.title,"#605041",kind=="boar" and "#A87A56" or "#B1AAA1",0)
        ids[s.id]=true
    else c.log("warning","[project_world] Territorial mob base absent: "..s.base) end
end
local function inspect(p)
    local n=c.get_node_or_nil(p)
    if not n or n.name=="ignore" then return end
    local def=c.registered_nodes[n.name]
    return {name=n.name,solid=def and def.walkable==true or false,protected=c.is_protected(p,"")}
end
local function site(p,kind,players)
    local x=math.floor(p.x+.5)+math.random(-24,24)
    local z=math.floor(p.z+.5)+math.random(-24,24)
    for dy=6,-10,-1 do
        local q={x=x,y=math.floor(p.y+.5)+dy,z=z}
        local distance=R.distance(p,q)
        if q.y>=240 and q.y<=395 and distance>=12 and distance<=28 then
            -- Leave the new-player area peaceful.
            if q.x*q.x+q.z*q.z>16*16 or q.y<310 then
                local f=inspect({x=x,y=q.y-1,z=z})
                if f and R.floor(kind,f.name) and R.site(kind,q,inspect,c.get_node_light(q)) then
                    local safe=true
                    for _,other in ipairs(players) do if R.distance(other,q)<12 then safe=false;break end end
                    if safe and #c.get_objects_inside_radius(q,2)==0 then return q end
                end
            end
        end
    end
end
local elapsed=0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt
    if elapsed<12 then return end
    elapsed=0
    if not R.allowed(project_world.mode) or c.settings:get_bool("only_peaceful_mobs",false)
        or not c.settings:get_bool("mobs_spawn",true) then return end
    local players={}
    for _,p in ipairs(c.get_connected_players()) do
        local q=p:get_pos()
        if q and p:get_hp()>0 then players[#players+1]=q end
    end
    local spawned=0
    for _,p in ipairs(players) do
        if p.y>=240 and p.y<=395 then
            local counts,total={},0
            for _,obj in ipairs(c.get_objects_inside_radius(p,36)) do
                local e=obj:get_luaentity()
                if e and e.state~="die" and (e.type=="monster" or ids[e.name]) then
                    total=total+1;counts[e.name]=(counts[e.name] or 0)+1
                end
            end
            if total<8 then
                local first=math.random(2)==1 and "boar" or "golem"
                for _,kind in ipairs({first,first=="boar" and "golem" or "boar"}) do
                    local s=R.species[kind]
                    if ids[s.id] and (counts[s.id] or 0)<s.cap then
                        for i=1,8 do
                            local q=site(p,kind,players)
                            if q and mcl_mobs.spawn(vector.new(q),s.id) then
                                spawned=spawned+1;total=total+1
                                if spawned>=1 then return end
                            end
                        end
                    end
                end
            end
        end
    end
end)
