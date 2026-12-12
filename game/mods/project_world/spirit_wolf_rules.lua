-- SPDX-License-Identifier: GPL-3.0-or-later
local M={return_seconds=30,bones=3,max_hp=20}
function M.can_tame(mode,owner,actor) return mode~="biotec" and actor~="" and (owner=="" or owner==actor) end
function M.damaged(damage) return type(damage)=="number" and damage>0 end
function M.ready(record,now) return type(record)=="table" and type(record.due)=="number" and record.due<=now end
-- Keep the current visible prey if a new one is only slightly closer.
function M.choose_prey(candidates,previous)
    local best,remembered
    for _,v in ipairs(candidates) do
        if not best or v.distance<best.distance then best=v end
        if previous and v.actor==previous then remembered=v end
    end
    if remembered and remembered.distance<=best.distance+2 then return remembered end
    return best
end
function M.cell(p)
    return {x=math.floor(p.x+.5),y=math.floor(p.y+.55),z=math.floor(p.z+.5)}
end
function M.same_cell(a,b) return a and b and a.x==b.x and a.y==b.y and a.z==b.z end
function M.grounded(p,q) return math.abs(p.y-(q.y-.5))<.32 end
function M.reached(p,q)
    local dx,dz=p.x-q.x,p.z-q.z
    return dx*dx+dz*dz<=.30*.30 and M.grounded(p,q)
end
function M.safe_route(route,goal,stand)
    if not route or #route<2 or not M.same_cell(route[#route],goal) then return false end
    for i=2,#route do
        local a,b=route[i-1],route[i]
        if math.abs(a.x-b.x)>1 or math.abs(a.y-b.y)>1 or math.abs(a.z-b.z)>1 or not stand(b) then return false end
    end
    return true
end
function M.record(self,now)
    return {id=self.spirit_id,owner=self.owner or "",home=self.home,stay=self.stay==true,feed=self.feed or 0,feeder=self.feeder or "",due=now+M.return_seconds}
end
return M
