-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Dedicated single-player world browser. Keep native world storage and dialogs.
local labels={survival="Sobrevivência",solitary="Ilha Solitária",oneblock="Bloco Único",biotec="BioTec",creative="Criativo"}
local function settings_for(world)
    local conf=Settings(world.path..DIR_DELIM.."project_world.conf")
    local mode=conf:get("mode")
    local creative=conf:get_bool("creative",mode=="creative")
    if mode=="creative" then mode="survival" end
    return mode,conf:get_bool("hardcore",false),creative
end
local function current()
    local list=menudata.worldlist:get_list()
    local raw=tonumber(core.settings:get("mainmenu_last_selected_world"))
    local index=menudata.worldlist:get_current_index(raw) or 0
    if index<1 or index>#list then index=#list>0 and 1 or 0 end
    return list,index,list[index]
end
local function select(index)
    local list=menudata.worldlist:get_list()
    if index and index>=1 and index<=#list then
        core.settings:set("mainmenu_last_selected_world",tostring(menudata.worldlist:get_raw_index(index)))
    end
end
local function open(parent,dlg)
    dlg:set_parent(parent)
    parent:hide()
    dlg:show()
    return true
end
local function formspec()
    local list,index,world=current()
    local esc=core.formspec_escape
    local rows={}
    for i,w in ipairs(list) do
        local mode,hard,creative=settings_for(w)
        rows[#rows+1]=esc((i==index and "[X] " or "[ ] ")..w.name.."  |  "..(labels[mode] or "Mundo antigo")..(creative and " • Criativo" or "")..(hard and " • Hardcore" or ""))
    end
    local f={
        "box[0.2,0.2;15.6,8.6;#101820F5]",
        "style_type[label;textcolor=#E8EDF2]",
        "style_type[button;bgcolor=#293845;textcolor=#FFFFFF;border=false]",
        "style[world_title;font=bold;font_size=*1.4]",
        "label[0.7,0.63;SEUS MUNDOS]",
        "label[0.7,1.2;Escolha um mundo salvo ou comece uma nova partida.]",
        "box[0.7,1.63;14.6,0.035;#B88B43]",
        "style[project_world_new;bgcolor=#A76D17;font=bold]",
        "button[10.9,0.55;4.4,0.82;project_world_new;+ Criar mundo]",
        "box[0.7,1.96;9.4,5.2;#1C2935]",
        "box[10.35,1.96;4.95,5.2;#1C2935]",
        "label[10.7,2.32;MUNDO SELECIONADO]",
        "button[0.7,7.75;3.4,0.78;project_world_back;Voltar]",
    }
    if world then
        local mode,hard,creative=settings_for(world)
        f[#f+1]="textlist[0.9,2.15;9.0,4.8;project_world_list;"..table.concat(rows,",")..";"..index..";false]"
        f[#f+1]="textarea[10.7,2.7;4.25,1.35;;;"..esc(world.name).."]"
        f[#f+1]="label[10.7,4.15;"..esc(labels[mode] or "Mundo antigo").."]"
        f[#f+1]="label[10.7,4.5;"..(creative and "Criativo: ativado" or "Criativo: desativado").."]"
        f[#f+1]="label[10.7,5.05;"..(hard and "Hardcore: ativado" or "Hardcore: desativado").."]"
        f[#f+1]="style[project_world_play;bgcolor=#A76D17;font=bold]button[10.7,5.75;4.25,0.95;project_world_play;Jogar]"
        f[#f+1]="style[project_world_delete;bgcolor=#553238]button[12.0,7.75;3.3,0.78;project_world_delete;Excluir mundo]"
    else
        f[#f+1]="label[1.2,4.0;Nenhum mundo criado.]"
        f[#f+1]="label[1.2,4.6;Use Criar mundo para começar a jogar.]"
        f[#f+1]="label[10.7,3.5;Nenhum mundo selecionado.]"
    end
    return table.concat(f)
end
local function buttons(parent,fields)
    if fields.project_world_back then return parent:set_tab("project_home") end
    if fields.project_world_new then return open(parent,create_create_world_dlg()) end
    local double=false
    if fields.project_world_list then
        local event=core.explode_textlist_event(fields.project_world_list)
        if event.type=="CHG" or event.type=="DCL" then select(event.index) end
        double=event.type=="DCL"
        if not double then return true end
    end
    local _,index,world=current()
    if not world then return false end
    local raw=menudata.worldlist:get_raw_index(index)
    if raw<1 then return false end
    if fields.project_world_delete then return open(parent,create_delete_world_dlg(world.name,raw)) end
    if fields.project_world_play or double then
        local mode,hard,creative=settings_for(world)
        if labels[mode] then
            core.settings:set_bool("creative_mode",creative)
            core.settings:set_bool("enable_damage",not creative or hard)
        else
            menu_worldmt_legacy(index)
        end
        core.settings:set_bool("enable_server",false)
        core.settings:set("menu_last_game",world.gameid)
        select(index)
        gamedata.selected_world=raw
        gamedata.mode="singleplayer"
        core.start()
        return true
    end
    return false
end
return {
    name="local",caption="Mundos",cbf_formspec=formspec,cbf_button_handler=buttons,
    on_change=function(event)
        if event=="ENTER" then
            local game=pkgmgr.find_by_gameid("voxelibre")
            if game then
                core.settings:set("menu_last_game",game.id)
                menudata.worldlist:set_filtercriteria(game.id)
            else
                menudata.worldlist:set_filtercriteria(nil)
            end
            menudata.worldlist:refresh()
            local bar=ui.find_by_name("game_button_bar")
            if bar then bar:delete() end
            mm_game_theme.set_engine(true)
            for _,id in ipairs({"header","footer","overlay","background"}) do mm_game_theme.clear_single(id) end
            core.set_clouds(false)
            core.set_sky_color("#101820")
        elseif event=="LEAVE" then
            menudata.worldlist:set_filtercriteria(nil)
        end
    end,
}
