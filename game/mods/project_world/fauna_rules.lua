-- SPDX-License-Identifier: GPL-3.0-or-later
local M={}
local groups={
    plains={{"cow",3},{"horse",2},{"rabbit",2}},
    forest={{"pig",3},{"wolf",2},{"rabbit",2}},
    jungle={{"chicken",3},{"ocelot",2},{"parrot",2}},
    taiga={{"rabbit",3},{"wolf",2},{"sheep",2}},
    desert={{"rabbit",3},{"llama",2}},
}
function M.allowed(mode) return mode=="survival" or mode=="solitary" end
function M.groups(a)
    if a.starter then return {{"cow",2},{"rabbit",2}} end
    return groups[a.biome] or {}
end
function M.key(a,i) return "fauna_v1:"..a.x..":"..a.z..":"..i end
function M.surface(name)
    return name=="mcl_core:dirt_with_grass" or name=="mcl_core:dirt_with_grass_snow" or
        name=="mcl_core:podzol" or name=="mcl_core:coarse_dirt" or name=="mcl_core:sand"
end
function M.in_range(p,q)
    local dx,dy,dz=p.x-q.x,p.y-q.y,p.z-q.z
    local d=dx*dx+dz*dz
    return math.abs(dy)<=10 and d>=12*12 and d<=36*36
end
return M
