-- SPDX-License-Identifier: GPL-3.0-or-later
local R={hp=24,notice=5,leave=8,leash=8,interval=.25}
function R.distance(a,b)
    local x,y,z=b.x-a.x,b.y-a.y,b.z-a.z
    return math.sqrt(x*x+y*y+z*z)
end
function R.form(current,near,threat,room,hostile)
    if hostile or threat or not near or near>R.leave then return "fox" end
    if current=="human" then return "human" end
    if near<=R.notice and room then return "human" end
    return "fox"
end
function R.allowed(mode) return mode~="oneblock" and mode~="solitary" end
function R.identity(pos)
    return "fox:"..pos.x..":"..pos.y..":"..pos.z
end
return R
