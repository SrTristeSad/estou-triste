-- SPDX-License-Identifier: GPL-3.0-or-later
-- Reuse VoxeLibre 0.92.4 skeleton mesh and native mob combat.
local A=...
local c=core
local archer="mobs_mc:skeleton"
local warrior="project_world:skeleton_sword"
local function in_world(pos)
    return pos and A.infernal(pos.y) and project_world.mode~="oneblock" and project_world.mode~="solitary"
end
local original=assert(mcl_mobs.registered_mobs[archer],"Native skeleton definition absent")
local sword=table.copy(original)
sword.description="Esqueleto guerreiro"
sword.attack_type="dogfight"
sword.arrow=nil
sword.shoot_arrow=nil
sword.shooter_avoid_enemy=false
sword.strafes=false
-- Native pathfinder: do not deliberately walk off steep floating-island edges.
sword.fear_height=1
sword.group_attack=true
sword.damage=4
sword.reach=2
-- The archer mesh has a bow-shaped wield slot. The native wither mesh
-- contains a sword-shaped slot with the correct hand pivot and UV order.
local melee=assert(mcl_mobs.registered_mobs["mobs_mc:witherskeleton"])
sword.mesh=melee.mesh
sword.textures={{"mobs_mc_empty.png","default_tool_steelsword.png","mobs_mc_wither_skeleton.png^[colorize:#D0D0C8:145"}}
sword.head_swivel=melee.head_swivel
sword.head_bone_position=melee.head_bone_position
sword.head_eye_height=melee.head_eye_height
sword.visual_size={x=1,y=1}
sword.animation=table.copy(melee.animation)
-- Force the corrected mesh and texture on saved warriors, too.
local old_custom=sword.do_custom
sword.do_custom=function(self,dt)
    if not self._project_sword_visual_fixed then
        self._project_sword_visual_fixed=true
        self.base_texture=table.copy(sword.textures[1])
        self.object:set_properties({mesh=sword.mesh,textures=sword.textures[1],visual_size=sword.visual_size})
    end
    if old_custom then return old_custom(self,dt) end
end
sword.animation.punch_start=110
sword.animation.punch_end=130
sword.animation.punch_speed=25
sword.animation.run_start=40
sword.animation.run_end=60
sword.drops={{name="mcl_mobitems:bone",chance=1,min=0,max=2,looting="common"},
    {name="mcl_tools:sword_iron",chance=12,min=1,max=1,looting="rare"}}
sword.can_spawn=in_world
sword.on_spawn=function() return true end
sword.fire_resistant=true
sword.fire_damage_resistant=true
sword.ignited_by_sunlight=false
sword.sunlight_damage=0
sword.lava_damage=0
sword.fire_damage=0
mcl_mobs.register_mob(warrior,sword)
-- Limit the existing native archer spawn (including the normal spawn engine).
local native=assert(c.registered_entities[archer])
native.can_spawn=in_world
native.fear_height=1
native.group_attack=true
-- The native ranged AI can back away from a nearby opponent. Preserve
-- its bow combat and make the ranged/melee distinction explicit.
native.shooter_avoid_enemy=true
native.on_spawn=function() return true end
native.ignited_by_sunlight=false
native.sunlight_damage=0
native.fire_resistant=true
native.fire_damage_resistant=true
native.lava_damage=0
native.fire_damage=0
for _,name in ipairs({"mobs_mc:stray","mobs_mc:witherskeleton","mobs_mc:wither_skeleton"}) do
    local def=c.registered_entities[name]
    if def then def.can_spawn=function() return false end end
end
local function is_skeleton(self)
    return self.name==archer or self.name==warrior
end
-- Apply altitude before the native environmental damage tick, including loaded
-- old skeletons. Native fire is visual outside; one HP/sec is paid by the curse
-- regardless of rain, water, daylight, roofs or biome.
local base_step=mcl_mobs.mob_class.step_damage
mcl_mobs.mob_class.step_damage=function(self,dt,pos)
    if not is_skeleton(self) then return base_step(self,dt,pos) end
    local inside=A.infernal(pos.y)
    self.ignited_by_sunlight=false
    self.sunlight_damage=0
    self.lava_damage=0
    self.fire_damage=0
    self.fire_resistant=inside
    self.fire_damage_resistant=true
    if inside then
        self._project_burn_timer=0
        mcl_burning.extinguish(self.object)
    elseif self.health and self.health>0 and self.state~="die" then
        mcl_burning.set_on_fire(self.object,3)
        self._project_burn_timer=(self._project_burn_timer or 0)+dt
        if self._project_burn_timer>=1 then
            local ticks=math.floor(self._project_burn_timer)
            self._project_burn_timer=self._project_burn_timer-ticks
            if self:damage_mob("on_fire",ticks) then return true end
        end
    end
    return base_step(self,dt,pos)
end
-- Altitude-aware spawning on loaded infernal terrain, independent of native
-- dimension/biome labels. Bounded samples and a local population limit.
local terrain={
    ["mcl_nether:netherrack"]=true,["mcl_nether:soul_sand"]=true,
    ["mcl_blackstone:blackstone"]=true,["mcl_blackstone:basalt"]=true,
    ["mcl_crimson:crimson_nylium"]=true,["mcl_crimson:warped_nylium"]=true,
}
local function candidate(p)
    local x,z=math.floor(p.x+0.5)+math.random(-28,28),math.floor(p.z+0.5)+math.random(-28,28)
    local cy=math.floor(p.y+0.5)
    local dx,dz=x-p.x,z-p.z
    if dx*dx+dz*dz<144 or dx*dx+dz*dz>784 then return end
    for y=math.min(cy+12,A.infernal_max-2),cy-16,-1 do
        local ground=c.get_node_or_nil({x=x,y=y,z=z})
        if ground and terrain[ground.name] then
            local feet={x=x,y=y+1,z=z}
            local a=c.get_node_or_nil(feet)
            local h=c.get_node_or_nil({x=x,y=y+2,z=z})
            if a and h and a.name=="air" and h.name=="air" and in_world(feet) and
                (c.settings:get_bool("mobs_spawn_protected",true) or not c.is_protected(feet,"")) then
                for _,player in ipairs(c.get_connected_players()) do
                    local q=player:get_pos()
                    if q and vector.distance(feet,q)<12 then return end
                end
                return feet
            end
        end
    end
end
local elapsed=0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt
    if elapsed<5 then return end
    elapsed=0
    if c.settings:get_bool("only_peaceful_mobs",false) or not c.settings:get_bool("mobs_spawn",true) then return end
    for _,player in ipairs(c.get_connected_players()) do
        local p=player:get_pos()
        if in_world(p) then
            local count=0
            for _,obj in ipairs(c.get_objects_inside_radius(p,40)) do
                local e=obj:get_luaentity()
                if e and is_skeleton(e) and e.state~="die" then count=count+1 end
            end
            if count<6 then
                for i=1,8 do
                    local pos=candidate(p)
                    if pos then
                        if mcl_mobs.spawn(pos,math.random(2)==1 and archer or warrior) then break end
                    end
                end
            end
        end
    end
end)
