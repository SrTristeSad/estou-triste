local L=dofile("game/mods/project_world/logistics.lua")
for source=0,90 do for used=0,90 do
    local n=L.transfer(source,used,90,27)
    assert(n>=0 and n<=source and used+n<=90 and n<=27)
    assert(source-n+used+n==source+used)
end end
local nodes={a={"b"},b={"a","c"},c={"b","d"},d={}}
local kinds={a="pipe",b="pipe",c="pipe",d="sink"}
local function classify(p) return kinds[p] end
local function expand(p) return nodes[p] end
local function key(p) return p end
assert(L.route("a",key,expand,classify,4)=="d")
assert(not L.route("a",key,expand,classify,3))
kinds.d=nil
assert(not L.route("a",key,expand,classify,128))
kinds.b=nil; kinds.d="sink"
assert(not L.route("a",key,expand,classify,128))
print("Logistics: 8281 capacity combinations and bounded routing passed")
