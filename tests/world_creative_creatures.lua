local R=dofile("game/mods/project_world/creative_creature_rules.lua")
local A=dofile("game/mods/project_world/altitude.lua")
local items,entities={},{}
local spawned=0
for _,e in ipairs(R.entries) do
    items[e[1]]={groups={spawn_egg=1},on_place=function(s) spawned=spawned+1;return s end}
    entities[e[2]]={}
end
local natural={description="Ovo natural",groups={}}
items["project_dragons:natural_egg_fire"]=natural
items["project_world:magma_beast"]={}
assert(#R.available(items,entities)==20)
assert(#R.available(items,entities,1)==13)
assert(#R.available(items,entities,2)==5)
assert(#R.available(items,entities,3)==2)
assert(R.blocked(R.entries[1],"biotec",false))
assert(R.blocked(R.entries[11],"survival",true))
local active="style[mobs_outer;border=false;bgimg=crafting_creative_active_down.png;bgimg_pressed=x]list[detached:creative_A;main;0,0;9,5;]container_end[]p1"
assert(R.insert_button(active):find("project_creatures_open",1,true))
assert(R.insert_button(active:gsub("active_down","inactive_down"))==active:gsub("active_down","inactive_down"))
assert(R.insert_button(R.insert_button(active))==R.insert_button(active))
local loaded,receive,leave,shown
local allowed=true
local p={is_player=function()return true end,get_player_name=function()return "A" end,get_inventory_formspec=function()return active end,
set_inventory_formspec=function(_,fs)assert(fs:find("project_creatures_open",1,true))end}
local got
p.get_inventory=function()return {room_for_item=function()return true end,add_item=function(_,_,s)got=s;return {is_empty=function()return true end}end}end
function ItemStack(s)return s end
function table.copy(t)local out={};for k,v in pairs(t)do out[k]=v end;return out end
core={registered_items=items,registered_entities=entities,formspec_escape=function(s)return s end,
is_creative_enabled=function()return allowed end,is_protected=function()return false end,
override_item=function(n,d)for k,v in pairs(d)do items[n][k]=v end end,
settings={get_bool=function(_,_,d)return d end},register_on_mods_loaded=function(f)loaded=f end,
register_on_player_receive_fields=function(f)receive=f end,register_on_leaveplayer=function(f)leave=f end,
show_formspec=function(_,_,fs)shown=fs end,chat_send_player=function()end,log=function()end}
mcl_inventory={set_creative_formspec=function()end}
project_world={mode="survival"}
assert(loadfile("game/mods/project_world/creative_creatures.lua"))(R,A)
loaded()
assert(items["project_dragons:natural_egg_fire"]==natural)
assert(items["mobs_mc:cow"].groups.spawn_egg==nil)
assert(items["mobs_mc:cow"].groups.project_creative_egg==1)
mcl_inventory.set_creative_formspec(p)
receive(p,"",{project_creatures_open=true});assert(shown:find("Criaturas do Base3D",1,true))
receive(p,"project_world:creature_catalog",{project_creatures_region_2=true});assert(shown:find("Fantasma lamentador",1,true))
receive(p,"project_world:creature_catalog",{project_creatures_get_5=true});assert(got=="project_world:weeping_ghost_egg")
local ghost=items["project_world:weeping_ghost_egg"]
ghost.on_place("egg",p,{type="node",above={y=320}});assert(spawned==0)
ghost.on_place("egg",p,{type="node",above={y=36}});assert(spawned==1)
allowed=false;got=nil
receive(p,"project_world:creature_catalog",{project_creatures_get_5=true});assert(got==nil)
ghost.on_place("egg",p,{type="node",above={y=36}});assert(spawned==1)
leave(p)
print("Creature catalog: 20 eggs, three regions, native tab, creative access, ghost altitude, natural eggs unchanged")
