-- Exercise the real society callbacks against a mock inventory and player.
local defs,handlers={},{}
local now=0
local visible=true
core={register_craftitem=function(n,d)defs[n]=d end,register_node=function(n,d)defs[n]=d end,
 register_tool=function(n,d)defs[n]=d end,override_item=function(n,d)assert(defs[n]);for k,v in pairs(d)do defs[n][k]=v end end,
 item_eat=function()return function()end end,formspec_escape=function(s)return s end,
 register_on_player_receive_fields=function(f)handlers.receive=f end,register_on_leaveplayer=function(f)handlers.leave=f end,
 show_formspec=function(_,_,s)handlers.form=s end,line_of_sight=function()return visible end,
 get_us_time=function()return now end}
mcl_armor={elements={head={name="helmet"},torso={name="chestplate"},legs={name="leggings"},feet={name="boots"}},
 register_set=function(d)for _,e in pairs(mcl_armor.elements)do defs["project_world:"..e.name.."_"..d.name]={}end end}
vector={offset=function(p,x,y,z)return{x=p.x+x,y=p.y+y,z=p.z+z}end,
 distance=function(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)end}
project_world={mode="survival"}
function ItemStack(s)
 local n,q=s:match("^(%S+)%s*(%d*)$")
 q=tonumber(q) or 1
 return {name=n,count=q,get_count=function(self)return self.count end,is_empty=function(self)return self.count==0 end}
end
local S=assert(loadfile("game/mods/project_world/fox_society.lua"))({})
local roles={}
for i=1,4 do local p=S.profile("village:"..i,i);assert(p.variant==i);roles[p.role]=true end
assert(roles.merchant and roles.quest and (roles.resident or roles.violent) and roles.guard)
local money="project_world:spirit_shard"
local stock={[money]=30}
local meta={}
local fail=false
local inv={contains_item=function(_,_,s)return(stock[s.name] or 0)>=s.count end,
 get_list=function()local t={};for k,v in pairs(stock)do t[k]=v end;return t end,
 set_list=function(_,_,t)stock=t end,
 remove_item=function(_,_,s)local n=math.min(s.count,stock[s.name] or 0);stock[s.name]=(stock[s.name] or 0)-n;return ItemStack(s.name.." "..n)end,
 add_item=function(_,_,s)if fail then return s end;stock[s.name]=(stock[s.name] or 0)+s.count;return ItemStack(s.name.." 0")end}
local p={get_player_name=function()return"Tester"end,get_hp=function()return 20 end,
 get_pos=function()return{x=0,y=1,z=0}end,get_inventory=function()return inv end,
 get_meta=function()return{get_int=function(_,k)return meta[k] or 0 end,set_int=function(_,k,v)meta[k]=v end}end}
local e={role="merchant",resident_name="Aki",resident_id="fox:1",form="human",threat=0}
e.object={get_pos=function()return{x=1,y=1,z=0}end,get_luaentity=function()return e end,get_hp=function()return 24 end}
core.get_player_by_name=function(name)if name=="Tester" then return p end end
S.interact(p,e);assert(handlers.form:find("Comerciante",1,true))
handlers.receive(p,"project_world:fox_society",{buy_1=true})
assert(stock[money]==29 and stock["project_world:spirit_fruit"]==3)
fail=true;handlers.receive(p,"project_world:fox_society",{buy_2=true})
assert(stock[money]==29 and not stock["project_world:spirit_block"])
fail=false
e.role="quest";S.interact(p,e)
for i=1,3 do handlers.receive(p,"project_world:fox_society",{deliver=true}) end
assert(stock[money]==11 and stock["project_world:spirit_sword"]==1)
for _,name in ipairs({"helmet","chestplate","leggings","boots"})do assert(stock["project_world:"..name.."_spiritual"]==1)end
handlers.receive(p,"project_world:fox_society",{deliver=true});assert(stock[money]==11)
e.role="resident";handlers.receive(p,"project_world:fox_society",{buy_1=true});assert(stock[money]==11)
e.role="merchant";project_world.mode="biotec";handlers.receive(p,"project_world:fox_society",{buy_1=true});assert(stock[money]==11)
print("Fox society: distinct professions and looks, trade, rollback, persistent one-time quest rewards, BioTec restriction passed")

