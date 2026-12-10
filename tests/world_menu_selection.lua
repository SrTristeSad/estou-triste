-- UI state regression test, without a running graphical client.
core={formspec_escape=function(s) return (s:gsub("%[","\\["):gsub("%]","\\]")) end}
pkgmgr={find_by_gameid=function() return {id="voxelibre"} end}
function create_create_world_dlg() error("Unexpected fallback") end
function dialog_create(name,form,buttons)
    return {form=form,buttons=buttons}
end
dofile("client/menu/dlg_project_world.lua")
local d=create_create_world_dlg()
local names={"Sobrevivência","Ilha Solitária","Bloco Único","BioTec"}
for i,name in ipairs(names) do
    assert(d.buttons(d,{["pick_"..i]=true,worldname="Teste"}))
    local s=d.form(d.data)
    assert(d.data.mode==i and d.data.name=="Teste")
    assert(s:find("Modo selecionado: "..name,1,true))
    assert(s:find("Criar: "..name,1,true))
    for j,other in ipairs(names) do
        local marker=(j==i and "\\[X\\] " or "\\[ \\] ")..other
        assert(s:find(marker,1,true),marker)
    end
end
assert(d.buttons(d,{creative="true"}))
assert(d.buttons(d,{hardcore="true"}))
assert(d.form(d.data):find("BioTec | Criativo | Hardcore ativado",1,true))
assert(d.buttons(d,{advanced=true}))
assert(d.form(d.data):find("Semente",1,true))
assert(d.buttons(d,{advanced=true,seed="42"}))
assert(d.data.seed=="42" and d.data.mode==4 and d.data.creative)
print("World menu: all four world types, explicit selection, hardcore and seed preserved")
