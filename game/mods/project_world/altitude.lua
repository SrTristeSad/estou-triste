-- SPDX-License-Identifier: GPL-3.0-or-later
local M={infernal_max=120,sky_min=750}
local function clamp(n) return math.max(0,math.min(1,n)) end
function M.infernal(y) return y<=M.infernal_max end
function M.atmosphere(y)
    if y<220 then return "infernal",clamp((220-y)/145) end
    if y>M.sky_min then return "cosmica",clamp((y-M.sky_min)/250) end
    return "normal",0
end
function M.fog_distance(region,t)
    if region=="infernal" then return math.floor(180-144*t+0.5) end
    if region=="cosmica" then return math.floor(180-84*t+0.5) end
    return -1
end
return M
