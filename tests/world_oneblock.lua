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
