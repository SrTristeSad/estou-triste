local G=dofile("game/mods/project_world/geometry.lua")
local H=dofile("game/mods/project_world/hydrology.lua")
local C=dofile("game/mods/project_world/caves.lua")
local B=dofile("game/mods/project_world/biomes.lua")
local F=assert(loadfile("game/mods/project_world/fragments_v3.lua"))(H,C,B)
local function p(x,y,z) return {x=x,y=y,z=z} end
local counts={}
local seen={}
for _,a in ipairs(G.intersections("42","survival",p(-1200,230,-1200),p(1200,400,1200),true)) do
    B.prepare(G,a,"42");F.prepare(G,a,"42");C.prepare(G,a,"42")
    if a.biome then
        counts[a.biome]=(counts[a.biome] or 0)+1
        assert(B.spacing(a)>=6)
        if a.starter then assert(a.biome=="plains" and #a.caves==1) end
        if not a.starter and not a.settlement then
            local surface=B.material(G,a,a.x,a.y,a.z,a.y,"mcl_core:dirt_with_grass")
            if a.biome=="desert" then assert(surface=="mcl_core:sand" or surface=="mcl_core:coarse_dirt")
            elseif a.biome=="taiga" then assert(surface=="mcl_core:podzol" or surface=="mcl_core:dirt_with_grass_snow") end
        end
        if not a.starter and not a.settlement and not seen[a.biome] then
            local materials={}
            F.decorate("42",G,a,function(x,y,z,n) materials[n]=(materials[n] or 0)+1 end,"survival")
            if a.biome=="forest" then assert(materials["mcl_core:tree"] or materials["mcl_core:birchtree"])
            elseif a.biome=="jungle" then assert(materials["mcl_core:jungletree"])
            elseif a.biome=="taiga" then assert(materials["mcl_core:sprucetree"])
            elseif a.biome=="desert" then assert(materials["mcl_core:cactus"] or materials["mcl_core:deadbush"]) end
            seen[a.biome]=true
        end
    end
end
for _,name in ipairs({"forest","plains","jungle","taiga","desert"}) do
    assert(counts[name] and seen[name],"missing biome "..name)
    print("Biome "..name..": "..counts[name].." islands")
end
local a=G.intersections("42","survival",p(-40,250,-40),p(40,380,40))[1]
a.terrain_v3=true;H.prepare(G,a,"42");C.prepare(G,a,"42")
assert(not a.terrain_v5,"legacy untouched")
print("Five biomes and starter cave checked")
