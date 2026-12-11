// zm_cursed_rex_fixes.gsc - Cursed Reimagined: Rex Infernus fixes
// Everything Cursed Reimagined changes on Rex Infernus (zm_sat_scarab), in
// one file with its own SETTINGS. Turn each fix on or off right below
// (1 = on, 0 = off / stock). Only on Rex Infernus, in Cursed, Cursed Survival
// and Mister Peeks Mayhem; on other maps this file does nothing.
//
// Moved here from zm_cursed_optional.gsc (no death barriers, height limits,
// coordinates, co-op jungle pre-load).
// zm_cursed_rex_teleport.gsc stays its own small file: it links a script
// that only exists on Rex Infernus, so if it can't load, this file still
// works (the height limit then moves you straight to your last safe spot).

#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\outofbounds;
#using scripts\mp\zm\systems\zm_quest;
#using scripts\mp\zm\systems\zone_manager;
#using scripts\mp\zm\zm_player;

#namespace zm_cursed_rex_fixes;

function private autoexec __init__system__()
{
    system::register( #"zm_cursed_rex_fixes", undefined, &init, undefined );
}

function init()
{
    // =================================================================
    // REX INFERNUS FIXES - SETTINGS  (1 = on, 0 = off / stock)
    // =================================================================
    // No death barriers: walking into an out-of-bounds area no longer starts
    // the "return to the combat area" countdown, and the map never teleports
    // you back (teleport-back zones, "outside the playable area" check), so
    // you can explore anywhere. Off during the boss fight. You can fall out
    // of the map or get stuck.
    level.cursed_opt_rex_no_barriers = 1;

    // Height limits (only with no death barriers on):
    //  Low: go below it in a spot stock BO7 counts as out of bounds (death
    //  barrier, teleport-back zone, outside the playable area) and you're
    //  teleported back. Normal playable spots below it are never flagged.
    //  High: above it, the stock death barriers and teleport back work again
    //  (stock BO7 up high); below it they stay off for shortcuts.
    // Find the heights with kronos/cursedlog/rex.json (cursed_rex_debug).
    level.cursed_rex_height_limits = 1;
    level.cursed_rex_height_below = 1000;   // falling under this (out of bounds) = teleported back (0 = no low limit)
    level.cursed_rex_height_above = 2100;   // over this = stock barriers / teleport back (0 = no high limit)

    // Height limit teleport: 1 = the map's own teleport back (fade, effect,
    // small hit, the map's checkpoint; needs zm_cursed_rex_teleport.gsc).
    // 0 = moved straight to the last spot you stood on.
    level.cursed_rex_use_stock_teleport = 1;

    // Co-op jungle pre-load (try): the Wonder Weapon quest's jungle doesn't
    // load for co-op guests in Kronos. 1 = guests start loading the jungle
    // as soon as the fruit step begins, not only during the eating scene.
    level.cursed_opt_rex_jungle_preload = 1;

    // ---------------- Debug (set to 0 before a release) ----------------
    level.cursed_rex_debug = 0;          // TEST: what it does written to kronos/cursedlog/rex.json
    level.cursed_rex_show_coords = 0;    // TEST: your X / Y / Z on screen (lua/zm_cursed_rex_coords_post.lua, host only), to pick the height limits
    // =================================================================

    // read by lua/zm_cursed_rex_coords_post.lua ("" = hidden); cleared on
    // every map so a value from the last match never shows
    setdvar( "cursed_rex_coords", "" );
    if ( istrue( level.cursed_opt_rex_no_barriers ) )
    {
        level thread rex_no_barriers_main();
    }
    if ( istrue( level.cursed_opt_rex_jungle_preload ) )
    {
        level thread rex_jungle_preload();
    }
}

function private supported_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

// Height limits, 0 when cursed_rex_height_limits is off.
function private rex_height_below()
{
    if ( !istrue( level.cursed_rex_height_limits ) )
    {
        return 0;
    }
    return level.cursed_rex_height_below ?? 0;
}

function private rex_height_above()
{
    if ( !istrue( level.cursed_rex_height_limits ) )
    {
        return 0;
    }
    return level.cursed_rex_height_above ?? 0;
}

// =====================================================================
// NO DEATH BARRIERS + HEIGHT LIMITS (level.cursed_opt_rex_no_barriers)
// =====================================================================
// Verified in the BO7 dump:
//  - Rex Infernus (zm_sat_scarab) uses the stock out-of-bounds triggers
//    (mp/outofbounds.gsc, started by zm/gamelogic.gsc initoob()).
//  - outofbounds::enableoobimmunity( player ) makes the triggers ignore the
//    player and ends a running countdown (same as the dev scr_ignore_oob).
//    clearoob() (death) wipes ent.oobimmunity, so it is put back every tick.
//  - The boss arena has its own "trig_out_of_arena" fall handling
//    (zm_sat_scarab_boss_fight), separate from these triggers. Still, the
//    immunity is given back on the "warp_to_boss" notify so the fight is stock.
//  - Teleport-back zones (script_1dcff6bbe8de311c watch_trigger_volume:
//    "teleport_back_noent_trigger" / "teleport_back_ent_trigger") skip a
//    player with player.b_ignore_teleport_back set. The lift and the boss
//    warp clear it, so it is set again every tick.
//  - The zombies playable-area check (zm_player.gsc: damage + send back when
//    outside the life brushes) and time_travel's bad-place check skip a
//    player with player.b_ignore_playable_area_check set.
//  - On "warp_to_boss" both flags are cleared, so the boss fight is stock.
function private rex_no_barriers_main()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 1200 && !isdefined( level.mapname ); i++ )
    {
        wait 0.1;
    }
    if ( !( level.mapname === "zm_sat_scarab" ) || !supported_mode() )
    {
        rex_debug( "off: map " + ( level.mapname ?? "?" ) + ", mode " + game_utility::getgametype() );
        return;
    }
    rex_debug( "on: no death barriers, no teleport back until the boss fight" );
    level thread rex_no_barriers_boss_watch();
    while ( !istrue( level.cursed_rex_barriers_back ) )
    {
        foreach ( player in level.players )
        {
            if ( isdefined( player ) && isalive( player ) )
            {
                above = rex_height_above();
                if ( above != 0 && player.origin[ 2 ] > above )
                {
                    // up high: stock barriers / teleport back
                    if ( istrue( player.cursed_rex_oob_held ) )
                    {
                        rex_debug( "player " + player getentitynumber() + ": height " + int( player.origin[ 2 ] ) + " over " + above + ", stock barriers on" );
                    }
                    player rex_release_player();
                }
                else
                {
                    player rex_no_barriers_hold();
                }
                player rex_height_check();
            }
        }
        rex_coords_show();
        wait 0.25;
    }
}

