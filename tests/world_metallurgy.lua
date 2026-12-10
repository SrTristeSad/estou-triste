local M=dofile("game/mods/project_world/metallurgy.lua")
local G=dofile("game/mods/project_world/geology.lua")
local P=assert(loadfile("game/mods/project_world/processing.lua"))(G)
assert(not M.melt("gangue",1,1))
assert(not M.melt("iron",0,1))
assert(not M.cast("iron",82,0))
assert(not M.cast("iron",1,81))
assert(M.melt("iron",99,1).used==81)
assert(M.melt("iron",10,9).used==9)
for _,metal in ipairs(M.metals) do
    for amount=1,81 do
        for buffer=0,80 do
            local cast=assert(M.cast(metal,amount,buffer))
            assert(cast.ingots*81+cast.remaining==amount+buffer)
            assert(cast.remaining>=0 and cast.remaining<81)
        end
    end
end
for _,profile in ipairs(G.profiles) do
    local sep=assert(P.plan(profile,40))
    for _,metal in ipairs(M.metals) do
        local units=sep.metals[metal]
        if units>0 then
            local melt=assert(M.melt(metal,units,1))
            assert(melt.amount==units)
            local cast=assert(M.cast(metal,melt.amount,0))
            assert(cast.ingots*81+cast.remaining+sep.residue[metal]==profile[metal])
        end
    end
end
local first=assert(M.cast("iron",50,0))
local second=assert(M.cast("iron",50,first.remaining))
assert(second.ingots==1 and second.remaining==19)
print("Metallurgy: melting and casting conserve mass; 26244 buffer combinations checked")
