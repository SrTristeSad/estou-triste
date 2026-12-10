-- SPDX-License-Identifier: GPL-3.0-or-later
-- Deterministic organic trees, no schematic, entities, particles or timers.
local T={}
local C="mcl_core:"
local dirs={{1,0},{0,1},{-1,0},{0,-1}}
local function k(x,y,z) return x..":"..y..":"..z end
local function round(x) return math.floor(x+.5) end
local function forbidden(a,H,caves,x,z)
    if H.at(a,x,z) then return true end
    if caves and caves.near_entrance(a,x,z) then return true end
    if a.settlement and math.abs(x-a.x)<=25 and math.abs(z-a.z)<=23 then return true end
    if a.starter and (math.abs(x)<=4 and math.abs(z)<=4 or math.abs(x)<=4 and z>=4 and z<=8
        or math.abs(math.abs(x)-8)<=1 and math.abs(z-1)<=1) then return true end
    return false
end
local function safe(G,a,H,caves,x,z)
    if forbidden(a,H,caves,x,z) then return end
    return G.column(a,x,z)
end
function T.tree(G,a,H,caves,x,y,z,h,kind,wood,leaf)
    local trunk,leaves=C..kind.."tree",C..kind.."leaves"
    local height=kind=="spruce" and 7+h%5 or kind=="jungle" and 8+h%6 or 5+h%5
    if h%7==0 then height=kind=="spruce" and 5 or kind=="jungle" and 6 or 4 end
    local function ground(px,pz) return safe(G,a,H,caves,px,pz) end
    local function log(px,py,pz,axis,root)
        local b,t=ground(px,pz)
        if not b or py<=t and not (root and py==t) then return false end
        local key=k(px,py,pz)
        wood[key]={x=px,y=py,z=pz,n=trunk,p=axis or 0}
        leaf[key]=nil
        return true
    end
    local function crown(cx,cy,cz,rx,ry,rz,salt)
        for ox=-rx,rx do for oy=-ry,ry do for oz=-rz,rz do
            local q=(ox/rx)^2+(oy/ry)^2+(oz/rz)^2
            local noise=(G.hash(h..":"..salt..":"..ox..":"..oy..":"..oz)%100)/100
            if q<=.85+noise*.28 then
                local px,py,pz=cx+ox,cy+oy,cz+oz
                local _,t=ground(px,pz)
                local key=k(px,py,pz)
                if t and py>t and not wood[key] then leaf[key]={x=px,y=py,z=pz,n=leaves} end
            end
        end end end
    end
    -- Central stem with a small lean; keep all branches face-connected.
    local dx,dz=0,0
    local lean=dirs[h%4+1]
    for dy=1,height do
        if kind~="spruce" and height>=7 and dy==height-3 then
            if log(x+dx+lean[1],y+dy,z+dz+lean[2],lean[1]~=0 and 12 or 4) then
                log(x+dx,y+dy,z+dz)
                dx,dz=dx+lean[1],dz+lean[2]
            end
        end
        log(x+dx,y+dy,z+dz)
        if kind=="jungle" and height>=12 and dy<=3 then
            log(x+1,y+dy,z);log(x,y+dy,z+1);log(x+1,y+dy,z+1)
        end
    end
    if kind=="spruce" then
        for dy=3,height-1,2 do
            local rad=math.max(1,math.floor(3*(height-dy)/(height-2)+.6))
            crown(x,y+dy,z,rad,1,rad,dy)
        end
        crown(x,y+height,z,1,2,1,99)
    else
        local rad=kind=="jungle" and 3 or height>=8 and 3 or 2
        crown(x+dx,y+height,z+dz,rad,2,rad,0)
        local branches=height>=7 and 2+h%2 or 1
        for i=1,branches do
            local d=dirs[(h+i-1)%4+1]
            local sy=y+height-4-i%2
            local bx,bz=x,z
            local len=2+(h+i)%2
            for j=1,len do
                local nx,nz=bx+d[1],bz+d[2]
                if not log(nx,sy,nz,d[1]~=0 and 12 or 4) then break end
                bx,bz=nx,nz
                if j%2==0 and log(bx,sy+1,bz) then sy=sy+1 end
            end
            crown(bx,sy+1,bz,2,2,2,i)
        end
    end
    -- Roots appear only on a descending slope, never suspended over the void.
    if height>=7 then
        local root=false
        for _,d in ipairs(dirs) do
            local _,t=ground(x+d[1],z+d[2])
            if t and t==y-1 and log(x+d[1],y,z+d[2],d[1]~=0 and 12 or 4,true) then
                root=true
                local _,t2=ground(x+2*d[1],z+2*d[2])
                if t2 and (t2==y-1 or t2==y-2) then
                    log(x+2*d[1],y,z+2*d[2],d[1]~=0 and 12 or 4,true)
                    if t2==y-2 then log(x+2*d[1],y-1,z+2*d[2],0,true) end
                end
            end
        end
        if root then log(x,y,z,0,true) end
    end
