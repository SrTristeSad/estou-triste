-- SPDX-License-Identifier: LGPL-2.1-or-later
local modes={
    {id="survival",title="Sobrevivência",desc="Ilhas próximas e distantes para explorar."},
    {id="solitary",title="Ilha Solitária",desc="Uma única ilha natural, sem outras ilhas."},
    {id="oneblock",title="Bloco Único",desc="Comece em um bloco que fornece recursos."},
    {id="biotec",title="BioTec",desc="Vida hostil e tecnologia. IA em desenvolvimento."},
}
local function form(d)
    local esc=core.formspec_escape
    local f={"formspec_version[6]size[12.8,9.5,true]bgcolor[#202522;true]",
        "style_type[label;textcolor=#F3F4F6]",
        "style_type[button;bgcolor=#3D4640;textcolor=#FFFFFF;border=false]",
        "label[0.55,0.45;CRIAR NOVO MUNDO]",
        "field[0.55,1.25;11.7,0.75;worldname;Nome do mundo;"..esc(d.name).."]",
        "field_close_on_enter[worldname;false]",
        "label[0.55,2.4;Tipo de mundo]"}
    for i,m in ipairs(modes) do
        local y=2.75+(i-1)*0.82
        local button="pick_"..i
        local selected=d.mode==i
        f[#f+1]="style["..button..";bgcolor="..(selected and "#527E43" or "#3D4640").."]"
        f[#f+1]="button[0.55,"..y..";3.9,0.7;"..button..";"..esc((selected and "[X] " or "[ ] ")..m.title).."]"
        f[#f+1]="label[4.7,"..(y+0.35)..";"..esc(m.desc).."]"
    end
    f[#f+1]="box[0.55,6.12;11.7,0.025;#68746B]"
    f[#f+1]="checkbox[0.55,6.5;creative;Criativo;"..tostring(d.creative).."]"
    f[#f+1]="checkbox[4.6,6.5;hardcore;Hardcore;"..tostring(d.hardcore).."]"
    f[#f+1]="field[0.55,7.28;11.7,0.65;seed;Semente (opcional);"..esc(d.seed).."]field_close_on_enter[seed;false]"
    f[#f+1]="label[0.55,8.12;"..esc(d.error or "O mundo será aberto automaticamente após a criação.").."]"
    f[#f+1]="button[0.55,8.55;3.6,0.75;cancel;Voltar]"
    f[#f+1]="style[create;bgcolor=#527E43;font=bold]button[6.4,8.55;5.85,0.75;create;Criar e jogar]"
    return table.concat(f)
end
local function buttons(this,fields)
    local d=this.data
    d.name=fields.worldname or d.name
    d.seed=fields.seed or d.seed
    if fields.creative then d.creative=fields.creative=="true" end
    if fields.hardcore then d.hardcore=fields.hardcore=="true" end
    for i in ipairs(modes) do
        if fields["pick_"..i] then d.mode=i; d.error=nil; return true end
    end
    if fields.cancel then this:delete(); return true end
    local enter=fields.key_enter and (fields.key_enter_field=="worldname" or fields.key_enter_field=="seed")
    if not fields.create and not enter then return fields.hardcore~=nil or fields.creative~=nil end
    local name=d.name:match("^%s*(.-)%s*$")
    if name=="" then name="Mundo "..tostring(os.time()) end
    -- Refresh before checking duplicates, including worlds created outside this screen.
    menudata.worldlist:refresh()
    if menudata.worldlist:uid_exists_raw(name) then d.error="Já existe um mundo com esse nome."; return true end
    local game=pkgmgr.find_by_gameid("voxelibre")
    if not game then d.error="Jogo não instalado."; return true end
    local err=core.create_world(name,game.id,{fixed_map_seed=d.seed,mg_name="singlenode",mg_flags="nocaves,nodungeons,nodecorations,noores"})
    if err then d.error=tostring(err); return true end
    local world
    for _,w in ipairs(core.get_worlds()) do
        if w.name==name and w.gameid==game.id then world=w; break end
    end
    if not world then d.error="Mundo criado, mas caminho não encontrado."; return true end
    local conf=Settings(world.path..DIR_DELIM.."project_world.conf")
    conf:set("mode",modes[d.mode].id)
    conf:set_bool("hardcore",d.hardcore)
    conf:set_bool("creative",d.creative)
    conf:set("generation_version","8")
    local mt=Settings(world.path..DIR_DELIM.."world.mt")
    mt:set_bool("creative_mode",d.creative)
    mt:set_bool("enable_damage",not d.creative or d.hardcore)
    if not mt:write() or not conf:write() then
        d.error="Falha ao gravar as regras do mundo. Verifique permissões."
        return true
    end
    core.settings:set("menu_last_game",game.id)
    menudata.worldlist:set_filtercriteria(game.id)
    menudata.worldlist:refresh()
    local raw
    for i,w in ipairs(menudata.worldlist:get_raw_list()) do
        if w.path==world.path and w.gameid==game.id then raw=i;break end
    end
    if not raw then
        d.error="Mundo salvo, mas não encontrado na lista. Volte e selecione-o."
        return true
    end
    core.settings:set("mainmenu_last_selected_world",tostring(raw))
    core.settings:set_bool("creative_mode",d.creative)
    core.settings:set_bool("enable_damage",not d.creative or d.hardcore)
    core.settings:set_bool("enable_server",false)
    gamedata.selected_world=raw
    gamedata.mode="singleplayer"
    gamedata.errormessage=nil
    this:delete()
    core.start()
    return true
end
local original=create_create_world_dlg
function create_create_world_dlg()
    -- Packaged game is the default even if menu_last_game has not been set.
    if not pkgmgr.find_by_gameid("voxelibre") then return original() end
    local dlg=dialog_create("sp_create_world",form,buttons,nil)
    dlg.data={name="Meu mundo",seed="",mode=1,hardcore=false,creative=false}
    return dlg
end
