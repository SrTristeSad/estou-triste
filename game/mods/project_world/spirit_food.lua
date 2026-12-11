-- SPDX-License-Identifier: GPL-3.0-or-later
-- Physical farming while loaded; bounded settlement reconciliation on reload.
local A,storage,R=...
local c=core
local F={food=R.food}
local function record(key,field,amount)
    if amount<=0 then return end
    local k=key..":stat:"..field
    storage:set_int(k,R.counter(storage:get_int(k),amount))
end
local function statistics(key)
    local stats={}
    for _,field in ipairs(R.stat_fields) do
        stats[field]=storage:get_int(key..":stat:"..field)
    end
    return stats
end
-- Transient claims are released on interruption or expiry, and weak values
-- prevent abandoned tasks accumulating in a long-running server.
local claims=setmetatable({},{__mode="v"})
local function poskey(p) return p.x..":"..p.y..":"..p.z end
local function available(e,p)
    local k=poskey(p)
    local now=c.get_us_time()
    if e.farm_blocked then
        local until_time=e.farm_blocked[k]
        if until_time and until_time>now then return false end
        e.farm_blocked[k]=nil
    end
    local t=claims[k]
    return not t or t.owner==e.resident_id or t.expires<=now
end
local function avoid(e,p,dest)
    local now=c.get_us_time()
    e.farm_blocked=e.farm_blocked or {}
    e.farm_approach_blocked=e.farm_approach_blocked or {}
    local blocked=dest and e.farm_approach_blocked or e.farm_blocked
    for k,until_time in pairs(blocked) do
        if until_time<=now then blocked[k]=nil end
    end
    local k=dest and (poskey(p).."/"..poskey(dest)) or poskey(p)
    blocked[k]=now+R.blocked_retry*1000000
end
function F.pause(e)
    local t=e.farm_task
    if t and claims[poskey(t.pos)]==t then claims[poskey(t.pos)]=nil end
    e.farm_task=nil
end
-- Emergency interruptions release the crop and reset the delivery timer,
-- but never clear carried food or cooldowns for genuinely blocked routes.
function F.interrupt(e)
    local had_task=e.farm_task~=nil or e.delivery_goal~=nil
    F.pause(e)
    e.delivery_goal=nil;e.delivery_elapsed=0
    if had_task then
        e.farm_scan=0;e.route=nil;e.route_clock=0
        e.nav_progress=nil;e.nav_stuck=0
    end
end
local function claim(e,t)
    t.owner=e.resident_id;t.expires=c.get_us_time()+4000000
    claims[poskey(t.pos)]=t
end
local function infernal(p) return p and p.y>=-24 and A.infernal(p.y) end
local function node(p) local n=c.get_node_or_nil(p);return n and n.name end
local function soil(p) return infernal(p) and R.soil(node(vector.offset(p,0,-1,0))) end
-- A village is simulated only across an interval with no active residents.
-- Use game time, not wall time, and never force-load mapblocks.
local villages={}
local function journal_key(key) return key..":inactive" end
local function count_active(v) return next(v.active)~=nil end
local function remember(v,field,p)
    if not v then return end
    local entries=v[field]
    local key=poskey(p)
    if entries[key] then return end
    local count=0;for _ in pairs(entries) do count=count+1 end
    if count>=24 then return end
    entries[key]={x=p.x,y=p.y,z=p.z}
end
local function journal(v,key,now)
    storage:set_string(journal_key(key),c.serialize({at=now,members=v.members,crops=v.crops,depots=v.depots}))
end
function F.attach(e)
    if project_world.mode=="biotec" or not R.village_center(e) then return end
    local key=R.stock_key(e)
    local v=villages[key]
    if not v then
        local raw=storage:get_string(journal_key(key))
        local saved=raw~="" and c.deserialize(raw,true) or nil
        if type(saved)~="table" then saved={} end
        v={active={},members=saved.members or {},crops=saved.crops or {},depots=saved.depots or {},
            pending=saved.at,pending_arrival=c.get_gametime(),pending_until=c.get_gametime()+R.reload_grace}
        villages[key]=v
        -- Consume the journal once, before crediting anything. A crash can
        -- lose a catch-up, but cannot replay the same one for free food.
        storage:set_string(journal_key(key),"")
    end
    v.active[e.resident_id]=true
    e.food_village=v
    -- Keep the previous roster until reconciliation, then incorporate arrivals.
    if not v.pending then
        v.members[e.resident_id]={role=e.role,worker=e.food_worker==true}
    end
