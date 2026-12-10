-- SPDX-License-Identifier: GPL-3.0-or-later
-- V5 habitavel climate and vegetation. A dominant biome, never a single-resource island.
local B={}
local C="mcl_core:"
local F="mcl_flowers:"
local definitions={
    forest={spacing=7},plains={spacing=12},jungle={spacing=6},
    taiga={spacing=9},desert={spacing=10},
}
function B.prepare(G,a,seed)
    if a.region~="habitavel" then return end
    a.terrain_v5=true
    if a.starter then a.biome="plains"
    elseif a.nearby then
        if a.x>70 then a.biome="forest"
        elseif a.x< -70 then a.biome="plains"
        elseif a.z< -70 then a.biome="taiga"
        else a.biome="jungle" end
    else
        local h=G.hash(seed..":climate:"..a.x..":"..a.z)%100
        a.biome=h<30 and "forest" or h<52 and "plains" or h<70 and "jungle" or h<86 and "taiga" or "desert"
    end
end
function B.spacing(a) return (definitions[a.biome] or definitions.plains).spacing end
function B.material(G,a,x,y,z,top,normal)
    if not a.biome or a.starter or y<top-3 then return normal end
    if a.settlement and math.abs(x-a.x)<=23 and math.abs(z-a.z)<=21 then
        return y==top and C.."dirt_with_grass" or C.."dirt"
    end
    local h=G.hash(a.x..":"..a.z..":"..math.floor(x/5)..":"..math.floor(z/5))%100
    if a.biome=="desert" then
        if y==top then return h<14 and C.."coarse_dirt" or C.."sand" end
        return C.."sandstone"
    elseif a.biome=="taiga" then
        if y==top then return h<35 and C.."podzol" or C.."dirt_with_grass_snow" end
        return C.."dirt"
    elseif a.biome=="jungle" then
        if y==top then return h<15 and C.."podzol" or C.."dirt_with_grass" end
        return C.."dirt"
    end
    if y==top then return C.."dirt_with_grass" end
    return C.."dirt"
end
function B.plant(G,a,set,x,y,z,h)
    local biome=a.biome
    local surface=B.material(G,a,x,y,z,y,C.."dirt_with_grass")
    if biome=="desert" then
        if surface==C.."sand" and h%3==0 then
            for dy=1,2+h%2 do set(x,y+dy,z,C.."cactus") end
        else set(x,y+1,z,C.."deadbush") end
        return
    end
    local tree=biome=="plains" and h%5==0 or biome~="plains" and h%5~=0
    if not tree then
        if biome=="taiga" then
            set(x,y+1,z,C.."snow")
        elseif biome=="jungle" then
            set(x,y+1,z,F.."fern")
        else
            set(x,y+1,z,h%4==0 and F.."poppy" or h%4==1 and F.."dandelion" or F.."tallgrass")
        end
        return
    end
    local kind=biome=="taiga" and "spruce" or biome=="jungle" and "jungle" or h%3==0 and "birch" or ""
    local height=kind=="spruce" and 6+h%3 or kind=="jungle" and 6+h%3 or 4+h%3
    local trunk,leaves=C..kind.."tree",C..kind.."leaves"
    for dy=1,height do set(x,y+dy,z,trunk) end
    local start=kind=="spruce" and height-4 or height-2
    for dy=start,height+1 do
        local radius=kind=="spruce" and math.max(0,math.floor((height+2-dy)/2)) or (dy==height+1 and 1 or 2)
        for ox=-radius,radius do for oz=-radius,radius do
            if math.abs(ox)+math.abs(oz)<=radius+1 and (ox~=0 or oz~=0 or dy>height) then
                -- Do not overwrite an adjacent hill or spread across the void.
                local _,t=G.column(a,x+ox,z+oz)
                if t and y+dy>t then set(x+ox,y+dy,z+oz,leaves) end
            end
        end end
    end
end
return B
