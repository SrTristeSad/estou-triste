-- SPDX-License-Identifier: GPL-3.0-or-later
-- Conservative bounded tree discovery. The cut node is still present.
local M={}
local dirs={{1,0,0},{-1,0,0},{0,1,0},{0,-1,0},{0,0,1},{0,0,-1}}
local function key(p) return p.x..":"..p.y..":"..p.z end
local function offset(p,d) return {x=p.x+d[1],y=p.y+d[2],z=p.z+d[3]} end
function M.plan(origin,inspect)
    local root=inspect(origin)
    if not root or root.kind~="log" or root.placed or root.protected then return nil end
    local logs={origin}
    local seen={[key(origin)]=true}
    local i=1
    while i<=#logs do
        local p=logs[i]; i=i+1
        for _,d in ipairs(dirs) do
            local q=offset(p,d); local k=key(q)
            if not seen[k] and q.y>=origin.y then
                local n=inspect(q)
                if not n then return nil end
                if n.kind=="log" then
                    -- Do not cross into a construction, other species, or another rooted trunk.
                    if n.placed or n.protected or n.name~=root.name then return nil end
                    if math.abs(q.x-origin.x)>5 or math.abs(q.z-origin.z)>5 or q.y-origin.y>32 or #logs>=64 then return nil end
                    if q.y==origin.y and (q.x~=origin.x or q.z~=origin.z) then return nil end
                    if q.x~=origin.x or q.z~=origin.z then
                        local below=inspect({x=q.x,y=origin.y-1,z=q.z})
                        if not below or below.kind=="log" then return nil end
                    end
                    seen[k]=true; logs[#logs+1]=q
                end
            end
        end
    end
    if #logs<2 then return nil end
    -- Require foliage near the upper logs. A bare pillar never qualifies.
    local foliage=false
    for _,p in ipairs(logs) do
        for _,d in ipairs(dirs) do
            local n=inspect(offset(p,d))
            if n and n.kind=="leaf" and not n.placed then foliage=true; break end
        end
        if foliage then break end
    end
    if not foliage then return nil end
    table.sort(logs,function(a,b) return a.y>b.y end)
    return logs,seen
end
return M
