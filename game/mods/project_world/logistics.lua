-- SPDX-License-Identifier: GPL-3.0-or-later
local M={}
function M.transfer(source,used,capacity,rate)
    for _,n in ipairs({source,used,capacity,rate}) do
        assert(type(n)=="number" and n>=0 and n==math.floor(n))
    end
    assert(used<=capacity)
    return math.min(source,capacity-used,rate)
end
-- Breadth-first traversal bounded by pipe count; loops cannot create work.
-- expand returns neighboring locations; classify: pipe, sink or nil.
function M.route(start,identify,expand,classify,limit)
    local queue={start}
    local seen={[identify(start)]=true}
    local head=1
    while head<=#queue and head<=limit do
        local pos=queue[head]
        head=head+1
        local kind=classify(pos)
        if kind=="sink" then return pos end
        if kind=="pipe" then
            for _,nextpos in ipairs(expand(pos)) do
                local k=identify(nextpos)
                if not seen[k] and #queue<limit then
                    seen[k]=true
                    queue[#queue+1]=nextpos
                end
            end
        end
    end
end
return M
