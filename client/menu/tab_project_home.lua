-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Native Luanti menu extension. Commercial title not yet defined.
local function formspec()
    return "box[0,0;5.0,7.1;#101820D9]" ..
        "style_type[label;textcolor=#FFFFFF]" ..
        "style_type[button;bgcolor=#25313D;textcolor=#FFFFFF;border=false]" ..
        "style[project_play;bgcolor=#A76D17;textcolor=#FFFFFF]" ..
        "label[0.45,0.45;Projeto de ilhas]" ..
        "button[0.35,1.1;4.3,0.75;project_play;Jogar]" ..
        "button[0.35,1.95;4.3,0.65;project_worlds;Mundos]" ..
        "button[0.35,2.7;4.3,0.65;project_online;Multijogador]" ..
        "button[0.35,3.45;4.3,0.65;project_settings;Configurações]" ..
        "button[0.35,4.2;4.3,0.65;project_content;Complementos]" ..
        "button[0.35,4.95;4.3,0.65;project_credits;Créditos]" ..
        "button[0.35,6.15;4.3,0.65;project_exit;Sair]" ..
        "label[5.5,6.7;Protótipo PC | Luanti 5.18.1]"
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
    on_change = function(type)
        if type == "ENTER" then
            mm_game_theme.set_engine(true)
        end
    end,
}
