-- SPDX-License-Identifier: GPL-3.0-or-later
-- Pure, deterministic regional terrain. All decorations are clipped by caller.
local M={}
local N="mcl_nether:"
local B="mcl_blackstone:"
local C="mcl_crimson:"
local E="mcl_end:"
local function hash(s)
    local h=17
    for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
    return h
end
local function key(seed,a,x,z)
    return seed..":"..a.region..":"..a.x..":"..a.z..":"..x..":"..z
end
local function forest(seed,a,x,z)
    return hash(key(seed,a,math.floor((x-a.x+16)/16),math.floor((z-a.z+16)/16)))%2==0 and "crimson" or "warped"
end
function M.column(G,a,x,z)
    local bottom,top=G.column(a,x,z)
    if not bottom then return end
    if a.region=="infernal" and not a.infernal_v8 then
        local dx,dz=math.abs(x-a.x),math.abs(z-a.z)
        -- A fixed 5x5 depression with a one-block solid perimeter.
        if dx<=3 and dz<=3 then
            top=a.y
            if dx==3 or dz==3 then top=top+1 end
        end
    end
    return bottom,top
end
function M.material(seed,a,x,y,z,top,normal)
    if a.region=="cosmica" then return E.."end_stone" end
    if a.region=="habitavel" and not a.starter and not a.nearby and
        hash(seed..":snow:"..a.x..":"..a.z)%5==0 then
        if y==top then return "mcl_core:snowblock" end
        if y>=top-2 then return "mcl_core:dirt" end
    end
    if a.region~="infernal" then return normal end
    local dx,dz=math.abs(x-a.x),math.abs(z-a.z)
    if not a.infernal_v8 and dx<=3 and dz<=3 then
        if y==top and dx<=2 and dz<=2 then return "mcl_core:lava_source" end
        return N.."netherrack"
    end
    if y==top then
        local h=hash(key(seed,a,x,z))%100
        if h<5 then return N.."glowstone" end
        if h<13 then return N.."magma" end
        if h<20 then return N.."soul_sand" end
        if h<27 then return B.."blackstone" end
        if h<33 then return B.."basalt" end
        return C..forest(seed,a,x,z).."_nylium"
    elseif y>=top-3 then
        return N.."netherrack"
    end
    local h=hash(key(seed,a,math.floor(x/5),math.floor(z/5))..":"..math.floor(y/4))%100
    if h<15 then return B.."basalt" end
    if h<30 then return B.."blackstone" end
    if h<34 then return N.."glowstone" end
    return N.."netherrack"
end
function M.mineral_host(a,material)
    return material=="mcl_core:stone" or (a.region=="infernal" and
        (material==N.."netherrack" or material==B.."blackstone" or material==B.."basalt"))
        or (a.region=="cosmica" and material==E.."end_stone")
end
function M.decorate(seed,G,a,set)
    if a.region~="infernal" and a.region~="cosmica" then return end
    -- One deterministic anchor per 11x11 cell; 3-block safety margin to edge.
    for dx=-a.radius+5,a.radius-5,11 do
        for dz=-a.radius+5,a.radius-5,11 do
            local h=hash(key(seed,a,dx,dz))
            local x,z=a.x+dx+h%3,a.z+dz+math.floor(h/3)%3
            local rx,rz=x-a.x,z-a.z
            if rx*rx+rz*rz<=(a.radius-5)^2 then
                local _,top=M.column(G,a,x,z)
                if top and a.region=="infernal" and (math.abs(rx)>6 or math.abs(rz)>6) then
                    local kind=forest(seed,a,x,z)
                    local stem=C..kind.."_hyphae"
                    local cap=kind=="crimson" and N.."nether_wart_block" or C.."warped_wart_block"
                    local height=4+h%3
                    set(x,top,z,C..kind.."_nylium")
                    for y=1,height do set(x,top+y,z,stem) end
                    for ox=-2,2 do for oz=-2,2 do
                        if math.abs(ox)+math.abs(oz)<=3 then
                            -- Avoid burying neighboring uneven terrain.
                            set(x+ox,top+height+1,z+oz,cap)
                            if math.abs(ox)<=1 and math.abs(oz)<=1 then
                                set(x+ox,top+height+2,z+oz,cap)
                            end
                        end
                    end end
                    -- Exposed underside and sides, not a light buried inside the cap.
                    set(x+1,top+height,z,C.."shroomlight")
                    set(x-1,top+height,z,C.."shroomlight")
                    set(x,top+height+1,z,C.."shroomlight")
                    for _,d in ipairs({{3,0},{-3,0},{0,3},{0,-3}}) do
                        local px,pz=x+d[1],z+d[2]
                        local _,pt=M.column(G,a,px,pz)
                        if pt and M.material(seed,a,px,pt,pz,pt,"") == C..forest(seed,a,px,pz).."_nylium" then
                            -- Some natural ground flora is edible. No new terrain or island type.
                            local edible=hash(key(seed,a,px,pz)..":food")%3==0
                            set(px,pt+1,pz,edible and "project_world:spirit_mushroom_3" or C..forest(seed,a,px,pz).."_roots")
                        end
                    end
                    -- A low luminous mineral cluster on a separate dry column.
                    local lx,lz=x+4,z
                    local _,lt=M.column(G,a,lx,lz)
                    if lt and (math.abs(lx-a.x)>3 or math.abs(lz-a.z)>3) then
                        set(lx,lt+1,lz,N.."glowstone")
                        if h%3==0 then set(lx,lt+2,lz,N.."glowstone") end
                    end
                elseif top and a.region=="cosmica" then
                    -- Exposed natural light pillars, spaced by the island grid.
                    local height=3+h%4
                    local lx,lz=x+3,z+2
                    local _,lt=M.column(G,a,lx,lz)
                    if lt then
                        set(lx,lt+1,lz,E.."end_rod")
                        if h%3==0 then set(lx,lt+2,lz,E.."end_rod") end
                    end
                    for y=1,height do set(x,top+y,z,E.."chorus_plant") end
                    set(x,top+height+1,z,E.."chorus_flower")
                    local direction=h%2==0 and 1 or -1
                    set(x+direction,top+height-1,z,E.."chorus_plant")
                    set(x+direction,top+height,z,E.."chorus_flower")
                end
            end
        end
    end
end
return M
