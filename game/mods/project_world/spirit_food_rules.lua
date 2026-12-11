-- SPDX-License-Identifier: GPL-3.0-or-later
local R={capacity=48,yield=2,growth_interval=45,meal_interval=120}
R.young="project_world:spirit_mushroom_1"
R.middle="project_world:spirit_mushroom_2"
R.mature="project_world:spirit_mushroom_3"
R.food="project_world:spirit_mushroom"
R.depot="project_world:spirit_food_depot"
R.spread_limit=2
R.seed_capacity=2
R.sale_reserve=4
R.help_start=4
R.help_end=12
R.plot_target=4
R.offline_limit=1800
R.offline_interval=120
R.reload_grace=8
R.blocked_retry=30
R.delivery_timeout=15
R.stat_fields={"delivered","abstract","meals","carried_meals","missed","donated","sold","seeds"}
function R.counter(old,delta)
    return math.min(2147483647,math.max(0,old)+math.max(0,delta))
end
-- Conservative abstract work: at most two verified crops per farmer
-- in each two-minute cycle. No virtual seeds or new crops are created.
function R.offline_balance(stock,elapsed,members,workers,crops,has_depot)
    local cycles=math.floor(math.min(R.offline_limit,math.max(0,elapsed))/R.offline_interval)
    local harvests=has_depot and math.min(crops,workers*2) or 0
    local produced,consumed,missed=0,0,0
    for i=1,cycles do
        local yield=math.min(R.capacity-stock,harvests*R.yield)
        stock=stock+yield;produced=produced+yield
        local meal=math.min(stock,members)
        stock=stock-meal;consumed=consumed+meal;missed=missed+members-meal
    end
    return stock,produced,consumed,missed,cycles,harvests
end
R.soils={"mcl_crimson:crimson_nylium","mcl_crimson:warped_nylium","mcl_nether:soul_sand","mcl_nether:netherrack"}
local soil={}
for _,n in ipairs(R.soils) do soil[n]=true end
function R.soil(n) return soil[n]==true end
function R.next_stage(n)
    if n==R.young then return R.middle end
    if n==R.middle then return R.mature end
end
function R.village_center(e)
    local h=e.home
    local offsets={{-10,-10},{10,-10},{-10,10},{10,10}}
    local d=offsets[e.variant]
    if h and d and type(e.resident_id)=="string" and e.resident_id:match("^fox:%-?%d+:%-?%d+:%-?%d+$") then
        return {x=h.x-d[1],y=h.y,z=h.z-d[2]}
    end
end
function R.stock_key(e)
    local h=R.village_center(e)
    if h then return "spirit_food:village:"..h.x..":"..h.y..":"..h.z end
    return "spirit_food:resident:"..e.resident_id
end
function R.deposit(stock,carried)
    local accepted=math.min(math.max(0,R.capacity-stock),math.max(0,carried))
    return stock+accepted,carried-accepted
end
function R.sellable(stock)
    return math.max(0,stock-R.sale_reserve)
end
function R.seed_source(spores,stock)
    if spores>0 then return "spore" end
    if stock>0 then return "stock" end
end
function R.can_spread(generation,nearby,cultivated)
    return not cultivated and generation<R.spread_limit and nearby<4
end
function R.can_farm(e,profile)
    if e.role=="resident" then return true end
    local h=R.village_center(e)
    if e.role~="merchant" or not h then return false end
    -- In settlements whose third inhabitant is violent, the merchant
    -- substitutes for the absent peaceful resident without changing roles.
    local id="fox:"..(h.x-10)..":"..h.y..":"..(h.z+10)
    return profile(id,3).role=="violent"
end
-- A merchant helps only while reserves are low, with hysteresis to avoid
-- switching jobs on every individual harvest. Guards keep their duty.
function R.should_farm(e,stock)
    if e.role=="guard" or e.role=="violent" then return false end
    if e.food_worker or (e.carried_food or 0)>0 then return true end
    if e.role~="merchant" or not R.village_center(e) then return false end
    if e.farm_help then return stock<R.help_end end
    return stock<=R.help_start
end
-- Prefer two short rows on the outer side of a residence. No blocks are
-- leveled or placed to make a plot fit; natural soil remains mandatory.
function R.plot_penalty(e,q)
    local center=R.village_center(e)
    if not center then return 0 end
    local dx=q.x-e.home.x;local dz=q.z-e.home.z
    local side=e.home.x<center.x and -1 or 1
    local row=math.min(math.abs(dx-side*4),math.abs(dx-side*6))
    return 3*row+2*math.max(0,math.abs(dz)-2)+.5*math.abs(q.y-e.home.y)
end
function R.add(stock,n) return math.min(R.capacity,math.max(0,stock)+n) end
function R.take(stock,n)
    if stock<n then return nil end
    return stock-n
end
return R
