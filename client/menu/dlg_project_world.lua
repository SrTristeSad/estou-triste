-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Custom world creation dialog for our packaged game only.
local modes={"survival","solitary","oneblock","biotec","creative"}
local descriptions={
    "Explore ilhas distantes e desenvolva sua base.",
    "Uma ilha natural e nenhum outro terreno.",
    "Um bloco regenerável em um mundo vazio.",
    "Toda vida será hostil. Sem domesticação (IA em desenvolvimento).",
    "Construa com recursos ilimitados.",
}
local function form(data)
    return "formspec_version[6]size[12,7.2]"..
        "label[0.5,0.4;Criar mundo]"..
        "field[0.5,1.05;11,0.8;worldname;Nome;"..core.formspec_escape(data.name).."]"..
        "field[0.5,2.2;11,0.8;seed;Semente (opcional);"..core.formspec_escape(data.seed).."]"..
        "label[0.5,3.2;Modo de jogo]"..
        "dropdown[0.5,3.6;11,0.8;mode;Sobrevivência,Ilha Solitária,Bloco Único,BioTec,Criativo;"..data.mode..";true]"..
        "label[0.5,4.65;"..core.formspec_escape(descriptions[data.mode]).."]"..
        "checkbox[0.5,5.3;hardcore;Hardcore - morte permanente;"..tostring(data.hardcore).."]"..
        "button[0.5,6.15;5.2,0.75;cancel;Cancelar]"..
        "style[create;bgcolor=#A76D17]"..
        "button[6.3,6.15;5.2,0.75;create;Criar]"
end
local function buttons(this,fields)
    local d=this.data
    d.name=fields.worldname or d.name
    d.seed=fields.seed or d.seed
    local index=tonumber(fields.mode)
    if index and modes[index] then d.mode=index end
    if fields.hardcore then d.hardcore=fields.hardcore=="true" end
    if fields.cancel then this:delete(); return true end
    if fields.create then
        local name=d.name:match("^%s*(.-)%s*$")
        if name=="" then name="Mundo "..tostring(os.time()) end
        if menudata.worldlist:uid_exists_raw(name) then
            gamedata.errormessage="Já existe um mundo com esse nome."
            return true
        end
        local game=pkgmgr.find_by_gameid("voxelibre")
        if not game then gamedata.errormessage="Jogo não instalado."; return true end
        local err=core.create_world(name,game.id,{fixed_map_seed=d.seed,mg_name="singlenode",mg_flags="nocaves,nodungeons,nodecorations,noores"})
        if err then gamedata.errormessage=err; return true end
        local world
        for _,w in ipairs(core.get_worlds()) do
            if w.name==name and w.gameid==game.id then world=w; break end
        end
        if not world then gamedata.errormessage="Mundo criado, mas caminho não encontrado."; return true end
        local conf=Settings(world.path..DIR_DELIM.."project_world.conf")
        conf:set("mode",modes[d.mode])
        conf:set_bool("hardcore",d.hardcore)
        if not conf:write() then gamedata.errormessage="Não foi possível gravar regras do mundo."; return true end
        local mt=Settings(world.path..DIR_DELIM.."world.mt")
        mt:set_bool("creative_mode",modes[d.mode]=="creative")
        mt:set_bool("enable_damage",modes[d.mode]~="creative" or d.hardcore)
        if not mt:write() then gamedata.errormessage="Não foi possível gravar world.mt."; return true end
        core.settings:set("menu_last_game",game.id)
        menudata.worldlist:set_filtercriteria(game.id)
        menudata.worldlist:refresh()
        core.settings:set("mainmenu_last_selected_world",menudata.worldlist:raw_index_by_uid(name))
        this:delete()
        return true
    end
    return fields.mode~=nil or fields.hardcore~=nil
end
local original=create_create_world_dlg
function create_create_world_dlg()
    if core.settings:get("menu_last_game")~="voxelibre" then return original() end
    local dlg=dialog_create("sp_create_world",form,buttons,nil)
    dlg.data={name="",seed="",mode=1,hardcore=false}
    return dlg
end
