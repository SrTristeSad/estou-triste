-- Exercise the real entity lifecycle and AI step against a small flat mock
-- world. The engine's physics and pathfinder are deliberately not emulated.
local R=dofile("game/mods/project_world/spiritual_fox_rules.lua")
local function pos(x,y,z)return{x=x,y=y,z=z}end
vector={
 new=function(p)return pos(p.x,p.y,p.z)end,
 offset=function(p,x,y,z)return pos(p.x+x,p.y+y,p.z+z)end,
 direction=function(a,b)return pos(b.x-a.x,b.y-a.y,b.z-a.z)end
}
local entities,objects,players,stored={},{},{},{}
local now=0
local visible=true
local function object(p,player,n)
 local o={p=p,hp=24,v=pos(0,0,0),punches=0,props={}}
 function o:get_pos()return self.p end
 function o:get_velocity()return self.v end
 function o:set_velocity(v)self.v=v end
 function o:get_hp()return self.hp end
 function o:get_luaentity()return self.entity end
 function o:is_player()return player==true end
 function o:get_player_name()return n end
 function o:punch(_,_,caps)self.punches=self.punches+1;self.hp=self.hp-caps.damage_groups.fleshy end
 function o:set_properties(p)self.props=p end
 function o:set_armor_groups()end
 function o:set_acceleration()end
 function o:set_yaw()end
 function o:set_attach(parent)self.parent=parent end
 function o:get_attach()return self.parent end
 function o:remove()self.p=nil end
 return o
end
core={
 registered_nodes={air={walkable=false},stone={walkable=true}},
 register_entity=function(n,d)entities[n]=d end,
 register_node=function(n,d)end,register_abm=function(d)end,register_craftitem=function(n,d)end,
 get_node_or_nil=function(p)return{name=p.y==35 and "stone" or "air"}end,
 is_protected=function()return false end,
 is_creative_enabled=function()return false end,
 get_connected_players=function()return players end,
 get_player_by_name=function(n)for _,p in ipairs(players)do if p:get_player_name()==n then return p end end end,
 get_objects_inside_radius=function(p,r)
  local found={}
  for _,o in ipairs(objects)do if o.p and R.distance(p,o.p)<=r then found[#found+1]=o end end
  return found
 end,
 line_of_sight=function()return visible end,
 get_us_time=function()return now end,
 dir_to_yaw=function()return 0 end,
 add_entity=function(p,n)return object(vector.new(p),false,n)end,
 find_path=function(a,b)
  if a.y~=36 or b.y~=36 then return nil end
  local route={vector.new(a)};local x,z=a.x,a.z
  while x~=b.x do x=x+(b.x>x and 1 or -1);route[#route+1]=pos(x,36,z)end
  while z~=b.z do z=z+(b.z>z and 1 or -1);route[#route+1]=pos(x,36,z)end
  return route
 end,
 serialize=function(v)return v end,deserialize=function(v)return v end,
 add_item=function()end
}
project_world={mode="survival"}
local food={
 can_farm=function(e)return e.role=="resident" end,
 attach=function()end,detach=function()end,tick=function()end,
 interrupt=function(e)e.interrupts=(e.interrupts or 0)+1 end,
 work=function(e)e.work_calls=(e.work_calls or 0)+1;return true end
}
local S={profile=function()return{role="resident",variant=1,temper=2}end,
 interact=function(p,e)e.customer=p end,
 interactor=function(e)return e.customer end,
 cancel=function(e)e.customer=nil end}
assert(loadfile("game/mods/project_world/spiritual_fox.lua"))(
 {infernal=function(y)return y>=-24 and y<=120 end},R,
 {get_int=function(_,k)return stored[k] or 0 end,set_int=function(_,k,v)stored[k]=v end},S,food)
local def=assert(entities["project_world:spiritual_fox"])
local function fox(role,x)
 local o=object(pos(x,35.5,0));local e={name="project_world:spiritual_fox",object=o}
 o.entity=e;objects[#objects+1]=o
 def.on_activate(e,{id="test:"..role,home=pos(x,36,0),role=role,variant=1,temper=2,form="human",carried_food=2})
 return e
end
local function step(e,dt)now=now+math.floor(dt*1000000);def.on_step(e,dt)end
local resident=fox("resident",0)
local guard=fox("guard",3)
local ghost=object(pos(1.5,35.5,0));ghost.entity={name="project_world:weeping_ghost"};objects[#objects+1]=ghost
-- An unseen ghost and a reported position do not make a civilian flee.
visible=false;resident.ghost_warning={pos=ghost.p,expires=now+5000000}
step(resident,.25)
assert(resident.form=="human" and resident.ghost_memory_time==0 and resident.work_calls==1)
assert(not resident.interrupts)
-- A direct witness interrupts work, transforms and warns the guard.
visible=true;step(resident,.25)
assert(resident.form=="fox" and resident.ghost_memory_time==5 and resident.interrupts==1)
assert(resident.carried_food==2 and guard.ghost_warning)
assert(resident.work_calls==1 and resident.escape_goal)
-- Guard investigates the alarm without attacking through a wall.
visible=false;step(guard,.25);assert(ghost.punches==0)
-- Upon seeing a nearby ghost, the guard attacks and clears the old report.
visible=true;step(guard,.25)
assert(ghost.punches==1 and guard.form=="human" and not guard.ghost_warning)
step(guard,.25);assert(ghost.punches==1)
step(guard,1.1);assert(ghost.punches==2)
-- Once the danger is gone, visual memory expires and work resumes.
ghost.p=nil;step(resident,.25);assert(resident.form=="fox" and resident.work_calls==1)
step(resident,5);assert(resident.form=="human" and resident.work_calls==2 and resident.carried_food==2)
-- Revenge must select the actual attacker, not a closer innocent player.
local attacker=object(pos(4,35.5,0),true,"attacker")
local innocent=object(pos(3.1,35.5,0),true,"innocent")
players={innocent,attacker}
def.on_punch(guard,attacker);step(guard,1.5)
assert(attacker.punches==1 and innocent.punches==0)
visible=false;step(guard,1.5)
assert(attacker.punches==1 and innocent.punches==0)
print("Spiritual fox AI callbacks: direct sight, alarm, guard attack cooldown, work recovery and revenge target passed")

-- Nearby players must not freeze agricultural work; only deliberate
-- interaction pauses it. A direct visual threat cancels the interaction.
visible=true
local merchant=fox("merchant",0)
local customer=object(pos(1,35.5,0),true,"customer")
players={customer}
step(merchant,.25);assert(merchant.work_calls==1 and not merchant.interrupts)
def.on_rightclick(merchant,customer)
step(merchant,.25);assert(merchant.work_calls==1 and merchant.interrupts==1)
merchant.customer=nil
step(merchant,.25);assert(merchant.work_calls==2)
def.on_rightclick(merchant,customer)
ghost.p=pos(2,35.5,0);ghost.hp=24
step(merchant,.25)
assert(merchant.form=="fox" and merchant.customer==nil and merchant.work_calls==2)
ghost.p=nil
step(merchant,5);assert(merchant.work_calls==3 and merchant.carried_food==2)
print("Spiritual fox: nearby customers, deliberate conversation and danger interruption passed")
