-- SPDX-License-Identifier: GPL-3.0-or-later
local R={hp=24,notice=5,leave=8,leash=8,interval=.25}
function R.distance(a,b)
    local x,y,z=b.x-a.x,b.y-a.y,b.z-a.z
    return math.sqrt(x*x+y*y+z*z)
end
-- Entity origins are at the feet; pathfinder positions are node centers.
function R.nav_cell(p)
    return {x=math.floor(p.x+.5),y=math.floor(p.y+.55),z=math.floor(p.z+.5)}
end
function R.same_cell(a,b)
    return a and b and a.x==b.x and a.y==b.y and a.z==b.z
end
function R.waypoint_reached(p,q)
    local dx,dz=p.x-q.x,p.z-q.z
    return dx*dx+dz*dz<=.30*.30 and math.abs(p.y-(q.y-.5))<=.30
end
function R.route_index(p,route,index)
    if not route then return index end
    while route[index] and R.waypoint_reached(p,route[index]) do index=index+1 end
    return index
end
-- Validate the entire route once, and its next cell again before moving.
-- Native pathfinding may return a path over a hazardous solid floor.
function R.safe_route(route,goal,home,limit,can_stand)
    if not route or #route<2 or not R.same_cell(route[#route],goal) then return false end
    for i=2,#route do
        local a,b=route[i-1],route[i]
        if math.abs(a.x-b.x)>1 or math.abs(a.z-b.z)>1 or math.abs(a.y-b.y)>1
            or R.distance(home,b)>limit+1 or not can_stand(b) then return false end
    end
    return true
end
-- Non-solid vegetation is traversable, unlike liquids, fire and unloaded cells.
function R.passable(n,def)
    if n=="air" then return true end
    if not n or n=="ignore" or not def or def.walkable~=false then return false end
    local groups=def.groups or {}
    return (not def.liquidtype or def.liquidtype=="none")
        and (def.damage_per_second or 0)<=0 and (def.drowning or 0)<=0
        and (groups.fire or 0)<=0 and (groups.igniter or 0)<=0
end
function R.grounded(p,q)
    return math.abs(p.y-(q.y-.5))<.32
end
function R.can_notice_ghost(role,distance,home_distance,limit)
    if role=="guard" then return distance<12 and home_distance<=limit end
    return role~="violent" and distance<=6
end
function R.form(current,near,threat,room,hostile)
    if hostile or threat or not near or near>R.leave then return "fox" end
    if current=="human" then return "human" end
    if near<=R.notice and room then return "human" end
    return "fox"
end
-- Rank only safe candidates. Route probing is bounded by the caller.
function R.escape_candidates(pos,threat,home,candidates,leash)
    local result={}
    local current=R.distance(pos,threat)
    for _,q in ipairs(candidates) do
        local separation=R.distance(q,threat)
        if separation>current+.5 and R.distance(home,q)<=leash then
            result[#result+1]={pos=q,score=separation-.35*R.distance(pos,q)}
        end
    end
    table.sort(result,function(a,b)return a.score>b.score end)
    return result
end
-- Warnings are local and never propagate from a remembered warning.
function R.can_warn(sender,receiver,threat,leash)
    return R.distance(sender.pos,receiver.pos)<=12
        and R.distance(sender.home,receiver.home)<=32
        and R.distance(receiver.home,threat)<=leash
end
-- Only a direct visual encounter can start or renew civilian flight.
function R.fear_time(role,hostile,remaining,dt,seen_distance)
    if hostile or role=="guard" or role=="violent" then return 0 end
    if seen_distance and seen_distance<=6 then return 5 end
    return math.max(0,(remaining or 0)-dt)
end
-- Ordered patrol around the resident's home, independent of map generation.
local patrol={{6,0},{4,4},{0,6},{-4,4},{-6,0},{-4,-4},{0,-6},{4,-4}}
function R.patrol_point(home,index,can_stand)
    for i=1,#patrol do
        index=index%#patrol+1
        local d=patrol[index]
        for _,dy in ipairs({0,1,-1,2,-2}) do
            local q={x=home.x+d[1],y=home.y+dy,z=home.z+d[2]}
            if can_stand(q) then return q,index end
        end
    end
    return nil,index
end
function R.allowed(mode) return mode~="oneblock" and mode~="solitary" end
function R.identity(pos)
    return "fox:"..pos.x..":"..pos.y..":"..pos.z
end
return R
