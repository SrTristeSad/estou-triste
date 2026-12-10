local G=dofile("game/mods/project_world/geometry.lua")
local H=dofile("game/mods/project_world/hydrology.lua")
local F=assert(loadfile("game/mods/project_world/fragments_v3.lua"))(H)
local function p(x,y,z) return {x=x,y=y,z=z} end
local islands=G.intersections("42","survival",p(-150,250,-150),p(150,385,150))
local falls,lakes,deep=0,0,0
for _,a in ipairs(islands) do
    F.prepare(G,a,"42")
    for _,d in pairs(a.hydrology) do
        local bottom,top=G.column(a,d.x,d.z)
        assert(bottom,"hydrology outside island")
        bottom,top=F.column(G,a,d.x,d.z,bottom,top)
        assert(bottom<=top)
        if d.kind=="lake" then
            lakes=lakes+1
            assert(F.material("42",a,d.x,top,d.z,top,"mcl_core:stone")=="mcl_core:"..d.fluid.."_source")
            if d.depth>=3 then
                deep=deep+1
                assert(F.material("42",a,d.x,top-2,d.z,top,"mcl_core:stone")=="mcl_core:"..d.fluid.."_source")
            end
            assert(F.material("42",a,d.x,top-d.depth,d.z,top,"mcl_core:stone")~="mcl_core:"..d.fluid.."_source")
        elseif d.outlet then
            falls=falls+1
            local edge=false
            for _,dir in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
                if not G.column(a,d.x+dir[1],d.z+dir[2]) then edge=true end
            end
            assert(edge,"outlet must reach actual void")
        end
    end
end
assert(falls>=4 and lakes>100 and deep>20)
local a=islands[1]
assert(H.at(a,-4,6).fluid=="water" and H.at(a,4,6).fluid=="lava")
local map={}
F.decorate("42",G,a,function(x,y,z,n) map[x..":"..y..":"..z]=n end,"survival")
assert(map["-2:319:6"]=="air" and map["0:320:6"]=="air")
assert(map["-9:321:-6"]=="mcl_core:tree")
print("Hydrology: "..lakes.." source columns, "..deep.." deep columns and "..falls.." cliff outlets; native liquid flow not simulated")
