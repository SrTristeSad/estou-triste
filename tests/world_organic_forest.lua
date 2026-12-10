local G=dofile("game/mods/project_world/geometry.lua")
local H=dofile("game/mods/project_world/hydrology.lua")
local C=dofile("game/mods/project_world/caves.lua")
local B=dofile("game/mods/project_world/biomes.lua")
local T=dofile("game/mods/project_world/organic_forest.lua")
local F=assert(loadfile("game/mods/project_world/fragments_v3.lua"))(H,C,B,T)
local function p(x,y,z)return{x=x,y=y,z=z}end
local counts,logs,leaves,starter=0,0,0,0
local function key(x,y,z)return x..":"..y..":"..z end
for _,a in ipairs(G.intersections("42","survival",p(-500,230,-500),p(500,400,500),true)) do
    B.prepare(G,a,"42");F.prepare(G,a,"42");C.prepare(G,a,"42")
    if a.biome then
        local plan={}
        local function collect(x,y,z,n,param)
            assert(not H.at(a,x,z),"tree in water")
            assert(not C.near_entrance(a,x,z),"tree over cave entrance")
            local b,t=G.column(a,x,z)
            assert(b and y>=t,"tree below surface or in void")
            plan[key(x,y,z)]={x=x,y=y,z=z,n=n,p=param or 0}
        end
        local n=T.decorate("42",G,a,H,C,B,collect)
        counts=counts+n
        if a.starter then starter=n;assert(n>=2,"starter timber") end
        local plan2={}
        T.decorate("42",G,a,H,C,B,function(x,y,z,n,param)
            plan2[key(x,y,z)]=n..":"..(param or 0)
        end)
        for k,v in pairs(plan) do
            assert(plan2[k]==v.n..":"..v.p,"nondeterministic tree")
            plan2[k]=nil
            if v.n:match("tree$") then logs=logs+1 end
            if v.n:match("leaves$") then leaves=leaves+1 end
        end
        assert(next(plan2)==nil)
    end
end
assert(counts>20 and logs>100 and leaves>logs)
print("Organic forest: "..counts.." trees, "..logs.." logs, "..leaves.." leaves, "..starter.." starter trees; deterministic and clear of water/caves")
