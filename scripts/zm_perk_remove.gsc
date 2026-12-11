// Perk Remove - Made by Kazuto
// Included in Cursed Reimagined. Credit: Kazuto.
// Cursed Reimagined changes:
//  - Also active in Cursed Survival (zm_rb_r_mod_survival).
//  - Switch: level.cursed_opt_perk_remove in zm_cursed_optional.gsc (0 = off).
//  - Removing Quick Revive also removes its self revive (handled in
//    zm_relic_rebalance.gsc, Cursed revive system and Focusing Stone), so a
//    self revive can't be kept without Quick Revive.
//  - The prompt text goes into the prompt's own description line
//    (lua/zm_cursed_perk_remove_prompt_post.lua reads dvar pr_prompt).
//  - Confirmation (level.cursed_pr_confirm in zm_cursed_optional.gsc): the
//    first Use only arms the removal ("Press F again to remove ..."); a
//    second Use on the same machine within 3 s removes the perk. Presses
//    under 0.5 s apart are ignored, so mashing Use to buy can't confirm it.
// Wunderfizz machines are skipped (they keep the classic roll); eternal
// perks can't be removed; Classic Perks machines are wrapped after Classic
// Perks binds them.

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\common\values;
#using scripts\mp\common\perks\zombie\zombie_perks;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\currency;
#using scripts\mp\interaction;

#namespace zm_perk_remove;

function autoexec zm_perk_remove_autoexec()
{
    level thread zm_perk_remove_start();
}

// -------------------- SETTINGS --------------------
function private remove_cost()
{
    return 0;
}
// confirmation: on/off, then the time window (ms)
function private confirm_on()
{
    return ( level.cursed_pr_confirm ?? 1 ) >= 1;
}
function private confirm_window()
{
    return 3000;
}
function private confirm_min_gap()
{
    return 500;
}

// Armed for this machine and perk, still in the window?
function private confirm_armed( s_machine, perk )
{
    return isdefined( self.pr_confirm_time ) && self.pr_confirm_machine === s_machine && self.pr_confirm_perk === perk && gettime() - self.pr_confirm_time <= confirm_window();
}

function private show_center_tip()
{
    return false;
}

function private debug_enabled()
{
    return false;
}

function private supported_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb" || mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

function private dbg( msg )
{
    logstring( "[Perk Remove] " + msg );
    if ( !debug_enabled() || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        p iprintln( "^3[Perk Remove] ^7" + msg );
    }
}

function private zm_perk_remove_start()
{
    level endon( #"game_ended" );

    while ( !isdefined( level.a_s_perk_machines ) )
    {
        waitframe();
    }
    if ( !supported_mode() )
    {
        return;
    }
    // Cursed Reimagined switch (zm_cursed_optional.gsc sets it at init).
    waitframe();
    if ( isdefined( level.cursed_opt_perk_remove ) && !level.cursed_opt_perk_remove )
    {
        return;
    }
    level thread bind_machines();
    level thread debug_report();
    setdvar( @"pr_prompt", "" );
    logstring( "[Perk Remove] Initialized - Made by Kazuto" );
}

function private debug_report()
{
    level endon( #"game_ended" );
    while ( !isdefined( level.players ) || level.players.size == 0 )
    {
        wait 0.5;
    }
    wait 8;
    dbg( "loaded. gametype " + game_utility::getgametype() );
    wait 12;
    total = 0;
    wrapped = 0;
    waiting_cp = 0;
    foreach ( s_machine in level.a_s_perk_machines )
    {
        if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) || !isdefined( s_machine.mdl_perk_machine.interact ) )
        {
            continue;
        }
        total++;
        interact = s_machine.mdl_perk_machine.interact;
        if ( istrue( interact.pr_bound ) )
        {
            wrapped++;
        }
        else if ( isdefined( level.zm_classic_perk_prices ) && !istrue( interact.zm_classic_perks_bound ) )
        {
            waiting_cp++;
        }
    }
    dbg( "machines " + total + ", remove-ready " + wrapped + ", waiting Classic Perks " + waiting_cp + ", Classic Perks loaded " + isdefined( level.zm_classic_perk_prices ) );
}