end
local function reconcile(e,force)
    local v=e.food_village
    if not v then return true end
    local key=R.stock_key(e)
    if v.pending then
        local since=v.pending
        local members,workers=0,0
        for _,m in pairs(v.members) do
            if m.role~="violent" then members=members+1 end
            if m.worker then workers=workers+1 end
        end
        local depot_ok,waiting=false,false
        for k,p in pairs(v.depots) do
            local n=node(p)
            if not n or n=="ignore" then waiting=true
            elseif n==R.depot and not c.is_protected(p,"") and c.get_meta(p):get_string("food_key")==key then
                depot_ok=true
            else v.depots[k]=nil end
        end
        local crops={}
        for k,p in pairs(v.crops) do
            local n=node(p)
            if not n or n=="ignore" then waiting=true
            elseif n==R.young or n==R.middle or n==R.mature then
                local floor=vector.offset(p,0,-1,0)
                local ground=node(floor)
                if not ground or ground=="ignore" then waiting=true
                else
                    local m=c.get_meta(p)
                    if soil(p) and not c.is_protected(p,"") and not c.is_protected(floor,"")
                        and m:get_string("grower")=="" and m:get_string("farm_last_key")==key
                        and (m:get_string("farm_owner")=="" or m:get_string("farm_owner")==key) then
                        crops[#crops+1]=p
                    else v.crops[k]=nil end
                end
            else v.crops[k]=nil end
        end
        -- A resident can load before its neighboring farm mapblocks. Wait
        -- briefly for verification; never emerge or guess unknown nodes.
        if waiting and not force and c.get_gametime()<v.pending_until then return false end
        v.pending=nil
        table.sort(crops,function(a,b)return poskey(a)<poskey(b)end)
        local stock,produced,consumed,missed,_,harvests=R.offline_balance(storage:get_int(key),v.pending_arrival-since,members,workers,#crops,depot_ok)
        if produced>0 then
            for i=1,math.min(harvests,#crops) do
                c.swap_node(crops[i],{name=R.young})
                c.get_meta(crops[i]):set_int("cultivated",1)
            end
        end
        storage:set_int(key,stock)
        record(key,"abstract",produced);record(key,"meals",consumed);record(key,"missed",missed)
    end
    v.members[e.resident_id]={role=e.role,worker=e.food_worker==true}
    return true
end
function F.detach(e,removed)
    F.pause(e)
    local v=e.food_village
    if not v then return end
    reconcile(e,removed==true)
    local key=R.stock_key(e)
    v.active[e.resident_id]=nil
    if removed then v.members[e.resident_id]=nil end
    e.food_village=nil
    if not count_active(v) then
        -- If reload was interrupted before verification, retain the
        -- original interval rather than losing or settling it twice.
        journal(v,key,v.pending or c.get_gametime())
        villages[key]=nil
    end
end
local function placeable(p,actor)
    return soil(p) and node(p)=="air" and not c.is_protected(p,actor)
        and not c.is_protected(vector.offset(p,0,-1,0),actor)
end
-- Use the project's existing known glowstone texture for all crop geometry.
local texture="mcl_nether_glowstone.png^[multiply:#79AFFF"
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
-- Wild mature mushrooms may establish a small patch, not an endless invasion.
c.register_abm({label="Esporos de cogumelos espirituais",nodenames={R.mature},
    interval=120,chance=4,catch_up=false,action=function(p)
        if not soil(p) or c.is_protected(p,"") or c.is_protected(vector.offset(p,0,-1,0),"") then return end
        local m=c.get_meta(p)
        local generation=m:get_int("spread_generation")
        local cultivated=m:get_string("grower")~="" or m:get_int("cultivated")==1
        local nearby=c.find_nodes_in_area(vector.offset(p,-3,-2,-3),vector.offset(p,3,2,3),{R.young,R.middle,R.mature})
        if not R.can_spread(generation,#nearby,cultivated) then return end
        local offsets={{1,0},{-1,0},{0,1},{0,-1},{2,0},{-2,0},{0,2},{0,-2}}
        local start=math.random(#offsets)
        for i=0,#offsets-1 do
            local d=offsets[(start+i-1)%#offsets+1]
            for _,dy in ipairs({0,1,-1}) do
                local q=vector.offset(p,d[1],dy,d[2])
                if placeable(q,"") then
                    c.set_node(q,{name=R.young})
                    c.get_meta(q):set_int("spread_generation",generation+1)
                    return
                end
            end
        end
    end})
-- Physical access points share the persistent village reserve. No duplicate
-- inventory is stored in the nodes and players cannot manufacture stock.
c.register_node(R.depot,{
    description="Depósito espiritual de alimentos",
    tiles={"mcl_crimson_warped_hyphae.png^[multiply:#79AFFF","mcl_crimson_warped_hyphae.png","mcl_nether_glowstone.png^[multiply:#79AFFF"},
    groups={handy=1,axey=1,not_in_creative_inventory=1},_mcl_hardness=1,
    drop="",light_source=2,
    on_rightclick=function(p,n,player,stack)
        if not player or not player:is_player() then return stack end
        local actor=player:get_player_name()
        local key=c.get_meta(p):get_string("food_key")
        if key~="" then
            local active=villages[key]
            if active and active.pending then
                c.chat_send_player(actor,"A aldeia ainda está recuperando seu estoque. Tente novamente em instantes.")
                return stack
            end
            local stock=storage:get_int(key)
            -- A player can rescue a depleted village by donating one real mushroom.
            if stack and stack:get_name()==R.food and stock<R.capacity
                and not c.is_protected(p,actor) and not c.is_creative_enabled(actor) then
                stack:take_item(1)
                stock=R.add(stock,1);storage:set_int(key,stock);record(key,"donated",1)
                c.chat_send_player(actor,"Você doou um cogumelo à aldeia.")
            end
            c.chat_send_player(actor,"Reserva da aldeia: "..stock.."/"..R.capacity.." cogumelos.")
            local s=statistics(key)
            c.chat_send_player(actor,"Histórico: "..s.delivered.." entregues, "..s.abstract.." produção simulada, "
                ..s.meals.." refeições da reserva, "..s.carried_meals.." refeições da colheita, "
                ..s.missed.." refeições perdidas, "..s.donated.." doados, "..s.sold.." vendidos e "..s.seeds.." replantados da reserva.")
        end
        return stack
    end
})
function F.stock(e)
    reconcile(e)
    return storage:get_int(R.stock_key(e))
end
function F.sellable(e)
    if not reconcile(e) then return 0 end
    return R.sellable(F.stock(e))
end
function F.take(e,n)
    if not reconcile(e) then return false end
    local left=R.take(F.stock(e),n)
    if left==nil then return false end
    storage:set_int(R.stock_key(e),left);return true
end
function F.stats(e)
    reconcile(e)
    return statistics(R.stock_key(e))
end
function F.sell(e,n)
    if F.sellable(e)<n or not F.take(e,n) then return false end
    record(R.stock_key(e),"sold",n);return true
end
local function deposit(e)
    local carried=e.carried_food or 0
    local stock,left=R.deposit(F.stock(e),carried)
    storage:set_int(R.stock_key(e),stock)
    record(R.stock_key(e),"delivered",carried-left)
    e.carried_food=left
end
function F.can_farm(e,profile) return R.can_farm(e,profile) end
-- Use an unused corner of the existing residence, including old saves.
-- Never replace structures, player nodes, or protected land.
local function depot(e)
    if not R.village_center(e) then return nil end
    local key=R.stock_key(e)
    local spots={}
    for _,d in ipairs({{1,0},{0,1},{0,-1},{1,1},{1,-1}}) do
        spots[#spots+1]=vector.offset(e.home,d[1],0,d[2])
    end
    for _,p in ipairs(spots) do
        if node(p)==R.depot and not c.is_protected(p,"")
            and c.get_meta(p):get_string("food_key")==key then
            remember(e.food_village,"depots",p);return p
        end
    end
    for _,p in ipairs(spots) do
        local floor=vector.offset(p,0,-1,0)
        if node(p)=="air" and node(floor)=="mcl_crimson:warped_hyphae_wood"
            and not c.is_protected(p,"") and not c.is_protected(floor,"") then
            c.set_node(p,{name=R.depot})
            c.get_meta(p):set_string("food_key",key)
            remember(e.food_village,"depots",p)
            return p
        end
    end
end
function F.tick(e,dt)
    if not reconcile(e) then return end
    if e.role=="violent" or project_world.mode=="biotec" then return end
    e.meal_clock=(e.meal_clock or 0)+dt
    if e.meal_clock>=R.meal_interval then
        e.meal_clock=e.meal_clock-R.meal_interval
        if F.take(e,1) then
            e.missed_meals=0;record(R.stock_key(e),"meals",1)
        elseif (e.carried_food or 0)>0 then
            e.carried_food=e.carried_food-1;e.missed_meals=0
            record(R.stock_key(e),"carried_meals",1)
        else
            e.missed_meals=math.min(10,(e.missed_meals or 0)+1)
            record(R.stock_key(e),"missed",1)
        end -- Track shortages without imposing damage or death.
    end
end
local function accessible(e,q)
    return soil(q) and not c.is_protected(q,"") and not c.is_protected(vector.offset(q,0,-1,0),"")
        and vector.distance(e.home,q)<=7
end
local function owned_crop(e,q)
    local m=c.get_meta(q);local owner=m:get_string("farm_owner")
    return m:get_string("grower")=="" and (owner=="" or owner==R.stock_key(e))
end
local function ready(e,q)
    return accessible(e,q) and node(q)==R.mature and owned_crop(e,q)
end
local function interaction_point(q)
    -- A solid depot blocks line-of-sight to its own center. Use its
    -- exposed top, while crops retain the original interaction height.
    return vector.offset(q,0,node(q)==R.depot and .65 or .3,0)
end
local function approach(e,p,q,stand,delivery,preferred)
    local best,distance
    local now=c.get_us_time()
    for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
        for _,dy in ipairs({0,1,-1}) do
            local v=vector.offset(q,d[1],dy,d[2])
            local k=poskey(v)
            local blocked
            if delivery then blocked=e.delivery_blocked and e.delivery_blocked[k]
            else blocked=e.farm_approach_blocked and e.farm_approach_blocked[poskey(q).."/"..k] end
            if (not blocked or blocked<=now) and vector.distance(e.home,v)<=8 and stand(v,e.form)
                and c.line_of_sight(vector.offset(v,0,.85,0),interaction_point(q)) then
                local dist=vector.distance(p,v)
                -- Keep the selected valid side until it fails or the task ends.
                if preferred and preferred==k then return v,dist end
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
    local nodes=c.find_nodes_in_area(lo,hi,names)
    local function rank(v)
        if kind=="harvest" then return vector.distance(p,v) end
        local q=vector.offset(v,0,1,0)
        return vector.distance(p,q)+R.plot_penalty(e,q)
    end
    table.sort(nodes,function(a,b)return rank(a)<rank(b) end)
    -- Limit expensive approach/visibility probes, rotating the scan window
    -- so an obstruction in the nearest positions cannot starve the search.
    local count=#nodes
    e.farm_cursors=e.farm_cursors or {}
    local start=count>0 and ((e.farm_cursors[kind] or 0)%count) or 0
    for i=0,math.min(32,count)-1 do
        local v=nodes[(start+i)%count+1]
        local q=kind=="harvest" and v or vector.offset(v,0,1,0)
        if available(e,q) and ((kind=="harvest" and ready(e,q)) or (kind=="plant" and accessible(e,q) and placeable(q,""))) then
            local dest,d=approach(e,p,q,stand)
            local cost=dest and (d+(kind=="plant" and R.plot_penalty(e,q) or 0))
            if cost and (not score or cost<score) then
                best={pos=q,dest=dest,kind=kind};score=cost
            end
        end
    end
    if not best then e.farm_cursors[kind]=start+32 else e.farm_cursors[kind]=0 end
    return best
end
function F.work(e,p,dt,stand,move,stop)
    if not reconcile(e) then return false end
    if project_world.mode=="biotec" or not R.should_farm(e,F.stock(e)) then
        e.farm_help=false;F.pause(e);return false
    end
    if not e.food_worker then e.farm_help=true end
    if (e.carried_food or 0)>0 then
        F.pause(e)
        local stock=F.stock(e)
        if stock>=R.capacity then
            e.delivery_goal=nil;e.delivery_elapsed=0;return false
        end
        local q=depot(e)
        local dest=q and approach(e,p,q,stand,true,e.delivery_goal)
        -- Test-spawned residents have no generated home; their original
        -- home is a delivery point, not a fabricated village structure.
        if not q and not R.village_center(e) and stand(e.home,e.form) then dest=e.home end
        if not dest then
            e.delivery_goal=nil;e.delivery_elapsed=0;return false
        end
        if vector.distance(p,dest)<=.65 and (not q or (vector.distance(p,q)<=2
            and not c.is_protected(q,"") and c.line_of_sight(vector.offset(p,0,.85,0),interaction_point(q)))) then
            stop(e);deposit(e);e.farm_scan=3
            e.delivery_goal=nil;e.delivery_elapsed=0;e.delivery_blocked=nil
        else
            local k=poskey(dest)
            if e.delivery_goal~=k then
                e.delivery_goal=k;e.delivery_elapsed=0
            end
            e.delivery_elapsed=(e.delivery_elapsed or 0)+dt
            if q and e.delivery_elapsed>=R.delivery_timeout then
                local now=c.get_us_time()
                e.delivery_blocked=e.delivery_blocked or {}
                for old,until_time in pairs(e.delivery_blocked) do
                    if until_time<=now then e.delivery_blocked[old]=nil end
                end
                e.delivery_blocked[k]=now+R.blocked_retry*1000000
                e.delivery_goal=nil;e.delivery_elapsed=0;e.route_clock=0
                stop(e);return false
            end
            move(e,p,dest,1.45,dt)
        end
        return true
    end
    if F.stock(e)>R.capacity-R.yield then F.pause(e);return false end
    -- Do not harvest for a village without a usable physical drop-off.
    if R.village_center(e) and not depot(e) then F.pause(e);return false end
    e.farm_scan=math.max(0,(e.farm_scan or 0)-dt)
    if e.farm_task then
        local t=e.farm_task;t.ttl=t.ttl-dt
        if not available(e,t.pos) or (t.kind=="harvest" and not ready(e,t.pos))
            or (t.kind=="plant" and (not R.seed_source(e.spores,F.stock(e)) or not placeable(t.pos,""))) then
            F.pause(e);e.farm_scan=0
        elseif t.ttl<=0 or not stand(t.dest,e.form)
            or not c.line_of_sight(vector.offset(t.dest,0,.85,0),interaction_point(t.pos)) then
            -- One obstructed approach does not make the whole crop unusable.
            -- Release the claim and let other workers compete normally.
            avoid(e,t.pos,t.dest)
            local alternative=approach(e,p,t.pos,stand)
            if not alternative then avoid(e,t.pos) end
            F.pause(e);e.farm_scan=0;e.route=nil;e.route_clock=0
            e.nav_progress=nil;e.nav_stuck=0
            -- No harvest or new claim on the same failed movement tick.
            stop(e);return false
        else claim(e,t) end
    end
    if not e.farm_task and e.farm_scan<=0 then
        e.farm_scan=5
        local task=choose(e,p,stand,"harvest")
        if not task and R.seed_source(e.spores,F.stock(e)) then
            -- Do not consume reserve food while existing crops can regrow.
            local crops=c.find_nodes_in_area(vector.offset(e.home,-7,-3,-7),
                vector.offset(e.home,7,3,7),{R.young,R.middle,R.mature})
            local viable=0
            for _,q in ipairs(crops) do
                if accessible(e,q) and owned_crop(e,q) then viable=viable+1 end
            end
            if viable<R.plot_target and (e.spores>0 or viable==0) then task=choose(e,p,stand,"plant") end
        end
        if task then task.ttl=15;e.farm_task=task;e.route_clock=0;claim(e,task) end
    end
    local t=e.farm_task
    if not t then return false end
    if stand(t.dest,e.form) and vector.distance(p,t.dest)<=.65 and vector.distance(p,t.pos)<=2
        and c.line_of_sight(vector.offset(p,0,.5,0),vector.offset(t.pos,0,.3,0)) then
        stop(e)
        if t.kind=="harvest" and ready(e,t.pos) then
            -- Leave the mycelium alive; the crop regrows without item creation by fiat.
            c.swap_node(t.pos,{name=R.young});e.carried_food=R.yield
            c.get_meta(t.pos):set_string("farm_last_key",R.stock_key(e))
            remember(e.food_village,"crops",t.pos)
            e.spores=math.min(R.seed_capacity,e.spores+1)
        elseif t.kind=="plant" and placeable(t.pos,"") then
            local source=R.seed_source(e.spores,F.stock(e))
            if source=="spore" or (source=="stock" and F.take(e,1)) then
                if source=="spore" then e.spores=e.spores-1
                else record(R.stock_key(e),"seeds",1) end
                c.set_node(t.pos,{name=R.young})
                local m=c.get_meta(t.pos);m:set_int("cultivated",1);m:set_string("farm_owner",R.stock_key(e))
                -- A planted crop is recorded only after its first real harvest,
                -- so abstract work cannot exploit an unproven path to it.
            end
        end
        F.pause(e);e.farm_scan=3
    else move(e,p,t.dest,1.45,dt) end
    return true
end
return F
