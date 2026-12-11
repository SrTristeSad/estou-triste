-- SPDX-License-Identifier: GPL-3.0-or-later
-- Loaded-area crop growth and physical resident farming; no offline production.
local A,storage,R=...
local c=core
local F={food=R.food}
local function infernal(p) return p and p.y>=-24 and A.infernal(p.y) end
local function node(p) local n=c.get_node_or_nil(p);return n and n.name end
local function soil(p) return infernal(p) and R.soil(node(vector.offset(p,0,-1,0))) end
local function placeable(p,actor)
    return soil(p) and node(p)=="air" and not c.is_protected(p,actor)
        and not c.is_protected(vector.offset(p,0,-1,0),actor)
end
local texture="mcl_crimson_warped_wart_block.png^[multiply:#8EC8FF"
-- Use the project's existing known glowstone texture for all crop geometry.
texture="mcl_nether_glowstone.png^[multiply:#79AFFF"
local eat=c.item_eat(3)
c.register_craftitem(R.food,{
    description="Cogumelo espiritual",inventory_image=texture.."^[resize:16x16",
    on_use=eat,on_secondary_use=eat,groups={food=2,eatable=3},_mcl_saturation=2,
    on_place=function(stack,player,pointed)
        if not player or not player:is_player() or pointed.type~="node" then return stack end
        local p=pointed.above;local actor=player:get_player_name()
        if not placeable(p,actor) then return stack end
        c.set_node(p,{name=R.young});c.get_meta(p):set_string("grower",actor)
        if not c.is_creative_enabled(actor) then stack:take_item() end
        return stack
    end
})
for i,n in ipairs({R.young,R.middle,R.mature}) do
    local width=({.14,.23,.34})[i]
    local height=({-.29,-.17,-.02})[i]
    c.register_node(n,{
        description="Cogumelo espiritual (estágio "..i..")",drawtype="nodebox",
        tiles={texture},paramtype="light",sunlight_propagates=true,
        walkable=false,light_source=i==3 and 3 or 1,
        node_box={type="fixed",fixed={{-.07,-.5,-.07,.07,height,.07},{-width,height,-width,width,height+.12,width}}},
        selection_box={type="fixed",fixed={-width,-.5,-width,width,height+.12,width}},
        groups={handy=1,attached_node=1,not_in_creative_inventory=1},
        _mcl_hardness=0,_mcl_blast_resistance=0,drop=i==3 and R.food.." 2" or R.food
    })
end
c.register_abm({label="Crescimento de cogumelos espirituais",nodenames={R.young,R.middle},
    interval=R.growth_interval,chance=1,catch_up=false,action=function(p,n)
        if not soil(p) then return end
        local next_stage=R.next_stage(n.name)
        if next_stage then c.swap_node(p,{name=next_stage}) end
    end})
function F.stock(e) return storage:get_int(R.stock_key(e)) end
function F.take(e,n)
    local left=R.take(F.stock(e),n)
    if left==nil then return false end
    storage:set_int(R.stock_key(e),left);return true
end
local function add(e,n)
    storage:set_int(R.stock_key(e),R.add(F.stock(e),n))
end
function F.tick(e,dt)
    if e.role=="violent" or project_world.mode=="biotec" then return end
    e.meal_clock=(e.meal_clock or 0)+dt
    if e.meal_clock>=R.meal_interval then
        e.meal_clock=e.meal_clock-R.meal_interval
        F.take(e,1) -- No health or hunger penalty during this first stage.
    end
end
local function accessible(e,q)
    return soil(q) and not c.is_protected(q,"") and not c.is_protected(vector.offset(q,0,-1,0),"")
        and vector.distance(e.home,q)<=7
end
local function ready(e,q)
    return accessible(e,q) and node(q)==R.mature and c.get_meta(q):get_string("grower")==""
end
local function approach(e,p,q,stand)
    local best,distance
    for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
        for _,dy in ipairs({0,1,-1}) do
            local v=vector.offset(q,d[1],dy,d[2])
            if vector.distance(e.home,v)<=8 and stand(v,e.form)
                and c.line_of_sight(vector.offset(v,0,.5,0),vector.offset(q,0,.3,0)) then
                local dist=vector.distance(p,v)
                if not distance or dist<distance then best=v;distance=dist end
            end
        end
    end
    return best,distance
end
local function choose(e,p,stand,kind)
    local lo=vector.offset(e.home,-7,-3,-7)
    local hi=vector.offset(e.home,7,3,7)
    local names=kind=="harvest" and {R.mature} or R.soils
    local best,score
    for _,v in ipairs(c.find_nodes_in_area(lo,hi,names)) do
        local q=kind=="harvest" and v or vector.offset(v,0,1,0)
        if (kind=="harvest" and ready(e,q)) or (kind=="plant" and accessible(e,q) and placeable(q,"")) then
            local dest,d=approach(e,p,q,stand)
            if dest and (not score or d<score) then
                best={pos=q,dest=dest,kind=kind};score=d
            end
        end
    end
    return best
end
function F.work(e,p,dt,stand,move,stop)
    if e.role~="resident" or project_world.mode=="biotec" or F.stock(e)>R.capacity-R.yield then
        e.farm_task=nil;return false
    end
    e.farm_scan=math.max(0,(e.farm_scan or 0)-dt)
    if e.farm_task then
        local t=e.farm_task;t.ttl=t.ttl-dt
        if t.ttl<=0 or (t.kind=="harvest" and not ready(e,t.pos))
            or (t.kind=="plant" and (e.spores<=0 or not placeable(t.pos,""))) then
            e.farm_task=nil
        end
    end
    if not e.farm_task and e.farm_scan<=0 then
        e.farm_scan=5
        local task=choose(e,p,stand,"harvest")
        if not task and e.spores>0 then task=choose(e,p,stand,"plant") end
        if task then task.ttl=15;e.farm_task=task;e.route_clock=0 end
    end
    local t=e.farm_task
    if not t then return false end
    if vector.distance(p,t.dest)<=.65 and vector.distance(p,t.pos)<=2
        and c.line_of_sight(vector.offset(p,0,.5,0),vector.offset(t.pos,0,.3,0)) then
        stop(e)
        if t.kind=="harvest" and ready(e,t.pos) then
            -- Leave the mycelium alive; the crop regrows without item creation by fiat.
            c.swap_node(t.pos,{name=R.young});add(e,R.yield)
        elseif t.kind=="plant" and e.spores>0 and placeable(t.pos,"") then
            c.set_node(t.pos,{name=R.young});e.spores=e.spores-1
        end
        e.farm_task=nil;e.farm_scan=3
    else move(e,p,t.dest,1.45,dt) end
    return true
end
return F
