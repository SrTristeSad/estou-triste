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
return M
