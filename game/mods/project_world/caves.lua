-- SPDX-License-Identifier: GPL-3.0-or-later
-- V4: connected dry cave systems, generated independently of chunk order.
local M={}
local function key(x,z) return x..":"..z end
local function round(x) return math.floor(x+.5) end
local dirs={{1,0},{0,1},{-1,0},{0,-1}}
local function blocked(a,x,z)
    -- Keep a two-node solid separation from every hydrological column.
    for dx=-2,2 do for dz=-2,2 do
        if a.hydrology and a.hydrology[key(x+dx,z+dz)] then return true end
    end end
    return false
end
local function candidate(G,a,ex,ez,dx,dz,length,radius)
    local _,top=G.column(a,ex,ez)
    if not top then return end
    local plan={columns={},entrance={x=ex,y=top,z=ez},count=0}
    local function carve(x,z,low,high,entrance)
        if blocked(a,x,z) then return false end
        local bottom,t=G.column(a,x,z)
        if not bottom or low<bottom+3 or low>t then return false end
        if not entrance and high>t-2 then return false end
        -- Keep a rock shell even when the island has irregular cliffs.
        for _,d in ipairs(dirs) do
            local b,nt=G.column(a,x+d[1],z+d[2])
            if not b or b>low-2 or (not entrance and nt<high+1) then return false end
        end
        local k=key(x,z)
        local v=plan.columns[k]
        if not v then v={x=x,z=z,low=low,high=high,entrance=entrance};plan.columns[k]=v;plan.count=plan.count+1
        else v.low=math.min(v.low,low);v.high=math.max(v.high,high);v.entrance=v.entrance or entrance end
        return true
    end
    -- Descending stairs: one block per step, three blocks of headroom.
    -- First few columns are open to the sky, then a solid ceiling.
    for i=0,length do
        local x,z=ex+dx*i,ez+dz*i
        local low=top-i
        for side=-1,1 do
            local px,pz=x+dz*side,z+dx*side
            local _,t=G.column(a,px,pz)
            if not t then return end
            local open=i<=3
            if open and a.starter and math.abs(px)<=12 and math.abs(pz)<=11 then return end
            if open and a.settlement and math.abs(px-a.x)<=23 and math.abs(pz-a.z)<=21 then return end
            if not carve(px,pz,low,open and math.max(t,low+2) or low+2,open) then return end
        end
    end
    -- Broad chamber with irregular perimeter and variable roof.
    local cx,cz=ex+dx*length,ez+dz*length
    local floor=top-length-1
    local phase=(a.shape or 0)+ex*.13+ez*.11
    for ox=-radius-1,radius+1 do for oz=-radius-1,radius+1 do
        local angle=math.atan2(oz,ox)
        local edge=radius*(1+.13*math.sin(3*angle+phase)+.08*math.cos(5*angle))
        local q=(ox*ox+oz*oz)/(edge*edge)
        if q<=1 then
            local height=3+math.floor(3*(1-q))
            -- Keep the descending stair where it overlaps the chamber.
            local old=plan.columns[key(cx+ox,cz+oz)]
            local low=old and old.low or floor+1
            local high=math.max(floor+height,low+2,old and old.high or low+2)
            if not carve(cx+ox,cz+oz,low,high,false) then return end
        end
    end end
    plan.chamber={x=cx,y=floor+1,z=cz,radius=radius}
    return plan
end
function M.prepare(G,a,seed)
    a.caves={}
    if a.region~="habitavel" then return end
    local h=G.hash(seed..":caves:"..a.x..":"..a.z)
    if not a.starter and not a.nearby and not a.large and h%4==0 then return end
    local maximum=a.large and 3 or 1
    local used={}
    -- Try several orientations and offsets; no excavation through water or void.
    for attempt=0,47 do
        local d=dirs[(h+attempt)%4+1]
        local frac=a.starter and (0.60+(math.floor(attempt/4)%3)*.06)
            or a.settlement and (0.65+(math.floor(attempt/4)%3)*.045)
            or (0.53+(math.floor(attempt/4)%3)*.065)
        local side=(math.floor(attempt/12)%4-1.5)*math.min(7,a.radius*.15)
        local ex=a.x+round(d[1]*a.radius*frac+d[2]*side)
        local ez=a.z+round(d[2]*a.radius*frac-d[1]*side)
        local lengths=a.large and 12 or 8
        local r=a.large and 6 or 4
        local plan=candidate(G,a,ex,ez,-d[1],-d[2],lengths,r)
        if plan then
            local overlap=false
            for k,v in pairs(plan.columns) do
                for ox=-2,2 do for oz=-2,2 do
                    if used[key(v.x+ox,v.z+oz)] then overlap=true end
                end end
            end
            if not overlap then
                a.caves[#a.caves+1]=plan
                for k,v in pairs(plan.columns) do used[k]=v end
                if #a.caves>=maximum then break end
            end
        end
    end
    -- The original 48 attempts can all reject the starter's rugged
    -- slopes. V5 uses an independently checked western approach.
    if a.terrain_v5 and a.starter and a.radius==32 and #a.caves==0 then
        local plan=candidate(G,a,-19,-12,1,0,8,3)
        if plan then
            a.caves[1]=plan
            for k,v in pairs(plan.columns) do used[k]=v end
        end
    end
    a.cave_columns=used
end
function M.carved(a,x,y,z)
    local v=a.cave_columns and a.cave_columns[key(x,z)]
    return v~=nil and y>=v.low and y<=v.high
end
function M.near_entrance(a,x,z)
    for ox=-3,3 do for oz=-3,3 do
        local v=a.cave_columns and a.cave_columns[key(x+ox,z+oz)]
        if v and v.entrance then return true end
    end end
    return false
end
return M
