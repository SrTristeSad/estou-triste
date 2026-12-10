local G=dofile("game/mods/project_world/geometry.lua")
local function p(x,y,z) return {x=x,y=y,z=z} end
local lo,hi=p(-50,280,-50),p(50,340,50)
local a=G.intersections("42","survival",lo,hi)
assert(#a==1 and a[1].starter)
assert(#G.intersections("42","oneblock",lo,hi)==0)
assert(#G.intersections("42","solitary",p(400,0,-100),p(700,1500,100))==0)
assert(#G.intersections("42","survival",p(400,260,-100),p(700,380,100))>=1)
local b=G.intersections("42","survival",p(400,260,-100),p(700,380,100))[1]
local c=G.intersections("42","survival",p(400,260,-100),p(700,380,100))[1]
assert(b.x==c.x and b.z==c.z and b.radius==c.radius)
assert(G.column(a[1],0,0)==302)
assert(G.column(a[1],100,0)==nil)
assert(#G.intersections("42","survival",p(150,280,-30),p(250,340,30))==0)
print("Geometry checks passed")
