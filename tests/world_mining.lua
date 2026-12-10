local R=dofile("game/mods/project_world/mining.lua")
local origin={x=0,y=0,z=0}
local dir={x=1,y=0,z=0}
local nodes={[2]="mcl_core:stone",[3]="project_world:mineral_rock",[9]="mcl_core:stone"}
local function inspect(p) return nodes[p.x] or "air" end
local p,kind=R.target(origin,dir,inspect)
assert(p.x==2 and kind=="stone")
nodes[2]="air"
p,kind=R.target(origin,dir,inspect)
assert(p.x==3 and kind=="ore")
nodes[3]="air"
p,kind=R.target(origin,dir,inspect)
assert(not p and kind=="empty") -- ninth block is beyond the limit
nodes[1]="mcl_core:bedrock"
nodes[2]="mcl_core:stone"
p,kind=R.target(origin,dir,inspect)
assert(not p and kind=="obstacle")
p,kind=R.target(origin,dir,function() return nil,true end)
assert(not p and kind=="blocked")
p,kind=R.target(origin,dir,function() return "ignore" end)
assert(not p and kind=="blocked")
nodes[1]="project_world:oneblock"
p,kind=R.target(origin,dir,inspect)
assert(not p and kind=="obstacle")
local credit,used=0,0
for i=1,24 do local n,c=R.fuel(credit,true); credit=n; used=used+c end
assert(credit==0 and used==3)
local n,c=R.fuel(0,false); assert(n==nil and c==0)
n,c=R.fuel(2,false); assert(n==1 and c==0)
print("Mining: bounded extraction, obstacles, protection and fuel checks passed")
