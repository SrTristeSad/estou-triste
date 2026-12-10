local G=dofile("game/mods/project_world/geology.lua")
local P=assert(loadfile("game/mods/project_world/processing.lua"))(G)
for _,mass in ipairs(G.profiles) do
    assert(P.valid_mass(mass))
    local a=P.decode(P.encode(mass))
    for _,k in ipairs(G.metals) do assert(a[k]==mass[k]) end
    for _,eff in ipairs({40,85,100}) do
        local result=assert(P.plan(mass,eff))
        for _,k in ipairs(G.metals) do
            assert(result.metals[k]+result.residue[k]==mass[k])
        end
        local again=P.plan(result.residue,85)
        if again then for _,k in ipairs(G.metals) do
            assert(result.metals[k]+again.metals[k]+again.residue[k]==mass[k])
        end end
    end
end
assert(not P.decode("50,50,50,0,0"))
assert(not P.decode("-1,0,0,0,10"))
assert(not P.decode("nan,0,0,0,0"))
assert(not P.plan({iron=0,copper=0,gold=0,nickel=0,gangue=100},40))
assert(not P.plan({iron=1,copper=1,gold=1,nickel=1,gangue=96},40))
local b=assert(P.plan(G.profiles[1],40))
assert(b.metals.iron==20 and b.residue.iron==30)
print("Processing mass conservation and residue checks passed")