end
function T.decorate(seed,G,a,H,caves,B,set)
    local wood,leaf,plants,anchors={},{},{},{}
    local function plant(x,z,h,force)
        local b,y=safe(G,a,H,caves,x,z)
        if not b or y-b<3 then return end
        local dx,dz=x-a.x,z-a.z
        if dx*dx+dz*dz>(a.radius*.72)^2 then return end
        -- Keep the slope traversable and the trunk rooted on a real surface.
        for _,d in ipairs(dirs) do
            local nb,nt=safe(G,a,H,caves,x+d[1],z+d[2])
            if not nb or math.abs(nt-y)>3 then return end
        end
        local biome=a.biome
        local grove=math.sin(x*.082+(a.shape or 0))*math.cos(z*.091-(a.shape or 0))
        local threshold=biome=="plains" and 24 or biome=="forest" and 77 or biome=="jungle" and 89 or 63
        threshold=threshold+math.floor(grove*20)
        local is_tree=biome~="desert" and (force or h%100<threshold)
        if is_tree then
            for _,q in ipairs(anchors) do
                if (q.x-x)^2+(q.z-z)^2<16 then return end
            end
            anchors[#anchors+1]={x=x,z=z}
            local kind=biome=="taiga" and "spruce" or biome=="jungle" and "jungle" or h%4==0 and "birch" or ""
            T.tree(G,a,H,caves,x,y,z,h,kind,wood,leaf)
        else
            local function place(px,py,pz,n,p)
                plants[k(px,py,pz)]={x=px,y=py,z=pz,n=n,p=p}
            end
            if biome=="desert" then B.plant(G,a,place,x,y,z,h)
            elseif biome=="taiga" then place(x,y+1,z,C.."snow")
            elseif biome=="jungle" then place(x,y+1,z,"mcl_flowers:fern")
            else place(x,y+1,z,h%4==0 and "mcl_flowers:poppy" or h%4==1 and "mcl_flowers:dandelion" or "mcl_flowers:tallgrass") end
        end
    end
    if a.starter then
        -- Fixed safe resource area, but tree shapes vary with seed.
        for _,q in ipairs({{-9,-6},{8,-7},{0,-10},{-10,-1},{10,-2}}) do
            plant(q[1],q[2],G.hash(seed..":starttree:"..q[1]..":"..q[2]),true)
        end
    else
        local spacing=B.spacing(a)
        for ix=-a.radius+4,a.radius-4,spacing do for iz=-a.radius+4,a.radius-4,spacing do
            local h=G.hash(seed..":forest:"..a.x..":"..a.z..":"..ix..":"..iz)
            local x=a.x+ix+h%spacing
            local z=a.z+iz+math.floor(h/spacing)%spacing
            plant(x,z,h,false)
        end end
    end
    -- Logs take precedence even if two canopies overlap; deterministic final voxels.
    for key,v in pairs(plants) do if not wood[key] and not leaf[key] then set(v.x,v.y,v.z,v.n,v.p) end end
    for key,v in pairs(leaf) do if not wood[key] then set(v.x,v.y,v.z,v.n) end end
    for _,v in pairs(wood) do set(v.x,v.y,v.z,v.n,v.p) end
    return #anchors
end
return T
