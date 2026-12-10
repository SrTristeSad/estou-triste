local G=dofile("game/mods/project_world/geometry.lua")
local H=dofile("game/mods/project_world/hydrology.lua")
local C=dofile("game/mods/project_world/caves.lua")
local function p(x,y,z) return {x=x,y=y,z=z} end
local function prepare(a,seed)
    a.terrain_v3=true
    a.terrain_v5=true
    H.prepare(G,a,seed)
    C.prepare(G,a,seed)
end
local systems,columns,starters=0,0,0
for _,seed in ipairs({"42","12345","890123"}) do
    local islands=G.intersections(seed,"survival",p(-720,230,-720),p(720,390,720))
    for _,a in ipairs(islands) do
        prepare(a,seed)
        if a.starter and #a.caves>0 then starters=starters+1 end
        for _,plan in ipairs(a.caves) do
            systems=systems+1
            local e=plan.entrance
            assert(C.carved(a,e.x,e.y,e.z),"surface entrance")
            local center=plan.chamber
            assert(C.carved(a,center.x,center.y,center.z),"chamber center")
            local count=0
            for k,v in pairs(plan.columns) do
                count=count+1
                local b,t=G.column(a,v.x,v.z)
                assert(b and v.low>=b+3)
                assert(not H.at(a,v.x,v.z))
                assert(v.entrance or v.high<=t-2)
                assert(v.high-v.low>=2)
                for y=v.low,v.high do assert(C.carved(a,v.x,y,v.z)) end
            end
            assert(count==plan.count and count>=25)
            columns=columns+count
            -- Verify actual continuous traversable headroom across columns.
            local queue={{x=e.x,z=e.z}};local seen={};local head=1
            while head<=#queue do
                local q=queue[head];head=head+1
                local k=q.x..":"..q.z
                if not seen[k] then
                    seen[k]=true
                    local v=plan.columns[k]
                    for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
                        local x,z=q.x+d[1],q.z+d[2]
                        local nextv=plan.columns[x..":"..z]
                        if nextv and math.abs(v.low-nextv.low)<=1 and math.min(v.high,nextv.high)-math.max(v.low,nextv.low)>=1 then
                            queue[#queue+1]={x=x,z=z}
                        end
                    end
                end
            end
            assert(seen[center.x..":"..center.z],"walkable route to chamber")
        end
    end
end
assert(systems>0 and columns>100)
assert(starters>0,"starter cave expected")
assert(#G.intersections("42","oneblock",p(-100,250,-100),p(100,400,100))==0)
print("Caves: "..systems.." systems, "..columns.." carved columns, starter caves "..starters)
