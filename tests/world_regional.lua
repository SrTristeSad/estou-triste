local G=dofile("game/mods/project_world/geometry.lua")
local R=dofile("game/mods/project_world/regional.lua")
local a={x=0,y=36,z=0,radius=30,depth=22,region="infernal"}
local _,top=R.column(G,a,0,0)
assert(top==36)
assert(R.material("42",a,0,top,0,top,"mcl_core:stone")=="mcl_core:lava_source")
local _,rim=R.column(G,a,3,0)
assert(rim==37 and R.material("42",a,3,rim,0,rim,"")=="mcl_nether:netherrack")
assert(R.mineral_host(a,"mcl_nether:netherrack"))
local e={x=0,y=1060,z=0,radius=30,depth=25,region="cosmica"}
assert(R.material("42",e,0,1050,0,1060,"")=="mcl_end:end_stone")
assert(R.mineral_host(e,"mcl_end:end_stone"))
local count={}
local function set(x,y,z,name)
    count[name]=(count[name] or 0)+1
    assert(y<=a.y+24 or y>=e.y-10)
end
R.decorate("42",G,a,set)
R.decorate("42",G,e,set)
assert((count["mcl_crimson:crimson_hyphae"] or 0)+(count["mcl_crimson:warped_hyphae"] or 0)>0)
assert(count["mcl_end:chorus_flower"]>0)
assert(count["mcl_crimson:shroomlight"]>0)
assert(count["mcl_nether:glowstone"]>0)
print("Regional checks passed: lava basin, Nether vegetation, End stone and chorus")
