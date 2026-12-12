local R=dofile("game/mods/project_world/spirit_wolf_rules.lua")
assert(R.can_tame("survival","","Alex"))
assert(not R.can_tame("biotec","","Alex"))
assert(not R.can_tame("survival","Other","Alex"))
assert(R.damaged(1) and not R.damaged(0) and not R.damaged(nil))
local d=R.record({spirit_id="4",owner="Alex",home={x=1,y=30,z=2},stay=true,feed=3,feeder="Alex"},100)
assert(d.due==130 and d.owner=="Alex" and d.stay and d.id=="4")
assert(not R.ready(d,129) and R.ready(d,130))
print("Spirit wolf: damage, persistent return record, tame restrictions passed")

local a,b={},{}
local first={actor=a,distance=6};local second={actor=b,distance=5}
assert(R.choose_prey({first,second},a)==first)
second.distance=3;assert(R.choose_prey({first,second},a)==second)
assert(R.choose_prey({second},a)==second)
assert(not R.choose_prey({},a))

local q={x=1,y=36,z=0}
assert(R.same_cell(R.cell({x=1,y=35.5,z=0}),q))
assert(R.reached({x=1.1,y=35.5,z=0},q))
assert(not R.reached({x=1,y=34.5,z=0},q))
local route={{x=0,y=36,z=0},q,{x=2,y=37,z=0}}
assert(R.safe_route(route,route[3],function()return true end))
assert(not R.safe_route(route,route[3],function(p)return p.x~=1 end))
assert(not R.safe_route({route[1],{x=3,y=36,z=0}},{x=3,y=36,z=0},function()return true end))
print("Spirit wolf: foot-level navigation and hazardous route checks passed")
