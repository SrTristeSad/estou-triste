-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure rules shared by the machine adapters and tests.
local M={units_per_ingot=81, vessel_capacity=81}
M.metals={"iron","copper","gold","nickel"}
local known={}
for _,k in ipairs(M.metals) do known[k]=true end
local function integer(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n==math.floor(n)
end
function M.valid_liquid(metal,amount)
    return known[metal]==true and integer(amount,1,M.vessel_capacity)
end
function M.melt(metal,count,unit)
    if not known[metal] or not integer(count,1,99) or (unit~=1 and unit~=9) then return nil end
    local used=math.min(count,math.floor(M.vessel_capacity/unit))
    return {metal=metal,used=used,amount=used*unit}
end
function M.cast(metal,amount,buffer)
    if not M.valid_liquid(metal,amount) or not integer(buffer,0,M.units_per_ingot-1) then return nil end
    local total=buffer+amount
    return {ingots=math.floor(total/M.units_per_ingot),remaining=total%M.units_per_ingot}
end
return M
