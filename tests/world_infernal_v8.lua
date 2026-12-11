local G=dofile("game/mods/project_world/geometry.lua")
local L=dofile("game/mods/project_world/infernal_lakes.lua")
local V=dofile("game/mods/project_world/fox_villages.lua")
local count,large,small,villages=0,0,0,0
for _,a in ipairs(G.intersections("42","survival",{x=-1800,y=-20,z=-1800},{x=1800,y=120,z=1800},true,true)) do
    if a.region=="infernal" then
        if a.large then large=large+1 else small=small+1 end
        L.prepare(G,a,"42")
        if a.lava_lake then
            count=count+1;local wet=0
            for key,b in pairs(a.lava_lake) do
                local x,z=key:match("^(-?%d+):(-?%d+)$");x=tonumber(x);z=tonumber(z)
                local bottom,top=G.column(a,x,z)
                assert(bottom and bottom<=b.top-b.depth-1)
                if b.lava then
                    wet=wet+1
                    for dx=-1,1 do for dz=-1,1 do
                        local edge=L.at(a,x+dx,z+dz)
                        assert(edge and (edge.lava or edge.top>b.top),"uncontained lava")
                    end end
                    assert(L.material(a,x,b.top,z,"air")=="mcl_core:lava_source")
                    assert(L.material(a,x,b.top-b.depth,z,"air")~="mcl_core:lava_source")
                end
            end
            assert(wet>0)
        end
        V.prepare(G,a,"42")
        if a.fox_village then
            villages=villages+1;local slots={}
            V.decorate(a,function(x,y,z,n,p)
                assert(not L.at(a,x,z))
                if n=="project_world:fox_resident_marker" then slots[p]=true end
            end)
            for i=1,4 do assert(slots[i]) end
        end
    end
end
assert(large>0 and small>0 and count>0 and villages>=10)
for _,a in ipairs(G.intersections("42","survival",{x=-1800,y=-20,z=-1800},{x=1800,y=120,z=1800},true)) do
    if a.region=="infernal" then assert(not a.large and not a.infernal_v8) end
end
print("Infernal V8: "..large.." large islands, "..small.." smaller islands, "..count.." lava lakes, "..villages.." villages with four resident slots; V7 unchanged")
