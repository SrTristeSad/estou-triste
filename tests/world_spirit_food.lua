-- Run the actual farming callbacks using a minimal loaded map.
local R=dofile("game/mods/project_world/spirit_food_rules.lua")
local nodes,meta,defs,abms,stock={},{},{},{},{}
local now=1000000
local unavailable={}
local game_time=100
local journals,encoded={},{}
local serial=0
local function key(p)return p.x..":"..p.y..":"..p.z end
vector={
 offset=function(p,x,y,z)return{x=p.x+x,y=p.y+y,z=p.z+z}end,
 distance=function(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end
}
local function pos(x,y,z)return{x=x,y=y,z=z}end
local function node(p)return nodes[key(p)] or "air" end
local function set(p,n)nodes[key(p)]=n.name;meta[key(p)]={}end
local function getmeta(p)
 local k=key(p);meta[k]=meta[k] or {};local m=meta[k]
 return {get_int=function(_,n)return m[n] or 0 end,set_int=function(_,n,v)m[n]=v end,
 get_string=function(_,n)return m[n] or "" end,set_string=function(_,n,v)m[n]=v end}
end
core={
 get_node_or_nil=function(p)if unavailable[key(p)] then return nil end;return{name=node(p)}end,set_node=set,
 swap_node=function(p,n)nodes[key(p)]=n.name end,get_meta=getmeta,
 is_protected=function()return false end,is_creative_enabled=function()return false end,
 item_eat=function()return function()end end,
 register_node=function(n,d)defs[n]=d end,register_craftitem=function(n,d)defs[n]=d end,
 register_abm=function(d)abms[d.label]=d end,line_of_sight=function()return true end,
 chat_send_player=function()end,get_us_time=function()return now end,
 get_gametime=function()return game_time end,
 serialize=function(v)serial=serial+1;local k=tostring(serial);encoded[k]=v;return k end,
 deserialize=function(k)return encoded[k] end,
 find_nodes_in_area=function(lo,hi,names)
  local allow={};for _,n in ipairs(names)do allow[n]=true end
  local out={};for x=lo.x,hi.x do for y=lo.y,hi.y do for z=lo.z,hi.z do
   local p=pos(x,y,z);if allow[node(p)] then out[#out+1]=p end
  end end end;return out
 end
}
project_world={mode="survival"}
local F=assert(loadfile("game/mods/project_world/spirit_food.lua"))({infernal=function(y)return y<=120 end},{
 get_int=function(_,k)return stock[k] or 0 end,set_int=function(_,k,v)stock[k]=v end,
 get_string=function(_,k)return journals[k] or "" end,set_string=function(_,k,v)journals[k]=v end
},R)
local home=pos(0,36,0);local crop=pos(2,36,0);set(pos(2,35,0),{name=R.soils[1]});set(crop,{name=R.mature})
local e={role="resident",resident_id="test:1",home=home,form="human",food_worker=true,spores=0,carried_food=0}
local p=pos(1,36,0)
local function stand(q)return q.y==36 and node(q)=="air" end
local function move(_,_,dest)p=dest end
local function stop()end
assert(F.work(e,p,.25,stand,move,stop))
assert(e.carried_food==2 and F.stock(e)==0 and node(crop)==R.young and e.spores==1)
assert(F.work(e,p,.25,stand,move,stop));assert(F.stock(e)==0)
assert(F.work(e,p,.25,stand,move,stop));assert(F.stock(e)==2 and e.carried_food==0)
F.tick(e,120);assert(F.stock(e)==1 and e.missed_meals==0)
F.tick(e,120);F.tick(e,120);assert(F.stock(e)==0 and e.missed_meals==1)
local stats=F.stats(e)
assert(stats.delivered==2 and stats.meals==2 and stats.missed==1 and stats.abstract==0)
local grow=abms["Crescimento de cogumelos espirituais"]
grow.action(crop,{name=R.young});assert(node(crop)==R.middle)
grow.action(crop,{name=R.middle});assert(node(crop)==R.mature)
-- Player-owned crops must not become NPC harvests.
getmeta(crop):set_string("grower","Player")
e.spores=0;e.farm_scan=0;e.farm_task=nil
assert(not F.work(e,p,5,stand,move,stop) and node(crop)==R.mature)
-- When all crops are lost, use a real reserve unit to plant.
set(crop,{name="air"});stock[R.stock_key(e)]=1;e.farm_scan=0;p=pos(1,36,0)
assert(F.work(e,p,.25,stand,move,stop))
assert(node(crop)==R.young and F.stock(e)==0 and F.stats(e).seeds==1)
print("Spirit food: actual harvest, delivery, meal, growth, ownership and reserve seed callbacks passed")

-- A second worker cannot harvest a crop currently claimed by another.
set(crop,{name=R.mature});e.farm_scan=0;e.spores=0;p=pos(-3,36,0)
local second={role="resident",resident_id="test:2",home=home,form="human",food_worker=true,spores=0,carried_food=0}
local function stationary()end
assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task)
assert(not F.work(second,p,.25,stand,stationary,stop) and not second.farm_task)
F.pause(e);second.farm_scan=0
assert(F.work(second,p,.25,stand,stationary,stop) and second.farm_task)
now=now+5000000;e.farm_scan=0
assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task)
F.pause(e);F.pause(second)
-- Cultivated crops stay assigned to their village.
getmeta(crop):set_string("farm_owner",R.stock_key(second));e.farm_scan=0
assert(not F.work(e,p,.25,stand,stationary,stop))
print("Spirit food: crop claims, timeout, interruption and ownership passed")