function private rex_no_barriers_boss_watch()
{
    level endon( #"game_ended" );
    level waittill( #"warp_to_boss" );
    level.cursed_rex_barriers_back = 1;
    rex_debug( "boss fight: barriers and teleport back are stock again" );
    setdvar( "cursed_rex_coords", "" );
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            player rex_release_player();
        }
    }
}

// Gives the player back to the stock barriers / teleport back: our immunity
// count is taken off (inside a barrier = its countdown starts, like stock)
// and the two skip flags are cleared.
function private rex_release_player()
{
    if ( istrue( self.cursed_rex_oob_held ) && isdefined( self.oobimmunity ) )
    {
        if ( isdefined( self.oob ) )
        {
            outofbounds::disableoobimmunity( self );
        }
        else
        {
            // same as disableoobimmunity, without its ent.oob > 0 check
            self.oobimmunity--;
            if ( self.oobimmunity <= 0 )
            {
                self.oobimmunity = undefined;
            }
        }
    }
    self.cursed_rex_oob_held = undefined;
    self.b_ignore_teleport_back = undefined;
    self.b_ignore_playable_area_check = undefined;
}

// Teleport: the map's stock teleport back when cursed_rex_use_stock_teleport
// is on and zm_cursed_rex_teleport.gsc is loaded (level.cursed_rex_stock_teleport);
// otherwise, or if it leaves you still out of bounds, a direct move to the
// last safe spot.
// Low height limit (cursed_rex_height_below, 0 or cursed_rex_height_limits 0 = off; the high limit is
// stock barriers, see the main loop). Below it, the player is teleported
// back only if stock BO7 would flag the spot (rex_stock_flagged): normal
// playable spots below it stay free. Teleport goes to the last
// spot the player stood on (within the limits or a normal spot), saved
// every tick. Fallback:
// the map's own teleport-back spot (player.last_nearby_checkpoint).
// zm_utility::teleport_player did nothing in game (same height every try),
// so the move is done directly: setorigin + setvelocity.
function private rex_height_check()
{
    z = self.origin[ 2 ];
    if ( istrue( level.cursed_rex_debug ) )
    {
        self.cursed_rex_zmin = min( self.cursed_rex_zmin ?? z, z );
        self.cursed_rex_zmax = max( self.cursed_rex_zmax ?? z, z );
        if ( gettime() >= ( self.cursed_rex_zlog ?? 0 ) )
        {
            self.cursed_rex_zlog = gettime() + 2000;
            nengine_store_set( "cursedlog", "height_player" + ( "" + self getentitynumber() ), "height now " + int( z ) + ", lowest " + int( self.cursed_rex_zmin ) + ", highest " + int( self.cursed_rex_zmax ) );
            nengine_store_save( "cursedlog", "rex" );
        }
    }
    below = rex_height_below();
    above = rex_height_above();
    if ( below == 0 )
    {
        return;
    }
    if ( istrue( self.inlaststand ) || self.sessionstate == "spectator" || self isnoclip() || self isufo() || istrue( self.cursed_rex_teleporting ) )
    {
        return;
    }
    // the high limit is stock (main loop), only the low one teleports here
    past = below != 0 && z < below;
    reason = past ? self rex_stock_flagged() : "";
    if ( past && reason == "" && gettime() >= ( self.cursed_rex_freelog ?? 0 ) )
    {
        self.cursed_rex_freelog = gettime() + 5000;
        rex_debug( "player " + self getentitynumber() + ": height " + int( z ) + " past the limit but a normal spot, not teleported" );
    }
    if ( reason == "" )
    {
        if ( self isonground() )
        {
            self.cursed_rex_safe_pos = self.origin;
            self.cursed_rex_safe_angles = self getplayerangles();
        }
        return;
    }
    self thread rex_height_teleport( z, reason );
}

