#!/usr/bin/env python3
"""Apply reviewed patches to official Luanti 5.18.1 / VoxeLibre sources."""
from pathlib import Path
import argparse
import re
import shutil

ROOT = Path(__file__).resolve().parents[1]

def replace_once(text, before, after):
    if text.count(before) != 1:
        raise ValueError("Expected exactly one upstream anchor: " + before[:100])
    return text.replace(before, after, 1)

def write(path, text):
    path.write_text(text, encoding="utf-8")

def menu(runtime):
    path = runtime / "builtin/mainmenu/init.lua"
    text = path.read_text(encoding="utf-8")
    marker = "tv_main:add(dofile(menupath .. DIR_DELIM .. \"tab_project_home.lua\"))"
    if marker not in text:
        text = replace_once(text, "tv_main:add(tabs.local_game)", marker + "\n\ttv_main:add(tabs.local_game)")
        anchor = "tv_main:set_autosave_tab(true)"
        text = replace_once(text, anchor, anchor + """
        local original_formspec = tv_main.get_formspec
        function tv_main:get_formspec()
            if self.hidden or self.current_tab ~= "project_home" then
                return original_formspec(self)
            end
            local tab = self.tablist[self.last_tab_index]
            return "formspec_version[6]size[16,9,false]bgcolor[;neither]" ..
                tab.get_formspec(self, tab.name, tab.tabdata, tab.tabsize)
        end
        """)
        text = replace_once(text, 'local last_tab = core.settings:get("maintab_LAST")', 'local last_tab = "project_home"')
        write(path, text)
    shutil.copy2(ROOT / "client/menu/tab_project_home.lua", path.parent)
    shutil.copy2(ROOT / "client/menu/dlg_project_world.lua", path.parent)
    text = path.read_text(encoding="utf-8")
    anchor = 'dofile(menupath .. DIR_DELIM .. "dlg_create_world.lua")'
    extra = 'dofile(menupath .. DIR_DELIM .. "dlg_project_world.lua")'
    if extra not in text:
        write(path, replace_once(text, anchor, anchor + "\n" + extra))
    # Upgrade existing installations as well as freshly patched runtimes.
    text = path.read_text(encoding="utf-8")
    old_tab = "tv_main:add(tabs.local_game)"
    new_tab = 'tv_main:add(dofile(menupath .. DIR_DELIM .. "tab_project_worlds.lua"))'
    if new_tab not in text:
        text = replace_once(text, old_tab, new_tab)
    old_guard = 'self.hidden or self.current_tab ~= "project_home"'
    new_guard = 'self.hidden or (self.current_tab ~= "project_home" and self.current_tab ~= "local")'
    if new_guard not in text:
        text = replace_once(text, old_guard, new_guard)
    write(path, text)
    shutil.copy2(ROOT / "client/menu/tab_project_worlds.lua", path.parent)
    # Shared theme, including native secondary dialogs and tabs.
    text = path.read_text(encoding="utf-8")
    theme_anchor = 'dofile(menupath .. DIR_DELIM .. "game_theme.lua")'
    theme_load = 'dofile(menupath .. DIR_DELIM .. "project_menu_theme.lua")'
    if theme_load not in text:
        text = replace_once(text, theme_anchor, theme_anchor + "\n" + theme_load)
    install_anchor = 'ui.set_default("maintab")'
    install_call = 'project_menu_install(tv_main)'
    if install_call not in text:
        text = replace_once(text, install_anchor, install_call + "\n\t" + install_anchor)
    write(path, text)
    shutil.copy2(ROOT / "client/menu/project_menu_theme.lua", path.parent)
    bg = ROOT / "client/menu/project_background.png"
    if bg.is_file():
        shutil.copy2(bg, path.parent)

def skins(game):
    path = game / "mods/PLAYER/mcl_skins/init.lua"
    text = path.read_text(encoding="utf-8")
    if "local mcl_skins_enabled = false" not in text:
        text, count = re.subn(r'local\s+mcl_skins_enabled\s*=\s*(?:minetest|core)\.settings:get_bool\("mcl_enable_skin_customization",\s*true\)', 'local mcl_skins_enabled = false -- Project: fixed player appearance during gameplay', text)
        if count != 1:
            raise ValueError("Skin customization implementation changed; review before packaging.")
        write(path, text)
    # Remove the misleading option from the settings UI; keep all other settings.
    settings = game / "settingtypes.txt"
    text = settings.read_text(encoding="utf-8")
    text = re.sub(r'^mcl_enable_skin_customization\s+[^\n]*\n?', '', text, flags=re.M)
    write(settings, text)

