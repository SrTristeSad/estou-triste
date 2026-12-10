-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Main screen: native client; no external launcher.
local function formspec()
    return table.concat({
        "box[0,0;5.1,8.9;#101820E8]",
        "style_type[label;textcolor=#FFFFFF]",
        "style[project_title;font=bold;font_size=*1.65]",
        "label[0.45,0.65;Base3D]",
        "label[0.45,1.15;Mundo em ilhas]",
        "box[0.45,1.65;4.2,0.035;#B88B43]",
        "style_type[button;bgcolor=#29343E;textcolor=#FFFFFF;border=false]",
        "style[project_play;bgcolor=#A76D17;textcolor=#FFFFFF;font=bold]",
        "button[0.45,2.05;4.2,0.85;project_play;Jogar]",
        "button[0.45,3.05;4.2,0.72;project_worlds;Mundos]",
        "button[0.45,3.9;4.2,0.72;project_online;Multijogador]",
        "button[0.45,4.75;4.2,0.72;project_settings;Configurações]",
        "button[0.45,5.6;4.2,0.72;project_content;Complementos]",
        "button[0.45,6.45;4.2,0.72;project_credits;Créditos]",
        "button[0.45,7.65;4.2,0.72;project_exit;Sair]",
        "style_type[label;textcolor=#E7E7E7]",
        "label[11.5,8.35;Protótipo PC | 0.1.0]"
    })
end

local function buttons(tabview, fields)
    if fields.project_play or fields.project_worlds then
        return tabview:set_tab("local")
    elseif fields.project_online then
        return tabview:set_tab("online")
    elseif fields.project_content then
        return tabview:set_tab("content")
    elseif fields.project_credits then
        return tabview:set_tab("about")
    elseif fields.project_settings then
        local dlg = create_settings_dlg()
        dlg:set_parent(tabview)
        tabview:hide()
        dlg:show()
        return true
    elseif fields.project_exit then
        local dlg = create_exit_dialog()
        dlg:set_parent(tabview)
        tabview:hide()
        dlg:show()
        return true
    end
    return false
end

return {
    name = "project_home",
    caption = "Início",
    cbf_formspec = formspec,
    cbf_button_handler = buttons,
    on_change = function(event)
        if event == "ENTER" then
            mm_game_theme.set_engine(true)
            -- Prefer a project background. Fall back to the installed game's
            -- scenery until an original background image is supplied.
            local custom = core.get_mainmenu_path() .. DIR_DELIM .. "project_background.png"
            local game = pkgmgr.find_by_gameid("voxelibre")
            for _,id in ipairs({"header","footer","overlay"}) do mm_game_theme.clear_single(id) end
            local found = core.set_background("background", custom)
            if not found and game then
                found = mm_game_theme.set_game_single("background", game)
            end
            if found then
                mm_game_theme.clear_single("overlay")
                core.set_clouds(false)
            else
                mm_game_theme.set_engine(true)
            end
        end
    end,
}
