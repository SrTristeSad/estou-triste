-- SPDX-License-Identifier: GPL-3.0-or-later
-- Only long uninterrupted free falls; never remove source nodes or lake beds.
local R={limit=20,landing=5,flow="mcl_core:water_flowing",sink="project_world:waterfall_end"}
local function offset(p,x,y,z) return {x=p.x+x,y=p.y+y,z=p.z+z} end
function R.cut(p,inspect)
    local n=inspect(p)
    if not n or (n.name~=R.flow and n.name~=R.sink) then return false end
    -- Cheap rejection for ordinary streams.
    local top=inspect(offset(p,0,R.limit,0))
    if not top then return nil end
    if top.name~=R.flow then return false end
    for dy=1,R.limit-1 do
        local q=inspect(offset(p,0,dy,0))
        if not q then return nil end
        if q.name~=R.flow then return false end
    end
    -- A long waterfall reaching a nearby bank/solid landing is allowed.
    for dy=1,R.landing do
        local q=inspect(offset(p,0,-dy,0))
        if not q then return nil end
        if q.solid or q.source then return false end
    end
    for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
        for dy=-1,1 do
            local q=inspect(offset(p,d[1],dy,d[2]))
            if not q then return nil end
            if q.solid or q.source then return false end
        end
    end
    return true
end
return R