// -------------------- ETERNAL CHECK --------------------
function private is_eternal( perk )
{
    return isdefined( self.perma_perks ) && arraycontains( self.perma_perks, perk );
}

// -------------------- BINDING --------------------
function private bind_machines()
{
    level endon( #"game_ended" );

    while ( !isdefined( level.a_s_perk_machines ) )
    {
        waitframe();
    }
    if ( utility::flag_exist( "perk_machines_ready" ) )
    {
        level utility::flag_wait( "perk_machines_ready" );
    }

    i = 0;
    for ( ;; )
    {
        i++;
        classic_perks_loaded = isdefined( level.zm_classic_perk_prices );
        foreach ( s_machine in level.a_s_perk_machines )
        {
            if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) || istrue( s_machine.is_wunderfizz ) )
            {
                continue;
            }
            interact = s_machine.mdl_perk_machine.interact;
            if ( !isdefined( interact ) || istrue( interact.pr_bound ) || istrue( interact.pw_bound ) )
            {
                continue;
            }
            if ( classic_perks_loaded && !istrue( interact.zm_classic_perks_bound ) )
            {
                continue;
            }
            wrap_machine( interact, istrue( s_machine.is_wunderfizz ), s_machine );
        }
        if ( i < 240 )
        {
            wait 0.25;
        }
        else
        {
            wait 2;
        }
    }
}

function private wrap_machine( interact, is_wunderfizz, s_machine )
{
    orig_use = undefined;
    if ( isarray( interact.interact_use_callbacks ) && interact.interact_use_callbacks.size > 0 )
    {
        orig_use = interact.interact_use_callbacks[ 0 ];
    }
    else if ( isarray( interact.var_d8e3b07237845727 ) && interact.var_d8e3b07237845727.size > 0 )
    {
        orig_use = interact.var_d8e3b07237845727[ 0 ];
    }
    if ( !isfunction( orig_use ) && isdefined( level.perk_machine_func ) )
    {

        if ( is_wunderfizz )
        {
            orig_use = level.perk_machine_func[ "on_use_choice" ];
        }
        else
        {
            orig_use = level.perk_machine_func[ "on_use" ];
        }
    }
    if ( !isfunction( orig_use ) || !isfunction( interact.interact_hint_callback ) )
    {
        if ( !istrue( interact.pr_failed ) )
        {
            interact.pr_failed = 1;
            dbg( "could not wrap machine " + ( interact.script_notify ?? "?" ) + " use " + isfunction( orig_use ) + " hint " + isfunction( interact.interact_hint_callback ) );
        }
        return;
    }
    interact.pr_orig_use = orig_use;
    interact.pr_orig_hint = interact.interact_hint_callback;
    interact.pr_is_wunderfizz = is_wunderfizz;
    interact.pr_s_machine = s_machine;
    interact interaction::set_interact_use_callback( &remove_use );
    interact interaction::set_interact_hint_callback( &remove_hint );
    interact.pr_bound = 1;
}

// -------------------- HELPERS --------------------
function private resolve_machine( usable, player )
{
    if ( isdefined( usable ) )
    {
        if ( isdefined( usable.pr_s_machine ) )
        {
            return usable.pr_s_machine;
        }
        if ( isdefined( usable.s_perk_machine ) )
        {
            return usable.s_perk_machine;
        }
    }
    if ( !isplayer( player ) || !isarray( level.a_s_perk_machines ) )
    {
        return undefined;
    }
    best = undefined;
    best_dist = 120 * 120;
    foreach ( s_machine in level.a_s_perk_machines )
    {
        if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) )
        {
            continue;
        }
        dist = distancesquared( player.origin, s_machine.mdl_perk_machine.origin );
        if ( dist < best_dist )
        {
            best = s_machine;
            best_dist = dist;
        }
    }
    return best;
}

function private machine_interact( s_machine )
{
    if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) )
    {
        return undefined;
    }
    return s_machine.mdl_perk_machine.interact;
}

