// Classic perks! Made by Taylor / @aspect.ofautumn
// This code was AI-assisted, specifically in digging through game dumps to find scripts.
// All prices are the same as the would be in BO3, with some adjustments for new perks!
// Once the player has obtained all perks, the player can return to the Wunderfizz machine and buy Eternal Perks for 7500 points.

#using script_4c770a9a4ad7659c;
#using script_692b19b8e5f8f9e8;
#using script_3b64eb40368c1450;
#using script_25a8fa2ac8997425;
#using script_3a9d7a7cfee99885;
#using scripts\mp\interaction;
#using scripts\common\powerups;

autoexec zm_classic_perks_init()
{
    level thread zm_classic_perks_start();
}

zm_classic_perks_ids()
{
    if (!isdefined(level.zm_cp_perk_ids))
    {
        ids = [];
        ids[ids.size] = "specialty_juggernog";
        ids[ids.size] = "specialty_quickrevive";
        ids[ids.size] = "specialty_speedcola";
        ids[ids.size] = "specialty_staminup";
        ids[ids.size] = "specialty_deadshot";
        ids[ids.size] = "specialty_death_perception";
        ids[ids.size] = "specialty_phd_flopper";
        ids[ids.size] = "specialty_vulture_aid";
        ids[ids.size] = "specialty_elemental_pop";
        ids[ids.size] = "specialty_d_mod";
        ids[ids.size] = "specialty_m_mod";
        ids[ids.size] = "specialty_w_mod";
        ids[ids.size] = "specialty_y_mod";
        ids[ids.size] = "specialty_z_mod";
        level.zm_cp_perk_ids = ids;
    }
    return level.zm_cp_perk_ids;
}

