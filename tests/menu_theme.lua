-- Check shared tab framing, navigation and generic dialog styling.
local captured
function dialog_create(n,f,h,e) captured=f; return {handler=h} end
ui={get_message_formspec=function() return "size[10,4]button[1,1;2,1;ok;OK]" end}
core={formspec_escape=function(s) return s end}
dofile("client/menu/project_menu_theme.lua")
local handler=function() return true end
local d=dialog_create("x",function() return "formspec_version[6]size[10,4]button[1,1;2,1;ok;OK]" end,handler)
assert(d.handler==handler)
assert(captured({}):find("bgcolor[#101820;true]",1,true))
assert(captured({}):find("button[1,1;2,1;ok;OK]",1,true))
local tabs={}
for _,n in ipairs({"project_home","local","online","content","about"}) do
    tabs[#tabs+1]={name=n,get_formspec=function() return "label[1,1;native]" end,button_handler=handler,tabdata={}}
end
local tv={tablist=tabs,width=15.5,height=7.1,last_tab_index=1,set_tab=function(self,n) self.selected=n; return true end}
project_menu_install(tv)
for i=1,5 do
    tv.last_tab_index=i
    local f=tv:get_formspec()
    assert(f:find("label[1,1;native]",1,true))
    if i>2 then
        assert(f:find("project_section_home",1,true))
        assert(tabs[i].button_handler(tv,{project_section_home=true}))
        assert(tv.selected=="project_home")
    end
end
tv.hidden=true; assert(tv:get_formspec()=="")
print("Menu theme: all tabs, native callback and dialog preservation passed")
