-- SPDX-License-Identifier: GPL-3.0-or-later
local M={}
M.detection=36
M.retaliation_range=48
M.retaliation_seconds=30
M.attack_range=4
M.attack_delay=2
M.damage=6
function M.can_target(mode,creative,provoked,distance)
    if creative or distance<0 then return false end
    if mode=="biotec" then return distance<=M.detection end
    return provoked and distance<=M.retaliation_range or false
end
function M.attack_ready(distance,elapsed,visible)
    return visible and distance<=M.attack_range and elapsed>=M.attack_delay
end
return M
