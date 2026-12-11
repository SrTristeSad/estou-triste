local G=dofile("game/mods/project_world/geometry.lua")
local V=dofile("game/mods/project_world/fox_villages.lua")
local L=dofile("game/mods/project_world/infernal_lakes.lua")
local R=dofile("game/mods/project_world/weeping_ghost_rules.lua")
local big,intact,ruin=0,0,0
for _,a in ipairs(G.intersections("42","survival",{x=-1800,y=-20,z=-1800},{x=1800,y=120,z=1800},true,true)) do
    if a.region=="infernal" then
        L.prepare(G,a,"42");V.prepare(G,a,"42",true)
        if a.large then big=big+1 end
        if a.fox_village then
            assert(a.large)
            local n=0
            V.decorate(a,function(x,y,z,name)
                assert(not L.at(a,x,z))
                if name=="project_world:fox_resident_marker" then n=n+1 end
            end)
            if a.fox_village.ruined then assert(n==0);ruin=ruin+1 else assert(n==4);intact=intact+1 end
        end
    end
end
assert(intact>0 and ruin>0)
assert((intact+ruin)/big>=.25 and (intact+ruin)/big<=.75)
local pos={x=0,y=1,z=0}
local npc={eye={x=1,y=1,z=0},look={x=-1,y=0,z=0},observer=false,alive=true,attackable=true}
local player={eye={x=5,y=1,z=0},look={x=-1,y=0,z=0},alive=true,attackable=true}
assert(R.decide(pos,pos,{npc},function()return true end)=="attack")
assert(R.decide(pos,pos,{npc,player},function()return true end)=="freeze")
print("Infernal V9: "..big.." large islands, "..intact.." inhabited villages, "..ruin.." ruins; ghost targets residents and freezes under player gaze")
