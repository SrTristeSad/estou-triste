-- SPDX-License-Identifier: GPL-3.0-or-later
-- Mineral percentages are gameplay values, not real ore grades.
-- Profiles are immutable IDs stored in node param2; do not reorder existing IDs.
local M={}
M.metals={"iron","copper","gold","nickel","gangue"}
M.labels={iron="Ferro",copper="Cobre",gold="Ouro",nickel="Níquel",gangue="Matriz rochosa"}
M.profiles={
    {iron=50,copper=12,gold=1,nickel=7,gangue=30},
    {iron=25,copper=35,gold=2,nickel=8,gangue=30},
    {iron=12,copper=8,gold=10,nickel=20,gangue=50},
    {iron=15,copper=5,gold=0,nickel=45,gangue=35},
    {iron=8,copper=5,gold=20,nickel=7,gangue=60},
    {iron=40,copper=10,gold=0,nickel=30,gangue=20},
    {iron=5,copper=40,gold=5,nickel=5,gangue=45},
    {iron=20,copper=15,gold=3,nickel=12,gangue=50},
}
local pools={
    habitavel={1,1,2,7,8},
    glacial={2,4,6,8},
    cosmica={3,4,5,6},
    sombria={1,3,4,8},
    infernal={2,3,5,7},
}
local function hash(s)
    local h=17
    for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
    return h
end
function M.profile(id)
    return M.profiles[id]
end
-- Contiguous deposits are anchored to the island, never to chunk borders.
-- Each cell may contain a compact ellipsoidal vein.
function M.vein(seed,a,x,y,z)
    local dx,dy,dz=x-a.x,y-a.y,z-a.z
    local gx,gy,gz=math.floor(dx/12),math.floor(dy/10),math.floor(dz/12)
    local key=seed..":"..a.region..":"..a.x..":"..a.y..":"..a.z..":"..gx..":"..gy..":"..gz
    if hash("presence:"..key)%100>=48 then return nil end
    local cx=gx*12+3+hash("x:"..key)%6
    local cy=gy*10+2+hash("y:"..key)%6
    local cz=gz*12+3+hash("z:"..key)%6
    local rx=3+hash("rx:"..key)%3
    local ry=2+hash("ry:"..key)%2
    local rz=3+hash("rz:"..key)%3
    if ((dx-cx)/rx)^2+((dy-cy)/ry)^2+((dz-cz)/rz)^2>1 then return nil end
    local pool=pools[a.region] or pools.habitavel
    return pool[hash("profile:"..key)%#pool+1]
end
function M.describe(id)
    local p=M.profile(id)
    if not p then return "Amostra não identificada" end
    local lines={}
    for _,k in ipairs(M.metals) do
        lines[#lines+1]=M.labels[k]..": "..p[k].."%"
    end
    return table.concat(lines," | ")
end
-- Mass unit: one sample = 100 units. Recovery conserves mass.
-- Residual metals remain recoverable; no resource is created.
function M.separate(mass, efficiency)
    assert(type(efficiency)=="number" and efficiency>=0 and efficiency<=100)
    local recovered,residue={},{}
    for _,k in ipairs(M.metals) do
        local n=assert(mass[k])
        assert(n>=0 and n==math.floor(n))
        local amount=k=="gangue" and 0 or math.floor(n*efficiency/100)
        recovered[k]=amount
        residue[k]=n-amount
    end
    return recovered,residue
end
return M
