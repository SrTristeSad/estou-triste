-- SPDX-License-Identifier: GPL-3.0-or-later
-- Add one final filter to the existing weather pipeline; never fight the
-- normal day/night cycle or override the underwater sky.
local A=...
local c=core
local sky=mcl_weather.skycolor
local channels={"day_sky","day_horizon","dawn_sky","dawn_horizon","night_sky","night_horizon","indoors","fog_sun_tint","fog_moon_tint"}
local fallback={day_sky="#7BA4FF",day_horizon="#C0D8FF",dawn_sky="#7BA4FF",dawn_horizon="#C0D8FF",night_sky="#000000",night_horizon="#4A6790",indoors="#C0D8FF"}
local function mix(a,b,t)
    local x=c.colorspec_to_table(a) or {r=123,g=164,b=255}
    local y=c.colorspec_to_table(b) or {r=0,g=0,b=0}
    return {r=math.floor(x.r+(y.r-x.r)*t+0.5),g=math.floor(x.g+(y.g-x.g)*t+0.5),b=math.floor(x.b+(y.b-x.b)*t+0.5),a=255}
end
table.insert(sky.filters,function(player,data)
    local p=player:get_pos()
    if not p then return end
    local region,t=A.atmosphere(p.y)
    local info=mcl_playerinfo[player:get_player_name()]
    if t<=0 or (info and info.node_head and c.get_item_group(info.node_head,"water")>0) then
        if data.sky then data.sky.fog={fog_distance=-1,fog_start=-1,fog_color="#00000000"} end
        return
    end
    local tint=region=="infernal" and "#321419" or "#1D142E"
    local horizon=region=="infernal" and "#54242A" or "#453254"
    local sc=data.sky and data.sky.sky_color or {}
    local colors={}
    for _,k in ipairs(channels) do
        local original=sc[k] or fallback[k] or "#C0D8FF"
        colors[k]=mix(original,k:find("horizon",1,true) and horizon or tint,t)
    end
    colors.fog_tint_type="custom"
    data.sky={type="regular",sky_color=colors,clouds=t<0.5,
        fog={fog_distance=A.fog_distance(region,t),fog_start=0.75-0.52*t,
            fog_color=mix(sc.day_horizon or fallback.day_horizon,horizon,t)}}
    if t>=0.65 then
        data.sun={visible=false,sunrise_visible=false}
        data.moon={visible=false}
        data.stars={visible=region=="cosmica"}
    end
    local natural=data.day_night_ratio
    if natural==nil then natural=0.25+0.75*(1-math.abs(c.get_timeofday()-0.5)*2) end
    -- Keep terrain legible in the reddish fog; preserve stronger native effects.
    local dark=region=="infernal" and 0.55 or 0.68
    if data.day_night_ratio then dark=math.max(dark,data.day_night_ratio) end
    data.day_night_ratio=natural*(1-t)+dark*t
end)
local elapsed=0
c.register_globalstep(function(dt)
    elapsed=elapsed+dt
    if elapsed<0.5 then return end
    elapsed=0
    for _,p in ipairs(c.get_connected_players()) do
        sky.update_player_sky_color(p)
    end
end)
