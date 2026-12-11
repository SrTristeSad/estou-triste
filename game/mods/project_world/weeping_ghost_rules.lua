-- SPDX-License-Identifier: GPL-3.0-or-later
local R={range=32,cone=.66,speed=4.2,reach=1.7,damage=4,health=24,cap=2,leash=38}
function R.distance(a,b)
    local x,y,z=b.x-a.x,b.y-a.y,b.z-a.z
    return math.sqrt(x*x+y*y+z*z)
end
function R.direction(a,b)
    local d=R.distance(a,b)
    if d<.0001 then return {x=0,y=0,z=0} end
    return {x=(b.x-a.x)/d,y=(b.y-a.y)/d,z=(b.z-a.z)/d}
end
function R.sees(eye,look,target,visible)
    local d=R.distance(eye,target)
    if d>R.range then return false end
    if d<.15 then return visible(eye,target) end
    local v=R.direction(eye,target)
    if v.x*look.x+v.y*look.y+v.z*look.z<R.cone then return false end
    return visible(eye,target)
end
-- A ghost can fly through solid walls, but not forbidden space.
-- Choose a forward or lateral heading without breaking the gaze rule.
function R.flight_direction(pos,dest,clear)
    local dir=R.direction(pos,dest)
    if clear(dir) then return dir end
    local options={
        {x=dir.x-dir.z*.8,y=dir.y,z=dir.z+dir.x*.8},
        {x=dir.x+dir.z*.8,y=dir.y,z=dir.z-dir.x*.8},
        {x=dir.x,y=dir.y+.8,z=dir.z},
        {x=dir.x,y=dir.y-.8,z=dir.z}
    }
    for _,v in ipairs(options) do
        local q=R.direction({x=0,y=0,z=0},v)
        if clear(q) then return q end
    end
end
function R.decide(pos,home,players,visible,previous)
    local target,best=nil,R.range
    local watched=false
    local remembered,remembered_distance
    for _,p in ipairs(players) do
        if p.alive then
            if p.observer~=false and R.sees(p.eye,p.look,pos,visible) then watched=true end
            local d=R.distance(pos,p.eye)
            if p.attackable and d<R.range and R.distance(home,p.eye)<=R.leash then
                if d<best then target=p;best=d end
                if previous and p.player==previous then remembered=p;remembered_distance=d end
            end
        end
    end
    if watched then return "freeze" end
    -- Prefer the current eligible prey unless another is meaningfully closer.
    if remembered and remembered_distance<=best+3 then target=remembered;best=remembered_distance end
    if target then
        if best<=R.reach and visible(pos,target.eye) then return "attack",target end
        return "chase",target
    end
    if R.distance(pos,home)>1 then return "return" end
    return "idle"
end
return R
