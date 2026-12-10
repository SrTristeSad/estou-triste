-- SPDX-License-Identifier: GPL-3.0-or-later
local R={}
R.species={
    boar={id="project_world:wild_boar",base="mobs_mc:hoglin",title="Javali selvagem",hp=30,damage=5,notice=6,leash=18,reach=2,cap=2,warning=1.0,height=2},
    golem={id="project_world:stone_golem",base="mobs_mc:iron_golem",title="Golem de pedra",hp=60,damage=8,notice=5,leash=14,reach=3,cap=1,warning=1.4,height=3},
}
local surface={["mcl_core:dirt_with_grass"]=true,["mcl_core:dirt_with_grass_snow"]=true,
    ["mcl_core:podzol"]=true,["mcl_core:coarse_dirt"]=true}
function R.allowed(mode) return mode=="survival" or mode=="solitary" or mode=="biotec" end
function R.floor(kind,name)
    if kind=="boar" then return surface[name]==true end
    return name=="mcl_core:stone" or name=="project_world:mineral_rock"
end
function R.site(kind,p,inspect,light)
    local s=R.species[kind]
    if not s or not light or (kind=="boar" and light<8) or (kind=="golem" and light>7) then return false end
    for dx=-1,1 do for dz=-1,1 do
        local f=inspect({x=p.x+dx,y=p.y-1,z=p.z+dz})
        if not f or not f.solid or f.protected or not R.floor(kind,f.name) then return false end
        for dy=0,s.height-1 do
            local n=inspect({x=p.x+dx,y=p.y+dy,z=p.z+dz})
            if not n or n.name~="air" or n.protected then return false end
        end
    end end
    if kind=="golem" then
        for dy=3,9 do
            local n=inspect({x=p.x,y=p.y+dy,z=p.z})
            if not n then return false end
            if n.solid then return R.floor(kind,n.name) end
        end
        return false
    end
    return true
end
function R.distance(p,q)
    local dx,dy,dz=p.x-q.x,p.y-q.y,p.z-q.z
    return math.sqrt(dx*dx+dy*dy+dz*dz)
end
function R.eligible(s,home,pos,target,provoked)
    return R.distance(home,target)<=s.leash and R.distance(home,pos)<=s.leash
        and R.distance(pos,target)<=(provoked and s.leash or s.notice)
end
function R.push(from,to,strength)
    local dx,dz=to.x-from.x,to.z-from.z
    local l=math.sqrt(dx*dx+dz*dz)
    if l<.001 then return {x=0,y=1,z=0} end
    return {x=dx/l*strength,y=1.5,z=dz/l*strength}
end
return R