function private machine_perk_key( s_machine )
{
    if ( !isdefined( s_machine ) || !isarray( level._custom_perks ) )
    {
        return undefined;
    }
    if ( isdefined( s_machine.pr_perk_key ) && isdefined( level._custom_perks[ s_machine.pr_perk_key ] ) )
    {
        return s_machine.pr_perk_key;
    }
    interact = machine_interact( s_machine );
    candidates = [ s_machine.script_noteworthy ];
    if ( isdefined( interact ) )
    {
        candidates[ candidates.size ] = interact.script_notify;
        candidates[ candidates.size ] = interact.zm_cp_perk;
    }
    foreach ( key in candidates )
    {
        if ( isdefined( key ) && key != "specialty_choice" && isdefined( level._custom_perks[ key ] ) )
        {
            s_machine.pr_perk_key = key;
            return key;
        }
    }

    if ( isdefined( s_machine.str_scriptable ) )
    {
        foreach ( key, info in level._custom_perks )
        {
            if ( key != "specialty_choice" && isdefined( info.str_scriptable ) && info.str_scriptable == s_machine.str_scriptable )
            {
                s_machine.pr_perk_key = key;
                return key;
            }
        }
    }
    return undefined;
}

function private learn_machine_perk( s_machine, hint )
{
    if ( !isdefined( s_machine ) || isdefined( s_machine.pr_perk_key ) || !isstruct( hint ) || !isarray( level._custom_perks ) )
    {
        return;
    }
    foreach ( key, info in level._custom_perks )
    {
        if ( key == "specialty_choice" || !isdefined( info ) )
        {
            continue;
        }
        if ( isdefined( hint.title ) && isdefined( info.hint_name ) && hint.title == info.hint_name
            || isdefined( hint.icon ) && isdefined( info.icon ) && hint.icon == info.icon
            || isdefined( hint.description ) && isdefined( info.buy_description ) && hint.description == info.buy_description )
        {
            s_machine.pr_perk_key = key;
            dbg( "machine identified as " + key );
            return;
        }
    }
}

function private machine_perk( s_machine )
{
    key = machine_perk_key( s_machine );
    if ( !isdefined( key ) )
    {
        return undefined;
    }
    return level._custom_perks[ key ].str_perk_root ?? key;
}

function private machine_powered_off( s_machine )
{
    mdl = s_machine.mdl_perk_machine;
    return isdefined( mdl ) && mdl isscriptableinstance() && mdl getscriptablepartstate( "base" ) == "power_off";
}

function private machine_currency( s_machine )
{
    if ( isdefined( s_machine ) && isdefined( s_machine.script_currency ) )
    {
        return s_machine.script_currency;
    }
    return #"essence";
}

function private perk_to_remove( s_machine )
{
    player = self;
    player.pr_reason = "ok";
    if ( !isdefined( s_machine ) )
    {
        player.pr_reason = "no machine found";
        return undefined;
    }
    if ( player.interactions_disabled || istrue( player.inlaststand ) )
    {
        player.pr_reason = "player busy/downed";
        return undefined;
    }
    if ( machine_powered_off( s_machine ) )
    {
        player.pr_reason = "no power";
        return undefined;
    }
    if ( istrue( s_machine.is_wunderfizz ) )
    {
        player.pr_reason = "wunderfizz";
        return undefined;
    }
    perk = machine_perk( s_machine );
    if ( !isdefined( perk ) )
    {
        player.pr_reason = "machine perk unknown (model " + ( s_machine.str_scriptable ?? "undefined" ) + ")";
        return undefined;
    }
    if ( !player zombie_perks::has_perk( perk ) )
    {
        player.pr_reason = "not owned " + perk;
        return undefined;
    }
    if ( player is_eternal( perk ) )
    {
        player.pr_reason = "eternal " + perk;
        return undefined;
    }
    return perk;
}

