-- SPDX-License-Identifier: GPL-3.0-or-later
local M={actions_per_oil=8}
function M.adjacent(a,b)
    if not a or not b then return false end
    local dx,dy,dz=math.abs(a.x-b.x),math.abs(a.y-b.y),math.abs(a.z-b.z)
    return dx+dy+dz==1
end
function M.fuel(credit,available)
    if type(credit)~="number" or credit<0 or credit>=M.actions_per_oil or credit~=math.floor(credit) then return nil,0 end
    if credit>0 then return credit-1,0 end
    if available then return M.actions_per_oil-1,1 end
    return nil,0
end
function M.work(tool,nodegroup,credit,has_oil,has_room)
    if type(tool)~="table" or type(tool.uses)~="number" or tool.uses<1 or tool.uses>65535 or tool.uses~=math.floor(tool.uses) or type(tool.level)~="number" or type(nodegroup)~="number" or nodegroup<1 or tool.level<nodegroup then return nil,"tool" end
    if not has_room then return nil,"full" end
    local next_credit,consume=M.fuel(credit,has_oil)
    if next_credit==nil then return nil,"fuel" end
    return {credit=next_credit,consume=consume,uses=tool.uses}
end
return M
