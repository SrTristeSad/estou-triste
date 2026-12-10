-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure batch planner, independent of the engine and inventory.
local G=...
local M={}
function M.valid_mass(mass)
    if type(mass)~="table" then return false end
    local sum=0
    for _,key in ipairs(G.metals) do
        local n=mass[key]
        if type(n)~="number" or n<0 or n>100 or n~=math.floor(n) then return false end
        sum=sum+n
    end
    return sum>0 and sum<=100
end
function M.plan(mass,efficiency)
    if not M.valid_mass(mass) then return nil,"invalid" end
    local out,residue=G.separate(mass,efficiency)
    local total=0
    for _,key in ipairs(G.metals) do total=total+out[key] end
    if total==0 then return nil,"depleted" end
    return {metals=out,residue=residue}
end
function M.encode(mass)
    assert(M.valid_mass(mass))
    local values={}
    for _,key in ipairs(G.metals) do values[#values+1]=tostring(mass[key]) end
    return table.concat(values,",")
end
function M.decode(text)
    if type(text)~="string" then return nil end
    local a,b,c,d,e=text:match("^(%d+),(%d+),(%d+),(%d+),(%d+)$")
    if not a then return nil end
    local mass={iron=tonumber(a),copper=tonumber(b),gold=tonumber(c),nickel=tonumber(d),gangue=tonumber(e)}
    if M.valid_mass(mass) then return mass end
end
return M
