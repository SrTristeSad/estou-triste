-- SPDX-License-Identifier: GPL-3.0-or-later
local R={}
R.species={
    cave={id="project_world:cave_hunter",base="mobs_mc:cave_spider",title="Aranha cacadora",hp=24,damage=4,cap=2,width=1,height=2},
    infernal={id="project_world:magma_beast",base="mobs_mc:magma_cube_small",title="Fera de magma",hp=28,damage=6,cap=3,width=1,height=2},
    cosmic={id="project_world:cosmic_mite",base="mobs_mc:endermite",title="Acaro cosmico",hp=18,damage=3,cap=3,width=0,height=1},
}
function R.region(A,p)
    if A.infernal(p.y) then return "infernal" end
    if p.y>=A.sky_min then return "cosmic" end
    if p.y>=240 and p.y<=390 then return "cave" end
end
function R.allowed(mode,region)
    return mode~="oneblock" and (mode~="solitary" or region=="cave")
end
function R.distance_ok(p,q)
    local dx,dy,dz=p.x-q.x,p.y-q.y,p.z-q.z
    local d=dx*dx+dy*dy+dz*dz
    return d>=100 and d<=784
end
local hell={["mcl_nether:netherrack"]=true,["mcl_nether:soul_sand"]=true,
    ["mcl_blackstone:blackstone"]=true,["mcl_blackstone:basalt"]=true,
    ["mcl_crimson:crimson_nylium"]=true,["mcl_crimson:warped_nylium"]=true}
function R.floor(region,name)
    if region=="cave" then return name=="mcl_core:stone" or name=="project_world:mineral_rock" end
    if region=="infernal" then return hell[name]==true end
    return name=="mcl_end:end_stone"
end
function R.site(region,p,inspect,light)
    local s=R.species[region]
    if not s then return false end
    if region=="cave" and (light==nil or light>7) then return false end
    local function node(dx,dy,dz)
        return inspect({x=p.x+dx,y=p.y+dy,z=p.z+dz})
    end
    for x=-s.width,s.width do for z=-s.width,s.width do
        local f=node(x,-1,z)
        if not f or not f.solid or f.protected or not R.floor(region,f.name) then return false end
        for y=0,s.height-1 do
            local n=node(x,y,z)
            if not n or n.name~="air" or n.protected then return false end
        end
    end end
    if region=="cave" then
        -- An actual underground ceiling, not simply darkness on the surface.
        local roof=false
        for y=2,8 do
            local n=node(0,y,0)
            if not n then return false end
            if n.solid then roof=R.floor("cave",n.name);break end
        end
        if not roof then return false end
    end
    return true
end
return R
