-- SPDX-License-Identifier: GPL-3.0-or-later
local M={}
-- Oneblock is a separate mode. Only a bounded starter mineral allocation.
local renew={"mcl_core:dirt","mcl_core:tree","mcl_core:cobble","mcl_core:dirt","mcl_core:sapling","mcl_core:cobble"}
local opening={"mcl_core:dirt","mcl_core:tree","mcl_core:dirt","mcl_core:cobble","mcl_core:sapling","mcl_core:tree","mcl_core:cobble","mcl_buckets:bucket_water","mcl_buckets:bucket_lava","mcl_core:tree"}
M.mineral_limit=60
function M.reward(n)
    assert(type(n)=="number" and n>=0 and n==math.floor(n))
    if n<#opening then return opening[n+1] end
    local k=n-#opening
    if k<M.mineral_limit*5 and k%5==4 then
        return "project_world:raw_ore",({1,2,7,8})[math.floor(k/5)%4+1]
    end
    return renew[k%#renew+1]
end
-- Match native harvesting: only a pickaxe with sufficient level collects
-- stone; breaking it with the hand consumes the phase without a reward.
function M.kind(n)
    local reward,profile=M.reward(n)
    if profile then return "ore" end
    if reward=="mcl_core:cobble" then return "stone" end
    if reward=="mcl_core:tree" then return "wood" end
    if reward=="mcl_core:sapling" then return "sapling" end
    if reward=="mcl_buckets:bucket_water" then return "water" end
    if reward=="mcl_buckets:bucket_lava" then return "lava" end
    return "dirt"
end
function M.can_collect(n,pickaxe,creative)
    local kind=M.kind(n)
    if creative then return true end
    if kind=="stone" or kind=="ore" then
        return type(pickaxe)=="table" and (pickaxe.level or 0)>=1
    end
    return true
end
function M.node(n)
    local kind=M.kind(n)
    return kind=="dirt" and "project_world:oneblock" or "project_world:oneblock_"..kind
end
return M
