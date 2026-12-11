-- SPDX-License-Identifier: GPL-3.0-or-later
-- Fragmented world v2. The radius bounds the entire irregular footprint.
local M={spacing=240,spawn={x=0,y=321,z=0}}
M.regions={{name="infernal",y=36,radius=44},{name="habitavel",y=320,radius=30},{name="cosmica",y=1060,radius=42}}
function M.hash(s)
    local h=17
    for i=1,#s do h=(h*131+s:byte(i))%2147483647 end
    return h
end
local hash=M.hash
local function island(seed,r,gx,gz,v8)
    local key=seed..":"..r.name..":"..gx..":"..gz
    local h=hash(key)
    local big=(r.name=="habitavel" or (v8 and r.name=="infernal")) and hash("rare:"..key)%100<(r.name=="infernal" and 22 or 9)
    local radius=big and 65+hash("radius:"..key)%16 or 15+hash("radius:"..key)%(r.radius-14)
    local a={x=gx*M.spacing+h%49-24,z=gz*M.spacing+hash("z:"..key)%49-24,
        y=r.y+hash("y:"..key)%41-20,radius=radius,depth=big and 42+h%17 or 17+h%15,
        region=r.name,large=big,shape=h%628/100,infernal_v8=v8 and r.name=="infernal"}
    if big and r.name=="habitavel" then
        local roll=hash("settlement:"..key)%10
        a.settlement=roll<4 and "village" or (roll<8 and "ruins" or nil)
    end
    return a
end
function M.intersections(seed,mode,lo,hi,v5,v8)
    local out={}
    local function add(a)
        if a.x+a.radius+8>=lo.x and a.x-a.radius-8<=hi.x and a.z+a.radius+8>=lo.z and a.z-a.radius-8<=hi.z
            and a.y+(v5 and 36 or 24)>=lo.y and a.y-a.depth-12<=hi.y then out[#out+1]=a end
    end
    if mode=="oneblock" then return out end
    add({x=0,y=320,z=0,radius=mode=="solitary" and 22 or 32,depth=24,region="habitavel",starter=true,shape=0.7})
    if mode=="solitary" then return out end
    for _,a in ipairs({{x=89,y=322,z=9,radius=22,depth=24},{x=-86,y=310,z=29,radius=21,depth=24},
        {x=14,y=335,z=-94,radius=24,depth=27},{x=32,y=303,z=99,radius=22,depth=24}}) do
        a.region="habitavel"; a.nearby=true; a.shape=hash(seed..":"..a.x)%628/100; add(a)
    end
    for _,r in ipairs(M.regions) do
        if r.y+(v5 and 64 or 44)>=lo.y and r.y-95<=hi.y then
            for gx=math.floor((lo.x-112)/M.spacing),math.floor((hi.x+112)/M.spacing) do
                for gz=math.floor((lo.z-112)/M.spacing),math.floor((hi.z+112)/M.spacing) do
                    if gx~=0 or gz~=0 or r.name~="habitavel" then add(island(seed,r,gx,gz,v8)) end
                end
            end
        end
    end
    return out
end
function M.column(a,x,z)
    local dx,dz=x-a.x,z-a.z
    local angle=math.atan2(dz,dx)
    local phase=a.shape or 0
    local edge=0.84+0.10*math.sin(3*angle+phase)+0.05*math.cos(7*angle-phase)
    local q=(dx*dx+dz*dz)/(a.radius*edge)^2
    if q>1 then return end
    local top=a.y
    local central=a.starter and math.abs(dx)<=12 and math.abs(dz)<=11
    local village=a.settlement and math.abs(dx)<=21 and math.abs(dz)<=19
    if not central and not village then
        top=top+math.floor(math.sin(dx*0.14+phase)*3+math.cos(dz*0.15-phase)*3+math.sin((dx+dz)*0.27)*2)
    end
    if a.terrain_v3 and a.region=="habitavel" and not central and not village then
        local ridge=math.sin(dx*0.075+phase*2)*math.cos(dz*0.082-phase)
        local broken=math.sin(dx*0.31+dz*0.21+phase)*math.sin(dz*0.34)
        top=a.y+math.floor(ridge*9+broken*3+math.sin(dx*0.16+dz*0.09)*4)
    end
    local bottom=top-math.max(1,math.floor(a.depth*(1-q)^0.62*(0.88+0.12*math.cos(dx*0.29+dz*0.2))))
    return bottom,top
end
return M
