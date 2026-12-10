-- SPDX-License-Identifier: GPL-3.0-or-later
-- Mixed natural resources on individual fragments. All coordinates are global;
-- caller clips writes to the currently generated chunk.
local F={}
local C="mcl_core:"
local function hash(s)
    local h=17
    for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
    return h
end
local function key(seed,a,x,z) return seed..":"..a.x..":"..a.z..":"..x..":"..z end
local function pond(a,x,z)
    if a.starter then return false end
    local dx,dz=x-a.x,z-a.z
    local px=a.settlement and math.floor(a.radius*0.50) or math.floor(a.radius*0.24)
    local r=a.large and 8 or 3
    return (dx-px)^2+(dz+math.floor(a.radius*0.17))^2<=r*r
end
local function pond_rim(a,x,z)
    if a.starter then return false end
    for dx=-1,1 do for dz=-1,1 do if pond(a,x+dx,z+dz) then return true end end end
    return false
end
function F.column(G,a,x,z,bottom,top)
    if a.region~="habitavel" or not bottom then return bottom,top end
    if pond(a,x,z) then return math.min(bottom,a.y-2),a.y end
    if pond_rim(a,x,z) then return math.min(bottom,a.y-2),a.y+1 end
    return bottom,top
end
function F.material(seed,a,x,y,z,top,material)
    if a.region~="habitavel" then return material end
    if pond(a,x,z) then
        if y==top then return C.."water_source" end
        if y==top-1 then return C.."clay" end
    end
    if pond_rim(a,x,z) and y==top then return C.."dirt_with_grass" end
    if not a.starter and y==top and material==C.."dirt_with_grass" and hash(key(seed,a,x,z))%19==0 then return C.."cobble" end
    if y<top-5 and material==C.."stone" and not a.starter and not pond_rim(a,x,z) and
        math.abs(x-a.x)>6 and math.sin(x*0.17+y*0.15)+math.cos(z*0.19-y*0.13)>1.65 then return "air" end
    return material
end
local function tree(set,x,y,z,h)
    for dy=1,h do set(x,y+dy,z,C.."tree") end
    for dx=-2,2 do for dz=-2,2 do for dy=h-1,h+1 do
        if math.abs(dx)+math.abs(dz)<=3 and (dx~=0 or dz~=0 or dy>h) then
            set(x+dx,y+dy,z+dz,C.."leaves")
        end
    end end end
end
local function starter(set)
    -- Two real pools share a one-wide channel. The water-side trench limits
    -- water spread so flowing lava, not its source, forms cobblestone.
    for x=-9,9 do
        for z=4,8 do
            if x<=-4 or x>=4 or z==6 then
                set(x,319,z,C.."stone")
                set(x,320,z,x<=-4 and C.."water_source" or (x>=4 and C.."lava_source" or "air"))
            else
                set(x,320,z,C.."stone")
            end
        end
    end
    set(-2,318,6,C.."stone")
    set(-2,319,6,"air")
    for _,p in ipairs({{-9,-6},{8,-7},{0,-10}}) do tree(set,p[1],320,p[2],5) end
    for _,p in ipairs({{-5,-3},{6,-3},{-3,-8},{4,-8},{10,0},{-11,1}}) do set(p[1],321,p[2],"mcl_flowers:tallgrass") end
end
local function house(set,x,y,z,ruin,variant)
    for dx=-3,3 do for dz=-3,3 do
        set(x+dx,y,z+dz,C.."cobble")
        for dy=1,4 do
            if math.abs(dx)==3 or math.abs(dz)==3 then
                local door=dx==0 and dz==-3 and dy<=2
                local window=dy==2 and ((math.abs(dx)==3 and dz==0) or (math.abs(dz)==3 and dx==0))
                if not door and not window and (not ruin or (dx+dz+dy+variant)%5~=0) then
                    set(x+dx,y+dy,z+dz,dy==1 and C.."cobble" or C.."wood")
                else set(x+dx,y+dy,z+dz,"air") end
            end
        end
    end end
    for dx=-4,4 do for dz=-4,4 do
        if not ruin or (dx+dz+variant)%3~=0 then set(x+dx,y+5,z+dz,C.."wood") end
    end end
end
function F.decorate(seed,G,a,set,mode)
    if a.region~="habitavel" then return end
    if a.starter then
        starter(set)
        if mode~="biotec" then
            set(8,321,1,"project_world:animal_marker_1")
            set(-8,321,1,"project_world:animal_marker_3")
        end
        return
    end
    if a.settlement then
        for i,p in ipairs({{-12,-10},{12,-10},{-12,10},{12,10}}) do
            house(set,a.x+p[1],a.y,a.z+p[2],a.settlement=="ruins",i)
        end
        for dx=-20,20 do for dz=-1,1 do set(a.x+dx,a.y,a.z+dz,C.."gravel") end end
        if a.settlement=="village" and mode~="biotec" then
            set(a.x-4,a.y+1,a.z+3,"project_world:resident_marker")
            set(a.x+4,a.y+1,a.z-3,"project_world:resident_marker")
        end
    end
    for dx=-a.radius+5,a.radius-5,9 do for dz=-a.radius+5,a.radius-5,9 do
        local h=hash(key(seed,a,dx,dz)); local x,z=a.x+dx+h%3,a.z+dz+math.floor(h/3)%3
        local rx,rz=x-a.x,z-a.z
        if rx*rx+rz*rz<=(a.radius*0.69)^2 and not pond_rim(a,x,z) and
           not (a.settlement and math.abs(rx)<=23 and math.abs(rz)<=21) then
            local bottom,top=G.column(a,x,z)
            bottom,top=F.column(G,a,x,z,bottom,top)
            if top then
                if h%4~=0 then tree(set,x,top,z,4+h%3)
                else set(x,top+1,z,"mcl_flowers:tallgrass") end
            end
        end
    end end
    if mode~="biotec" then
        for i,p in ipairs({{-5,3},{-7,-3},{5,7}}) do
            local x,z=a.x+p[1],a.z+p[2]
            if not pond_rim(a,x,z) and not (a.settlement and math.abs(p[2])<=3) then
                local bottom,top=G.column(a,x,z)
                bottom,top=F.column(G,a,x,z,bottom,top)
                if top then set(x,top+1,z,"project_world:animal_marker_"..i) end
            end
        end
    end
end
return F