// -------------------- SMALL HELPERS --------------------
// How much the player faces the machine: 2 = right next to it, else the
// view / direction dot (-1..1). Only used to pick between two machines.
function private facing_score( s_machine )
{
    if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) )
    {
        return -2;
    }
    origin = s_machine.mdl_perk_machine.origin;
    if ( distance2dsquared( self.origin, origin ) < 60 * 60 )
    {
        return 2;
    }
    to_machine = origin - self.origin;
    to_machine = ( to_machine[ 0 ], to_machine[ 1 ], 0 );
    view = anglestoforward( self getplayerangles() );
    view = ( view[ 0 ], view[ 1 ], 0 );
    if ( lengthsquared( to_machine ) < 1 || lengthsquared( view ) < 0.0001 )
    {
        return 2;
    }
    return vectordot( vectornormalize( view ), vectornormalize( to_machine ) );
}

// Should this machine's hint write the Lua prompt text?
// The old check (facing the machine within ~50 degrees, or closer than 60
// units) hid the text while the game still showed the prompt from a bit
// further away. The game only builds the hint for the prompt it shows:
// Verified in the BO7 dump: scripts/common/interactive.gsc
// function_bb62c739af2034bc calls usable.interact_hint_callback( usable,
// player ) to build the shown hint; the Arsenal text
// (zm_cursed_reimagined.gsc arsenal_prompt_label_touch) has no facing check
// either. So any hint call may write it; only if two machines ask in the
// same frame does the one the player faces more win.
function private prompt_owner( s_machine )
{
    score = self facing_score( s_machine );
    now = gettime();
    if ( self.pr_owner_time === now && !( self.pr_owner_machine === s_machine ) && isdefined( self.pr_owner_score ) && score < self.pr_owner_score )
    {
        return false;
    }
    self.pr_owner_time = now;
    self.pr_owner_machine = s_machine;
    self.pr_owner_score = score;
    return true;
}

// Same as the Arsenal (zm_cursed_reimagined.gsc arsenal_in_reduced_range):
// the game asks for the hint from well outside the distance where the prompt
// shows, so one fixed distance decides everything. Inside it: the remove
// prompt, its Lua text and Remove on Use. Outside it: the stock prompt and
// stock Use. Measured flat (distance2d) from the player to the perk machine.
// level.cursed_pr_range in zm_cursed_optional.gsc (units, 1 unit = 1 inch).
function private pr_in_range( s_machine )
{
    if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_perk_machine ) )
    {
        return true;
    }
    range = level.cursed_pr_range ?? 80;
    dist = distance2d( self.origin, s_machine.mdl_perk_machine.origin );
    in_range = dist <= range;
    if ( istrue( level.cursed_pr_range_debug ) && !( self.pr_range_log_in === in_range && self.pr_range_log_machine === s_machine ) )
    {
        self.pr_range_log_in = in_range;
        self.pr_range_log_machine = s_machine;
        level.pr_range_log_n = ( level.pr_range_log_n ?? 0 ) + 1;
        nengine_store_set( "cursedlog", "d" + level.pr_range_log_n, "" + int( gettime() / 1000 ) + "s " + machine_label( s_machine ) + ": " + ( in_range ? "in" : "out of" ) + " range at distance " + int( dist ) + " (range " + range + ")" );
        nengine_store_save( "cursedlog", "perkremove" );
    }
    return in_range;
}

function private key_for( player )
{
    if ( isplayer( player ) && player usinggamepad() )
    {
        return "X";
    }
    return "F";
}

function private machine_label( s_machine )
{
    if ( !isdefined( s_machine ) )
    {
        return "none";
    }
    return s_machine.pr_perk_key ?? "?";
}

// -------------------- LUA PROMPT TEXT --------------------
function private set_prompt_text( pr_msg )
{
    self.pr_prompt_seen = gettime();
    if ( !isdefined( level.pr_prompt_text ) || level.pr_prompt_text != pr_msg )
    {
        level.pr_prompt_text = pr_msg;
        setdvar( @"pr_prompt", pr_msg );
    }
    if ( !istrue( level.pr_prompt_watch ) )
    {
        level thread prompt_text_watch( self );
    }
}

function private prompt_text_watch( player )
{
    level.pr_prompt_watch = 1;
    while ( isdefined( player ) && isdefined( player.pr_prompt_seen ) && gettime() - player.pr_prompt_seen < 250 )
    {
        wait 0.1;
    }
    level.pr_prompt_text = "";
    setdvar( @"pr_prompt", "" );
    level.pr_prompt_watch = 0;
}

