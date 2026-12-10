-- SPDX-License-Identifier: GPL-3.0-or-later
-- Deterministic basins, shorelines and downhill outlets in island coordinates.
-- Only basins contain source nodes. Outlets are dry carved beds at generation;
-- the native liquid simulation fills them and drops water over the cliff.
local H={}
local C="mcl_core:"
local function k(x,z) return x..":"..z end
local function put(p,x,z,d) p[k(x,z)]=d end
function H.at(a,x,z) return a.hydrology and a.hydrology[k(x,z)] end
local function basin(G,a,plan,cx,cz,rx,rz,level,phase,fluid)
    local wet={}
    for dx=-math.ceil(rx*1.3),math.ceil(rx*1.3) do
        for dz=-math.ceil(rz*1.3),math.ceil(rz*1.3) do
            local angle=math.atan2(dz/rz,dx/rx)
            local edge=1+0.13*math.sin(3*angle+phase)+0.10*math.cos(5*angle-phase)
            local q=((dx/rx)^2+(dz/rz)^2)/(edge*edge)
            local x,z=cx+dx,cz+dz
            if q<=1 and G.column(a,x,z) then
                local supported=true
                for ox=-1,1 do for oz=-1,1 do if not G.column(a,x+ox,z+oz) then supported=false end end end
                if supported then
                    local depth=1+math.floor(4*(1-q))
                    put(wet,x,z,{x=x,z=z,kind="lake",level=level,depth=depth,fluid=fluid})
                end
            end
        end
    end
    -- Retain only connected cells, avoiding isolated puddles.
    local queue={{x=cx,z=cz}};local seen={};local head=1
    while head<=#queue do
        local p=queue[head];head=head+1
        local key=k(p.x,p.z)
        if not seen[key] and wet[key] then
            seen[key]=true
            put(plan,p.x,p.z,wet[key])
            for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
                queue[#queue+1]={x=p.x+d[1],z=p.z+d[2]}
            end
        end
    end
    -- Natural grassy/sandy shore, not a rectangular retaining wall.
    for key in pairs(seen) do
        local p=wet[key]
        for ox=-2,2 do for oz=-2,2 do
            local x,z=p.x+ox,p.z+oz
            if not plan[k(x,z)] and G.column(a,x,z) then
                put(plan,x,z,{x=x,z=z,kind="bank",level=level+1,fluid=fluid})
            end
        end end
    end
    return seen
end
local function outlet(G,a,plan,cx,cz,dx,dz,level)
    -- Follow the axis from the lake center to the actual island boundary,
    -- lowering the bed by one node per two blocks of channel.
    local last=0
    for i=0,a.radius*2 do
        local x,z=cx+i*dx,cz+i*dz
        local d=plan[k(x,z)]
        if d and d.kind=="lake" and d.fluid=="water" then last=i
        else break end
    end
    if last==0 then return end
    local last_land=last
    for i=last+1,a.radius*2 do
        if not G.column(a,cx+i*dx,cz+i*dz) then break end
        last_land=i
    end
    if last_land<=last then return end
    for i=last+1,last_land do
        local x,z=cx+i*dx,cz+i*dz
        local y=level-1-math.floor((i-last-1)/2)
        put(plan,x,z,{x=x,z=z,kind="channel",level=y,fluid="water",outlet=i==last_land})
        for _,s in ipairs({-1,1}) do
            local bx,bz=x+dz*s,z+dx*s
            local existing=plan[k(bx,bz)]
            if G.column(a,bx,bz) and (not existing or existing.kind=="bank") then
                put(plan,bx,bz,{x=bx,z=bz,kind="channel_bank",level=y+2,fluid="water"})
            end
        end
    end
end
function H.prepare(G,a,seed)
    local p={};a.hydrology=p
    if a.region~="habitavel" then return end
    if a.starter then
        basin(G,a,p,-9,6,5.6,4.1,320,0.7,"water")
        basin(G,a,p,9,6,5.3,3.9,320,2.4,"lava")
        -- Explicit source connections to the separate cobblestone channel.
        for _,x in ipairs({-4,4}) do
            put(p,x,6,{x=x,z=6,kind="lake",level=320,depth=2,fluid=x<0 and "water" or "lava"})
        end
        outlet(G,a,p,-9,6,-1,0,320)
        return
    end
    local h=G.hash(seed..":lake:"..a.x..":"..a.z)
    -- Most, not all, fragments have lakes. Mixed land use is preserved.
    if not a.nearby and not a.large and h%100<22 then return end
    local dirs={{1,0},{0,1},{-1,0},{0,-1}}
    local d=dirs[h%4+1]
    local r=a.radius
    local offset=math.floor(r*(a.settlement and 0.51 or 0.25))
    local cx,cz=a.x+d[1]*offset,a.z+d[2]*offset
    local _,top=G.column(a,cx,cz)
    if not top then return end
    local radius=a.large and math.floor(r*0.15) or math.max(3,math.floor(r*0.24))
    local level=top-1
    basin(G,a,p,cx,cz,radius*1.1,radius*0.84,level,(h%628)/100,"water")
    if a.nearby or h%3~=0 then outlet(G,a,p,cx,cz,d[1],d[2],level) end
end
function H.column(a,x,z,bottom,top)
    local d=H.at(a,x,z)
    if not d or not bottom then return bottom,top end
    if d.kind=="lake" then return math.min(bottom,d.level-d.depth-2),d.level end
    if d.kind=="channel" then return math.min(bottom,d.level-2),d.level end
    return math.min(bottom,d.level-2),math.max(top,d.level)
end
function H.material(a,x,y,z,top,normal)
    local d=H.at(a,x,z)
    if not d then return normal end
    if d.kind=="lake" then
        if y>d.level-d.depth then return C..d.fluid.."_source" end
        if y>=d.level-d.depth-1 then
            return d.fluid=="lava" and C.."stone" or ((x+z)%3==0 and C.."clay" or C.."sand")
        end
    elseif d.kind=="channel" and y>=top-1 then return C.."stone"
    elseif y==top then
        return d.fluid=="lava" and C.."stone" or C.."dirt_with_grass"
    end
    return normal
end
return H
