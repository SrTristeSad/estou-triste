local R=dofile("game/mods/project_world/worker_rules.lua")
local origin={x=0,y=0,z=0}
assert(R.adjacent(origin,{x=0,y=1,z=0}))
assert(not R.adjacent(origin,{x=1,y=1,z=0}))
assert(not R.adjacent(origin,origin))
local tool={uses=251,level=4}
assert(not R.work(nil,1,0,true,true))
assert(not R.work(tool,5,0,true,true))
assert(not R.work(tool,1,0,true,false))
assert(not R.work(tool,1,0,false,true))
local credit,used=0,0
for i=1,16 do
    local p=assert(R.work(tool,1,credit,true,true))
    credit=p.credit; used=used+p.consume; assert(p.uses==251)
end
assert(credit==0 and used==2)
assert(not R.work(tool,1,credit,false,true))
local p=assert(R.work(tool,1,1,false,true)); assert(p.credit==0 and p.consume==0)
print("Worker: fixed target, tool requirements, backpack capacity and paid work passed")