// -------------------- ON-SCREEN TIP --------------------
function private show_remove_tip( s_machine )
{
    perk = machine_perk( s_machine );
    now = gettime();
    if ( self.pr_tip_machine === s_machine && isdefined( self.pr_tip_seen ) && now - self.pr_tip_seen < 1500 )
    {
        self.pr_tip_seen = now;
        return;
    }
    self.pr_tip_seen = now;
    self.pr_tip_machine = s_machine;
    key_name = key_for( self );
    self iprintlnbold( "Press " + key_name + " to Remove " + perk_display_name( perk ) );
}

// -------------------- PERK NAMES --------------------
function private perk_display_name( perk )
{

    if ( !isdefined( level.pr_names ) )
    {
        level.pr_names = [];
        level.pr_names[ "specialty_juggernog" ] = "Jugger-Nog";
        level.pr_names[ "specialty_quickrevive" ] = "Quick Revive";
        level.pr_names[ "specialty_speedcola" ] = "Speed Cola";
        level.pr_names[ "specialty_staminup" ] = "Stamin-Up";
        level.pr_names[ "specialty_deadshot" ] = "Deadshot Daiquiri";
        level.pr_names[ "specialty_death_perception" ] = "Death Perception";
        level.pr_names[ "specialty_phd_flopper" ] = "PHD Flopper";
        level.pr_names[ "specialty_vulture_aid" ] = "Vulture Aid";
        level.pr_names[ "specialty_elemental_pop" ] = "Elemental Pop";
        level.pr_names[ "specialty_d_mod" ] = "Double Tap";
        level.pr_names[ "specialty_m_mod" ] = "Melee Macchiato";
        level.pr_names[ "specialty_w_mod" ] = "Wisp Tea";
        level.pr_names[ "specialty_y_mod" ] = "Widow's Wine";
        level.pr_names[ "specialty_z_mod" ] = "Mule Kick";
        level.pr_names[ "specialty_tombstone" ] = "Tombstone Soda";
    }
    name = undefined;
    if ( isstring( perk ) )
    {
        name = level.pr_names[ perk ];
    }
    if ( !isdefined( name ) )
    {
        name = "the perk";
    }
    return name;
}