def world(game):
    path = game / "mods/MAPGEN/mcl_mapgen_core/api.lua"
    text = path.read_text(encoding="utf-8")
    anchor = "function mcl_mapgen_core.register_generator(id, lvm_function, node_function, priority, needs_param2)"
    marker = '    if Settings(minetest.get_worldpath().."/project_world.conf"):get("mode") and id ~= "project_islands" then return end'
    if marker not in text:
        write(path, replace_once(text, anchor, anchor + "\n" + marker))
    spawn = game / "mods/PLAYER/mcl_spawn/init.lua"
    text = spawn.read_text(encoding="utf-8")
    anchor = "function mcl_spawn.get_world_spawn_pos()"
    marker = '    if Settings(core.get_worldpath().."/project_world.conf"):get("mode") then return {x=0,y=321,z=0} end'
    if marker not in text:
        write(spawn, replace_once(text, anchor, anchor + "\n" + marker))
    shutil.copytree(ROOT / "game/mods/project_world", game / "mods/project_world", dirs_exist_ok=True)

def pause(engine):
    path = engine / "src/client/game_formspec.cpp"
    text = path.read_text(encoding="utf-8")
    start = text.index("void GameFormSpec::showPauseMenu()")
    end = text.index("void GameFormSpec::showDeathFormspecLegacy()", start)
    old = text[start:end]
    if "PROJECT_PAUSE_V1" in old:
        return
    tail = old[old.index("\t/* Create menu */"):]
    # Keep native callbacks, focus, game pause semantics and Android controls.
    # New layout is compact; the original touchscreen help remains untouched.
    prefix = old[:old.index("\tconst float button_height")]
    body = r'''    // PROJECT_PAUSE_V1: compact native pause menu.
    const float button_height = 0.78f;
    const float spacing = 0.22f;
    float ypos = 1.25f;
    std::ostringstream os;
    os << "formspec_version[6]size[14.25,7.275,true]"
        "bgcolor[#00000088;true]"
        "box[4.45,0.2;5.35,6.85;#101820F0]"
        "style_type[label;halign=center;valign=center;textcolor=#FFFFFF]"
        "label[4.75,0.35;4.75,0.75;"
        << (simple_singleplayer_mode ? strgettext("Game paused") : strgettext("Menu")) << "]"
        "style_type[button,button_exit;bgcolor=#29343E;textcolor=#FFFFFF;border=false]"
        "style[btn_continue;bgcolor=#A76D17;font=bold]"
        "container[4.85,0]";
    auto add = [&](const char *kind, const char *name, const std::string &label) {
        os << kind << "[0," << ypos << ";4.55," << button_height << ";" << name << ";" << label << "]";
        ypos += button_height + spacing;
    };
    add("button_exit", "btn_continue", strgettext("Continue"));
    if (!simple_singleplayer_mode)
        add("button", "btn_change_password", strgettext("Change Password"));
    add("button", "btn_settings", strgettext("Settings"));
#ifndef __ANDROID__
#if USE_SOUND
    add("button", "btn_sound", strgettext("Sound Volume"));
#endif
#endif
    add("button_exit", "btn_exit_menu", strgettext("Exit to Menu"));
    add("button_exit", "btn_exit_os", strgettext("Exit to OS"));
    os << "container_end[]";
    if (!control_text.empty())
        os << "textarea[10.0,0.8;4.0,6.1;;" << control_text << ";]";
    '''
    write(path, text[:start] + prefix + body + "\n" + tail + text[end:])

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--runtime", type=Path)
    parser.add_argument("--game", type=Path)
    parser.add_argument("--engine", type=Path)
    args = parser.parse_args()
    if not any((args.runtime, args.game, args.engine)):
        parser.error("Select at least one target")
    if args.runtime:
        menu(args.runtime)
    if args.game:
        skins(args.game)
        world(args.game)
    if args.engine:
        pause(args.engine)

if __name__ == "__main__":
    main()