project_world.mode="survival"
assert(not S.interactor(e)) -- no active session after invalid mode
S.interact(p,e);assert(S.interactor(e)==p)
now=29000000;assert(S.interactor(e)==p)
handlers.receive(p,"project_world:fox_society",{buy_1=true})
assert(stock[money]==10)
now=31000000;assert(S.interactor(e)==p) -- real transaction renewed timeout
now=59000000;assert(not S.interactor(e))
handlers.receive(p,"project_world:fox_society",{buy_1=true});assert(stock[money]==10)
S.interact(p,e);handlers.receive(p,"project_world:fox_society",{close=true});assert(not S.interactor(e))
S.interact(p,e);visible=false;assert(not S.interactor(e))
visible=true;S.interact(p,e);S.cancel(e)
handlers.receive(p,"project_world:fox_society",{buy_1=true});assert(stock[money]==10)
S.interact(p,e);e.ghost_memory_time=5;assert(not S.interactor(e))
e.ghost_memory_time=0;S.interact(p,e);handlers.leave(p);assert(not S.interactor(e))
print("Fox society: real interaction, inactivity timeout, cancellation, visibility and disconnection passed")

local R=dofile("game/mods/project_world/spirit_food_rules.lua")
local a={resident_id="fox:-10:37:-10",home={x=-10,y=37,z=-10},variant=1}
local b={resident_id="fox:10:37:10",home={x=10,y=37,z=10},variant=4}
assert(R.stock_key(a)==R.stock_key(b))
b.home.x=250;assert(R.stock_key(a)~=R.stock_key(b))
assert(R.add(47,2)==48 and R.take(3,2)==1 and R.take(1,2)==nil)
assert(R.next_stage(R.young)==R.middle and R.next_stage(R.middle)==R.mature and not R.next_stage(R.mature))
assert(R.soil("mcl_crimson:warped_nylium") and not R.soil("mcl_nether:magma"))

-- Carried food is conserved when the shared reserve is almost full.
local stock,carried=R.deposit(47,2)
assert(stock==48 and carried==1)
stock,carried=R.deposit(48,2);assert(stock==48 and carried==2)
stock,carried=R.deposit(0,2);assert(stock==2 and carried==0)
assert(R.can_spread(0,1,false) and R.can_spread(1,3,false))
assert(not R.can_spread(2,1,false) and not R.can_spread(0,4,false) and not R.can_spread(0,1,true))
local merchant={role="merchant",resident_id="fox:-10:37:-10",home={x=-10,y=37,z=-10},variant=1}
assert(R.can_farm(merchant,function(id,slot) assert(id=="fox:-10:37:10" and slot==3);return {role="violent"} end))
assert(not R.can_farm(merchant,function()return {role="resident"} end))
assert(R.can_farm({role="resident"},function()error("unused")end))
assert(not R.can_farm({role="guard"},function()error("unused")end))

assert(R.sellable(4)==0 and R.sellable(6)==2 and R.sellable(0)==0)
assert(R.seed_source(1,0)=="spore" and R.seed_source(0,2)=="stock" and not R.seed_source(0,0))

assert(R.should_farm(merchant,4) and not R.should_farm(merchant,5))
merchant.farm_help=true
assert(R.should_farm(merchant,11) and not R.should_farm(merchant,12))
merchant.carried_food=2;assert(R.should_farm(merchant,48))
assert(not R.should_farm({role="guard",food_worker=true},0))
assert(R.plot_penalty(merchant,{x=-14,y=37,z=-10})<R.plot_penalty(merchant,{x=-6,y=37,z=-10}))

-- Time is bounded and neither a missing farmer nor a missing depot produces food.
local balance,production,consumption,misses,cycles=R.offline_balance(0,600,4,1,4,true)
assert(balance==0 and production==20 and consumption==20 and misses==0 and cycles==5)
balance,production,consumption,misses=R.offline_balance(4,240,3,1,4,false)
assert(balance==0 and production==0 and consumption==4 and misses==2)
balance,production=R.offline_balance(0,600,3,0,4,true);assert(balance==0 and production==0)
balance,production,consumption,misses,cycles=R.offline_balance(0,100000,1,1,2,true)
assert(cycles==15 and balance<=R.capacity)
assert(R.offline_balance(5,-120,3,1,4,true)==5)

assert(R.counter(2147483646,5)==2147483647 and R.counter(3,2)==5)
-- A healthy four-member settlement with a farmer and two proven crops
-- can meet demand in the abstract model, but one crop cannot.
local full,produced,consumed,missed=R.offline_balance(0,1800,4,1,2,true)
assert(full==0 and produced==60 and consumed==60 and missed==0)
local scarce,_,_,lost=R.offline_balance(0,1800,4,1,1,true)
assert(scarce==0 and lost==30)
