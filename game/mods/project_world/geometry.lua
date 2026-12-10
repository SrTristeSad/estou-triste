-- SPDX-License-Identifier: GPL-3.0-or-later
-- Deterministic geometry; no engine calls. Distances are provisional.
local M = {}
M.regions = {
    {name="infernal", y=36, radius=44},
    {name="sombria", y=158, radius=48},
    {name="habitavel", y=320, radius=62},
    {name="glacial", y=620, radius=48},
    {name="cosmica", y=1060, radius=42},
}
M.spacing = 480
M.spawn = {x=0,y=321,z=0}
local function hash(s)
    local h=17
    for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
    return h
end
local function island(seed, r, gx, gz)
    local key=seed..":"..r.name..":"..gx..":"..gz
    local h=hash(key)
    return {x=gx*M.spacing+(h%131)-65,
        z=gz*M.spacing+(hash(key..":z")%131)-65,
        y=r.y+(hash(key..":y")%31)-15,
        radius=24+hash(key..":r")%(r.radius-23),
        depth=15+hash(key..":d")%30, region=r.name}
end
function M.intersections(seed, mode, lo, hi)
    local out={}
    local function add(a)
        if a.x+a.radius+8>=lo.x and a.x-a.radius-8<=hi.x
          and a.z+a.radius+8>=lo.z and a.z-a.radius-8<=hi.z
          and a.y+12>=lo.y and a.y-a.depth-4<=hi.y then out[#out+1]=a end
    end
    if mode=="oneblock" then return out end
    add({x=0,y=320,z=0,radius=mode=="solitary" and 12 or 22,depth=18,region="habitavel",starter=true})
    if mode=="solitary" then return out end
    -- First exploration ring: clear gaps, varying heights, visible from spawn.
    -- Farther islands retain the existing 480-block grid.
    local nearby={
        {x=76,y=322,z=8,radius=18,depth=17},
        {x=-69,y=310,z=25,radius=16,depth=20},
        {x=12,y=335,z=-81,radius=21,depth=23},
        {x=30,y=303,z=84,radius=17,depth=19},
    }
    for _,a in ipairs(nearby) do
        a.region="habitavel"
        a.nearby=true
        add(a)
    end
    for _,r in ipairs(M.regions) do
        if r.y+30>=lo.y and r.y-64<=hi.y then
            for gx=math.floor((lo.x-140)/M.spacing),math.floor((hi.x+140)/M.spacing) do
                for gz=math.floor((lo.z-140)/M.spacing),math.floor((hi.z+140)/M.spacing) do
                    if not (gx==0 and gz==0 and r.name=="habitavel") then
                        add(island(seed,r,gx,gz))
                    end
                end
            end
        end
    end
    return out
end
function M.column(a,x,z)
    local dx,dz=x-a.x,z-a.z
    local q=(dx*dx+dz*dz)/(a.radius*a.radius)
    if q>1 then return end
    local top=a.y
    if not a.starter then top=top+math.floor(math.sin(dx*0.16)*2+math.cos(dz*0.13)*2) end
    local bottom=top-math.max(1,math.floor(a.depth*(1-q)^0.65))
    return bottom,top
end
return M
