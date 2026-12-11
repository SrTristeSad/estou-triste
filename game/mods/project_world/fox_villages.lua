-- SPDX-License-Identifier: GPL-3.0-or-later
-- V7 only. Plan the whole village before clipping writes to map chunks.
local V={}
local B="mcl_blackstone:"
local C="mcl_crimson:"
local function key(x,z) return x..":"..z end
local homes={{x=-10,z=-10},{x=10,z=-10},{x=-10,z=10},{x=10,z=10}}
function V.prepare(G,a,seed,v9)
    local ruined=false
    if v9 then
        if a.region~="infernal" or not a.large then return end
        local roll=G.hash(seed..":v9settlement:"..a.x..":"..a.z)%100
        if roll>=50 then return end
        ruined=G.hash(seed..":v9ruin:"..a.x..":"..a.z)%100<30
    end
    if not v9 and ( a.region~="infernal" or a.radius<30 or G.hash(seed..":foxvillage:"..a.x..":"..a.z)%(a.infernal_v8 and a.large and 1 or 4)~=0) then return end
    local v={floor=a.y+1,columns={},homes=homes,ruined=ruined}
    local function mark(dx,dz)
        local x,z=a.x+dx,a.z+dz
        local bottom,top=G.column(a,x,z)
        if (a.lava_lake and a.lava_lake[key(x,z)]) or not bottom or bottom>v.floor-3 or math.abs(top-v.floor)>9 or (math.abs(dx)<=4 and math.abs(dz)<=4) then return false end
        v.columns[key(x,z)]=true;return true
    end
    for _,h in ipairs(homes) do
        for dx=-3,3 do for dz=-3,3 do if not mark(h.x+dx,h.z+dz) then return end end end
        local sign=h.z<0 and 1 or -1
        for dz=3,4 do for dx=-1,1 do if not mark(h.x+dx,h.z+sign*dz) then return end end end
    end
    for x=-11,11 do for _,z in ipairs({-7,-6,-5,5,6,7}) do if not mark(x,z) then return end end end
    for z=-6,6 do for _,x in ipairs({-11,-10,-9,9,10,11}) do if not mark(x,z) then return end end end
    a.fox_village=v
end
function V.column(a,x,z,bottom,top)
    if a.fox_village and a.fox_village.columns[key(x,z)] then return bottom,a.fox_village.floor end
    return bottom,top
end
function V.material(a,x,y,z,normal)
    local v=a.fox_village
    if v and v.columns[key(x,z)] then
        if y==v.floor then return B.."blackstone_polished" end
        if y>=v.floor-2 then return B.."blackstone" end
    end
    return normal
end
function V.reserved(a,x,z)
    local v=a.fox_village
    return v and v.columns[key(x,z)] or false
end
function V.decorate(a,set)
    local v=a.fox_village
    if not v then return end
    local y=v.floor
    for i,h in ipairs(v.homes) do
        local x,z=a.x+h.x,a.z+h.z
        local door=h.z<0 and 2 or -2
        for dx=-2,2 do for dz=-2,2 do
            set(x+dx,y,z+dz,C.."warped_hyphae_wood")
            for dy=1,3 do
                if math.abs(dx)==2 or math.abs(dz)==2 then
                    local opening=(dx==0 and dz==door and dy<=2)
                    local window=dy==2 and ((math.abs(dx)==2 and dz==0) or (dx==0 and dz==-door))
                    if not opening and not window and (not v.ruined or ((dx*7+dz*11+dy*3+i)%7<3 and dy<3)) then
                        set(x+dx,y+dy,z+dz,dy==1 and B.."blackstone_brick_polished" or C.."crimson_hyphae_wood")
                    else set(x+dx,y+dy,z+dz,"air") end
                else set(x+dx,y+dy,z+dz,"air") end
            end
        end end
        for dx=-3,3 do for dz=-3,3 do
            if not v.ruined or (i==1 and dx<0 and dz<0) then
                set(x+dx,y+4,z+dz,B.."blackstone_brick_polished")
                if math.abs(dx)<=2 and not v.ruined then set(x+dx,y+5,z+dz,B.."blackstone_brick_polished") end
                if dx==0 and not v.ruined then set(x+dx,y+6,z+dz,B.."blackstone_brick_polished") end
            end
        end end
        if not v.ruined then
            set(x-1,y+1,z,C.."shroomlight")
            set(x,y+1,z,"project_world:fox_resident_marker",i)
            set(x+2,y+1,z+(h.z<0 and 3 or -3),C.."shroomlight")
        else
            set(x-1,y+1,z,B.."blackstone")
        end
    end
end
return V