// -------------------- HINT --------------------
function private remove_hint( usable, player )
{
    s_machine = resolve_machine( usable, player );
    if ( isdefined( s_machine ) && !istrue( s_machine.is_wunderfizz ) && !isdefined( machine_perk_key( s_machine ) ) )
    {

        orig0 = usable.pr_orig_hint;
        m_interact = machine_interact( s_machine );
        if ( !isfunction( orig0 ) && isdefined( m_interact ) )
        {
            orig0 = m_interact.pr_orig_hint;
        }
        if ( isfunction( orig0 ) )
        {
            learn_machine_perk( s_machine, self [[ orig0 ]]( usable, player ) );
        }
    }
    perk = undefined;
    if ( isplayer( player ) )
    {
        perk = player perk_to_remove( s_machine );
        if ( isdefined( perk ) && !player pr_in_range( s_machine ) )
        {
            perk = undefined;
        }
    }
    if ( !isdefined( perk ) )
    {
        orig = usable.pr_orig_hint;
        if ( !isfunction( orig ) )
        {
            interact = machine_interact( s_machine );
            if ( isdefined( interact ) )
            {
                orig = interact.pr_orig_hint;
            }
        }
        if ( isfunction( orig ) )
        {
            return self [[ orig ]]( usable, player );
        }
        return { #string:&"", #type:"HINT_NOBUTTON" };
    }

    key_name = "F";
    if ( player usinggamepad() )
    {
        key_name = "X";
    }
    perk_name = perk_display_name( s_machine.pr_perk_key );
    if ( perk_name == "the perk" )
    {
        perk_name = perk_display_name( perk );
    }
    prompt_text = "Press ";
    prompt_text = prompt_text + key_name;
    prompt_text = prompt_text + " to Remove ";
    prompt_text = prompt_text + perk_name;
    if ( confirm_on() && player confirm_armed( s_machine, perk ) )
    {
        prompt_text = "Press " + key_name + " again to confirm removing " + perk_name;
    }

    if ( player ishost() && player prompt_owner( s_machine ) )
    {
        player set_prompt_text( prompt_text );
    }

    if ( show_center_tip() )
    {
        player show_remove_tip( s_machine );
    }

    hint = { #buttoncallout:&"lua_menu/remove", #description:&"lua_menu/remove", #type:"HINT_BUTTON" };
    info = level._custom_perks[ perk ];
    if ( isdefined( info ) )
    {
        hint.title = info.hint_name;
        hint.icon = info.icon;
    }

    cost = remove_cost();
    if ( cost > 0 )
    {
        hint.icon_text_value = cost;
        hint.var_776a268784e089af = &"shared_hintstrings/cost_essence";
        if ( !player currency::can_afford( machine_currency( s_machine ), cost ) )
        {
            hint.aux_text = &"shared_hintstrings/not_enough_essence";
            hint.var_776a268784e089af = &"shared_hintstrings/cost_essence_not_enough";
            hint.interactable = 0;
        }
    }
    return hint;
}

// -------------------- USE --------------------
function private remove_use( player )
{
    if ( !isplayer( player ) )
    {
        return;
    }

    if ( isdefined( player.pr_last_remove_time ) && gettime() - player.pr_last_remove_time < 1500 )
    {
        return;
    }

    s_machine = resolve_machine( self, player );
    perk = player perk_to_remove( s_machine );
    if ( isdefined( perk ) && !player pr_in_range( s_machine ) )
    {
        perk = undefined;
    }
    dbg( "use: self fields " + isdefined( self.s_perk_machine ) + "/" + isdefined( self.pr_bound ) + ", machine " + machine_label( s_machine ) + ", " + player.pr_reason );

    if ( !isdefined( perk ) )
    {
        orig = self.pr_orig_use;
        if ( !isfunction( orig ) )
        {
            interact = machine_interact( s_machine );
            if ( isdefined( interact ) )
            {
                orig = interact.pr_orig_use;
            }
        }
        if ( isfunction( orig ) )
        {
            self [[ orig ]]( player );
        }
        return;
    }
    if ( istrue( player.insertingarmorplate ) || !player val::get( "allow_zm_perks" ) )
    {
        return;
    }

    // Confirmation: the first press only arms it.
    if ( confirm_on() )
    {
        now = gettime();
        if ( !player confirm_armed( s_machine, perk ) )
        {
            player.pr_confirm_time = now;
            player.pr_confirm_machine = s_machine;
            player.pr_confirm_perk = perk;
            key_name = player usinggamepad() ? "X" : "F";
            player iprintlnbold( "Press " + key_name + " again to remove " + perk_display_name( perk ) );
            dbg( "armed " + perk );
            return;
        }
        if ( now - player.pr_confirm_time < confirm_min_gap() )
        {
            // too fast after the first press (mashing Use): ignored
            return;
        }
        player.pr_confirm_time = undefined;
        player.pr_confirm_machine = undefined;
        player.pr_confirm_perk = undefined;
    }

    cost = remove_cost();
    if ( cost > 0 && !player currency::attempt_purchase( machine_currency( s_machine ), cost, 1, undefined, #"perk" ) )
    {
        return;
    }

    if ( !player zombie_perks::take_perk( perk, 0 ) )
    {
        dbg( "take_perk refused " + perk );
        return;
    }
    player.pr_last_remove_time = gettime();

    if ( isarray( player.var_9413068bac411438 ) )
    {
        player.var_9413068bac411438 = arrayremove( player.var_9413068bac411438, [ perk ] );
    }

    if ( isdefined( player.a_laststand_lost_perks ) )
    {
        player.a_laststand_lost_perks = arrayremove( player.a_laststand_lost_perks, [ perk ] );
    }
    if ( isdefined( player.var_f1650ed763b03141 ) )
    {
        player.var_f1650ed763b03141 = arrayremove( player.var_f1650ed763b03141, [ perk ] );
    }
    player playsoundtoplayer( #"ui_zm_core_purchase_success", player );
    dbg( "removed " + perk );
}
