-- SPDX-License-Identifier: LGPL-2.1-or-later
-- Shared theme for the client menu. Native formspec handlers remain responsible
-- for connection, settings, content installation, licensing and confirmations.
local palette="style_type[button,button_exit;bgcolor=#293845;textcolor=#FFFFFF;border=false]"..
    "style_type[button:hover,button_exit:hover;bgcolor=#42566A]"..
    "style_type[label;textcolor=#E8EDF2]"

local function decorate(fs)
    if type(fs)~="string" or fs=="" then return fs end
    -- Preserve all header directives and coordinates. Insert before the first
    -- actual widget, after the size/position/real_coordinates directives.
    local pos=fs:find("size%[[^%]]*%]")
    if not pos then return fs end
    local _,last=fs:find("size%[[^%]]*%]",pos)
    return fs:sub(1,last).."bgcolor[#101820;true]"..palette..fs:sub(last+1)
end

-- Apply the theme to native settings, keybinding, registration, ContentDB,
-- deletion, quit and secondary dialogs without changing their callbacks.
local old_dialog_create=dialog_create
function dialog_create(name,form,handler,event)
    return old_dialog_create(name,function(data)
        return decorate(form(data))
    end,handler,event)
end
local old_message=ui.get_message_formspec
function ui.get_message_formspec(...)
    return decorate(old_message(...))
end

local titles={online="MULTIJOGADOR",content="COMPLEMENTOS",about="CRÉDITOS E INFORMAÇÕES"}
local descriptions={online="Escolha um servidor ou informe o endereço para entrar.",
    content="Gerencie os complementos instalados e disponíveis.",
    about="Autores, licenças e informações técnicas do projeto."}

local function plain_background()
    mm_game_theme.set_engine(true)
    for _,id in ipairs({"header","footer","overlay","background"}) do mm_game_theme.clear_single(id) end
    core.set_clouds(false)
    core.set_sky_color("#101820")
end

function project_menu_install(tv)
    -- Existing home/worlds use their own full-page layouts. Other native tabs
    -- keep their dimensions and controls inside a common header/footer.
    for _,tab in ipairs(tv.tablist) do
        if titles[tab.name] then
            local original=tab.on_change
            tab.on_change=function(event,...)
                if original then original(event,...) end
                if event=="ENTER" then plain_background() end
            end
            local handler=tab.button_handler
            tab.button_handler=function(parent,fields,name,data)
                if fields.project_section_home then return parent:set_tab("project_home") end
                -- Native online handler expects these fields only in its own
                -- formspec, not when other dialogs submit events.
                if handler then return handler(parent,fields,name,data) end
                return false
            end
        end
    end
    function tv:get_formspec()
        if self.hidden or (self.parent and self.parent.hidden) then return "" end
        local tab=self.tablist[self.last_tab_index]
        local content=tab.get_formspec(self,tab.name,tab.tabdata,tab.tabsize)
        if tab.name=="project_home" or tab.name=="local" then
            return "formspec_version[6]size[16,9,false]bgcolor[;neither]"..palette..content
        end
        local width,height=self.width,self.height
        local title=titles[tab.name] or tab.name
        return ("formspec_version[%d]size[%f,%f,false]bgcolor[#101820;true]"):format(tab.formspec_version or 6,width+0.5,height+1.8)..
            palette.."box[0.1,0.1;"..(width+0.3)..","..(height+1.6)..";#18232E]"..
            "label[0.45,0.42;"..core.formspec_escape(title).."]"..
            "label[0.45,0.88;"..core.formspec_escape(descriptions[tab.name] or "").."]"..
            "button["..(width-2.6)..",0.22;2.7,0.72;project_section_home;Voltar]"..
            "box[0.4,1.16;"..(width-0.3)..",0.035;#B88B43]"..
            "container[0.25,1.45]"..content.."container_end[]"
    end
end
