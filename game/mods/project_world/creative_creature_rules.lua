-- SPDX-License-Identifier: GPL-3.0-or-later
local R={}
R.regions={"Habitável","Inferno","Cósmica"}
-- item ID, creature ID, Portuguese name, region, egg colors, hostile
R.entries={
    {"mobs_mc:cow","mobs_mc:cow","Vaca",1,"#654635","#E8E0D1"},
    {"mobs_mc:horse","mobs_mc:horse","Cavalo",1,"#9D6239","#E6BA79"},
    {"mobs_mc:rabbit","mobs_mc:rabbit","Coelho",1,"#D1BBA6","#876750"},
    {"mobs_mc:pig","mobs_mc:pig","Porco",1,"#EF9EA0","#B75B6E"},
    {"mobs_mc:wolf","mobs_mc:wolf","Lobo",1,"#A5A8A7","#555E60"},
    {"mobs_mc:chicken","mobs_mc:chicken","Galinha",1,"#F5ECD7","#CF4840"},
    {"mobs_mc:ocelot","mobs_mc:ocelot","Jaguatirica",1,"#DFAF54","#563921"},
    {"mobs_mc:parrot","mobs_mc:parrot","Papagaio",1,"#528749","#E9CD51"},
    {"mobs_mc:sheep","mobs_mc:sheep","Ovelha",1,"#EBE4DD","#84756A"},
    {"mobs_mc:llama","mobs_mc:llama","Lhama",1,"#C7A77F","#956A53"},
    {"project_world:cave_hunter","project_world:cave_hunter","Aranha caçadora",1,"#343C48","#D24765",true},
    {"project_dragons:egg_wyvern","project_dragons:wyvern","Wyvern",1,"#608367","#D5D9AA"},
    {"project_dragons:egg_emberscale","project_world:dragon","Emberscale",1,"#805737","#E6A044"},
    {"project_world:dragon_egg","project_world:dragon","Emberscale (legado)",1,"#805737","#E6A044"},
    {"mobs_mc:skeleton","mobs_mc:skeleton","Esqueleto arqueiro",2,"#D7D2BF","#66574C",true},
    {"project_world:skeleton_sword","project_world:skeleton_sword","Esqueleto guerreiro",2,"#A6ADB5","#D3C58E",true},
    {"project_world:spirit_wolf_egg","project_world:spirit_wolf","Lobo espiritual",2,"#6BABC1","#DBF5FF"},
    {"project_world:spiritual_fox_egg","project_world:spiritual_fox","Raposa espiritual",2,"#C06B35","#9EF9E1"},
    {"project_world:weeping_ghost_egg","project_world:weeping_ghost","Fantasma lamentador",2,"#416A80","#B0F4EC",true},
    {"project_world:cosmic_mite","project_world:cosmic_mite","Ácaro cósmico",3,"#503677","#BF94FF",true},
    {"project_dragons:egg_fire","project_dragons:fire_dragon","Dragão de Fogo",3,"#6D2928","#FFB03C",true},
}
function R.available(items,entities,region)
    local out={}
    for _,e in ipairs(R.entries) do
        if (not region or e[4]==region) and items[e[1]] and entities[e[2]]
            and not (e[1]=="project_world:dragon_egg" and items["project_dragons:egg_emberscale"]) then
            out[#out+1]=e
        end
    end
    return out
end
function R.blocked(e,mode,peaceful)
    if mode=="biotec" and e[1]:match("^mobs_mc:") and e[2]~="mobs_mc:skeleton" then
        return "Animais comuns não estão disponíveis no BioTec."
    end
    if peaceful and (e[7] or (mode=="biotec" and
        (e[1]:match("^project_dragons:") or e[1]=="project_world:dragon_egg" or e[2]=="project_world:spirit_wolf" or e[2]=="project_world:spiritual_fox"))) then
        return "Criatura hostil indisponível no modo pacífico."
    end
end
function R.insert_button(fs)
    -- Only the native active Mobs tab has this exact style and grid.
    if type(fs)~="string" or not fs:find("style[mobs_outer;border=false;bgimg=crafting_creative_active_down.png;",1,true)
        or not fs:find("list[detached:creative_",1,true) or fs:find("project_creatures_open",1,true) then return fs end
    local before,after=fs:match("^(.*)container_end%[%](.*)$")
    if not before then return fs end
    return before.."button[6.45,0.06;4.8,0.72;project_creatures_open;Criaturas do Base3D]container_end[]"..after
end
return R
