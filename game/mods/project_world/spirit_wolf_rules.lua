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
function M.record(self,now)
    return {id=self.spirit_id,owner=self.owner or "",home=self.home,stay=self.stay==true,feed=self.feed or 0,feeder=self.feeder or "",due=now+M.return_seconds}
end
return M
