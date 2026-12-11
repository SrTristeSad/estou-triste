-- SPDX-License-Identifier: GPL-3.0-or-later
local R={capacity=48,yield=2,growth_interval=45,meal_interval=120}
R.young="project_world:spirit_mushroom_1"
R.middle="project_world:spirit_mushroom_2"
R.mature="project_world:spirit_mushroom_3"
R.food="project_world:spirit_mushroom"
R.soils={"mcl_crimson:crimson_nylium","mcl_crimson:warped_nylium","mcl_nether:soul_sand","mcl_nether:netherrack"}
local soil={}
for _,n in ipairs(R.soils) do soil[n]=true end
function R.soil(n) return soil[n]==true end
function R.next_stage(n)
    if n==R.young then return R.middle end
    if n==R.middle then return R.mature end
end
function R.stock_key(e)
    local h=e.home
    local slot=e.variant
    local offsets={{-10,-10},{10,-10},{-10,10},{10,10}}
    local d=offsets[slot]
    if h and d and type(e.resident_id)=="string" and e.resident_id:match("^fox:%-?%d+:%-?%d+:%-?%d+$") then
        return "spirit_food:village:"..(h.x-d[1])..":"..h.y..":"..(h.z-d[2])
    end
    return "spirit_food:resident:"..e.resident_id
end
function R.add(stock,n) return math.min(R.capacity,math.max(0,stock)+n) end
function R.take(stock,n)
    if stock<n then return nil end
    return stock-n
end
return R
