-- UI and launch regression test using the native menu contract.
local worlds,rawlist,values={}, {}, {}
local writes,starts,deleted=0,0,0
local fail_write,fail_create,hide_raw=false,false,false
local function settings(path)
    local data={}
    return {set=function(_,k,v)data[k]=v end,set_bool=function(_,k,v)data[k]=v end,
        write=function()writes=writes+1;values[path]=data;return not fail_write end}
end
Settings=settings
DIR_DELIM="/"
core={formspec_escape=function(s) return (s:gsub("%[","\\["):gsub("%]","\\]")) end,
    settings={set=function(_,k,v)values[k]=v end,set_bool=function(_,k,v)values[k]=v end},
    create_world=function(name,gameid,opts)
        if fail_create then return "Falha de criação" end
        assert(opts.mg_name=="singlenode")
        values.seed=opts.fixed_map_seed
        worlds[#worlds+1]={name=name,gameid=gameid,path="/worlds/"..name}
    end,
    get_worlds=function()return worlds end,
    start=function()
        assert(writes>=2,"started before saving rules")
        assert(gamedata.mode=="singleplayer")
        assert(values.enable_server==false)
        assert(rawlist[gamedata.selected_world].name==values.expected_name)
        starts=starts+1
    end}
pkgmgr={find_by_gameid=function() return {id="voxelibre"} end}
menudata={worldlist={
    refresh=function()rawlist={{name="Outro",gameid="different",path="/other"}};if not hide_raw then for _,w in ipairs(worlds)do rawlist[#rawlist+1]=w end end end,
    uid_exists_raw=function(_,name)for _,w in ipairs(worlds)do if w.name==name then return true end end;return false end,
    set_filtercriteria=function(_,gameid)assert(gameid=="voxelibre")end,
    get_raw_list=function()return rawlist end}}
gamedata={}
function create_create_world_dlg() error("Unexpected fallback") end
function dialog_create(name,form,buttons)
    return {form=form,buttons=buttons,delete=function()deleted=deleted+1 end}
end
dofile("client/menu/dlg_project_world.lua")
local d=create_create_world_dlg()
local names={"Sobrevivência","Ilha Solitária","Bloco Único","BioTec"}
local ids={"survival","solitary","oneblock","biotec"}
for i,name in ipairs(names) do
    assert(d.buttons(d,{["pick_"..i]=true,worldname="Teste"}))
    local s=d.form(d.data)
    assert(d.data.mode==i and d.data.name=="Teste")
    assert(s:find("Criar e jogar",1,true) and s:find("Semente",1,true))
    for j,other in ipairs(names) do
        local marker=(j==i and "\\[X\\] " or "\\[ \\] ")..other
        assert(s:find(marker,1,true),marker)
    end
end
for i=1,4 do
    d=create_create_world_dlg()
    local name="Mundo"..i
    values.expected_name=name
    assert(d.buttons(d,{["pick_"..i]=true,worldname=name,seed="42",creative="true",hardcore="true"}))
    assert(d.buttons(d,{create=true}))
    assert(values["/worlds/"..name.."/project_world.conf"].mode==ids[i])
    assert(values["/worlds/"..name.."/project_world.conf"].generation_version=="9")
    assert(values.creative_mode and values.enable_damage and values.seed=="42")
    assert(tonumber(values.mainmenu_last_selected_world)==i+1)
    assert(starts==i and deleted==i)
end
d=create_create_world_dlg()
assert(d.buttons(d,{create=true,worldname="Mundo1"}))
assert(d.data.error and starts==4)
fail_create=true
assert(d.buttons(d,{create=true,worldname="Falhou"}))
assert(d.data.error and starts==4)
fail_create=false;fail_write=true
assert(d.buttons(d,{create=true,worldname="SemPermissao"}))
assert(d.data.error and starts==4)
fail_write=false;hide_raw=true
assert(d.buttons(d,{create=true,worldname="SemIndice"}))
assert(d.data.error and starts==4)
hide_raw=false
d=create_create_world_dlg();values.expected_name="Enter"
assert(d.buttons(d,{key_enter=true,key_enter_field="worldname",worldname="Enter"}))
assert(starts==5 and not values.creative_mode and values.enable_damage)
d=create_create_world_dlg()
assert(d.buttons(d,{cancel=true}))
assert(starts==5 and deleted==6)
print("World menu: four types, seed and options, immediate launch, exact raw index, errors and cancel passed")
