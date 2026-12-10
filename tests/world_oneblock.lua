local M=dofile("game/mods/project_world/oneblock.lua")
local ores,water,lava=0,0,0
for n=0,9999 do
    local item,profile=M.reward(n)
    assert(type(item)=="string")
    if profile then ores=ores+1; assert(profile>=1 and profile<=8) end
    if item=="mcl_buckets:bucket_water" then water=water+1 end
    if item=="mcl_buckets:bucket_lava" then lava=lava+1 end
end
assert(ores==M.mineral_limit and water==1 and lava==1)
print("Oneblock: finite minerals and initial fluid sources passed")

assert(M.kind(0)=="dirt" and M.kind(1)=="wood" and M.kind(3)=="stone")
assert(M.node(3)=="project_world:oneblock_stone")
assert(not M.can_collect(3,nil,false))
assert(not M.can_collect(3,{level=0},false))
assert(M.can_collect(3,{level=1},false))
assert(M.can_collect(3,nil,true))
assert(M.can_collect(1,nil,false))
for n=0,400 do
    if M.kind(n)=="ore" then assert(not M.can_collect(n,nil,false) and M.can_collect(n,{level=1},false)) end
end
print("Oneblock harvesting: stone and ore require a pickaxe, creative bypass, visible phase")
