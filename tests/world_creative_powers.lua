local callbacks,priv,meta={}, {interact=true,fast=true}, {}
local player={get_player_name=function() return "tester" end,
    get_meta=function() return {get_int=function(_,k) return meta[k] or 0 end,set_int=function(_,k,v) meta[k]=v end} end}
core={get_player_privs=function() return priv end,set_player_privs=function(_,p) priv=p end,
    register_on_joinplayer=function(f) callbacks.join=f end,chat_send_player=function() end}
mcl_gamemode={register_on_gamemode_change=function(f) callbacks.change=f end,
    set_gamemode=function(p,m) callbacks.mode=m;callbacks.change(p,"survival",m) end}
project_world={creative=true}
dofile("game/mods/project_world/creative_powers.lua")
callbacks.join(player)
assert(callbacks.mode=="creative" and priv.fly and priv.fast and priv.interact)
project_world.creative=false
callbacks.join(player)
assert(callbacks.mode=="survival" and not priv.fly and priv.fast and priv.interact)
callbacks.change(player,"survival","creative")
assert(priv.fly)
callbacks.change(player,"creative","survival")
assert(not priv.fly and priv.fast)
print("Creative: mode refresh, fly and fast grants, preserves independent privileges")
