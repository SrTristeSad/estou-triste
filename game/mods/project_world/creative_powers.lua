-- SPDX-License-Identifier: GPL-3.0-or-later
-- VoxeLibre's game mode controls creative inventory/digging, while Luanti
-- requires separate movement privileges. Only revoke privileges we granted.
local c=core
local managed={"fly","fast"}
local function sync(player,creative)
    local name=player:get_player_name()
    local meta=player:get_meta()
    local priv=c.get_player_privs(name)
    local changed=false
    for _,p in ipairs(managed) do
        local key="project_world:creative_granted_"..p
        if creative then
            if not priv[p] then
                priv[p]=true
                meta:set_int(key,1)
                changed=true
            end
        elseif meta:get_int(key)==1 then
            if priv[p] then priv[p]=nil; changed=true end
            meta:set_int(key,0)
        end
    end
    if changed then c.set_player_privs(name,priv) end
end
mcl_gamemode.register_on_gamemode_change(function(player,old,new)
    sync(player,new=="creative")
end)
c.register_on_joinplayer(function(player)
    local desired=project_world.creative and "creative" or "survival"
    -- Always set explicitly, even if the native default already matches:
    -- this refreshes the native inventory and all mode-change listeners.
    mcl_gamemode.set_gamemode(player,desired)
    sync(player,desired=="creative")
    if desired=="creative" then
        c.chat_send_player(player:get_player_name(),
            "Criativo: K alterna voo; J alterna movimento rapido; Espaco sobe e Shift desce.")
    end
end)
