local G=dofile("game/mods/project_world/geology.lua")
local W=dofile("game/mods/project_world/geometry.lua")
for id,p in ipairs(G.profiles) do
    local sum=0
    for _,k in ipairs(G.metals) do sum=sum+p[k]; assert(p[k]>=0 and p[k]==math.floor(p[k])) end
    assert(sum==100)
    assert(G.describe(id):find("Ferro:",1,true))
    for _,eff in ipairs({0,40,95,100}) do
        local a,b=G.separate(p,eff)
        for _,k in ipairs(G.metals) do assert(a[k]+b[k]==p[k]) end
        assert(a.gangue==0)
        local a2,b2=G.separate(b,95)
        for _,k in ipairs(G.metals) do assert(a[k]+a2[k]+b2[k]==p[k]) end
    end
end
local island=W.intersections("42","survival",{x=-60,y=280,z=-60},{x=60,y=340,z=60})[1]
local found,empty,profiles=0,0,{}
for z=-20,20 do for x=-20,20 do
    local bottom,top=W.column(island,x,z)
    if bottom then for y=bottom,top-4 do
        local v=G.vein("42",island,x,y,z)
        assert(v==G.vein("42",island,x,y,z))
        if v then assert(G.profile(v)); found=found+1; profiles[v]=true else empty=empty+1 end
    end end
end end
local count=0 for _ in pairs(profiles) do count=count+1 end
assert(found>0 and empty>0 and count>1)
print("Geology: "..found.." mineral nodes, "..empty.." ordinary nodes, "..count.." different profiles")
