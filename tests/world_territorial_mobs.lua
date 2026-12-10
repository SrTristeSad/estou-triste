local R=dofile("game/mods/project_world/territorial_rules.lua")
local s=R.species.boar
local home={x=0,y=320,z=0}
assert(R.eligible(s,home,home,{x=6,y=320,z=0},false))
assert(not R.eligible(s,home,home,{x=7,y=320,z=0},false))
assert(R.eligible(s,home,home,{x=7,y=320,z=0},true))
assert(not R.eligible(s,home,home,{x=19,y=320,z=0},true))
assert(not R.eligible(s,home,{x=19,y=320,z=0},{x=18,y=320,z=0},true))
assert(R.push(home,{x=3,y=320,z=4},5).x==3)
assert(not R.allowed("oneblock") and R.allowed("biotec"))
local kind,blocked,roof="boar",false,true
local function inspect(p)
    if p.y==319 then return {name=kind=="boar" and "mcl_core:dirt_with_grass" or "mcl_core:stone",solid=true} end
    if kind=="golem" and p.y==324 and roof then return {name="mcl_core:stone",solid=true} end
    return {name="air",protected=blocked}
end
assert(R.site("boar",home,inspect,12))
assert(not R.site("boar",home,inspect,4))
blocked=true;assert(not R.site("boar",home,inspect,12));blocked=false
kind="golem";assert(R.site("golem",home,inspect,4))
roof=false;assert(not R.site("golem",home,inspect,4))
function table.copy(t) local a={};for k,v in pairs(t)do a[k]=type(v)=="table" and table.copy(v) or v end;return a end
local defs,bases,eggs={},{},{}
for _,r in pairs(R.species)do bases[r.base]={initial_properties={hp_min=1,hp_max=1},do_custom=function()error("native behavior leaked")end}end
local pos={x=5,y=320,z=0};local hp=20;local pushed=0;local protected=false;local visible=true
local player={is_player=function()return true end,get_player_name=function()return "P"end,get_pos=function()return pos end,
get_hp=function()return hp end,punch=function(_,_,_,caps)hp=hp-caps.damage_groups.fleshy end,
add_velocity=function(_,v)pushed=pushed+v.x end}
local callback
core={registered_entities=defs,register_globalstep=function(f)callback=f end,log=function()end,
get_player_by_name=function()return player end,get_connected_players=function()return{player}end,
is_creative_enabled=function()return false end,is_protected=function()return protected end,
settings={get_bool=function(_,k,d)return d end}}
vector={new=function(p)return table.copy(p)end}
mcl_mobs={registered_mobs=bases,invis={},register_mob=function(n,d)defs[n]=d end,register_egg=function(n)eggs[n]=true end}
project_world={mode="survival"}
assert(loadfile("game/mods/project_world/territorial_mobs.lua"))(R)
local boar=defs[s.id];assert(boar and eggs[s.id] and boar.initial_properties.hp_max==30)
assert(bases[s.base].initial_properties.hp_max==1)
local self={object={get_pos=function()return home end},state="stand",damage=5,
stand=function(self)self.state="stand"end,turn_in_direction=function()end,mob_sound=function()end,
target_visible=function()return visible end,do_attack=function(self,p)self.attack=p;self.state="attack"end,set_animation=function()end}
assert(boar.do_custom(self,.5)==false and self._project_warning=="P")
assert(boar.do_custom(self,.5)==false and self.state=="stand")
assert(boar.do_custom(self,.5)==true and self.state=="attack")
pos={x=1,y=320,z=0}
boar.custom_attack(self);assert(hp==15 and pushed>0)
protected=true;boar.custom_attack(self);assert(hp==15)
assert(boar.do_custom(self,.5)==false and not self.attack)
protected=false;pos={x=7,y=320,z=0};boar.do_punch(self,player);boar.do_custom(self,.5);assert(self._project_warning=="P")
visible=false;boar.do_custom(self,.5);assert(not self._project_warning)
local golem=defs[R.species.golem.id];assert(golem and eggs[R.species.golem.id] and golem.initial_properties.hp_max==60)
assert(golem.knock_back==false and golem.on_rightclick==nil)
print("Territorial mobs: native asset registration, warning, retaliation, push, safe territory and site checks passed")