// Would stock BO7 flag this spot? Death barrier (outofbounds triggers, the
// test still works with our immunity on), teleport-back zone, or outside the
// zombies playable area.
function private rex_stock_flagged()
{
    if ( self outofbounds::istouchingoobtrigger() )
    {
        return "death barrier";
    }
    if ( !isdefined( level.cursed_rex_tp_volumes ) )
    {
        level.cursed_rex_tp_volumes = arraycombine( getnoentvolumearray( "teleport_back_noent_trigger", #targetname ) ?? [], getentarray( "teleport_back_ent_trigger", #script_noteworthy ) ?? [] );
    }
    foreach ( volume in level.cursed_rex_tp_volumes )
    {
        if ( isdefined( volume ) && self istouching( volume ) )
        {
            return "teleport-back zone";
        }
    }
    if ( !self rex_in_playable_area() )
    {
        return "outside the playable area";
    }
    return "";
}

// The zombies playable-area test (zm_player.gsc playable-area loop):
// inside = touching a life brush, or in an enabled zone and not in a kill
// brush, or the closest navmesh point is in one of the map's extra zones
// (level.var_239f27811d6175db). Same test, called directly, because the
// stock loop is turned off for the player by b_ignore_playable_area_check.
function private rex_in_playable_area()
{
    if ( self zm_player::in_life_brush() )
    {
        return true;
    }
    s_zone = self zone_manager::get_current_zone();
    if ( isdefined( s_zone ) && istrue( s_zone.is_enabled ) && !self zm_player::in_kill_brush() )
    {
        return true;
    }
    if ( isarray( level.var_239f27811d6175db ) )
    {
        closest = getclosestpointonnavmesh( self.origin + ( 0, 0, 10 ) );
        if ( isdefined( closest ) )
        {
            s_zone = zone_manager::get_zone_from_location( closest );
            if ( isdefined( s_zone ) && arraycontains( level.var_239f27811d6175db, s_zone.script_zone_name ) )
            {
                return true;
            }
        }
    }
    return false;
}

function private rex_height_teleport( z, reason )
{
    self endon( #"disconnect" );
    self.cursed_rex_teleporting = 1;
    // Stock teleport back (zm_cursed_rex_teleport.gsc, Rex Infernus only):
    // fade, effect, small hit, the map's checkpoint spot.
    if ( istrue( level.cursed_rex_use_stock_teleport ) && isfunction( level.cursed_rex_stock_teleport ) )
    {
        rex_debug( "player " + self getentitynumber() + ": height " + int( z ) + " past the height limit (" + reason + "), stock teleport back" );
        self [[ level.cursed_rex_stock_teleport ]]();
        wait 0.5;
        z2 = self.origin[ 2 ];
        below = rex_height_below();
        if ( !( below != 0 && z2 < below ) || self rex_stock_flagged() == "" )
        {
            self.cursed_rex_teleporting = undefined;
            return;
        }
        rex_debug( "player " + self getentitynumber() + ": stock teleport left you at height " + int( z2 ) + ", moving you to the last safe spot" );
    }
    pos = self.cursed_rex_safe_pos;
    angles = self.cursed_rex_safe_angles;
    where = "last safe spot";
    if ( !isdefined( pos ) && isdefined( self.last_nearby_checkpoint ) )
    {
        checkpoint = self.last_nearby_checkpoint;
        spots = isdefined( checkpoint.target ) ? utility::getstructarray( checkpoint.target, "targetname" ) : [];
        spot = spots[ self getentitynumber() ] ?? spots[ 0 ] ?? checkpoint;
        pos = spot.origin;
        angles = spot.angles;
        where = "map checkpoint";
    }
    if ( !isdefined( pos ) )
    {
        rex_debug( "player " + self getentitynumber() + ": height " + int( z ) + " past the height limit, but no safe spot yet" );
        wait 1;
        self.cursed_rex_teleporting = undefined;
        return;
    }
    rex_debug( "player " + self getentitynumber() + ": height " + int( z ) + " past the height limit (" + reason + "), teleported back (" + where + ", height " + int( pos[ 2 ] ) + ")" );
    self dontinterpolate();
    self setorigin( pos + ( 0, 0, 4 ) );
    self setvelocity( ( 0, 0, 0 ) );
    if ( isdefined( angles ) )
    {
        self setplayerangles( angles );
    }
    wait 0.5;
    self.cursed_rex_teleporting = undefined;
}

// On-screen coordinates for the host (dvars are per machine, so co-op guests
// don't see theirs). Written only when the text changes.
function private rex_coords_show()
{
    host = level.players[ 0 ];
    text = "";
    if ( istrue( level.cursed_rex_show_coords ) && isdefined( host ) && isalive( host ) )
    {
        o = host.origin;
        text = "X " + int( o[ 0 ] ) + "   Y " + int( o[ 1 ] ) + "   Z (height) " + int( o[ 2 ] );
    }
    if ( text != ( level.cursed_rex_coords_last ?? "" ) )
    {
        level.cursed_rex_coords_last = text;
        setdvar( "cursed_rex_coords", text );
    }
}

// Keeps the no-teleport flags and one immunity count on the player
// (re-added after death / the lift wiped them).
function private rex_no_barriers_hold()
{
    self.b_ignore_teleport_back = 1;
    self.b_ignore_playable_area_check = 1;
    if ( istrue( self.cursed_rex_oob_held ) && isdefined( self.oobimmunity ) && self.oobimmunity > 0 )
    {
        return;
    }
    self.cursed_rex_oob_held = 1;
    rex_debug( "player " + self getentitynumber() + ": barriers off" + ( isdefined( self.oob ) ? " (was inside one, countdown stopped)" : "" ) );
    if ( isdefined( self.oob ) )
    {
        // inside a barrier right now: this also stops the countdown
        outofbounds::enableoobimmunity( self );
    }
    else
    {
        // same as enableoobimmunity, without its ent.oob > 0 check
        self.oobimmunity = ( self.oobimmunity ?? 0 ) + 1;
    }
}

// =====================================================================
// JUNGLE PRE-LOAD FOR CO-OP GUESTS (level.cursed_opt_rex_jungle_preload)
// =====================================================================
// Verified in the BO7 dump (zm_sat_scarab_ww_quest.gsc):
//  - Entering the jungle (astral plane, function_80ea67ae1394c952): the map
//    only asks the player's game to load it (predictstreamposuntilcleared on
//    the "lc_a_p_spawn_parent" spawn) during the fruit-eating scene, a few
//    seconds before the warp. On the host the area is local; guests in
//    Kronos arrive before it's loaded.
//  - The jungle is used from quest step hash_35331de6580ad19f (fruit) and
//    collect_ww_parts through solve_riddle, until craft_ww.
//  - Players inside have ent_flag "WW_PLAYER_IN_A_P_SPACE"; the map then
//    handles streaming itself (center vine loop), so they're skipped.
// Here: during that window, every 10 s each guest (not the host) gets
// setadditionalstreamposuntilcleared( jungle spawn ), cleared when the
// window ends. Works only if Kronos passes stream requests on to guests.
function private rex_jungle_preload()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 1200 && !isdefined( level.mapname ); i++ )
    {
        wait 0.1;
    }
    if ( !( level.mapname === "zm_sat_scarab" ) || !supported_mode() )
    {
        return;
    }
    s_jungle = undefined;
    on = 0;
    while ( true )
    {
        wait 10;
        active = rex_jungle_window();
        if ( active && !isdefined( s_jungle ) )
        {
            s_jungle = utility::getstruct( "lc_a_p_spawn_parent", "targetname" );
        }
        if ( active && isdefined( s_jungle ) && !istrue( level.cursed_rex_barriers_back ) )
        {
            if ( !on )
            {
                rex_debug( "jungle pre-load on for co-op guests (Wonder Weapon fruit step)" );
                on = 1;
            }
            foreach ( player in level.players )
            {
                if ( !isdefined( player ) || player ishost() || !isalive( player ) )
                {
                    continue;
                }
                if ( isdefined( player.ent_flag ) && istrue( player.ent_flag[ "WW_PLAYER_IN_A_P_SPACE" ] ) )
                {
                    continue;
                }
                if ( istrue( player.b_teleport_back ) )
                {
                    continue;
                }
                player setadditionalstreamposuntilcleared( s_jungle.origin );
                player.cursed_rex_jungle_stream = 1;
            }
        }
        else if ( on )
        {
            rex_debug( "jungle pre-load off" );
            on = 0;
            foreach ( player in level.players )
            {
                if ( isdefined( player ) && istrue( player.cursed_rex_jungle_stream ) )
                {
                    player.cursed_rex_jungle_stream = undefined;
                    if ( !( isdefined( player.ent_flag ) && istrue( player.ent_flag[ "WW_PLAYER_IN_A_P_SPACE" ] ) ) )
                    {
                        player clearadditionalstreampos();
                    }
                }
            }
        }
    }
}

// Fruit step reached (or parts step started) and the Wonder Weapon isn't
// being crafted yet.
function private rex_jungle_window()
{
    fruit = zm_quest::get_quest_step( #"scarab_ww_quest", #"hash_35331de6580ad19f" );
    parts = zm_quest::get_quest_step( #"scarab_ww_quest", #"collect_ww_parts" );
    craft = zm_quest::get_quest_step( #"scarab_ww_quest", #"craft_ww" );
    started = ( isdefined( fruit ) && istrue( fruit.started ) ) || ( isdefined( parts ) && istrue( parts.started ) );
    crafting = isdefined( craft ) && ( istrue( craft.started ) || istrue( craft.completed ) );
    return started && !crafting;
}

function private rex_debug( text )
{
    if ( !istrue( level.cursed_rex_debug ) )
    {
        return;
    }
    level.cursed_rex_log_n = ( level.cursed_rex_log_n ?? 0 ) + 1;
    nengine_store_set( "cursedlog", "r" + level.cursed_rex_log_n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "rex" );
}
