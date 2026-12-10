-- SPDX-License-Identifier: LGPL-2.1-or-later
local modes={
    {id="survival",title="Sobrevivência",desc="Ilhas próximas e distantes para explorar."},
    {id="solitary",title="Ilha Solitária",desc="Uma única ilha natural, sem outras ilhas."},
    {id="oneblock",title="Bloco Único",desc="Comece em um bloco que fornece recursos."},
    {id="biotec",title="BioTec",desc="Vida hostil e tecnologia. IA em desenvolvimento."},
}
local function form(d)
    local esc=core.formspec_escape
    local f={"formspec_version[6]size[13.8,10.8,true]bgcolor[#101820;true]",
        "box[0.2,0.2;13.4,10.4;#18232EF5]",
        "style_type[label;textcolor=#F3F4F6]",
        "style_type[button;bgcolor=#2C3946;textcolor=#FFFFFF;border=false]",
        "label[0.65,0.52;CRIAR NOVO MUNDO]",
        "field[0.65,1.32;12.5,0.76;worldname;Nome do mundo;"..esc(d.name).."]",
        "field_close_on_enter[worldname;false]",
        "label[0.65,2.35;Escolha o modo de jogo]"}
    for i,m in ipairs(modes) do
        local y=2.72+(i-1)*0.87
        local button="pick_"..i
        local selected=d.mode==i
        if selected then
            f[#f+1]="box[0.55,"..(y-0.06)..";12.7,0.84;#A76D17]"
            f[#f+1]="box[0.62,"..y..";12.56,0.72;#39402F]"
        end
        f[#f+1]="style["..button..";bgcolor="..(selected and "#A76D17" or "#2C3946")..";font=bold]"
        local title=(selected and "[X] " or "[ ] ")..m.title
        f[#f+1]="button[0.75,"..y..";4.2,0.72;"..button..";"..esc(title).."]"
        f[#f+1]="label[5.2,"..(y+0.36)..";"..esc(m.desc).."]"
    end
    f[#f+1]="box[0.65,6.25;12.5,0.035;#435364]"
    f[#f+1]="checkbox[0.65,6.65;creative;Criativo - recursos ilimitados;"..tostring(d.creative).."]"
    f[#f+1]="checkbox[0.65,7.48;hardcore;Hardcore - morte permanente;"..tostring(d.hardcore).."]"
    f[#f+1]="button[9.0,7.2;4.15,0.68;advanced;"..(d.advanced and "Ocultar opções" or "Opções avançadas").."]"
    if d.advanced then
        f[#f+1]="field[0.65,8.35;12.5,0.67;seed;Semente (vazio = aleatória);"..esc(d.seed).."]field_close_on_enter[seed;false]"
    end
    f[#f+1]="box[0.65,8.93;12.5,0.63;#39402F]"
    f[#f+1]="label[0.9,9.25;"..esc("Modo selecionado: "..modes[d.mode].title..(d.creative and " | Criativo" or "")..(d.hardcore and " | Hardcore ativado" or " | Hardcore desativado")).."]"
    if d.error then f[#f+1]="label[0.65,9.74;"..esc(d.error).."]" end
    f[#f+1]="button[0.65,10.02;4.0,0.65;cancel;Voltar]"
    f[#f+1]="style[create;bgcolor=#A76D17;font=bold]button[6.15,10.02;7.0,0.65;create;"..esc("Criar: "..modes[d.mode].title).."]"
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
    if fields.advanced then d.advanced=not d.advanced; return true end
    if fields.cancel then this:delete(); return true end
    if not fields.create then return fields.hardcore~=nil or fields.creative~=nil end
    local name=d.name:match("^%s*(.-)%s*$")
    if name=="" then name="Mundo "..tostring(os.time()) end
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
    conf:set("generation_version","5")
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
    core.settings:set("mainmenu_last_selected_world",menudata.worldlist:raw_index_by_uid(name))
    this:delete()
    return true
end
local original=create_create_world_dlg
function create_create_world_dlg()
    -- Packaged game is the default even if menu_last_game has not been set.
    if not pkgmgr.find_by_gameid("voxelibre") then return original() end
    local dlg=dialog_create("sp_create_world",form,buttons,nil)
    dlg.data={name="Meu mundo",seed="",mode=1,hardcore=false,creative=false,advanced=false}
    return dlg
end