-- Exercise the real attach/unload/reload path, with a proven crop and depot.
local h=pos(30,36,30);local q=pos(32,36,30)
local farmer={role="resident",resident_id="fox:30:36:30",home=h,variant=3,
 form="human",food_worker=true,spores=0,carried_food=0}
local guard={role="guard",resident_id="fox:50:36:30",home=pos(50,36,30),variant=4}
set(pos(31,35,30),{name="mcl_crimson:warped_hyphae_wood"})
set(pos(32,35,30),{name=R.soils[1]});set(q,{name=R.mature})
F.attach(farmer);F.attach(guard)
p=pos(32,36,31)
assert(F.work(farmer,p,.25,stand,move,stop))
assert(farmer.carried_food==2 and node(q)==R.young)
assert(F.work(farmer,p,.25,stand,move,stop))
assert(F.work(farmer,p,.25,stand,move,stop))
assert(F.stock(farmer)==2)
F.detach(farmer,false)
game_time=340
-- Another resident still active: no offline simulation.
F.attach(farmer);assert(F.stock(farmer)==2)
F.detach(farmer,false);F.detach(guard,false)
game_time=580
unavailable[key(q)]=true
F.attach(farmer)
assert(F.stock(farmer)==2)
assert(F.sellable(farmer)==0 and not F.take(farmer,1))
assert(not F.work(farmer,p,.25,stand,move,stop))
-- Loading interrupted before the farm arrives: retain original interval.
F.detach(farmer,false);game_time=581;F.attach(farmer)
unavailable[key(q)]=nil
assert(F.stock(farmer)==2) -- two cycles: 2 produced and 2 consumed each
assert(node(q)==R.young)
F.attach(guard);assert(F.stock(guard)==2) -- no replay for second arrival
local tally=F.stats(guard)
assert(tally.delivered==2 and tally.abstract==4 and tally.meals==4 and tally.missed==0)
F.detach(farmer,false);F.detach(guard,false)
-- Missing crop: meals still deplete the reserve, no phantom harvest.
set(q,{name="air"});game_time=821;F.attach(farmer)
assert(F.stock(farmer)==0)
assert(F.stats(farmer).missed==2 and F.stats(farmer).meals==6)
F.detach(farmer,true)
print("Spirit food: unloaded village accounting, no overlap, no replay and destroyed crop checks passed")

-- Unreachable farm tasks get a per-worker cooldown and can be claimed
-- by someone else; after expiry the original worker may retry.
set(crop,{name=R.mature});e.farm_scan=0;e.spores=0;e.carried_food=0;p=pos(-3,36,0)
assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task)
local blocked_side=key(e.farm_task.dest)
assert(not F.work(e,p,16,stand,stationary,stop))
assert(not e.farm_task)
second.farm_scan=0
assert(F.work(second,p,.25,stand,stationary,stop) and second.farm_task)
F.pause(second);e.farm_scan=0
assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task)
assert(key(e.farm_task.dest)~=blocked_side)
-- All four approaches can fail independently, after which the plot cools down.
for i=1,3 do
 assert(not F.work(e,p,16,stand,stationary,stop))
 if i<3 then assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task) end
end
assert(not F.work(e,p,.25,stand,stationary,stop))
now=now+31000000;e.farm_scan=0
assert(F.work(e,p,.25,stand,stationary,stop) and e.farm_task)
F.pause(e)
print("Spirit food: delayed map verification, alternate crop approaches and plot cooldown passed")

-- Reserve sales and consumption of carried food are counted separately.
stock[R.stock_key(e)]=6
assert(F.sell(e,2) and F.stats(e).sold==2 and F.stock(e)==4)
assert(not F.sell(e,1) and F.stats(e).sold==2)
stock[R.stock_key(e)]=0;e.carried_food=1;e.meal_clock=0
F.tick(e,120);assert(e.carried_food==0 and F.stats(e).carried_meals==1)
-- Delivery that fails to progress should try another side of the depot.
F.attach(farmer);farmer.carried_food=2;p=pos(34,36,30)
assert(F.work(farmer,p,.25,stand,stationary,stop))
local first=farmer.delivery_goal
assert(first and not F.work(farmer,p,16,stand,stationary,stop))
assert(farmer.carried_food==2 and F.stock(farmer)==0)
assert(F.work(farmer,p,.25,stand,stationary,stop))
assert(farmer.delivery_goal~=first)
F.detach(farmer,false)
print("Spirit food: conservation statistics, reserve sales and alternate delivery routes passed")

-- Interrupted delivery retains real food and restarts its own timer.
local interrupted={resident_id="test:interrupt",carried_food=2,delivery_goal="x",
 delivery_elapsed=14,farm_scan=4,route={{x=0,y=0,z=0}},route_clock=1,nav_stuck=1}
F.interrupt(interrupted)
assert(interrupted.carried_food==2 and interrupted.delivery_goal==nil and interrupted.delivery_elapsed==0)
assert(interrupted.farm_scan==0 and interrupted.route==nil and interrupted.route_clock==0)
assert(interrupted.nav_stuck==0)
F.interrupt(interrupted);assert(interrupted.carried_food==2)
print("Spirit food: emergency delivery interruption preserves cargo passed")

-- A worker keeps its chosen depot side even when another side becomes
-- closer while walking, provided its original approach remains valid.
F.attach(farmer);farmer.carried_food=2;farmer.delivery_blocked=nil
p=pos(34,36,30)
assert(F.work(farmer,p,.25,stand,stationary,stop))
local chosen=farmer.delivery_goal
p=pos(31,36,27)
assert(F.work(farmer,p,.25,stand,stationary,stop))
assert(farmer.delivery_goal==chosen)
F.detach(farmer,false)
print("Spirit food: stable depot approach during movement passed")
