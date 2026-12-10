-- SPDX-License-Identifier: GPL-3.0-or-later
local P=...
local c=core
local function inspect(who,pos)
    local n=c.get_node_or_nil(pos)
    if not n or n.name=="ignore" then return nil end
    local kind=c.get_item_group(n.name,"tree")>0 and "log" or
        (c.get_item_group(n.name,"leaves")>0 and "leaf" or "other")
    local meta=c.get_meta(pos)
    return {name=n.name,kind=kind,placed=meta:get_int("project_placed_log")==1 or meta:get_int("player_leaves")==1,
        protected=c.is_protected(pos,who)}
end
function project_world.tree_plan(pos,who)
    return P.plan(pos,function(p) return inspect(who,p) end)
end
-- Preserve player-built wood even if a tree grows directly beside it.
c.register_on_placenode(function(pos,newnode,placer)
    if placer and placer:is_player() and c.get_item_group(newnode.name,"tree")>0 then
        c.get_meta(pos):set_int("project_placed_log",1)
    end
end)
local function key(p) return p.x..":"..p.y..":"..p.z end
-- Snapshot orphanable foliage BEFORE removing logs. Shared canopy is left alone.
function project_world.tree_leaves(logs,origin,who)
    local candidates,cut={},{}
    for _,p in ipairs(logs) do cut[key(p)]=true end
    local function safe_leaf(p)
        local n=inspect(who,p)
        if not n or n.kind~="leaf" or n.placed or n.protected or p.y<origin.y then return false end
        local lo={x=p.x-6,y=p.y-6,z=p.z-6}
        local hi={x=p.x+6,y=p.y+6,z=p.z+6}
        for _,q in ipairs(c.find_nodes_in_area(lo,hi,{"group:tree"})) do
            -- Ignore the lower stump of this single-trunk tree.
            if not cut[key(q)] and not (q.x==origin.x and q.z==origin.z and q.y<origin.y) then return false end
        end
        return true
    end
    local out={}
    for _,p in ipairs(logs) do
        local lo={x=p.x-3,y=math.max(origin.y,p.y-3),z=p.z-3}
        local hi={x=p.x+3,y=p.y+3,z=p.z+3}
        for _,q in ipairs(c.find_nodes_in_area(lo,hi,{"group:leaves"})) do
            local k=key(q)
            if not candidates[k] then
                candidates[k]=true
                if safe_leaf(q) then
                    out[#out+1]=q
                    if #out>=256 then return out end
                end
            end
        end
    end
    return out
end
function project_world.tree_leaf_drops(leaves)
    local result={}
    for _,p in ipairs(leaves) do
        local n=c.get_node_or_nil(p)
        if n and c.get_item_group(n.name,"leaves")>0 then
            for _,drop in ipairs(c.get_node_drops(n,"")) do result[#result+1]=ItemStack(drop) end
        end
    end
    return result
end
-- Only the caller-selected upper section falls. Normal leaf drops, no free leaf blocks.
function project_world.tree_clear_leaves(leaves,who)
    for _,p in ipairs(leaves) do
        local n=inspect(who,p)
        if n and n.kind=="leaf" and not n.placed and not n.protected then c.remove_node(p) end
    end
end
local function axe_uses(stack)
    local def=c.registered_tools[stack:get_name()]
    local g=def and def._mcl_diggroups and def._mcl_diggroups.axey
    return g and g.uses and g.uses>0 and g.uses
end
local function pay(stack,count,uses)
    local copy=ItemStack(stack)
    for i=1,count do
        if copy:is_empty() then return nil end
        copy:add_wear_by_uses(uses)
    end
    return copy
end
project_world.tree_pay=pay
-- Wrap only tree dig handlers after mods finish registering overrides.
c.register_on_mods_loaded(function()
    for name,def in pairs(c.registered_nodes) do
        if c.get_item_group(name,"tree")>0 then
            local original=def.on_dig or c.node_dig
            c.override_item(name,{on_dig=function(pos,node,digger)
                if not digger or not digger:is_player() then return original(pos,node,digger) end
                local who=digger:get_player_name()
                local tool=digger:get_wielded_item()
                local uses=axe_uses(tool)
                if not uses or c.is_creative_enabled(who) then return original(pos,node,digger) end
                local logs=project_world.tree_plan(pos,who)
                -- If full felling is not safe or affordable, normal single-block dig.
                if not logs or not pay(tool,#logs,uses) then return original(pos,node,digger) end
                local leaves=project_world.tree_leaves(logs,pos,who)
                original(pos,node,digger)
                local after=c.get_node_or_nil(pos)
                if not after or after.name~="air" then return end
                local remaining=digger:get_wielded_item()
                local charged=pay(remaining,#logs-1,uses)
                if not charged then return end
                -- Account for native initial wear, then each additional trunk.
                digger:set_wielded_item(charged)
                local drops=project_world.tree_leaf_drops(leaves)
                for _,p in ipairs(logs) do
                    if key(p)~=key(pos) then
                        local n=inspect(who,p)
                        if n and n.kind=="log" and not n.protected and not n.placed and n.name==node.name then
                            c.remove_node(p)
                            c.add_item(p,ItemStack(n.name))
                        end
                    end
                end
                project_world.tree_clear_leaves(leaves,who)
                for _,drop in ipairs(drops) do c.add_item(pos,drop) end
            end})
        end
    end
end)