zm_classic_perks_start()
{
    level endon(#"game_ended");

    while (!isdefined(level.perk_machine_func))
    {
        waitframe();
    }

    zm_classic_perks_price("specialty_juggernog");

    level utility::registersharedfunc(#"perk_machine", #"hash_dfdcc3fdc88af90c", &zm_classic_perks_machine_price);

    level.perk_machine_func["on_use_choice"] = &zm_classic_perks_wunderfizz_use;
    level.perk_machine_func["per_player_hint_choice"] = &zm_classic_perks_wunderfizz_hint;

    level thread zm_classic_perks_wunderfizz_watch();
    level thread zm_classic_perks_free_perk_watch();

    while (!isdefined(level._custom_perks) || !isdefined(level._custom_perks["specialty_choice"]))
    {
        waitframe();
    }
    level._custom_perks["specialty_choice"].cost = 2500;
}

zm_classic_perks_perk_from_hint(hint)
{
    if (!isstruct(hint) || !isarray(level._custom_perks))
    {
        return undefined;
    }

    ids = zm_classic_perks_ids();
    foreach (perk_id in ids)
    {
        info = level._custom_perks[perk_id];
        if (!isdefined(info))
        {
            continue;
        }
        if (isdefined(hint.title) && isdefined(info.hint_name) && hint.title == info.hint_name)
        {
            return perk_id;
        }
        if (isdefined(hint.description) && isdefined(info.buy_description) && hint.description == info.buy_description)
        {
            return perk_id;
        }
        if (isdefined(hint.icon) && isdefined(info.icon) && hint.icon == info.icon)
        {
            return perk_id;
        }
    }
    return undefined;
}

zm_classic_perks_machine_price(usable)
{
    perk = undefined;

    if (isdefined(usable))
    {
        if (isdefined(usable.zm_cp_perk))
        {
            perk = usable.zm_cp_perk;
        }

        if (!isdefined(zm_classic_perks_price(perk)))
        {
            candidate = zm_classic_perks_normalize_perk(usable.script_notify);
            if (isdefined(zm_classic_perks_price(candidate)))
            {
                perk = candidate;
            }
        }
        if (!isdefined(zm_classic_perks_price(perk)) && isdefined(usable.s_perk_machine))
        {
            candidate = zm_classic_perks_normalize_perk(usable.s_perk_machine.script_noteworthy);
            if (isdefined(zm_classic_perks_price(candidate)))
            {
                perk = candidate;
            }
        }
    }

    return zm_classic_perks_price(perk);
}

zm_classic_perks_normalize_perk(perk)
{
    if (!isdefined(perk))
    {
        return undefined;
    }
    if (!isstring(perk))
    {
        return perk;
    }

    if (perk == "talent_juggernog" || perk == "specialty_juggernog" || perk == "juggernog" || perk == "perk_juggernog")
    {
        return "specialty_juggernog";
    }

    if (perk == "talent_quickrevive" || perk == "talent_quick_revive" || perk == "specialty_quickrevive" || perk == "quickrevive" || perk == "quick_revive" || perk == "perk_quickrevive")
    {
        return "specialty_quickrevive";
    }

    if (perk == "talent_speedcola" || perk == "talent_speed_cola" || perk == "specialty_speedcola" || perk == "speedcola" || perk == "speed_cola" || perk == "perk_speedcola")
    {
        return "specialty_speedcola";
    }

    if (perk == "talent_staminup" || perk == "talent_stamin_up" || perk == "specialty_staminup" || perk == "staminup" || perk == "stamin_up" || perk == "perk_staminup")
    {
        return "specialty_staminup";
    }

    if (perk == "talent_deadshot" || perk == "talent_dead_shot" || perk == "specialty_deadshot" || perk == "deadshot" || perk == "dead_shot" || perk == "perk_deadshot")
    {
        return "specialty_deadshot";
    }

    if (perk == "talent_death_perception" || perk == "specialty_death_perception" || perk == "death_perception" || perk == "perk_death_perception")
    {
        return "specialty_death_perception";
    }

    if (perk == "talent_phd_flopper" || perk == "talent_phdflopper" || perk == "specialty_phd_flopper" || perk == "phd_flopper" || perk == "phdflopper" || perk == "perk_phd_flopper")
    {
        return "specialty_phd_flopper";
    }

    if (perk == "talent_vulture_aid" || perk == "talent_vultureaid" || perk == "specialty_vulture_aid" || perk == "vulture_aid" || perk == "vultureaid" || perk == "perk_vulture_aid")
    {
        return "specialty_vulture_aid";
    }

    if (perk == "talent_elemental_pop" || perk == "talent_elementalpop" || perk == "specialty_elemental_pop" || perk == "elemental_pop" || perk == "elementalpop" || perk == "perk_elemental_pop")
    {
        return "specialty_elemental_pop";
    }

    if (perk == "talent_d_mod" || perk == "specialty_d_mod" || perk == "d_mod" || perk == "perk_d_mod")
    {
        return "specialty_d_mod";
    }
    if (perk == "talent_m_mod" || perk == "specialty_m_mod" || perk == "m_mod" || perk == "perk_m_mod")
    {
        return "specialty_m_mod";
    }
    if (perk == "talent_w_mod" || perk == "specialty_w_mod" || perk == "w_mod" || perk == "perk_w_mod")
    {
        return "specialty_w_mod";
    }
    if (perk == "talent_y_mod" || perk == "specialty_y_mod" || perk == "y_mod" || perk == "perk_y_mod")
    {
        return "specialty_y_mod";
    }
    if (perk == "talent_z_mod" || perk == "specialty_z_mod" || perk == "z_mod" || perk == "perk_z_mod")
    {
        return "specialty_z_mod";
    }

    return perk;
}

zm_classic_perks_price(perk)
{
    if (!isdefined(perk))
    {
        return undefined;
    }

    if (!isdefined(level.zm_classic_perk_prices))
    {
        level.zm_classic_perk_prices = [];
        level.zm_classic_perk_prices["specialty_juggernog"] = 2500;
        level.zm_classic_perk_prices["specialty_quickrevive"] = 2500;
        level.zm_classic_perk_prices["specialty_speedcola"] = 3000;
        level.zm_classic_perk_prices["specialty_staminup"] = 2000;
        level.zm_classic_perk_prices["specialty_deadshot"] = 1500;
        level.zm_classic_perk_prices["specialty_death_perception"] = 1500;
        level.zm_classic_perk_prices["specialty_phd_flopper"] = 2000;
        level.zm_classic_perk_prices["specialty_vulture_aid"] = 3000;
        level.zm_classic_perk_prices["specialty_elemental_pop"] = 2500;
        level.zm_classic_perk_prices["specialty_d_mod"] = 2000;
        level.zm_classic_perk_prices["specialty_m_mod"] = 1500;
        level.zm_classic_perk_prices["specialty_w_mod"] = 2000;
        level.zm_classic_perk_prices["specialty_y_mod"] = 4000;
        level.zm_classic_perk_prices["specialty_z_mod"] = 4000;
        level.zm_classic_perk_prices["specialty_choice"] = 2500;
    }

    if (!isstring(perk))
    {
        foreach (key, value in level.zm_classic_perk_prices)
        {
            hashed = key;
            if (isstring(key))
            {
                hashed = getxhash(key);
            }
            if (hashed == perk)
            {
                return value;
            }
        }
        return undefined;
    }

    return level.zm_classic_perk_prices[perk];
}

zm_classic_perks_at_limit(player)
{
    if (level.gametypebundle.perklimit > 0 && isdefined(player.var_468836e5e67e15b4) && player.var_468836e5e67e15b4 >= level.gametypebundle.perklimit)
    {
        return true;
    }
    return false;
}

zm_classic_perks_wunderfizz_watch()
{
    level endon(#"game_ended");
    while (!isdefined(level.a_s_perk_machines))
    {
        waitframe();
    }

    while (true)
    {
        foreach (s_machine in level.a_s_perk_machines)
        {
            if (!isdefined(s_machine) || !isdefined(s_machine.mdl_perk_machine))
            {
                continue;
            }

            interact = s_machine.mdl_perk_machine.interact;
            if (!isdefined(interact))
            {
                continue;
            }
            if (isdefined(interact.zm_classic_perks_bound) && interact.zm_classic_perks_bound)
            {
                continue;
            }

            if (isdefined(s_machine.is_wunderfizz) && s_machine.is_wunderfizz)
            {
                interact interaction::set_interact_use_callback(&zm_classic_perks_wunderfizz_use);
                interact interaction::set_interact_hint_callback(&zm_classic_perks_wunderfizz_hint);
            }
            else
            {
                if (isfunction(interact.interact_hint_callback))
                {
                    interact.zm_cp_orig_hint = interact.interact_hint_callback;
                    interact interaction::set_interact_hint_callback(&zm_classic_perks_hint_wrapper);
                }
                if (isarray(interact.var_d8e3b07237845727) && interact.var_d8e3b07237845727.size > 0 && isfunction(interact.var_d8e3b07237845727[0]))
                {
                    interact.zm_cp_orig_use = interact.var_d8e3b07237845727[0];
                    interact interaction::set_interact_use_callback(&zm_classic_perks_use_wrapper);
                }
            }
            interact.zm_classic_perks_bound = 1;
        }

        wait 0.1;
    }
}

zm_classic_perks_hint_wrapper(usable, player)
{
    orig = usable.zm_cp_orig_hint;
    if (!isfunction(orig))
    {
        return {#string:&"", #type:"HINT_NOBUTTON"};
    }

    hint = [[ orig ]](usable, player);

    if (!isstruct(hint))
    {
        return hint;
    }

    perk = usable.zm_cp_perk;
    if (!isdefined(perk))
    {
        perk = zm_classic_perks_perk_from_hint(hint);
        if (isdefined(perk))
        {
            usable.zm_cp_perk = perk;
        }
        else
        {
            return hint;
        }
    }

    price = zm_classic_perks_price(perk);
    if (!isdefined(price))
    {
        return hint;
    }

    if (!isdefined(hint.icon_text_value))
    {
        return hint;
    }
    hint.icon_text_value = price;

    if (isdefined(player) && (!isdefined(hint.interactable) || hint.interactable != 0))
    {
        if (!player currency::can_afford(currency::get_perk_machine_currency(perk), price))
        {
            hint.aux_text = &"shared_hintstrings/not_enough_essence";
            hint.var_776a268784e089af = &"shared_hintstrings/cost_essence_not_enough";
            hint.interactable = 0;
        }
    }
    else if (isdefined(player) && isdefined(hint.aux_text) && hint.aux_text == &"shared_hintstrings/not_enough_essence")
    {
        if (player currency::can_afford(currency::get_perk_machine_currency(perk), price))
        {
            hint.aux_text = undefined;
            hint.var_776a268784e089af = &"shared_hintstrings/cost_essence";
            hint.interactable = 1;
        }
    }

    return hint;
}

zm_classic_perks_use_wrapper(player)
{
    orig = self.zm_cp_orig_use;
    if (!isfunction(orig))
    {
        return;
    }

    if (isdefined(level.gametypebundle.var_5fca731c160ce025) && level.gametypebundle.var_5fca731c160ce025 && isdefined(player))
    {
        perk = self.script_notify;
        s_machine = self.s_perk_machine;
        price = zm_classic_perks_machine_price(self);

        if (isdefined(perk) && isdefined(price) && isdefined(s_machine) && isdefined(s_machine.script_currency) && isdefined(level._custom_perks[perk]))
        {
            if (self getscriptablepartstate("base") == "power_off")
            {
                return;
            }
            if (player zombie_perks::has_perk(level._custom_perks[perk].str_perk_root))
            {
                return;
            }
            if (level.var_c139731c583cae6b || !player val::get("allow_zm_perks") || player.interactions_disabled)
            {
                return;
            }
            if (zm_classic_perks_at_limit(player) || player zombie_perks::function_cda78d45986a51a0())
            {
                return;
            }
            if (!player currency::attempt_purchase(s_machine.script_currency, price, 1, undefined, #"perk", perk))
            {
                return;
            }
        }
    }

    self [[ orig ]](player);
}

zm_classic_perks_wunderfizz_use(player)
{
    if (!isdefined(player))
    {
        return;
    }
    if (player.interactions_disabled)
    {
        return;
    }
    if (!isdefined(self.s_perk_machine) || !isdefined(self.s_perk_machine.mdl_perk_machine))
    {
        return;
    }
    // Cursed Reimagined: classic Wunderfizz roll (busy / take the result).
    if (isdefined(self.s_perk_machine.cp_roll_owner))
    {
        if (self.s_perk_machine.cp_roll_ready && player == self.s_perk_machine.cp_roll_owner)
        {
            self.s_perk_machine.cp_roll_taken = 1;
        }
        zm_cp_fizz_log(player.name + " pressed while busy, ready " + self.s_perk_machine.cp_roll_ready + ", owner " + (player == self.s_perk_machine.cp_roll_owner));
        return;
    }
    if (zm_classic_perks_has_all(player))
    {
        zm_classic_perks_eternal_use(self, player, "specialty_choice");
        return;
    }
    if (zm_classic_perks_at_limit(player))
    {
        return;
    }

    mdl = self.s_perk_machine.mdl_perk_machine;
    if (mdl getscriptablepartstate("base") == "power_off")
    {
        return;
    }
    if (level.var_c139731c583cae6b || !player val::get("allow_zm_perks"))
    {
        return;
    }

    valid = zombie_perks::get_perks_str_array();
    active = player zombie_perks::get_active_perks_str_array();
    if (isarray(active))
    {
        valid = arrayremove(valid, active);
    }
    if (isdefined(player.disallow_zombie_perks) && player.disallow_zombie_perks.size > 0)
    {
        valid = arrayremove(valid, player.disallow_zombie_perks);
    }
    if (!isarray(valid) || valid.size == 0)
    {
        return;
    }

    perk = zombie_perks::get_random_perk_str(valid);
    if (!isdefined(perk))
    {
        return;
    }

    cost = zm_classic_perks_price("specialty_choice");
    currency = self.s_perk_machine.script_currency;
    if (!isdefined(currency))
    {
        currency = #"essence";
    }
    if (!player currency::attempt_purchase(currency, cost, 1, undefined, #"perk"))
    {
        return;
    }
    if (mdl getscriptablehaspart("use") && mdl getscriptablepartstate("use") == "default")
    {
        mdl setscriptablepartstate("use", "purchase");
    }

    params = spawnstruct();
    params.perk_machine = self;
    player callback::callback("zm_perk_machine_used", params);

    if (zm_cp_roll_on())
    {
        self.s_perk_machine thread zm_cp_roll(self, player, perk, valid, cost, currency);
        return;
    }
    zm_cp_fizz_give(player, perk, cost, currency);
}

zm_cp_fizz_give(player, perk, cost, currency)
{
    playing = 0;
    gesture = undefined;
    if (isdefined(level._custom_perks[perk]))
    {
        gesture = level._custom_perks[perk].perk_bottle_weapon;
    }
    if (isdefined(gesture))
    {
        player thread zombie_perks::function_13cc8b1c31dda8c4(gesture);
        playing = 1;
    }
    player zombie_perks::give_perk(perk, 1, playing);
    bought = spawnstruct();
    bought.perkref = perk;
    bought.cost = cost;
    bought.currency = currency;
    bought.source = #"wunderfizz";
    player callback::callback("zm_perk_purchased", bought);
}

zm_classic_perks_wunderfizz_hint(usable, player)
{

    if (!isdefined(player) || !isdefined(usable))
    {
        return {#string:&"", #type:"HINT_NOICON"};
    }

    s_roll = zm_cp_roll_struct(usable);
    if (isdefined(s_roll) && isdefined(s_roll.cp_roll_owner))
    {
        return zm_cp_roll_hint(s_roll, player);
    }

    info = level._custom_perks["specialty_choice"];
    if (!isdefined(info))
    {
        return {#string:&"", #type:"HINT_NOICON"};
    }

    cost = zm_classic_perks_price("specialty_choice");
    hint = {#icon_text_value:cost, #var_776a268784e089af:&"shared_hintstrings/cost_essence", #buttoncallout:&"shared_hintstrings/perk_machine_buy", #icon:info.icon, #description:info.buy_description, #title:info.hint_name, #type:"HINT_BUTTON"};

    if (usable getscriptablepartstate("base") == "power_off")
    {
        hint.aux_text = usable.var_4256b14b47d5e763 ?? &"shared_hintstrings/need_power_red";
        hint.interactable = 0;
        return hint;
    }
    if (zm_classic_perks_has_all(player))
    {
        return zm_classic_perks_eternal_hint(usable, player, hint, "specialty_choice");
    }
    if (zm_classic_perks_at_limit(player))
    {
        return {#string:&"", #type:"HINT_NOBUTTON"};
    }
    if (player.interactions_disabled)
    {
        return {#string:&"", #type:"HINT_NOICON"};
    }
    if (!player currency::can_afford(currency::get_perk_machine_currency("specialty_choice"), cost))
    {
        hint.aux_text = &"shared_hintstrings/not_enough_essence";
        hint.var_776a268784e089af = &"shared_hintstrings/cost_essence_not_enough";
        hint.interactable = 0;
    }

    return hint;
}

zm_classic_perks_eternal_price()
{
    return 7500;
}

zm_classic_perks_has_all(player)
{
    if (!isdefined(player))
    {
        return false;
    }
    return player zombie_perks::function_cda78d45986a51a0();
}

zm_classic_perks_can_go_eternal(player)
{
    if (!zm_classic_perks_has_all(player))
    {
        return false;
    }

    active = player zombie_perks::get_active_perks_str_array();
    if (!isarray(active))
    {
        return false;
    }
    if (isdefined(player.perma_perks))
    {
        active = arrayremove(active, player.perma_perks);
    }
    if (active.size == 0)
    {
        return false;
    }
    return true;
}

zm_classic_perks_eternal_hint(usable, player, orig_hint, perk)
{
    if (usable getscriptablepartstate("base") == "power_off")
    {
        return orig_hint;
    }
    if (player.interactions_disabled || !zm_classic_perks_can_go_eternal(player))
    {
        return {#string:&"", #type:"HINT_NOBUTTON"};
    }

    cost = zm_classic_perks_eternal_price();
    hint = {#icon_text_value:cost, #var_776a268784e089af:&"shared_hintstrings/cost_essence", #buttoncallout:&"shared_hintstrings/perk_machine_buy", #title:&"ZM_RB_ECHO/PORTAL_TITLE_PERMANENT_PERK", #type:"HINT_BUTTON"};

    info = undefined;
    if (isdefined(perk) && isarray(level._custom_perks))
    {
        info = level._custom_perks[perk];
    }
    if (isdefined(info))
    {
        hint.icon = info.icon;
        hint.description = info.buy_description;
    }

    currency = #"essence";
    if (isdefined(perk) && isdefined(level._custom_perks[perk]))
    {
        currency = currency::get_perk_machine_currency(perk);
    }
    if (!player currency::can_afford(currency, cost))
    {
        hint.aux_text = &"shared_hintstrings/not_enough_essence";
        hint.var_776a268784e089af = &"shared_hintstrings/cost_essence_not_enough";
        hint.interactable = 0;
    }

    return hint;
}

zm_classic_perks_eternal_use(usable, player, perk)
{
    if (!isdefined(usable) || !isdefined(player))
    {
        return;
    }
    if (player.interactions_disabled || player.insertingarmorplate)
    {
        return;
    }
    if (usable getscriptablepartstate("base") == "power_off")
    {
        return;
    }
    if (level.var_c139731c583cae6b || !player val::get("allow_zm_perks"))
    {
        return;
    }
    if (!zm_classic_perks_can_go_eternal(player))
    {
        return;
    }

    cost = zm_classic_perks_eternal_price();
    currency = #"essence";
    if (isdefined(usable.s_perk_machine) && isdefined(usable.s_perk_machine.script_currency))
    {
        currency = usable.s_perk_machine.script_currency;
    }
    if (!player currency::attempt_purchase(currency, cost, 1, undefined, #"perk"))
    {
        return;
    }

    mdl = usable;
    if (isdefined(usable.s_perk_machine) && isdefined(usable.s_perk_machine.mdl_perk_machine))
    {
        mdl = usable.s_perk_machine.mdl_perk_machine;
    }
    if (mdl getscriptablehaspart("use") && mdl getscriptablepartstate("use") == "default")
    {
        mdl setscriptablepartstate("use", "purchase");
    }

    params = spawnstruct();
    params.perk_machine = usable;
    player callback::callback("zm_perk_machine_used", params);

    before = 0;
    if (isdefined(player.perma_perks))
    {
        before = player.perma_perks.size;
    }

    player zombie_perks::function_ab9b4123275d6153(undefined, 1, 0, 1);

    if (isdefined(player.perma_perks) && player.perma_perks.size > before)
    {
        bought = spawnstruct();
        bought.perkref = player.perma_perks[player.perma_perks.size - 1];
        bought.cost = cost;
        bought.currency = currency;
        bought.source = #"perk_machine";
        player callback::callback("zm_perk_purchased", bought);
    }
}

// Cursed Reimagined v10.0: the Random Perk power-up (free_perk) gives an
// Eternal Perk to a player who already has every perk (same call as the
// Wunderfizz Eternal Perk above). Players still missing perks get a normal
// random perk from the stock grab function, run right after.
// Stock free_perk.gsc registers the grab function; it is wrapped here once
// the power-up is registered (powerups::_register keeps it in
// root.powerups["free_perk"].func_grab_powerup).
zm_classic_perks_free_perk_watch()
{
    level endon(#"game_ended");
    for (i = 0; i < 600; i++)
    {
        if (powerups::is_powerup_registered("free_perk"))
        {
            break;
        }
        wait 0.5;
    }
    if (!powerups::is_powerup_registered("free_perk"))
    {
        return;
    }
    info = powerups::get_powerup_info("free_perk");
    if (!isdefined(info) || info.func_grab_powerup === &zm_classic_perks_free_perk_grab)
    {
        return;
    }
    level.zm_cp_free_perk_orig = info.func_grab_powerup;
    info.func_grab_powerup = &zm_classic_perks_free_perk_grab;
}

zm_classic_perks_free_perk_grab(str_powerup, ent_powerup)
{
    a_players = powerups::get_powerup_players(str_powerup);
    foreach (player in a_players)
    {
        if (!isdefined(player) || player isspectatinganyone())
        {
            continue;
        }
        if (!player val::get("allow_zm_perks") || !zm_classic_perks_can_go_eternal(player))
        {
            continue;
        }
        player zombie_perks::function_ab9b4123275d6153(undefined, 1, 0, 1);
    }
    if (isdefined(level.zm_cp_free_perk_orig))
    {
        self [[ level.zm_cp_free_perk_orig ]](str_powerup, ent_powerup);
    }
}

// =====================================================================
// Cursed Reimagined: classic Wunderfizz roll
// =====================================================================
// Switch: level.cursed_opt_fizz_roll (zm_cursed_optional.gsc).
// Buying from the Wunderfizz no longer gives the perk at once: a perk can
// spins in the machine through the perks you don't have (slowing down like
// the Mystery Box), then stops on the one you get (picked at the buy, same
// pick as before). Only the buyer can take it; it goes away after
// level.cursed_fizz_take_time seconds (no refund). Going down, dying or
// leaving cancels it. Eternal perk buys (all perks owned) are unchanged.

zm_cp_roll_on()
{
    return isdefined(level.cursed_opt_fizz_roll) && level.cursed_opt_fizz_roll;
}

// Machine struct for a hint usable (the machine model or its interact).
zm_cp_roll_struct(usable)
{
    if (!isdefined(usable))
    {
        return undefined;
    }
    if (isdefined(usable.s_perk_machine))
    {
        return usable.s_perk_machine;
    }
    if (isdefined(usable.interact) && isdefined(usable.interact.s_perk_machine))
    {
        return usable.interact.s_perk_machine;
    }
    return undefined;
}

// World model of a perk's can (the drinking can). Unknown perks: the
// Wunderfizz "mystery" can.
zm_cp_can_model(perk)
{
    switch (perk)
    {
        case "specialty_juggernog": return "offhand_t10_wm_zmb_perk_juggernog_can";
        case "specialty_quickrevive": return "offhand_t10_wm_zmb_perk_quick_revive_can";
        case "specialty_speedcola": return "offhand_t10_wm_zmb_perk_speed_cola_can";
        case "specialty_staminup": return "offhand_t10_wm_zmb_perk_stamina_up_can";
        case "specialty_deadshot": return "offhand_t10_wm_zmb_perk_deadshot_can";
        case "specialty_death_perception": return "offhand_t10_wm_zmb_perk_death_perception_can";
        case "specialty_phd_flopper": return "offhand_t10_wm_zmb_perk_phd_flopper_can";
        case "specialty_vulture_aid": return "offhand_t10_wm_zmb_perk_vulture_aid_can";
        case "specialty_elemental_pop": return "offhand_t10_wm_zmb_perk_elemental_can";
        case "specialty_d_mod": return "offhand_t10_wm_zmb_perk_double_tap_can";
        case "specialty_m_mod": return "offhand_t10_wm_zmb_perk_melee_macchiato_can";
        case "specialty_w_mod": return "offhand_sat_wm_zmb_perk_w_mod_can";
        case "specialty_y_mod": return "offhand_sat_wm_zmb_perk_y_mod_can";
        case "specialty_z_mod": return "offhand_sat_wm_zmb_perk_z_mod_can";
    }
    return "offhand_sat_wm_zmb_perk_mystery_can";
}

// True if the roll's owner can't take it any more.
zm_cp_roll_lost(player)
{
    return !isdefined(player) || !isalive(player) || (isdefined(player.inlaststand) && player.inlaststand);
}

// Debug: level.cursed_fizz_debug = 1 writes kronos/cursedlog/fizz.json.
zm_cp_fizz_log(text)
{
    if (!isdefined(level.cursed_fizz_debug) || !level.cursed_fizz_debug)
    {
        return;
    }
    if (!isdefined(level.cursed_fizz_log_n))
    {
        level.cursed_fizz_log_n = 0;
    }
    level.cursed_fizz_log_n++;
    n = level.cursed_fizz_log_n;
    key = "f" + (n < 10 ? "00" : (n < 100 ? "0" : "")) + n;
    nengine_store_set("cursedlog", key, "" + int(gettime() / 1000) + "s " + text);
    nengine_store_save("cursedlog", "fizz");
}

// One spin step: show a random perk (not the same twice in a row).
zm_cp_roll_show(can, valid, last)
{
    show = valid[randomint(valid.size)];
    if (valid.size > 1 && isdefined(last) && show == last)
    {
        show = valid[randomint(valid.size)];
    }
    self.cp_roll_perk = show;
    if (isdefined(can))
    {
        can setmodel(zm_cp_can_model(show));
    }
    return show;
}

// self = machine struct. interact = the machine's interact.
zm_cp_roll(interact, player, perk, valid, cost, currency)
{
    level endon(#"game_ended");
    self.cp_roll_owner = player;
    self.cp_roll_ready = 0;
    self.cp_roll_taken = 0;
    self.cp_roll_perk = perk;
    self.cp_roll_start = gettime();

    take_time = isdefined(level.cursed_fizz_take_time) ? level.cursed_fizz_take_time : 10;
    height = isdefined(level.cursed_fizz_can_height) ? level.cursed_fizz_can_height : 50;
    forward = isdefined(level.cursed_fizz_can_forward) ? level.cursed_fizz_can_forward : 18;
    side = isdefined(level.cursed_fizz_can_side) ? level.cursed_fizz_can_side : -5;

    // A can left from an earlier roll goes first.
    if (isdefined(self.cp_roll_can))
    {
        self.cp_roll_can stopsounds();
        self.cp_roll_can delete();
        self.cp_roll_can = undefined;
    }

    // One fixed spot in front of the machine: the Wunderfizz model's forward
    // is its front (tested: -forward put the can behind the machine).
    mdl = self.mdl_perk_machine;
    dir = anglestoforward(mdl.angles);
    dir = vectornormalize((dir[0], dir[1], 0));
    // side: + = right, - = left, as seen by a player facing the machine.
    view_right = anglestoright(vectortoangles(dir * -1));
    view_right = vectornormalize((view_right[0], view_right[1], 0));
    org = mdl.origin + dir * forward + view_right * side + (0, 0, height);
    // spawn() directly: utility::spawn_model returned nothing from here.
    can = spawn("script_model", org);
    if (isdefined(can))
    {
        // Can label faces the player (the model faces the other way).
        can.angles = vectortoangles(dir * -1);
        can setmodel(zm_cp_can_model(perk));
        can thread zm_cp_can_spin(org, 1);
    }
    self.cp_roll_can = can;
    face = vectortoangles(dir * -1)[1];
    // Played from the can, so it stops when the can goes (perk taken or
    // timed out). With the BO3 sound file: spin until the perk lands, then
    // the wind-down.
    if (isdefined(can))
    {
        can playsound(#"amb_perk_wunderfizz_purchase_oneshot");
    }
    else
    {
        playsoundatpos(org, #"amb_perk_wunderfizz_purchase_oneshot");
    }
    zm_cp_fizz_log(player.name + " bought, result " + perk + ", " + valid.size + " perks in roll, can " + isdefined(can) + " at " + org + ", machine " + mdl.origin + " angles " + mdl.angles + ", player " + player.origin);

    // Spin: fast, then slowing down (about 4 s), like the Mystery Box.
    // Fixed waits (no wait time read from an array).
    last = undefined;
    lost = 0;
    // 20 switches, about 5 s: 11 x 0.2, 4 x 0.25, 3 x 0.3, 0.4, 0.5.
    for (i = 0; i < 20; i++)
    {
        last = self zm_cp_roll_show(can, valid, last);
        if (i < 11)
        {
            wait 0.2;
        }
        else if (i < 15)
        {
            wait 0.25;
        }
        else if (i < 18)
        {
            wait 0.3;
        }
        else if (i < 19)
        {
            wait 0.4;
        }
        else
        {
            wait 0.5;
        }
        if (zm_cp_roll_lost(player))
        {
            lost = 1;
            break;
        }
    }
    zm_cp_fizz_log("roll done after " + ((gettime() - self.cp_roll_start) / 1000.0) + "s, lost " + lost);

    if (!lost)
    {
        // Result.
        self.cp_roll_perk = perk;
        if (isdefined(can))
        {
            can setmodel(zm_cp_can_model(perk));
            // The real perk: the same can, spin stopped and set straight
            // (label out of the machine's front), then it slowly turns half a
            // turn (180) over the take time. When it gets there the time is
            // up and it goes (a timer you can see). One can only: with a second
            // can swapped in, the game lost it and it stayed on screen.
            can notify(#"cp_can_spin_stop");
            wait 0.15;   // the last short spin step ends first
            if (isdefined(can))
            {
                can.angles = (0, face, 0);
                can.origin = org;
                can thread zm_cp_can_land(take_time);
            }
            zm_cp_fizz_log("result can " + isdefined(can));
        }
        self.cp_roll_ready = 1;
        ready_start = gettime();
        while (gettime() - ready_start < take_time * 1000 && !self.cp_roll_taken)
        {
            if (zm_cp_roll_lost(player))
            {
                break;
            }
            wait 0.1;
        }
        zm_cp_fizz_log("wait done after " + ((gettime() - ready_start) / 1000.0) + "s, taken " + self.cp_roll_taken);
        if (self.cp_roll_taken && !zm_cp_roll_lost(player))
        {
            has = player zombie_perks::get_active_perks_str_array();
            if (!(isarray(has) && arraycontains(has, perk)) && !zm_classic_perks_at_limit(player))
            {
                zm_cp_fizz_give(player, perk, cost, currency);
                zm_cp_fizz_log(player.name + " took " + perk);
            }
            else
            {
                zm_cp_fizz_log(player.name + " can't take " + perk + " (has it or perk limit)");
            }
        }
    }

    // Hidden first, then deleted (the real perk's can stayed on screen with
    // delete alone).
    zm_cp_fizz_log("cleanup: can " + isdefined(can));
    if (isdefined(can))
    {
        can stopsounds();
        can hide();
        can delete();
    }
    self.cp_roll_can = undefined;
    self.cp_roll_ready = 0;
    self.cp_roll_taken = 0;
    self.cp_roll_perk = undefined;
    self.cp_roll_owner = undefined;
    zm_cp_fizz_log("machine free");
}

// self = the can (the real perk): half a turn over take_time seconds.
zm_cp_can_land(take_time)
{
    self endon(#"death");
    wait 0.05;
    self rotateyaw(180, take_time);
}

// self = the can. Tilted, always spinning and (optionally) bobbing up and
// down (classic style). Short 0.1 s steps, so the spin can be stopped
// cleanly. Ends when the can is deleted or "cp_can_spin_stop".
zm_cp_can_spin(org, tilted)
{
    self endon(#"death", #"cp_can_spin_stop");
    level endon(#"game_ended");
    tilt = isdefined(level.cursed_fizz_can_tilt) ? level.cursed_fizz_can_tilt : 15;
    if (!tilted)
    {
        tilt = 0;
    }
    spin = isdefined(level.cursed_fizz_can_spin) ? level.cursed_fizz_can_spin : 1.5;
    bob = isdefined(level.cursed_fizz_can_bob) ? level.cursed_fizz_can_bob : 0;
    if (spin < 0.2)
    {
        spin = 0.2;
    }
    step_yaw = 360 * 0.1 / spin;
    yaw = self.angles[1];
    self.angles = (0, yaw, tilt);
    t = 0;
    while (true)
    {
        // rotateyaw (rotateto did not turn the can).
        self rotateyaw(step_yaw, 0.1);
        if (bob > 0)
        {
            // Up and down once per spin.
            z = bob * sin(t * 360 / spin);
            self moveto(org + (0, 0, z), 0.1);
        }
        t = t + 0.1;
        wait 0.1;
    }
}

// Prompt while rolling: the perk on show (name, icon, description). Only
// the buyer can use it, and only when the roll has stopped.
zm_cp_roll_hint(s, player)
{
    hint = {#buttoncallout:&"shared_hintstrings/perk_machine_buy", #type:"HINT_BUTTON"};
    info = undefined;
    if (isdefined(s.cp_roll_perk) && isarray(level._custom_perks))
    {
        info = level._custom_perks[s.cp_roll_perk];
    }
    if (isdefined(info))
    {
        hint.icon = info.icon;
        hint.title = info.hint_name;
        hint.description = info.buy_description;
    }
    if (!(s.cp_roll_ready && player == s.cp_roll_owner))
    {
        hint.interactable = 0;
    }
    return hint;
}
