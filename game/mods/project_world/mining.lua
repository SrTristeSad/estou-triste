-- SPDX-License-Identifier: GPL-3.0-or-later
-- Bounded mining rules; independent from Luanti.
local M={range=8,blocks_per_fuel=8}
local ores={["project_world:mineral_rock"]="ore",["mcl_core:stone"]="stone"}
function M.target(origin,dir,inspect)
    for i=1,M.range do
        local p={x=origin.x+dir.x*i,y=origin.y+dir.y*i,z=origin.z+dir.z*i}
        local name,blocked=inspect(p)
        if blocked or not name or name=="ignore" then return nil,"blocked" end
        if ores[name] then return p,ores[name] end
        if name~="air" then return nil,"obstacle" end
    end
    return nil,"empty"
end
function M.fuel(credit,available)
    assert(type(credit)=="number" and credit>=0 and credit<M.blocks_per_fuel and credit==math.floor(credit))
    if credit>0 then return credit-1,0 end
    if available then return M.blocks_per_fuel-1,1 end
    return nil,0
end
return M
