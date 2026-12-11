-- SPDX-License-Identifier: GPL-3.0-or-later
-- Broad, irregular lakes supported entirely by their parent island.
local L={}
local function key(x,z) return x..":"..z end
function L.prepare(G,a,seed)
    if not a.infernal_v8 then return end
    local hash=G.hash(seed..":lava:"..a.x..":"..a.z)
    local radius=math.max(3,math.floor(a.radius*(a.large and (.16+(hash%5)*.009) or (.19+(hash%5)*.025))))
    local cx=a.x+(a.large and math.floor(a.radius*.48) or 0)
    local cz=a.z
    local level=a.y-1
    local basin={}
    local wet={}
    for dx=-radius-2,radius+2 do for dz=-radius-2,radius+2 do
        local edge=radius*(.87+.10*math.sin(dx*.8+dz*.4+hash%7))
        local dist=math.sqrt(dx*dx+dz*dz*1.25)
        if dist<=edge+1.8 then
            local x,z=cx+dx,cz+dz
            local b,t=G.column(a,x,z)
            if not b or b>level-4 or math.abs(t-level)>11 then return end
            local water=dist<edge
            basin[key(x,z)]={lava=water,top=water and level or level+1,
                depth=water and (2+math.floor(2*(1-dist/edge))) or 0}
            if water then wet[#wet+1]={x=x,z=z} end
        end
    end end
    -- Every liquid column must have a full solid bank wherever it meets dry land.
    for _,p in ipairs(wet) do
        for dx=-1,1 do for dz=-1,1 do
            local x,z=p.x+dx,p.z+dz
            if not basin[key(x,z)] then
                local b,t=G.column(a,x,z)
                if not b or b>level-4 or math.abs(t-level)>11 then return end
                basin[key(x,z)]={lava=false,top=level+1,depth=0}
            end
        end end
    end
    if #wet>0 then a.lava_lake=basin end
end
function L.at(a,x,z) return a.lava_lake and a.lava_lake[key(x,z)] end
function L.column(a,x,z,bottom,top)
    local b=L.at(a,x,z)
    if b and bottom then return bottom,b.top end
    return bottom,top
end
function L.material(a,x,y,z,material)
    local b=L.at(a,x,z)
    if not b then return material end
    if b.lava and y>b.top-b.depth then return "mcl_core:lava_source" end
    if y>=b.top-b.depth-1 then return "mcl_nether:netherrack" end
    return material
end
return L
