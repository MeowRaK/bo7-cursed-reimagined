// BO7 Zombies (Kronos) - Cursed Reimagined: standalone GSC rules mod.
// Active only in Cursed (zm_rb_r_mod), Cursed Survival (zm_rb_r_mod_survival)
// and Mister Peeks Mayhem (zm_rb_rh_mod); every other mode is left stock.
// Source build: not compiled or runtime tested; verify in an offline game.
//
// What this file changes (each feature has its own section below):
//  - Pack-a-Punch: max level IV; the PaP level sets the weapon's rarity
//    (I blue, II purple, III legendary, IV ultra).
//  - Armor: no starting armor (a saved-round load keeps its saved armor);
//    normal zombies outside boss fights: built-in Turtle Shell (back hits
//    fully absorbed); front hits: no armor without a Jugger-Nog major
//    augment, stock x0.70 with any other major, x0.85 with Turtle Shell;
//    specials / elites and every hit during a boss fight use stock BO7
//    armor (Dancing Arnie: normal zombies keep hard armor in boss fights);
//    armor damage follows the real round up to level.cursed_armor_cap_round.
//  - Zombie attack damage: normal zombies always use the round-11 tier;
//    other enemies use it in rounds 1-10 only.
//  - Zombie speed: no super sprinters outside boss fights (capped to sprint).
//  - No armored zombies outside boss fights (spawned as plain zombies).
//    Both this and "no super sprinters" are off when
//    level.cursed_opt_stock_zombies = 1 (zm_cursed_optional.gsc).
//  - Starting loadout: the 1911 and the knife use each player's saved
//    Zombie Build; no GobbleGums are pre-loaded.
//  - Classic damage: White 1911 uses BO1 hit-location damage; White knife
//    uses BO1-BO3 hits-to-kill; Mocha Maul classic knife for every player.
//  - Arsenal: random Ammo Mod for 250 Salvage (no rarity upgrades).
//  - Wall-buys: locked to Green, shown with classic white chalk.
//  - Mystery Box: regular weapons are Green; the map Wonder Weapon is in the
//    box from round 1 (level.cursed_box_ww_copies copies); in Mister Peeks
//    Mayhem the Ray Gun / Mk 2 chance is reduced (level.cursed_peeks_raygun_keep).
//  - Aether Tools removed everywhere (T.E.D.D. chests give the tier's Aether
//    Crystal instead). Field Upgrades have a fixed kill cost each (no increase).
//  - Wonder Weapons: map Wonder Weapons one-hit normal and armored zombies
//    at PaP III+ and deal x1.7 to other non-boss enemies at PaP IV; LGM-1
//    PaP IV saucer strike; Ray Gun / Mk 2 x2 (PaP I-III) and x2.5 (PaP IV).
//  - Box weapons dropped by a melee keep the Zombie Build; Death
//    Perception has no orange indicator.
//
// Tunables are the level.cursed_* values set in init() and in each section.

// script_aa3bac81ad4fc8e = stock GobbleGum core (#namespace bgb), referenced
// by this exact hashed name in stock scripts\mp\zm\points.gsc.
#using script_4478f81b31480314;
#using script_aa3bac81ad4fc8e;
#using scripts\common\ai\aitypes\shared\zombie\zombie_damage;
#using scripts\common\ai\aitypes\shared\zombie\zombie_utils;
#using scripts\common\callbacks;
#using scripts\common\shared_func_utility;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\common\weapon;
#using scripts\mp\ammomods\ammo_mod;
#using scripts\mp\augments\m_mod_augments;
#using scripts\mp\augments\zombie_augments;
#using scripts\mp\common\utility\perk;
#using scripts\mp\armor;
#using scripts\mp\currency;
#using scripts\mp\interaction;
#using scripts\mp\loot\common_cache;
#using scripts\mp\loot\common_item;
#using scripts\mp\loot\common_item_database;
#using scripts\mp\loot\common_item_weapon;
#using scripts\mp\magicbox;
#using scripts\mp\pack_a_punch;
#using scripts\mp\purchasemenu;
#using scripts\mp\supers;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\common\utility\musicbank_utility;
#using scripts\mp\common\utility\lui_game_event_aggregator;
#using scripts\mp\wallbuy;
#using scripts\mp\weaponmetadata;
#using scripts\mp\zm\systems\zm_armor;
#using scripts\mp\zm\systems\zm_round_spawning;
#using scripts\mp\zm\zm_player;
#using scripts\mp\zm\zm_utility;

#namespace bo7_cursed_fresh;

function private autoexec __init__system__()
{
    system::register( #"bo7_cursed_fresh_rules", undefined, &init, undefined );
}

function private supported_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

function init()
{
    // Arsenal prompt text read by zm_cursed_arsenal_prompt_post.lua ("" = hidden).
    // Reset first so no mode inherits a value from a previous match.
    setdvar( "cursed_arsenal_prompt", "" );
    if ( !supported_mode() )
    {
        return;
    }

    level callback::add( #"player_spawned", &on_player_spawned );
    level callback::add( "on_variant_wallbuy_spawn", &on_armor_wall_spawned );

    // PaP IV in some configurations has a menu item with mismatched tier=3.
    // The fallback applies only when the menu identifies the level4 item.
    lui_game_event_aggregator::registeronluieventcallback( &pap_four_fallback, "pap_weaponupgrade_purchase" );

    // Clear the 3 GobbleGums stock pre-loads at connect (see GOBBLEGUMS section).
    level callback::add( #"player_connect", &on_player_connect_gobblegums );
    level callback::add( #"player_spawned", &on_player_connect_gobblegums );
    if ( isdefined( level.players ) )
    {
        foreach ( player in level.players )
        {
            player thread clear_starting_gobblegums(); // already connected before init
        }
    }

    level thread maintain_pap_and_starting_armor();
    // Field Upgrades: fixed cost per Field Upgrade (see section).
    // TEST: 1 = Field Upgrade charge readout on screen (cost, charged, kills
    // left). 0 = off.
    level.cursed_fu_debug = 0;
    level thread cursed_fu_setup();
    // Fire Sale: the extra boxes can be used right away (see section).
    level thread firesale_instant_boxes();
    // Box weapons (see section). 1 = on, 0 = stock.
    level.cursed_box_no_wall_weapons = 1;
    // Revive system (code in zm_relic_rebalance.gsc, "CURSED REIMAGINED REVIVE
    // SYSTEM"): self revives only from Quick Revive in solo (3, +1 with
    // Emergency Medkit), in co-op only 1 with Emergency Medkit + Quick Revive,
    // no kits from loot / crafting / T.E.D.D.,
    // solo Quick Revive without power. 1 = on, 0 = stock.
    level.cursed_revive = 1;
    // Round transition (see ROUND TRANSITION SYNC): the round-end music and
    // effects start on the last kill instead of 3 s later; the transition
    // stays as long as stock. 1 = on, 0 = stock.
    // Round timeout (see NO ROUND TIMEOUT): 1 = the last zombies of a round
    // are never killed off by the stock timer. 0 = stock (killed after 10 min).
    level.cursed_no_round_timeout = 1;
    level thread no_round_timeout();
    level.cursed_round_sync = 1;
    level.cursed_round_sync_time = 3;
    level thread round_sync_install();
    // Mister Peeks headphones (song Easter egg) can be used again this many
    // rounds after the song played. 0 = stock (once per match).
    level.cursed_headphones_rounds = 5;
    // Debug: 1 = write the headphones steps to kronos/cursedlog/headphones.json.
    level.cursed_hp_debug = 0;
    level thread headphones_retoggle();
    // GobbleGum machine (see GOBBLEGUM MACHINE - BO3 PRICES): price of the
    // 1st / 2nd / 3rd gum each round, then wait for the next round.
    level.cursed_bgb_prices = [ 0, 1500, 4500 ];
    level thread bgb_bo3_install();
    // 1 = every box weapon has the same chance (classic zombies), 0 = stock
    // class weights.
    level.cursed_box_equal = 1;
    // % of box rolls where wall-buy weapons are allowed. 0 = removed,
    // 100 = like any other box weapon.
    level.cursed_box_wall_chance = 0;
    // 1 = the box never gives a weapon you are already holding (it re-rolls).
    level.cursed_box_no_dupes = 1;
    // 1 = add weapons that are in the game but missing from the box pool
    // (Ballistic Knife + newer guns, see box_extra_names), same chance as
    // any other box weapon.
    level.cursed_box_extras = 1;
    // Debug: 1 = write box extras / duplicate blocks to kronos/cursedlog/box.json.
    level.cursed_box_debug = 0;
    level thread box_no_wall_weapons();
    level thread bind_armor_walls();
    level thread no_super_sprinters(); // no super sprinters outside boss fights
    // Extra % chance per box use to force the map's own Wonder Weapon.
    // 0 = off: the map Wonder Weapon is already in the box's Wonder Weapon
    // list with the same chance as the Ray Gun.
    level.cursed_box_ww_chance = 0;
    // Max copies of the map's Wonder Weapon (on the ground + held).
    level.cursed_box_ww_copies = 4;
    // 1 = box odds never change with the round: every round uses the first
    // round entry (rounds 1-5) for Wonder Weapon / legacy / support /
    // equipment chances. 0 = stock round scaling.
    level.cursed_box_flat_odds = 1;
    // Recent box guns (per player): a gun the box gave you can't come again
    // for your next cursed_box_recent_block buys; for the next
    // cursed_box_recent_reduce buys after that it is blocked
    // cursed_box_recent_cut % of the time (50 = half the chance).
    level.cursed_box_recent_block = 3;
    level.cursed_box_recent_reduce = 2;
    level.cursed_box_recent_cut = 50;
    level thread unlock_map_wonder_weapons();

    // Zombie attack damage tier hook (see ZOMBIE ATTACK DAMAGE section).
    // Armor damage follows the real round up to this round, then stays at that
    // round's tier (stock tiers: 31/41/51/61...).
    level.cursed_armor_cap_round = 61;
    // Built-in Turtle Shell: armor wear from zombie back hits without Jugger-Nog.
    // Stock augment = 0.5. 0.70-0.80 = 40-60% less benefit than the augment.
    level.cursed_shell_armor_mult = 0.75;
    // Same, with Jugger-Nog but without the Turtle Shell augment (augment = stock 0.5).
    level.cursed_shell_armor_mult_jugg = 0.5;
    // Front-hit armor from normal zombies, as a fraction of stock plate
    // mitigation: Jugger-Nog + Turtle Shell / + any other major augment.
    level.cursed_shell_front_mult = 0.85;
    level.cursed_front_armor_mult = 0.70;
    // Hard armor (Relic Rebalance's Dancing Arnie sets level.rr_arnie_hard_armor):
    // Turtle Shell front = stock x this, other majors = no front armor, and in
    // boss fights only non-normal attackers use stock armor.
    level.cursed_arnie_shell_front_mult = 0.5;
    level thread install_early_round_damage_tier();

    // Map Wonder Weapons one-hit normal zombies at PaP III+ (see section).
    install_ww_instakill();

    // Ray Gun / Mark II: x2 damage at PaP I-III, x2.5 at PaP IV (see section).
    install_raygun_pap_double();
    // LGM-1 PaP IV saucer strike (see section).
    install_lgm_strike();

    // Death Perception "Sixth Sense" - no orange edge glow (see section).
    callback::add( "zm_perk_obtained", &sixth_sense_no_glow );

    // Starting 1911 uses the player's own Zombie Build (see section below).
    level thread install_starting_1911_build_hook();

    // Classic BO1 white-1911 damage by hit location (see section at the end).
    level zombie_utils::register_zombie_weapon_damage_callback( "sat_pi_alcor_mp", &classic_1911_leg_damage );

    // Classic BO1-BO3 starting knife hits-to-kill (see section after the classic 1911).
    level zombie_utils::register_zombie_agent_damage_callback( &classic_knife_damage );

    // Weapon progression: PaP rarity, Arsenal, wall-buys, Mystery Box (see section).
    level callback::add( "zm_packed_weapon", &on_packed_weapon_rarity );
    level callback::add( "zm_packed_weapon_non_augment", &on_packed_weapon_rarity );
    level callback::add( #"player_weapon_change", &on_weapon_change_rarity );
    level callback::add( #"player_weapon_change", &classic_knife_on_weapon_change );
    level callback::add( "zm_perk_lost", &classic_knife_on_perk_lost );
    level thread classic_knife_install_augment_check();
    level callback::add( #"on_arsenal_spawned", &on_arsenal_spawned_bind );
    level callback::add( "on_round_end", &on_round_end_lock_wallbuys );
    level thread lock_wallbuys_green_init();
    level thread lock_magicbox_green();
    level callback::add( #"item_spawn_allowed", &veto_aether_tool_spawn );
    // T.E.D.D. task chests: Aether Tool slots -> tier Aether Crystal.
    level callback::add( "teddtask_complete", &tedd_rewards_no_tools );
    level callback::add( #"item_spawn_begin", &keep_build_on_box_drop );

}

// -------------------- PACK-A-PUNCH --------------------
function private pap_price( item )
{
    if ( !isdefined( item ) )
    {
        return 0;
    }
    if ( !isdefined( item.itemref ) )
    {
        return item.cost ?? 0;
    }

    switch ( item.itemref )
    {
        case "level1": return 5000;
        case "level2": return 20000;
        case "level3": return 35000;
        case "level4": return 50000;
    }
    return item.cost ?? 0;
}

function private pap_four_fallback( channel, menuitemindex )
{
    if ( !supported_mode() || channel != "pap_weaponupgrade_purchase" || !isdefined( menuitemindex ) )
    {
        return;
    }
    s_menu = pack_a_punch::get_pap_purchase_menu( self.origin );
    if ( !isdefined( s_menu ) )
    {
        return;
    }
    item = purchasemenu::create_item_struct( s_menu.ref, menuitemindex );
    if ( !isdefined( item ) || !isdefined( item.itemref ) || item.itemref != "level4" )
    {
        return;
    }
    if ( item.tier == 4 )
    {
        return; // A corrected menu entry is handled by the game itself.
    }
    gun = self getcurrentweapon();
    if ( !isweapon( gun ) || self pack_a_punch::get_pap_level( gun ) != 3 )
    {
        return;
    }
    if ( !self currency::attempt_purchase( #"essence", 50000, 1, undefined, #"packapunch" ) )
    {
        purchasemenu::function_93f934ea2f1c06f8( 3 );
        return;
    }
    self pack_a_punch::pap_weapon( gun, 3, 50000, undefined, #"essence" );
    purchasemenu::function_93f934ea2f1c06f8( 1 );
}

// Starting-armor hook (level.startingarmoroverridefunc). A saved-round load
// goes through the stock zm_give_starting_armor(), which restores the
// saved armor; every other spawn starts with none.
function private loading_saved_round()
{
    return utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && istrue( utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) );
}

// True on the first spawn of a saved-round load (see saved_armor_done()).
function private has_saved_armor()
{
    if ( istrue( self.cursed_saved_armor_done ) )
    {
        return false;
    }
    // Saved-round check through the stock shared func (no direct zm_save link).
    return loading_saved_round();
}

function private empty_starting_armor( player )
{
    if ( isdefined( player ) && player has_saved_armor() )
    {
        return player zm_armor::zm_give_starting_armor( player );
    }
    return [ 0, 0 ];
}

function private maintain_pap_and_starting_armor()
{
    level endon( #"game_ended" );
    while ( supported_mode() )
    {
        // Stock scripts can reset max PaP from 4 to 3 for lower relic tiers.
        level.get_pap_cost_override = &pap_price;
        level.max_pack_a_punch_level = 4;
        level.startingarmoroverridefunc = &empty_starting_armor;
        // Stock Arsenal rarity upgrades refuse (no charge) at max 0;
        // stock relic setup otherwise sets 4 or 5.
        level.arsenal_max_weapon_rarity = 0;
        // Zm_store_chompy offers an Aether Tool only when this table
        // has an entry for the next rarity (can_player_use_type); empty =
        // the store picks another item instead (no wasted purchase).
        level.var_a90df52f7134ce0 = [];
        // Field Upgrades (v10.0, back to the stock cost path that worked
        // with the old fixed 40): stock cost = bundle pointsNeeded +
        // player.superincreasecost. var_d8c17916fed09937 (added to
        // superincreasecost after each use) stays 0, and superincreasecost
        // is set so the total is the chart cost for the equipped one.
        // TEDD tasks still work (level.var_750a1cea39c9abc8 wins while set).
        level.var_d8c17916fed09937 = 0;
        if ( level.var_750a1cea39c9abc8 === 40 )
        {
            level.var_750a1cea39c9abc8 = undefined;   // older builds forced 40
        }
        if ( isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                p cursed_fu_set_cost();
            }
        }

        // The no-armor *modifier* also disables purchases. Keep it off.
        if ( isdefined( level.zm_mode_modifiers ) )
        {
            level.zm_mode_modifiers.zmmodenoarmor = 0;
        }
        wait 0.10;
    }
}

// -------------------- NO ARMOR AT SPAWN --------------------
function private on_player_spawned( params )
{
    if ( !supported_mode() || !isplayer( self ) )
    {
        return;
    }
    self.fresh_armor_bought_this_life = 0;
    // Built-in Turtle Shell (see section at the end).
    self.callback_armor_damage_override = &cursed_shell_absorb;
    self.callback_armor_post_damage_override = &cursed_shell_post;
    // A saved-round load keeps its saved armor on the first spawn: do not clear it.
    if ( !self has_saved_armor() )
    {
        self thread clear_spawn_armor();
    }
    self thread saved_armor_done();

    // The stock starting 1911 is built from this player's own Zombie Build.
    self arm_starting_1911_build();

    // Classic knife (Mocha Maul) - see section at the end.
    self thread classic_knife_on_spawn();
}

// Ends the saved-armor window once round logic has started.
function private saved_armor_done()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    wait 1.0;
    self.cursed_saved_armor_done = 1;
}

function private clear_spawn_armor()
{
    self endon( #"disconnect" );
    // Stock armor initialization can execute one or two frames after spawn.
    wait 0.20;
    if ( !self.fresh_armor_bought_this_life )
    {
        self force_armor_zero();
    }
    wait 0.50;
    if ( !self.fresh_armor_bought_this_life )
    {
        self force_armor_zero();
    }
    // Pre-match setup can hand armor out again before round 1.
    level endon( #"game_ended" );
    level utility::flag_wait( "begin_round_logic" );
    waitframe();
    if ( !self.fresh_armor_bought_this_life && !self has_saved_armor() )
    {
        self force_armor_zero();
    }
}

function private force_armor_zero()
{
    self.platecarrierlevel = 0;
    self.maxarmorhealth = 0;
    self.hasgoldenarmorplate = 0;
    self setclientomnvar( "ui_armor_current_level", 0 );
    self armor::setarmorhealth( 0, 1, 1 );
    self armor::external_setarmorplates( 0 );
}

// -------------------- ARMOR WALL-BUY --------------------
function private is_armor_wall( wall )
{
    if ( !isdefined( wall ) )
    {
        return false;
    }
    if ( isdefined( wall.variant_type ) && ( wall.variant_type == "armor" || wall.variant_type == #"armor" ) )
    {
        return true;
    }
    return isdefined( wall.scriptablenamehash ) && wall.scriptablenamehash == #"wallbuy_zm_t10_armor_legendary";
}

function private on_armor_wall_spawned( params )
{
    if ( supported_mode() && is_armor_wall( self ) )
    {
        self bind_one_armor_wall();
    }
}

function private bind_armor_walls()
{
    level endon( #"game_ended" );
    while ( supported_mode() )
    {
        // Bind the game's existing armor-variant registration; do not create
        // replacement wallbuy entities or change scriptable part states.
        Wallbuy::register_wallbuy_variant_spawn( "armor", &purchase_armor, &armor_hint );
        if ( isdefined( level.interacts ) )
        {
            foreach ( wall in level.interacts )
            {
                if ( is_armor_wall( wall ) )
                {
                    wall bind_one_armor_wall();
                }
            }
        }
        wait 0.25;
    }
}

function private bind_one_armor_wall()
{
    self interaction::set_interact_use_callback( &purchase_armor );
    self interaction::set_interact_hint_callback( &armor_hint );
}

function private next_armor_tier( player )
{
    return minint( 4, ( player.platecarrierlevel ?? 0 ) + 1 );
}

function private armor_cost( tier )
{
    switch ( tier )
    {
        case 1: return 2500;
        case 2: return 4000;
        case 3: return 10000;
        case 4: return 25000;
    }
    return 25000;
}

function private purchase_armor( player )
{
    if ( !supported_mode() || !isplayer( player ) )
    {
        return;
    }
    if ( player.hasgoldenarmorplate )
    {
        return;
    }
    tier = next_armor_tier( player );
    cost = armor_cost( tier );
    if ( tier == 4 && !utility::issharedfuncdefined( #"zombie", #"set_golden_armor" ) )
    {
        return;
    }
    if ( !player currency::attempt_purchase( #"essence", cost, 1, undefined, #"wallbuy" ) )
    {
        player playsoundtoplayer( #"ui_zm_core_purchase_deny", player );
        return;
    }
    player.fresh_armor_bought_this_life = 1;
    if ( tier == 4 )
    {
        player utility::callsharedfunc( #"zombie", #"set_golden_armor" );
    }
    else
    {
        player zm_armor::give_armor( tier );
    }
    params = spawnstruct();
    params.cost = cost;
    params.armor_level = tier;
    params.currency = #"essence";
    player callback::callback( "wallbuy_armor_purchased", params );
    player playsoundtoplayer( #"ui_zm_core_purchase_success", player );
}

function private armor_hint( wall, player )
{
    if ( !supported_mode() || !isplayer( player ) )
    {
        return { #string:&"", #type:"HINT_NOBUTTON" };
    }
    tier = next_armor_tier( player );
    cost = armor_cost( tier );
    title = &"shared_hintstrings/armor_vest_lv1_pickup";
    description = &"cp_zmb/armor1_desc";
    switch ( tier )
    {
        case 2:
            title = &"shared_hintstrings/wallbuy_armor_hint_level_ii";
            description = &"cp_zmb/armor2_desc";
            break;
        case 3:
            title = &"shared_hintstrings/wallbuy_armor_hint_level_iii";
            description = &"cp_zmb/armor3_desc";
            break;
        case 4:
            title = &"shared_hintstrings/wallbuy_armor_hint_gold";
            if ( isdefined( level.var_c3cbabc25cac9c8e ) )
            {
                description = level.var_c3cbabc25cac9c8e.var_ecaed48dad41d0ff;
            }
            break;
    }
    hint = { #icon:"ui_icon_zm_ping_armor", #icon_text_value:cost, #icon_text:&"shared_hintstrings/cost_essence", #description:description, #title:title, #buttoncallout:&"shared_hintstrings/hint_buy", #params:[ cost, &"" ], #type:"HINT_BUTTON" };
    hint.string = title;
    if ( player.hasgoldenarmorplate )
    {
        hint.title = &"cp_zmb/armor_repair";
        hint.interactable = 0;
    }
    else if ( player currency::get_currency_amount( #"essence" ) < cost )
    {
        hint.aux_text = &"shared_hintstrings/not_enough_essence";
        hint.interactable = 0;
    }
    return hint;
}

// -------------------- MAP WONDER WEAPONS: AVAILABLE AT MATCH START --------------------
function private unlock_map_wonder_weapons()
{
    level endon( #"game_ended" );
    utility::flag_wait( "setup_magicbox_weapons" );
    utility::flag_wait( "magicbox_ready" );

    // Five map quests in this dump explicitly call function_2e49...(1)
    // to remove their map Wonder Weapon from the box until the quest ends.
    // The box bundle does not always select the map's own Wonder Weapon list;
    // ensure_map_wonder_list() puts it in place before the loop starts.
    ensure_map_wonder_list();
    level thread unlock_map_wonder_loop();

    // Optional forced map Wonder Weapon roll (see box_force_map_wonder).
    level callback::add( "magicbox_used", &box_force_map_wonder );
    level callback::add( "magicbox_used", &box_half_rayguns_peeks ); // Mister Peeks Mayhem Ray Gun reduction
}

// Forces the map's own Wonder Weapon into a box roll (level.cursed_box_ww_chance).
// Stock hook (magicbox.gsc on_use_magicbox): player callback "magicbox_used"
// with params.s_magicbox runs right before the roll. setup_magicbox_weapon_array()
// takes s_magicbox.var_aef038a20b4915b3 as a forced item ("itemspawnentry:" +
// name), marks it rolled_wonder / ultra, and still re-rolls from the normal
// list when the item limit is reached or the player already has it.
// Kowakujo's Maneki-neko easter egg uses the same field.
function private box_map_wonder_item()
{
    switch ( level.mapname )
    {
        case "zm_sat_firefly":
            return "zm_sat_item_weapon_ww_firefly";
        case "zm_sat_hornet":
            return "zm_sat_item_weapon_ww_hornet";
        case "zm_sat_locust":
            return "zm_sat_item_weapon_ww_locust";
        case "zm_sat_mantis":
            return "zm_sat_item_weapon_ww_mantis";
        case "zm_sat_ruby":
            return "zm_sat_item_weapon_ww_ruby";
        case "zm_sat_scarab":
            return "zm_sat_item_weapon_ww_scarab";
    }
    return undefined;
}

function private box_force_map_wonder( params )
{
    if ( !supported_mode() || !isdefined( params ) || !isdefined( params.s_magicbox ) )
    {
        return;
    }
    item = box_map_wonder_item();
    if ( !isdefined( item ) || randomfloat( 100 ) >= level.cursed_box_ww_chance )
    {
        return;
    }
    params.s_magicbox.var_aef038a20b4915b3 = item;
    params.s_magicbox thread box_clear_forced_wonder();
}

function private box_clear_forced_wonder()
{
    waitframe();
    if ( isdefined( self ) )
    {
        self.var_aef038a20b4915b3 = undefined;
    }
}

// Box Wonder Weapon list. The Cursed box bundle (magicbox_sat_zm_r_mod) has
// no per-map Wonder Weapon table for most maps, which leaves
// level.var_8b6bf63f61fe01f9 on the generic list (Ray Gun + Mk 2 only), so
// the map's Wonder Weapon would never enter the box.
function private ensure_map_wonder_list()
{
    // Use the map's own box Wonder Weapon list. The dump has one per map
    // (itemspawnlist zm_sat_<map>_items_magicbox_weapon_wonder_list: Ray Gun 1,
    // Ray Gun Mk 2 1, map Wonder Weapon 1). Its entries go into
    // level.var_c5111f0d24e5789a, the same item table the stock
    // setup_magicbox_weapons() fills, so the map Wonder Weapon has exactly the
    // Ray Gun's chance on every map and mode.
    if ( !isdefined( box_map_wonder_item() ) )
    {
        return;
    }
    map_list = level.mapname + "_items_magicbox_weapon_wonder_list";
    list_bundle = getscriptbundle( hashcat( %"itemspawnlist:", map_list ) );
    if ( !isdefined( list_bundle ) || !isarray( list_bundle.itementries ) )
    {
        return;
    }
    level.var_8b6bf63f61fe01f9 = map_list;
    if ( !isdefined( level.var_c5111f0d24e5789a ) )
    {
        level.var_c5111f0d24e5789a = [];
    }
    foreach ( s_itementry in list_bundle.itementries )
    {
        if ( isdefined( s_itementry.itemspawnentry ) )
        {
            level.var_c5111f0d24e5789a = arraycombineunique( level.var_c5111f0d24e5789a, [ s_itementry.itemspawnentry ] );
        }
    }
}

function private set_map_wonder_limit( item_name, limit )
{
    if ( !isdefined( level.a_magicbox_item_limits ) )
    {
        return;
    }
    // Create the limit when the box bundle has none (stock
    // on_scriptable_item_spawned() then tracks the spawned copies), and set
    // it to exactly this value.
    if ( !isdefined( level.a_magicbox_item_limits[ item_name ] ) )
    {
        level.a_magicbox_item_limits[ item_name ] = { #itemmax:limit, #spawneditems:[] };
        return;
    }
    if ( level.a_magicbox_item_limits[ item_name ].itemmax != limit )
    {
        level.a_magicbox_item_limits[ item_name ].itemmax = limit;
    }
}

function private unlock_map_wonder_loop()
{
    level endon( #"game_ended" );
    b_rebuilt = 0;
    while ( supported_mode() )
    {
        // Restore the map's own Wonder Weapon list when quest scripts lock it.
        b_changed = 0;
        if ( isdefined( level.var_20cf5eda0c956d52 ) && level.var_20cf5eda0c956d52 )
        {
            magicbox::function_2e49cd8681e36211( 0 );
            b_changed = 1;
        }
        if ( isdefined( level.var_641b7c91f663ea4f ) && level.var_641b7c91f663ea4f )
        {
            magicbox::function_6f00dd035f2d8f9a( 0, 0 );
            b_changed = 1;
        }

        // These quest rewards have item limits raised only at quest completion.
        // Set the limit to the same completed-quest level from round 1.
        // Every map Wonder Weapon: level.cursed_box_ww_copies copies (the box limit
        // counts the ones on the ground + the ones players hold).
        item = box_map_wonder_item();
        if ( isdefined( item ) )
        {
            set_map_wonder_limit( hashcat( %"itemspawnentry:", item ), level.cursed_box_ww_copies );
        }

        // Regenerate the roulette's cached map-weapon models after clearing
        // an initial quest lock. Not needed on subsequent unchanged frames.
        if ( ( !b_rebuilt || b_changed ) && isdefined( level.var_8b6bf63f61fe01f9 ) )
        {
            magicbox::function_b787d845dbbfa18e();
            b_rebuilt = 1;
        }
        wait 0.25;
    }
}

// =====================================================================
// STARTING WEAPON - PLAYER'S OWN SAVED 1911 ZOMBIE BUILD
// =====================================================================
// Verified in the BO7 dump:
//  - zm_rb_r_mod::post_main() (all three supported gametypes) calls
//    zm_mode_modifiers "set_no_starting_equipment" with weapon_override
//    "sat_pi_alcor_mp", which sets level.zm_mode_modifiers.var_a551bdc7e905a4fd.
//  - zombie_mode_modifiers::on_player_spawned() threads (on the player)
//    function_2bcdcde1ea4b896b() unless a saved round is loading. After
//    wait 1 it calls weapon_utility::makeweaponwithdefaults( override ),
//    which reaches weapon::makeweaponwithdefaults():
//        weaponobj = self [[ level.addbaseattachments ]]( weaponobj );
//    with self == the spawning player. It then does ONE giveweapon() and
//    ONE switchtoweapon() with whatever weapon that returned.
//  - level.addbaseattachments = zm::zm_add_base_attachments (zm.gsc).
//  - The Zombie Build is stock per-player data: weaponmetadata::
//    function_f5a4ca68b5d36e7e() runs on player_connect and fills
//    self.favoriteweapons[ "sat_pi_alcor_mp" ] from the player's
//    "zmFavoriteWeapons" stats (attachments, blueprint variant, camo,
//    reticle, charm, stickers). The 1911 entry is eligible (pistol,
//    canpap, not a wonder weapon) in zm_sat_weapons_list, which is the
//    gamemode bundle's list for these modes.
//  - weaponmetadata::function_c68204eff69ed046( name ) is the stock
//    "apply my Zombie Build" call: it returns the built weapon, or
//    undefined when the player has no build. Wall-buys (wallbuy.gsc),
//    the Mystery Box (magicbox.gsc), the weapon carousel modifier and
//    several quests all use it exactly this way.
// Approach: wrap level.addbaseattachments once. On spawn the player is
// armed for ONE swap; the first time the stock starting hand-out builds
// "sat_pi_alcor_mp" for that player, the wrapper returns the player's own
// Zombie Build instead. Stock code then gives it and switches to it
// itself: no second giveweapon, no takeweapon, no visible replacement.
// No build -> stock default 1911. Every other weapon, player, entity and
// call passes straight through to the original zm_add_base_attachments.

function private install_starting_1911_build_hook()
{
    level endon( #"game_ended" );

    // zm init assigns level.addbaseattachments; wait for it (bounded).
    for ( i = 0; i < 600 && !isdefined( level.addbaseattachments ); i++ )
    {
        waitframe();
    }
    try_hook_add_base_attachments();
}

function private try_hook_add_base_attachments()
{
    if ( istrue( level.cursed_1911_build_hooked ) )
    {
        return 1;
    }
    if ( !isdefined( level.addbaseattachments ) )
    {
        return 0;
    }
    level.cursed_orig_addbaseattachments = level.addbaseattachments;
    level.addbaseattachments = &starting_1911_add_base_attachments;
    level.cursed_1911_build_hooked = 1;
    return 1;
}

// self = the player, from on_player_spawned().
function private arm_starting_1911_build()
{
    // Only when the stock starting hand-out will actually run.
    if ( !isdefined( level.zm_mode_modifiers ) || !istrue( level.zm_mode_modifiers.var_a551bdc7e905a4fd ) )
    {
        return;
    }
    if ( utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) )
    {
        return;
    }
    if ( !try_hook_add_base_attachments() )
    {
        return;
    }
    self.cursed_1911_build_pending = 1;
    self.cursed_knife_build_pending = 1; // starting knife (melee_override)
    self thread expire_starting_1911_build();
}

// One-shot safety: if the stock hand-out is skipped (e.g. the healing-aura
// augment flag), disarm so no later 1911 is ever affected. Single wait, no loop.
function private expire_starting_1911_build()
{
    self notify( #"cursed_1911_build_expire" );
    self endon( #"cursed_1911_build_expire" );
    self endon( #"disconnect" );
    wait 5;
    self.cursed_1911_build_pending = undefined;
    self.cursed_knife_build_pending = undefined;
}

// Same calling convention as zm_add_base_attachments: self = caller's self.
function private starting_1911_add_base_attachments( weaponobj )
{
    if ( isdefined( self ) && isplayer( self ) && istrue( self.cursed_1911_build_pending ) && isweapon( weaponobj ) && weaponobj.basename == "sat_pi_alcor_mp" )
    {
        // Disarm FIRST: the stock build call below runs weapon::buildweapon(),
        // which re-enters this hook; that nested call must take the stock path
        // (it adds zm_add_base_attachments, keeping Pack-a-Punch compatibility).
        self.cursed_1911_build_pending = undefined;
        build = self weaponmetadata::function_c68204eff69ed046( "sat_pi_alcor_mp" );
        if ( isdefined( build ) && isweapon( build ) && !isnullweapon( build ) )
        {
            return build;
        }
        // No saved Zombie Build: fall through to the stock default 1911.
    }

    // Zm_rb_r_mod::post_main() sets melee_override "sat_me_knife_mp"; the
    // stock hand-out builds it with makeweaponwithdefaults() (this hook), then
    // giveweapon() + weapon::updatetertiaryweapon(). sat_me_knife_mp is an
    // eligible melee entry in zm_sat_weapons_list, so the player's saved build
    // is in self.favoriteweapons. Separate flag: independent from the 1911.
    if ( isdefined( self ) && isplayer( self ) && istrue( self.cursed_knife_build_pending ) && isweapon( weaponobj ) && weaponobj.basename == "sat_me_knife_mp" )
    {
        self.cursed_knife_build_pending = undefined;
        build = self weaponmetadata::function_c68204eff69ed046( "sat_me_knife_mp" );
        if ( isdefined( build ) && isweapon( build ) && !isnullweapon( build ) )
        {
            return build;
        }
        // No saved Knife Zombie Build: stock default knife.
    }

    orig = level.cursed_orig_addbaseattachments;
    if ( isfunction( orig ) )
    {
        return self [[ orig ]]( weaponobj );
    }
    return weaponobj;
}

// =====================================================================
// ZOMBIE ATTACK DAMAGE - CONSTANT ROUND-11 TIER
// =====================================================================
// Verified in the BO7 dump:
//  - damage_scaling_round::init_scaling_damage() registers
//    sharedfunc( #"zombie", #"hash_e27e55920dabe660" ) =
//    function_c0f17eb03e09d5ef( fixed_round_number ).
//  - It is called per AI at spawn (zombie_init.gsc, zm_round_spawning.gsc)
//    with the AI's difficulty round, and reads the AI's own
//    "damagescalinground:" bundle: melee / ranged / leap / armor-health /
//    custom damage multipliers, all "startround -> damagemultiplier".
//  - The common zombie tables are 1:x1.0, 11:x1.6666, 31:x2.5, ... (cap 250).
//    (damagescalinground ingame_zm: melee 1/11/31/41/51/61/71/100/200/400,
//    ranged 1/11/31/46). Rounds 11-30 share the x1.6666 tier.
//  Normal zombies (aicategory "normal") get the round-11 tier at every
//    round, so their attack damage never rises after round 30. Other AI
//    categories get the round-11 tier in rounds 1-10 and stock afterwards,
//    so special / boss damage is not changed.
//    Health uses a different sharedfunc, so this hook cannot touch health.
// Approach: wrap the stock function and, for rounds 1-10 only, run it with
// round 11. Every AI keeps ITS OWN table (so a type whose tier only changes
// at 21 is correctly unchanged) and caps stay intact. Rounds 11+ call the
// original with the original round number. Player-side reductions (armor,
// Juggernog, augments) are applied later in the damage pipeline and are not
// affected. Exfil passes round 1 on purpose; the live-round check keeps that.

function private install_early_round_damage_tier()
{
    level endon( #"game_ended" );

    // zm init registers the stock function; wait for it (bounded).
    for ( i = 0; i < 600 && !utility::issharedfuncdefined( #"zombie", #"hash_e27e55920dabe660" ); i++ )
    {
        waitframe();
    }
    if ( !utility::issharedfuncdefined( #"zombie", #"hash_e27e55920dabe660" ) )
    {
        return;
    }
    if ( istrue( level.cursed_damage_tier_hooked ) )
    {
        return;
    }
    level.cursed_orig_damage_scaling = utility::getsharedfunc( #"zombie", #"hash_e27e55920dabe660" );
    utility::registersharedfunc( #"zombie", #"hash_e27e55920dabe660", &early_round_damage_tier );
    level.cursed_damage_tier_hooked = 1;
}

// self = the AI being scaled (same calling convention as the stock function).
// zombie_init_ai() assigns self.aicategory only AFTER the spawn-time damage
// scaling call, so the AI's own settings bundle (self.zombieaisettings, set
// first) is read when the field is not there yet.
function private damage_tier_is_normal()
{
    category = self.aicategory;
    if ( !isdefined( category ) && isdefined( self.zombieaisettings ) )
    {
        category = self.zombieaisettings.aicategory;
    }
    return category === "normal";
}

function private early_round_damage_tier( fixed_round_number )
{
    orig = level.cursed_orig_damage_scaling;
    if ( !isfunction( orig ) )
    {
        return;
    }

    if ( !supported_mode() || !isdefined( fixed_round_number ) || fixed_round_number < 1 )
    {
        return self [[ orig ]]( fixed_round_number );
    }

    // Exfil and other scripted callers pass a low round on purpose while the
    // live round is already 11+: keep their stock result.
    if ( fixed_round_number < 11 && zm_utility::get_round_number() >= 11 )
    {
        return self [[ orig ]]( fixed_round_number );
    }

    // From round 11 on only normal zombies are pinned; specials,
    // elites, HVTs and bosses keep their own stock round scaling.
    if ( fixed_round_number >= 11 && !damage_tier_is_normal() )
    {
        return self [[ orig ]]( fixed_round_number );
    }

    if ( fixed_round_number == 11 )
    {
        return self [[ orig ]]( 11 );
    }

    // First pass at the real round, only to keep the max-simultaneous-target
    // count (var_577dec43cf1caedf, a targeting value, not damage) and the
    // stock late-round flag (var_f1cb4f6133640cfe) unchanged. The stock
    // function is idempotent (recomputes from *_base values).
    self [[ orig ]]( fixed_round_number );
    max_targets = self.var_577dec43cf1caedf;

    // Armor damage scaling stops at round level.cursed_armor_cap_round.
    armor_round = fixed_round_number;
    if ( armor_round > level.cursed_armor_cap_round )
    {
        armor_round = level.cursed_armor_cap_round;
        self [[ orig ]]( armor_round );
    }
    stock_armor_mult = self.armor_health_damage_multiplier;
    stock_melee = self.melee_damage;

    // Second pass with round 11 sets all damage values to the round-11 tier.
    self [[ orig ]]( 11 );
    self.var_577dec43cf1caedf = max_targets;

    // Armor keeps taking real-round damage while health damage stays
    // at the round-11 tier. zm_armor::armor_damage_post() only scales the
    // armor share of a hit (damageabsorbed *= attacker.
    // armor_health_damage_multiplier), so folding in the stock / pinned
    // melee damage ratio (damage cap included) gives the armor exactly the
    // stock real-round armor damage. Stock melee tiers: x1.6666 at 11-30,
    // x2.5 at 31, x3 at 41, x4 at 51 ... (cap 250 / 270 armored).
    if ( fixed_round_number > 11 )
    {
        ratio = 1;
        if ( isdefined( stock_melee ) && isdefined( self.melee_damage ) && self.melee_damage > 0 )
        {
            ratio = stock_melee / self.melee_damage;
        }
        if ( ratio < 1 )
        {
            ratio = 1;
        }
        base_mult = stock_armor_mult;
        if ( !isdefined( base_mult ) || base_mult <= 0 )
        {
            base_mult = 1;
        }
        self.armor_health_damage_multiplier = base_mult * ratio;
    }
}

// =====================================================================
// START WITH 0 GOBBLEGUMS LOADED (STOCK PRE-LOADS 3)
// =====================================================================
// Verified in the BO7 dump (script_aa3bac81ad4fc8e, #namespace bgb):
//  - bgb::on_player_connect() -> bgb_player_init() builds the player's
//    5-gum pack (self.bgb_pack) and, when dvar hash_a7dd6191064a0709 (default
//    1) is set and there is no saved loadout, pre-loads the first 3 into the
//    3 action slots (self.bgb_action_pack[1..3]) via function_c068e36660508e7c.
//    THOSE are the "3 starting GobbleGums": loaded slots, not charges and not
//    inventory. Pre-loading consumes nothing; use is counted on activation.
//  - The GobbleGum machine (bgb_machine) only works when an action slot is
//    open (bgb::get_open_action_slot()) and draws from self.bgb_pack.
//  - During the first 180s, changing pack in-game re-fills the 3 slots via
//    function_9e1a713b9554d08a only while self.allow_instant_bgb_pack_switching
//    is 1 (stock sets it to 0 after the first gum use or 180s).
// Approach: once, right after stock connect-init, empty the pre-loaded slots
// with the stock bgb::clear_action_slot() and close the instant re-fill.
// The pack, inventory counts and the machine are untouched, so gums can be
// earned normally. Nothing runs on respawn. Saved-round loads are skipped.

function private on_player_connect_gobblegums( params )
{
    if ( !supported_mode() || !isplayer( self ) )
    {
        return;
    }
    self thread clear_starting_gobblegums();
}

function private clear_starting_gobblegums()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );

    // bgb_player_init() runs synchronously in bgb's own player_connect
    // callback; let every connect callback finish first.
    waittillframeend();
    for ( i = 0; i < 20 && !isdefined( self.bgb_action_pack ); i++ )
    {
        waitframe();
    }
    if ( !isdefined( self.bgb_action_pack ) )
    {
        return; // GobbleGums disabled for this match.
    }
    if ( istrue( self.cursed_starting_gums_cleared ) || istrue( self.cursed_starting_gums_pending ) )
    {
        return;
    }
    self.cursed_starting_gums_pending = 1;

    // Clear only once the round logic starts: every pre-load / pack refill
    // has happened by then, and no gum can be earned yet.
    level utility::flag_wait( "begin_round_logic" );
    waitframe();
    self.cursed_starting_gums_cleared = 1;

    // Same saved-loadout checks stock uses; restored gums are legitimate.
    if ( utility::issharedfuncdefined( #"zombie", #"is_loading_saved_round" ) && utility::callsharedfunc( #"zombie", #"is_loading_saved_round" ) )
    {
        return;
    }
    if ( utility::issharedfuncdefined( #"zombie", #"has_saved_loadout" ) && utility::callsharedfunc( #"zombie", #"has_saved_loadout" ) )
    {
        return;
    }

    // Stop the pre-match pack switch from re-filling all 3 slots.
    self.allow_instant_bgb_pack_switching = 0;

    for ( slot = 1; slot <= 3; slot++ )
    {
        if ( self bgb::is_slot_loaded( slot ) && !istrue( self.is_using_bgb_slot[ slot ] ) )
        {
            self bgb::clear_action_slot( slot );
        }
    }
}

// =====================================================================
// CLASSIC BO1 M1911 - WHITE 1911 DAMAGE BY HIT LOCATION
// =====================================================================
// Verified in the BO7 dump:
//  - zm_damage::zombie_agent_damage_callback() (and br_damage's copy) run the
//    stock zombie damage pipeline: rarity / PaP / critical multipliers first
//    (zombie_damage::function_881dfa87252ee0ea), then augments and relics,
//    then zombie_damage::function_23f0f83c55de1ad(), which calls the
//    per-weapon callback stored by zombie_utils::
//    register_zombie_weapon_damage_callback( weapon_name, func ), keyed by
//    sweapon.basename. A callback returning >= 0 sets the damage; -1 leaves
//    it untouched. No stock script registers one for "sat_pi_alcor_mp".
//  - After that callback, zombie_damage::function_960f65c8626d199b() divides
//    head / neck / helmet damage by the weapon asset's head modifier unless
//    dmg_struct.bskipexposedhead is set (stock flag, set the same way in
//    zombie_weyward.gsc and several map scripts). It is set here for head
//    hits so the value below is the final headshot damage.
//  - The 1911's raw damage, location multipliers and the knife's damage live
//    in the weapon assets, not in the script dump. Attachments in a player's
//    Zombie Build (barrels, .45 FMJ ammo, ...) can change that raw damage.
//    So the damage is SET here to an absolute value instead of scaled,
//    which makes it identical for every Zombie Build and every range.
//  - Normal zombie = subclass "zombie_base", aicategory "normal".
//    Spawn health = health_scaling_get_starting_health( own healthscriptbundle,
//    round ) called on the zombie (zombie_init.gsc); round 1 = base health.
//    The ZM normal-zombie bundles have numplayerhealthscale 0 (no co-op HP).
//  - Cursed classic points (zombie_mode_modifiers::set_classic_points):
//    10 per hit that does not kill (and while total damage <= maxhealth),
//    130 for a MOD_MELEE kill. 8 x 10 + 130 = 210 is the stock scoring.
// Base value (legs / feet / arms / hands) = floor( ( round-1 health - 1 ) / 8 ):
//    8 leg hits <= health - 1 -> the zombie always survives all 8 shots;
//    remaining health after 8 hits is 1..8 HP -> one knife hit kills.
// Other locations use BO1 Zombies M1911 multipliers on that base value
// (BO1: 20 damage; head x3.5, chest x1.25, abdomen x1.1, limbs x1.0):
//    torso_upper (chest) x1.25, torso_lower (abdomen) x1.1,
//    head / neck / helmet x3.5 (BO7 treats these three as one head zone).
// The values are flat for the whole match (BO1-style: fixed pistol damage,
// zombie health keeps growing). Other rarities, Pack-a-Punched 1911s, other
// weapons, other enemies, melee and unknown hit locations stay stock.

function private classic_1911_location_mult( loc )
{
    if ( !isdefined( loc ) )
    {
        return undefined;
    }
    if ( loc == "head" || loc == "neck" || loc == "helmet" )
    {
        return 3.5;
    }
    if ( issubstr( loc, "torso_upper" ) )
    {
        return 1.25;
    }
    if ( issubstr( loc, "torso_lower" ) )
    {
        return 1.1;
    }
    if ( issubstr( loc, "leg" ) || issubstr( loc, "foot" ) || issubstr( loc, "arm" ) || issubstr( loc, "hand" ) )
    {
        return 1.0;
    }
    return undefined; // "none", "gun", "shield", "armor", ... -> stock damage
}

function private classic_1911_leg_damage( dmg_struct )
{
    // self = the zombie being damaged.
    if ( !supported_mode() )
    {
        return -1;
    }
    attacker = dmg_struct.eattacker;
    if ( !isdefined( attacker ) || !isplayer( attacker ) )
    {
        return -1;
    }
    if ( !isdefined( self.subclass ) || self.subclass != "zombie_base" || !isdefined( self.aicategory ) || self.aicategory != "normal" )
    {
        return -1;
    }
    if ( !isdefined( dmg_struct.smeansofdeath ) || !utility::isbulletdamage( dmg_struct.smeansofdeath ) )
    {
        return -1; // pistol-whip / melee / explosive / ammo-mod damage stays stock
    }
    loc = dmg_struct.shitloc;
    mult = classic_1911_location_mult( loc );
    if ( !isdefined( mult ) )
    {
        return -1;
    }
    w = dmg_struct.objweapon;
    if ( !isdefined( w ) || !isweapon( w ) || w.basename != "sat_pi_alcor_mp" )
    {
        return -1;
    }

    // White / Common only (stock get_rarity(): undefined or 0 == "white").
    if ( utility::issharedfuncdefined( #"zombie", #"getplayerweaponrarity" ) )
    {
        rarity = attacker utility::callsharedfunc( #"zombie", #"getplayerweaponrarity", w );
        if ( isdefined( rarity ) && rarity != 0 )
        {
            return -1;
        }
    }
    // Not Pack-a-Punched.
    if ( attacker pack_a_punch::get_pap_level( w ) > 0 )
    {
        return -1;
    }

    // Round-1 health of THIS zombie type, from the stock health system.
    if ( !isdefined( self.zombieaisettings ) || !isdefined( self.zombieaisettings.healthscriptbundle ) )
    {
        return -1;
    }
    round1_health = self shared_func_utility::function_bb9b98eb7368a15a( self.zombieaisettings.healthscriptbundle, 1 );
    if ( !isdefined( round1_health ) || int( round1_health ) < 9 )
    {
        return -1;
    }
    base = int( ( int( round1_health ) - 1 ) / 8 );

    if ( loc == "head" || loc == "neck" || loc == "helmet" )
    {
        // Our value is final: stop the stock exposed-head step from dividing it.
        dmg_struct.bskipexposedhead = 1;
    }
    return int( base * mult );
}

// =====================================================================
// CLASSIC BO1-BO3 STARTING KNIFE - WHITE KNIFE HITS-TO-KILL
// =====================================================================
// Verified in the BO7 dump:
//  - Starting knife: "sat_me_knife_mp" (zm_rb_r_mod.gsc melee_override,
//    pack_a_punch.gsc). Alternate-mode weapon objects are mapped back with
//    the stock getnoaltweapon() (zombie_damage.gsc does the same), so the
//    alternate attack is recognised whatever its weapon object is.
//  - zombie_damage::function_23f0f83c55de1ad() runs, in order: level
//    agent-damage callbacks (zombie_utils::register_zombie_agent_damage_
//    callback on level), the zombie's own, the attacker's, then per-weapon
//    callbacks. It runs AFTER every multiplier step (criticals, rarity / PaP,
//    augments, and function_eb7d5e5b35444c8b = Melee Macchiato / Mocha Maul
//    knife damage: a base zombie's full health up to round 20). No stock
//    script registers a later callback for the knife or for zombie_base.
//  - After the callbacks, function_960f65c8626d199b (exposed-head divide)
//    skips MOD_MELEE / melee weapons; the armor steps only run when armor was
//    damaged (armored zombies are left stock here). So the value returned
//    here is the final damage for every hit location.
//  - Insta-Kill (insta_kill.gsc) sets the zombie's kill_on_damage flag,
//    which the pipeline applies after this callback: Insta-Kill still kills.
//  - Spawn health: zombie_init.gsc sets maxhealth from the zombie's own
//    health bundle at self._blackboard.difficultyround; in ZM that is
//    zm_utility::get_round_number() at spawn (zm.gsc get_shared_round_number).
//  - Points / kill credit: unchanged; only the damage number is returned.
// Classic table (BO1-BO3 zombie health / 150 knife damage):
//    hits = ceil( classic_health( round ) / 150 )
//    rounds 1-15 exactly as listed: 1,2,3,3,4,5,5,6,7,7,8,9,10,11,12;
//    round 16+ continues the classic health formula (x1.1 per round).
// BO7 damage per hit = ceil( this zombie's maxhealth / hits ), using the
// round the zombie spawned in (as in the classic games). N hits kill, N-1
// do not, for every hit location and both attack inputs. Only White /
// Common, non-Pack-a-Punched knife, MOD_MELEE, on unarmored normal zombies
// (subclass "zombie_base", aicategory "normal"); everything else -> -1
// (stock). Rarity / PaP are read on every hit, so an upgraded knife is
// stock immediately.

function private classic_knife_hits( n_round )
{
    if ( !isdefined( level.cursed_knife_hits ) )
    {
        level.cursed_knife_hits = [];
    }
    if ( isdefined( level.cursed_knife_hits[ n_round ] ) )
    {
        return level.cursed_knife_hits[ n_round ];
    }

    table = [ 150, 250, 350, 450, 550, 650, 750, 850, 950, 1045, 1150, 1265, 1391, 1530, 1683 ];
    if ( n_round <= table.size )
    {
        hp = table[ n_round - 1 ];
    }
    else
    {
        hp = table[ table.size - 1 ];
        last = min( n_round, 150 ); // classic growth; capped to stay in range
        for ( r = table.size + 1; r <= last; r++ )
        {
            hp = int( hp * 1.1 );
        }
    }
    hits = int( ceil( hp / 150 ) );
    if ( hits < 1 )
    {
        hits = 1;
    }
    level.cursed_knife_hits[ n_round ] = hits;
    return hits;
}

function private classic_knife_damage( dmg_struct )
{
    // self = the zombie being damaged.
    if ( !supported_mode() )
    {
        return -1;
    }
    if ( !isdefined( dmg_struct.smeansofdeath ) || dmg_struct.smeansofdeath != "MOD_MELEE" )
    {
        return -1;
    }
    attacker = dmg_struct.eattacker;
    if ( !isdefined( attacker ) || !isplayer( attacker ) )
    {
        return -1;
    }
    // Melee Macchiato owners keep stock perk/augment knife damage.
    // Zombie perks live in self.a_perks: engine hasperk() is always false.
    if ( utility::issharedfuncdefined( #"zombie_perks", #"has_zombie_perk" ) && attacker utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_m_mod" ) )
    {
        return -1;
    }
    if ( !isdefined( self.subclass ) || self.subclass != "zombie_base" || !isdefined( self.aicategory ) || self.aicategory != "normal" )
    {
        return -1;
    }
    if ( isdefined( self.armorhealth ) && self.armorhealth > 0 )
    {
        return -1; // armored zombies keep stock damage / armor behaviour
    }

    w = dmg_struct.objweapon;
    if ( !isdefined( w ) || !isweapon( w ) )
    {
        w = dmg_struct.sweapon;
    }
    if ( !isdefined( w ) || !isweapon( w ) )
    {
        return -1;
    }
    if ( w.isalternate )
    {
        w = w getnoaltweapon();
    }
    if ( w.basename != "sat_me_knife_mp" )
    {
        return -1;
    }

    // White / Common only (stock get_rarity(): undefined or 0 == "white").
    if ( utility::issharedfuncdefined( #"zombie", #"getplayerweaponrarity" ) )
    {
        rarity = attacker utility::callsharedfunc( #"zombie", #"getplayerweaponrarity", w );
        if ( isdefined( rarity ) && rarity != 0 )
        {
            return -1;
        }
    }
    // Not Pack-a-Punched.
    if ( attacker pack_a_punch::get_pap_level( w ) > 0 )
    {
        return -1;
    }

    if ( !isdefined( self.maxhealth ) || self.maxhealth < 1 )
    {
        return -1;
    }
    n_round = undefined;
    if ( isdefined( self._blackboard ) && isdefined( self._blackboard.difficultyround ) )
    {
        n_round = self._blackboard.difficultyround;
    }
    if ( !isdefined( n_round ) || n_round < 1 )
    {
        n_round = zm_utility::get_round_number();
    }
    if ( !isdefined( n_round ) || n_round < 1 )
    {
        n_round = 1;
    }

    hits = classic_knife_hits( int( n_round ) );
    damage = int( ceil( self.maxhealth / hits ) );
    if ( damage < 1 )
    {
        damage = 1;
    }
    return damage;
}

// =====================================================================
// WEAPON PROGRESSION OVERHAUL
// =====================================================================

// ---------- 1. PACK-A-PUNCH LEVEL -> RARITY ----------
// Verified in the BO7 dump:
//  - Cursed's gametype bundle has the item-based PaP flag off, so every PaP
//    (stock menu purchase and this mod's Tier IV fallback) goes through
//    pack_a_punch::pap_weapon(), which fires
//    callback::callback( "zm_packed_weapon", params ) with params.player /
//    params.w_new, then gives w_new and calls set_pap_level() in the same frame.
//  - Rarity is stored per primary-inventory slot (item_weapon weapon data,
//    matched by basename), so it survives the PaP weapon swap.
//  - The native rarity setter is item_weapon::function_40e1cbd0e1f47d1a(
//    weapon, rarity ) - the exact call arsenal::upgrade_rarity() makes. It
//    updates the rarity read by zombie_damage::get_rarity() (damage), the
//    rarity HUD, and fires "on_weapon_rarity_set_complete".
//  - Rarity indices: 0 white, 1 green, 2 blue, 3 purple, 4 legendary,
//    5 "ultra_red" (magicbox::function_c19ee905418ebc92).
//  - arsenal::can_increase_weapon_tier() rejects fists, killstreaks and
//    Wonder Weapons; it is reused here unchanged.
// PaP I -> blue (2), II -> purple (3), III -> legendary (4), IV -> ultra (5).
// Never lowers rarity, never re-applies, costs nothing extra.

// Fired by pack_a_punch::pap_weapon() (direct PaP) and, for the PaP where
// the weapon floats out of the machine (function_893799cfb3f4d2d7), again by
// function_fc8ec85501be6cb8() when the player picks the packed weapon up -
// that pickup restores the OLD rarity from the stored item info, which is why
// rarity must be re-applied after it. self = the player in both cases.
function private on_packed_weapon_rarity( params )
{
    player = self;
    if ( isdefined( params ) && isdefined( params.player ) )
    {
        player = params.player;
    }
    if ( !supported_mode() || !isdefined( player ) || !isplayer( player ) )
    {
        return;
    }
    player thread reconcile_pap_rarity_deferred();
}

// weapons.gsc watchchangeweapon(): self = player. Also covers any other
// path that hands back a packed weapon. Event-driven, no polling.
function private on_weapon_change_rarity( params )
{
    if ( supported_mode() && isplayer( self ) )
    {
        self thread reconcile_pap_rarity_deferred();
    }
}

function private reconcile_pap_rarity_deferred()
{
    self endon( #"disconnect" );
    // Let the stock PaP / pickup code finish its give + set_pap_level() first.
    waittillframeend();
    self reconcile_pap_rarity();
}

// Rarity follows the PaP level of every primary weapon (upward only).
function private reconcile_pap_rarity()
{
    foreach ( w in self getweaponslistprimaries() )
    {
        if ( !isweapon( w ) || isnullweapon( w ) || !can_change_weapon_tier( w ) )
        {
            continue;
        }
        pap_level = self pack_a_punch::get_pap_level( w );
        if ( !isdefined( pap_level ) || pap_level <= 0 )
        {
            continue;
        }
        target = pap_level_rarity( w, pap_level );
        if ( target <= 0 )
        {
            continue;
        }
        current = self get_weapon_rarity( w );
        if ( isdefined( current ) && current >= target )
        {
            continue;
        }
        self set_weapon_rarity( w, target );
    }
}

// Same rule as arsenal::can_increase_weapon_tier() (fists, killstreaks and
// Wonder Weapons cannot change tier), written out here so this script does
// not call into the arsenal namespace.
function private can_change_weapon_tier( w )
{
    return !( weapon::isfistweapon( w ) || weapon::iskillstreakweapon( w ) || weapon::iswonderweapon( w ) );
}

// Stock rarity getter: shared func registered by item_weapon
// (#"zombie", #"getplayerweaponrarity" -> function_fb81bd2fe070faa6).
function private get_weapon_rarity( w )
{
    if ( utility::issharedfuncdefined( #"zombie", #"getplayerweaponrarity" ) )
    {
        return utility::callsharedfunc( #"zombie", #"getplayerweaponrarity", w ) ?? 0;
    }
    return item_weapon::function_fb81bd2fe070faa6( w );
}

// Stock rarity setter: shared func registered by item_weapon
// (#"zombie", #"hash_e546039029657cd5" -> function_40e1cbd0e1f47d1a).
function private set_weapon_rarity( w, rarity )
{
    if ( utility::issharedfuncdefined( #"zombie", #"hash_e546039029657cd5" ) )
    {
        utility::callsharedfunc( #"zombie", #"hash_e546039029657cd5", w, rarity );
        return;
    }
    item_weapon::function_40e1cbd0e1f47d1a( w, rarity );
}

function private pap_level_rarity( w, pap_level )
{
    switch ( pap_level )
    {
        case 1: return 2;
        case 2: return 3;
        case 3: return 4;
        case 4:
            // The zm_sat weapon list defines no base Ultra damage multiplier;
            // Ultra damage then depends on the weapon asset's own value. Use
            // the game's own multiplier lookup and never trade Legendary for a
            // weaker Ultra. (get_rarity() names index 4 "orange", 5 "yellow".)
            legendary = zombie_damage::function_6786d0923b8261db( w, "MOD_RIFLE_BULLET", "orange" );
            ultra = zombie_damage::function_6786d0923b8261db( w, "MOD_RIFLE_BULLET", "yellow" );
            if ( isdefined( legendary ) && isdefined( ultra ) && ultra < legendary )
            {
                return 4;
            }
            return 5;
    }
    return 0;
}

// ---------- 2. ARSENAL: RANDOM AMMO MOD FOR 250 SALVAGE ----------
// Verified in the BO7 dump (mp/arsenal.gsc, mp/ammomods/ammo_mod.gsc):
//  - init_arsenal_machine() registers each machine's interact with
//    on_use_arsenal / arsenal_per_player_hint, stores interact.s_arsenal and
//    then fires callback::callback( #"on_arsenal_spawned" ) on the machine.
//  - The stock ammo-mod purchase (craft_weapon_ammomod) checks can_afford,
//    rejects the mod already on the weapon, requires
//    ammo_mod::can_get_ammo_mod(), applies ammo_mod::add_ammo_mod_to_weapon(),
//    fires "arsenal_craft_ammo_mod", then sub_currency_amount(). Applying a
//    new mod natively REPLACES the current one (add_ammo_mod_to_weapon).
//  - The Arsenal menu content comes from purchase-menu bundles that script
//    cannot edit, so the machine's interaction is rebound instead (same
//    interaction API this mod already uses for armor walls). The menu - and
//    with it manual rarity upgrades - is never opened.
//  - level.arsenal_max_weapon_rarity = 0 additionally makes the stock
//    craft_weapon_tier() refuse (response 4, no charge) if the menu is
//    ever opened by any other path.

function private on_arsenal_spawned_bind( params )
{
    if ( supported_mode() )
    {
        self arsenal_bind_one();
    }
}

// self = arsenal struct (level.a_s_arsenal_locations entry)
function private arsenal_bind_one()
{
    if ( !isdefined( self.mdl_arsenal ) || !isdefined( self.mdl_arsenal.interact ) )
    {
        return;
    }
    self.mdl_arsenal.interact interaction::set_interact_use_callback( &arsenal_random_ammo_mod_use );
    self.mdl_arsenal.interact interaction::set_interact_hint_callback( &arsenal_random_ammo_mod_hint );
}

// self = player. The weapon the Arsenal should modify. At the moment Use is
// pressed getcurrentweapon() can be the interact gesture / hands rather than
// the gun, so the held primary is preferred (engine builtins used by stock:
// getcurrentweapon, getcurrentprimaryweapon).
// A real weapon in hand (not "none" / fists).
function private arsenal_is_real_weapon( w )
{
    return isdefined( w ) && isweapon( w ) && !isnullweapon( w ) && !weapon::isfistweapon( w );
}

// Wonder Weapons never take Arsenal mods. ammo_mod::can_get_ammo_mod()
// only checks weapon::iswonderweapon() (metadata iswonderweapon flag); map
// Wonder Weapons are also flagged ismapwonderweapon, and their weapons are
// named sat_ww_*, so all three are rejected here.
function private arsenal_is_wonder_weapon( w )
{
    if ( weapon::iswonderweapon( w ) || weapon::ismapwonderweapon( w ) )
    {
        return true;
    }
    return isdefined( w.basename ) && issubstr( w.basename, "_ww_" );
}

function private arsenal_weapon_ok( w )
{
    return self arsenal_is_real_weapon( w ) && self hasweapon( w ) && !arsenal_is_wonder_weapon( w ) && ammo_mod::can_get_ammo_mod( w );
}

// The weapon the Arsenal acts on is ALWAYS the one in hand. Only when the gun
// is lowered by the machine itself (getcurrentweapon / getcurrentprimaryweapon
// = "none" at the moment of the press) is the weapon the hint last saw in
// hand used instead - even when that weapon cannot take a mod, so a held
// Wonder Weapon is refused rather than another gun being modified.
function private arsenal_held_weapon()
{
    w = self getcurrentweapon();
    if ( self arsenal_is_real_weapon( w ) )
    {
        return w;
    }
    w = self getcurrentprimaryweapon();
    if ( self arsenal_is_real_weapon( w ) )
    {
        return w;
    }
    return undefined;
}

function private arsenal_is_primary( w )
{
    if ( !isdefined( w ) )
    {
        return false;
    }
    foreach ( pw in self getweaponslistprimaries() )
    {
        if ( pw == w )
        {
            return true;
        }
    }
    return false;
}

// Order: the gun in hand -> the primary the hint last saw in hand -> the
// last primary weapons.gsc recorded (self.lastweaponobj). The fallbacks are
// used AS-IS (not skipped when unsuitable), so a held Wonder Weapon is
// refused instead of another gun being picked. Non-primary entries (use
// gesture / hands) are skipped.
function private arsenal_target_weapon()
{
    held = self arsenal_held_weapon();
    if ( isdefined( held ) )
    {
        return held;
    }
    if ( isdefined( self.cursed_arsenal_weapon ) && self arsenal_is_primary( self.cursed_arsenal_weapon ) )
    {
        return self.cursed_arsenal_weapon;
    }
    if ( isdefined( self.lastweaponobj ) && self arsenal_is_primary( self.lastweaponobj ) )
    {
        return self.lastweaponobj;
    }
    return self getcurrentweapon();
}

// self = player. Returns a random valid mod different from the current one.
function private arsenal_pick_ammo_mod( weapon )
{
    // self.cursed_arsenal_fail names the exact check that failed (shown on
    // screen by the purchase), so a refusal can be traced to one cause.
    self.cursed_arsenal_fail = undefined;
    if ( !istrue( level.ammo_mods_in_use ) || !isdefined( level.ammo_mods ) )
    {
        self.cursed_arsenal_fail = "Arsenal: Ammo Mods are not enabled in this mode";
        return undefined;
    }
    if ( !isdefined( weapon ) || !isweapon( weapon ) || isnullweapon( weapon ) )
    {
        self.cursed_arsenal_fail = "Arsenal: no weapon in hand";
        return undefined;
    }
    if ( weapon::isfistweapon( weapon ) )
    {
        self.cursed_arsenal_fail = "Arsenal: hands/fists cannot take Ammo Mods";
        return undefined;
    }
    if ( arsenal_is_wonder_weapon( weapon ) || !ammo_mod::can_get_ammo_mod( weapon ) )
    {
        self.cursed_arsenal_fail = "Arsenal: this weapon cannot take Ammo Mods";
        return undefined;
    }

    current = ammo_mod::get_ammo_mod_name( weapon );
    pool = [];
    // 1) The stock random pool (what ammo_mod::get_random_ammo_mod() uses).
    if ( isdefined( level.ammomodsbundlelist ) && isdefined( level.ammomodsbundlelist.ammomodbundles ) )
    {
        foreach ( bundle in level.ammomodsbundlelist.ammomodbundles )
        {
            name = bundle.ammomodname;
            if ( isdefined( name ) && isdefined( level.ammo_mods[ name ] ) && !( name === current ) && !( name === "none" ) )
            {
                pool[ pool.size ] = name;
            }
        }
    }
    // 2) Fallback: every Ammo Mod registered with ammo_mod::register_ammo_mod()
    //    (the table add_ammo_mod_to_weapon() itself reads), minus "none".
    if ( !pool.size )
    {
        foreach ( name in getarraykeys( level.ammo_mods ) )
        {
            if ( isdefined( name ) && !( name === "none" ) && !( name === current ) )
            {
                pool[ pool.size ] = name;
            }
        }
    }
    if ( !pool.size )
    {
        self.cursed_arsenal_fail = "Arsenal: no other Ammo Mod available";
        return undefined;
    }
    return utility::array_random( pool );
}

// self = arsenal interact
// Finds the arsenal struct for this interact; falls back to the machine
// nearest the player if the use arrives on another handle.
function private arsenal_struct_for_use( player )
{
    if ( isdefined( self ) && isdefined( self.s_arsenal ) )
    {
        return self.s_arsenal;
    }
    best = undefined;
    if ( isdefined( level.a_s_arsenal_locations ) )
    {
        foreach ( s in level.a_s_arsenal_locations )
        {
            if ( !isdefined( s.mdl_arsenal ) )
            {
                continue;
            }
            if ( !isdefined( best ) || distancesquared( s.mdl_arsenal.origin, player.origin ) < distancesquared( best.mdl_arsenal.origin, player.origin ) )
            {
                best = s;
            }
        }
    }
    return best;
}

// self = arsenal interact. Every refusal plays the deny sound AND prints the
// reason, so a failing purchase is never silent.
function private arsenal_random_ammo_mod_use( player )
{
    if ( !supported_mode() || !isplayer( player ) )
    {
        return;
    }
    if ( !self arsenal_in_reduced_range( player ) )
    {
        return; // outside the reduced prompt range: no prompt, no purchase
    }
    s_arsenal = self arsenal_struct_for_use( player );
    if ( !isdefined( s_arsenal ) )
    {
        arsenal_refuse( player, "Arsenal: machine not found" );
        return;
    }
    // Same checks as arsenal::can_use_arsenal().
    if ( !istrue( s_arsenal.b_arsenal_enabled ) )
    {
        arsenal_refuse( player, "Arsenal: no power" );
        return;
    }
    if ( istrue( player.interactions_disabled ) || istrue( player.arsenal_disabled ) )
    {
        return;
    }
    cost = 250;
    weapon = player arsenal_target_weapon();
    // One-time bounded wait (max 1 s) for the gun to come back up.
    for ( i = 0; i < 20 && !player arsenal_weapon_ok( weapon ); i++ )
    {
        waitframe();
        if ( !isdefined( player ) )
        {
            return;
        }
        weapon = player arsenal_target_weapon();
    }
    mod = player arsenal_pick_ammo_mod( weapon );
    if ( !isdefined( mod ) )
    {
        arsenal_refuse( player, player.cursed_arsenal_fail ?? "Arsenal: this weapon cannot take Ammo Mods" );
        return;
    }
    if ( !player currency::can_afford( #"salvage", cost ) )
    {
        arsenal_refuse( player, "Arsenal: not enough Salvage" );
        return;
    }

    // Native apply (replaces an existing mod, same as the stock Arsenal).
    new_weapon = player ammo_mod::add_ammo_mod_to_weapon( weapon, mod );
    applied = 0;
    if ( isdefined( new_weapon ) && isweapon( new_weapon ) && player ammo_mod::has_ammo_mod_by_name( new_weapon, mod ) )
    {
        applied = 1;
    }
    else if ( player ammo_mod::get_ammo_mod_name( weapon ) == mod )
    {
        applied = 1;
    }
    if ( !applied )
    {
        arsenal_refuse( player, "Arsenal: Ammo Mod could not be applied (no charge)" );
        return;
    }

    params = spawnstruct();
    params.item = mod;
    params.currency = #"salvage";
    params.cost = cost;
    player callback::callback( "arsenal_craft_ammo_mod", params );
    player currency::sub_currency_amount( #"salvage", cost );

    player playsoundtoplayer( #"ui_zm_core_purchase_success", player );
    if ( isdefined( s_arsenal.mdl_arsenal ) )
    {
        s_arsenal.mdl_arsenal setscriptablepartstate( "anim", "weapon_upgrade" );
        s_arsenal.mdl_arsenal setscriptablepartstate( "audio_purchase", "ammomod" );
    }
}

// Deny sound only: the prompt itself already says why (no power, not enough
// Salvage, weapon can't take Ammo Mods). msg is kept for reading the code.
function private arsenal_refuse( player, msg )
{
    player playsoundtoplayer( #"ui_zm_core_purchase_deny", player );
}

function private arsenal_random_ammo_mod_hint( usable, player )
{
    if ( !supported_mode() || !isplayer( player ) || !isdefined( usable ) || !isdefined( usable.s_arsenal ) )
    {
        return { #string:&"", #type:"HINT_BUTTON" };
    }
    if ( !usable arsenal_in_reduced_range( player ) )
    {
        return { #string:&"", #type:"HINT_NOICON" }; // prompt hidden (as stock does)
    }
    cost = 250;
    hint = { #icon:"ui_icon_zm_ping_arsenal", #icon_text_value:cost, #icon_text:&"shared_hintstrings/cost_salvage", #title:&"shared_hintstrings/arsenal_title", #buttoncallout:&"shared_hintstrings/hint_buy", #params:[ cost, &"" ], #type:"HINT_BUTTON" };
    hint.string = hint.title;
    if ( !istrue( usable.s_arsenal.b_arsenal_enabled ) )
    {
        hint.aux_text = usable.arsenalpowerstringoverride ?? &"shared_hintstrings/need_power_red";
        hint.interactable = 0;
        return hint;
    }
    if ( player.interactions_disabled || player.arsenal_disabled )
    {
        return { #string:&"", #type:"HINT_NOICON" };
    }
    player arsenal_prompt_label_touch( usable );
    hint_weapon = player arsenal_target_weapon();
    held = player arsenal_held_weapon();
    if ( isdefined( held ) && player arsenal_is_primary( held ) )
    {
        player.cursed_arsenal_weapon = held; // whatever is in hand, valid or not
    }
    if ( !isdefined( player arsenal_pick_ammo_mod( hint_weapon ) ) )
    {
        hint.aux_text = &"ZM_RB_ECHO/PORTAL_AMMO_MOD_WONDER_WEAPON";
        hint.interactable = 0;
    }
    else if ( !player currency::can_afford( #"salvage", cost ) )
    {
        hint.aux_text = &"shared_hintstrings/not_enough_salvage";
        hint.interactable = 0;
    }
    return hint;
}

// ---------- 3. WALL-BUYS: PERMANENTLY GREEN + CLASSIC WHITE CHALK ----------
// Verified in mp/wallbuy.gsc:
//  - Weapon walls are level.contentmanager.spawnedinstances[ "wallbuy" ]
//    [ i ].contentgroups[ "wallbuy_spawn" ][ j ].wallbuy_scriptable with
//    .weapon_root_name (variant walls such as armor have none).
//  - Every wall, content-manager or not, goes through
//    Wallbuy::spawn_wallbuy_internal(), which appends its spawn struct to
//    level.a_s_wallbuy_locations (Survival zones, Mantis boss arena and the
//    wall randomizer modifier all spawn walls this way, outside the content
//    manager instances).
//  - Wallbuy::on_round_end() raises rarity every 5 rounds through
//    update_wallbuy_rarity(), which returns early when
//    wallbuy_scriptable.disable_upgrade is set.
//  - Purchases build the item from wallbuy_scriptable.rarity (item entry
//    "_green", and favourite-build rarity via rarity_to_number), so the
//    bought weapon's real rarity matches the wall.
// Set exactly what update_wallbuy_rarity() sets (rarity, cost from the
// stock get_wallbuy_cost()), without its upgrade fx, and set disable_upgrade
// so rounds and stock scripts cannot raise it.
//
// Classic white chalk (visual only):
//  - The chalk colour is NOT a GSC colour value. It is the "wallbuy" part
//    state of the wall's scriptable asset; each state swaps the chalk
//    material (assets: sat_zm_chalk_buy_<weapon> / mtl_t10_zm_chalk_buy_<weapon>
//    for base, plus _uncommon / _rare / _epic / _legendary variants).
//  - Wallbuy::set_wallbuy_rarity_state() maps white -> "base", green ->
//    "green", blue, purple, orange; update_wallbuy_rarity() also maps
//    "white" -> "base". So "base" exists on every weapon wall scriptable and
//    is the white / Common chalk.
//  - Stock precedent: zm_sat_hornet_assault_rounds on_feature_disabled() calls
//    set_wallbuy_rarity_state( wall, "white" ) without touching .rarity -
//    the part state is independent of the wall's real rarity.
//  - Only the "wallbuy" part is set here; .rarity stays "green", so cost,
//    hint and the purchased weapon are exactly the Green lock.
//  - Hornet's on_feature_enabled() restores set_wallbuy_rarity_state( wall,
//    wall.rarity ) and clears disable_upgrade; the sweep below sees the
//    cleared flag and re-applies the lock + white chalk.
//  - .cursed_white_chalk marks a scriptable that already got "base", so the
//    part state is set once per scriptable (no repeated state changes).

function private lock_wallbuys_green_init()
{
    level endon( #"game_ended" );
    utility::flag_wait( "wallbuy_ready" );
    lock_wallbuys_green();
    level thread white_chalk_sweep();
}

function private on_round_end_lock_wallbuys( params )
{
    if ( supported_mode() )
    {
        lock_wallbuys_green(); // catches any wall spawned after the first pass
    }
}

// Light sweep (1 s, ~20-40 structs, no per-frame work): picks up walls that
// spawn mid-round (Survival zones, boss arena, randomizer respawns) and
// walls whose chalk a map script re-coloured (Hornet feature re-enable).
function private white_chalk_sweep()
{
    level endon( #"game_ended" );
    while ( true )
    {
        wait 1;
        lock_wallbuys_green();
    }
}

function private lock_wallbuys_green()
{
    if ( isdefined( level.contentmanager ) && isdefined( level.contentmanager.spawnedinstances[ "wallbuy" ] ) )
    {
        foreach ( instance in level.contentmanager.spawnedinstances[ "wallbuy" ] )
        {
            if ( !isdefined( instance.contentgroups ) || !isdefined( instance.contentgroups[ "wallbuy_spawn" ] ) )
            {
                continue;
            }
            foreach ( wallbuy_spawn in instance.contentgroups[ "wallbuy_spawn" ] )
            {
                lock_one_wallbuy( wallbuy_spawn.wallbuy_scriptable );
            }
        }
    }

    // Walls spawned through spawn_wallbuy_internal() outside the
    // content manager instances.
    if ( isdefined( level.a_s_wallbuy_locations ) )
    {
        foreach ( s_wallbuy in level.a_s_wallbuy_locations )
        {
            if ( isdefined( s_wallbuy ) )
            {
                lock_one_wallbuy( s_wallbuy.wallbuy_scriptable );
            }
        }
    }
}

function private lock_one_wallbuy( ws )
{
    // Weapon walls only: armor (variant) walls have no weapon_root_name and
    // keep their own chalk / states.
    if ( !isdefined( ws ) || !isdefined( ws.weapon_root_name ) || is_armor_wall( ws ) )
    {
        return;
    }

    // Real rarity + cost: unchanged Green lock.
    if ( !isdefined( ws.rarity ) || ws.rarity != "green" )
    {
        ws.rarity = "green";
        ws.cost = Wallbuy::get_wallbuy_cost( ws.weapon_root_name, "green" );
    }

    // disable_upgrade cleared by someone else (Hornet re-enable restores the
    // rarity colour at the same time) -> chalk must be re-applied.
    if ( !istrue( ws.disable_upgrade ) )
    {
        ws.cursed_white_chalk = undefined;
    }
    ws.disable_upgrade = 1;

    // Visual only: white / Common chalk ("base" part state).
    if ( !istrue( ws.cursed_white_chalk ) )
    {
        ws setscriptablepartstate( "wallbuy", "base" );
        ws.cursed_white_chalk = 1;
    }
}

// ---------- 4. MYSTERY BOX: GREEN REGULAR WEAPONS, NO AETHER TOOLS ----------
// Verified in mp/magicbox.gsc setup_magicbox_weapon_array() and the box
// bundles:
//  - Each roll reads the round entry of level.s_magicbox_scaling.
//    magicboxroundscale. Regular-weapon rarity is decided by n_roll against
//    checks built from legendarychance / epicchance / rarechance; a weapon
//    re-rolled from a high roll (e.g. a Wonder Weapon you already own) lands
//    above every check and becomes Legendary.
//  - The misc list (miscitemspawnlist hash_1d887968b1d9d406) contains ONLY
//    itemspawnentry:zm_t10_item_aether_tool.
//  - Legacy weapons (legacyweaponchance of the active scaling bundle; the
//    map can override the bundle, so this applies in all three modes) are in
//    level.var_d46bd3e7f2f3e08e and take the item's own Ultra rarity branch,
//    not the regular-weapon rarity checks - left exactly as stock.
//  - The roulette preview rolls percent_chance() on the same three values.
// Applied once to every round entry: rare/epic 0, legendary -100 (all three
// checks end above 100, so every regular weapon - rolled, re-rolled and
// previewed - is Green), misc 0 (no Aether Tools; its share goes back to the
// regular weapon list). legacyweaponchance is left as stock.
// ultrachance (Wonder Weapons), support and equipment are untouched.

function private lock_magicbox_green()
{
    level endon( #"game_ended" );
    utility::flag_wait( "setup_magicbox_weapons" );
    utility::flag_wait( "magicbox_ready" );
    if ( !isdefined( level.s_magicbox_scaling ) || !isdefined( level.s_magicbox_scaling.magicboxroundscale ) )
    {
        return;
    }
    // level.cursed_box_flat_odds: the entry with the lowest minround (rounds
    // 1-5) gives its slice chances to every entry, so the odds never scale.
    base = undefined;
    if ( istrue( level.cursed_box_flat_odds ) )
    {
        foreach ( s_scale in level.s_magicbox_scaling.magicboxroundscale )
        {
            if ( isdefined( s_scale.minround ) && ( !isdefined( base ) || s_scale.minround < base.minround ) )
            {
                base = s_scale;
            }
        }
    }
    if ( isdefined( base ) )
    {
        b_ultra = base.ultrachance;
        b_legacy = base.legacyweaponchance;
        b_support = base.supportchance;
        b_equip = base.equipmentchance;
    }
    foreach ( s_scale in level.s_magicbox_scaling.magicboxroundscale )
    {
        s_scale.rarechance = 0;
        s_scale.epicchance = 0;
        s_scale.legendarychance = -100;
        s_scale.miscchance = 0;
        if ( isdefined( base ) )
        {
            s_scale.ultrachance = b_ultra;
            s_scale.legacyweaponchance = b_legacy;
            s_scale.supportchance = b_support;
            s_scale.equipmentchance = b_equip;
        }
    }
    // Legacy box list (level.var_d46bd3e7f2f3e08e, built in magicbox.gsc
    // from the map info / box bundle legacy list): written to the box log.
    if ( isarray( level.var_d46bd3e7f2f3e08e ) )
    {
        box_debug( "legacy list: " + level.var_d46bd3e7f2f3e08e.size + " item(s)" );
        foreach ( e in level.var_d46bd3e7f2f3e08e )
        {
            s = getscriptbundle( e );
            box_debug( "legacy: " + ( isdefined( s ) && isdefined( s.ref ) ? "" + s.ref : "?" ) + ( isdefined( s ) && isdefined( s.baseweapon ) ? " (" + s.baseweapon + ")" : "" ) );
        }
    }
    else
    {
        box_debug( "legacy list: none on this map" );
    }
    if ( isdefined( base ) )
    {
        box_debug( "flat odds: ultra " + ( b_ultra ?? 0 ) + " legacy " + ( b_legacy ?? 0 ) + " support " + ( b_support ?? 0 ) + " equipment " + ( b_equip ?? 0 ) );
    }
}

// ---------- ARSENAL PROMPT TEXT FOR LUA ----------
// zm_cursed_arsenal_prompt_post.lua shows dvar cursed_arsenal_prompt inside
// the Arsenal prompt (same pattern as zm_perk_remove_post.lua: GSC setdvar()
// -> Lua Dvar.GetDvarString()). The dvar is global, so the local (first)
// player drives it. Bounded watcher: runs only while that player stays at
// the machine, then clears the text and ends.
// Same pattern as the working perk-remove script (set_prompt_text /
// prompt_text_watch): every hint call refreshes a timestamp; the dvar is only
// written when the text changes; one level watcher clears it 250 ms after the
// hint calls stop (prompt gone).
function private arsenal_prompt_label_touch( usable )
{
    if ( !isdefined( level.players ) || !level.players.size || self != level.players[ 0 ] || !isdefined( usable ) )
    {
        return;
    }
    msg = "Equip random Ammo Mod";
    self.cursed_arsenal_prompt_seen = gettime();
    if ( !isdefined( level.cursed_arsenal_prompt_text ) || level.cursed_arsenal_prompt_text != msg )
    {
        level.cursed_arsenal_prompt_text = msg;
        setdvar( "cursed_arsenal_prompt", msg );
    }
    if ( !istrue( level.cursed_arsenal_prompt_watch ) )
    {
        level thread arsenal_prompt_label_watch( self );
    }
}

function private arsenal_prompt_label_watch( player )
{
    level.cursed_arsenal_prompt_watch = 1;
    while ( isdefined( player ) && isdefined( player.cursed_arsenal_prompt_seen ) && gettime() - player.cursed_arsenal_prompt_seen < 250 )
    {
        wait 0.1;
    }
    level.cursed_arsenal_prompt_text = "";
    setdvar( "cursed_arsenal_prompt", "" );
    level.cursed_arsenal_prompt_watch = 0;
}

// ---------- ARSENAL PROMPT RANGE (FIXED DISTANCE) ----------
// The engine calls the hint callback from well outside the distance at
// which the prompt can be used, so one fixed distance decides everything:
// inside it the prompt, the Lua text and the purchase are active; outside
// it the prompt is hidden (stock "HINT_NOICON" return) and Use does
// nothing. Measured flat (distance2d) from the player to the Arsenal
// interact point (25 units in front of the machine, init_arsenal_machine).
// 1 unit = 1 inch; 56 units = 1.4 m. Change ARSENAL_RANGE below to tune it.
function private arsenal_in_reduced_range( player )
{
    arsenal_range = 56; // ARSENAL_RANGE
    return distance2d( player.origin, self.origin ) <= arsenal_range;
}

// ---------- REMOVE AETHER TOOLS (RARITY UPGRADE TOOLS) ----------
// Verified in mp/loot/common_item.gsc: every world item spawn (Mystery Box
// weapons, reward bundles of trials, Mister Peeks eggs, side Easter eggs,
// vault, drops, ...) passes through
//   callback::response( 1, #"item_spawn_allowed", { #itembundle } )
// common/callbacks.gsc _evaluate_response(): with type 1 the spawn is
// cancelled as soon as ANY handler returns false (0). So this handler must
// return true for every item and false only for Aether Tools.
// The four tool tiers are
// itemspawnentry zm_t10_item_aether_tool(_2/_3/_4) with refs t10_aethertool,
// t10_aethertool2/3/4. Aether Crystals (PaP items) are NOT affected.
function private veto_aether_tool_spawn( params )
{
    if ( !supported_mode() || !isdefined( params ) || !isdefined( params.itembundle ) )
    {
        return true; // allowed
    }
    ref = params.itembundle.ref;
    if ( isdefined( ref ) && isstring( ref ) && issubstr( ref, "aethertool" ) )
    {
        return false; // Aether Tool: spawn cancelled
    }
    return true; // everything else: allowed
}

// ---------- T.E.D.D. TASK REWARDS WITHOUT AETHER TOOLS ----------
// Verified in the BO7 dump (mp/zm/tedd_tasks.gsc, mp/zm/sat_interactable_chest.gsc,
// mp/loot/common_cache.gsc, itemspawnlist bundles):
//  - teddtasks::end_task() grades the task (loot_level 1 / 2 / 3), takes the
//    reward list from get_loot_reward_list( loot_level, level.roundscale ) and
//    fires level callback "teddtask_complete" (params.chest = task_chest
//    struct). hide_teddtask( 0 ) then runs
//    sat_interactable_chest::spawn_initial_chest_setup(): one cache per alive
//    player in chest.caches, each filled in the same frame by
//    common_cache::function_a136b84fc5c0dfab( cache, list, 9, 1 ) = engine
//    CommonItem_SelectFromList( list, 9 ) + cache_additem() per pick.
//  - Reward lists: zm_sat_items_trials_chest_{small,large,gold}_lvl1-4
//    (lvl = level.roundscale). Aether Tools exist only in the gold lists, in
//    zm_sat_items_trials_weapon_upgrade_lvlN_droplist (one weighted option of
//    the resources_gold_set slot). No #mincount in any of the 12 lists: no
//    guaranteed tool slot. Without the tools each weapon_upgrade list keeps
//    one eligible item (its existing weight), the tier's Aether Crystal:
//      lvl1: tool_2 (2), crystal (1)                -> t10_aethercrystal
//      lvl2: tool_3 (2), crystal_2 (1)              -> t10_aethercrystal2
//      lvl3: tool_3 (10), tool_4 (3), crystal_3 (1) -> t10_aethercrystal3
//      lvl4: tool_4 (1), crystal_3 (1)              -> t10_aethercrystal3
// The engine pick cannot be filtered from GSC, so right after the chest is
// filled each Aether Tool slot is swapped for that tier's crystal - the same
// result as picking from the tool-free weapon_upgrade list. Slot count stays
// the same. Only T.E.D.D. chests (this callback) are touched; other users of
// get_loot_reward_list (Hornet side Easter egg) are not.
function private tedd_rewards_no_tools( params )
{
    if ( !supported_mode() || !isdefined( params ) || !isdefined( params.chest ) )
    {
        return;
    }
    level thread tedd_chest_replace_tools( params.chest, level.roundscale );
}

function private tedd_chest_replace_tools( chest, n_tier )
{
    level endon( #"game_ended" );
    // Caches still on this chest belong to an earlier task: never touch them.
    if ( isdefined( chest.caches ) )
    {
        foreach ( cache in chest.caches )
        {
            if ( isdefined( cache ) )
            {
                cache.cursed_tedd_checked = 1;
            }
        }
    }
    // hide_teddtask() spawns the chest ~2 s after the callback. All caches
    // are created and filled in one frame, so the first new one = all of them.
    for ( i = 0; i < 1200; i++ )
    {
        wait 0.05;
        if ( !isdefined( chest.caches ) )
        {
            continue;
        }
        found = 0;
        foreach ( cache in chest.caches )
        {
            if ( isdefined( cache ) && !istrue( cache.cursed_tedd_checked ) )
            {
                cache.cursed_tedd_checked = 1;
                tedd_cache_replace_tools( cache, n_tier );
                found = 1;
            }
        }
        if ( found )
        {
            return;
        }
    }
}

function private tedd_is_aether_tool( lootid )
{
    if ( !isdefined( lootid ) || lootid == 0 )
    {
        return false;
    }
    foreach ( ref in [ "t10_aethertool", "t10_aethertool2", "t10_aethertool3", "t10_aethertool4" ] )
    {
        if ( common_item::items_getlootidfromref( ref ) === lootid )
        {
            return true;
        }
    }
    return false;
}

// Item entry (common_cache::cache_additem takes the itemspawnentry name,
// as CommonItem_SelectFromList returns it) of the tier's Aether Crystal.
function private tedd_tier_crystal_entry( n_tier )
{
    if ( n_tier === 1 )
    {
        return %"itemspawnentry:zm_t10_item_aether_crystal";
    }
    if ( n_tier === 2 )
    {
        return %"itemspawnentry:zm_t10_item_aether_crystal_2";
    }
    return %"itemspawnentry:zm_t10_item_aether_crystal_3";
}

// Self revive in a T.E.D.D. chest (only the gold resource slot has it) is
// replaced by one of the rare scorestreaks of that slot
// (zm_sat_items_trials_killstreak_rare_droplist, equal weights), so its
// share goes to rare scorestreaks.
function private tedd_rare_streak_entry()
{
    list = [ %"itemspawnentry:zm_sat_item_killstreak_remote_turret", %"itemspawnentry:zm_sat_item_killstreak_mangler_cannon", %"itemspawnentry:zm_sat_item_killstreak_hand_cannon", %"itemspawnentry:zm_sat_item_killstreak_smart_gun" ];
    return list[ randomint( list.size ) ];
}

function private tedd_entry_lootid( entry )
{
    b = getscriptbundle( entry );
    if ( !isdefined( b ) )
    {
        return undefined;
    }
    return common_item::function_779887309ec71dfe( b );
}

function private tedd_cache_replace_tools( cache, n_tier )
{
    if ( !isdefined( cache.contents ) )
    {
        return;
    }
    revive_id = tedd_entry_lootid( %"itemspawnentry:zm_sat_item_revive_self_revive" );
    swaps = [];
    foreach ( index, entry in cache.contents )
    {
        if ( !isdefined( entry ) || !isdefined( entry.lootid ) || entry.lootid == 0 )
        {
            continue;
        }
        if ( tedd_is_aether_tool( entry.lootid ) )
        {
            swaps[ swaps.size ] = { #index:index, #entry:tedd_tier_crystal_entry( n_tier ), #what:"Aether Tool -> crystal" };
        }
        else if ( isdefined( revive_id ) && entry.lootid === revive_id )
        {
            swaps[ swaps.size ] = { #index:index, #entry:tedd_rare_streak_entry(), #what:"Self Revive -> rare scorestreak" };
        }
    }
    foreach ( sw in swaps )
    {
        // Same empty-slot shape the stock cache code uses.
        cache.contents[ sw.index ] = { #quantity:0, #lootid:0 };
        n = common_cache::cache_additem( cache, sw.entry );
        box_debug( "T.E.D.D. chest: " + sw.what + ( istrue( n ) ? "" : " FAILED (slot left empty)" ) );
    }
}

// ---------- CLASSIC KNIFE (MELEE MACCHIATO - MOCHA MAUL) ----------
// Verified in the BO7 dump:
//  - Mocha Maul is augment #"m_mod_panic_knife" ("The punch is replaced with
//    your Dedicated Melee Weapon"). perk_m_mod.gsc / m_mod_augments.gsc give
//    the engine perk "specialty_melee_without_swap" while the player has
//    Melee Macchiato (specialty_m_mod) AND that augment, and remove it for
//    the weapons in level.var_37cff8154b47b497 (Firefly / Hornet Wonder
//    Weapons) and m_mod_augments::function_dc2626f05ee229f9() (spear / spike
//    attachments). vintage.gsc gives the same perk on its own.
//  - zombie_augments::give_player_bonus_augment() adds an augment to the
//    BONUS list (bonusmajoraugments / bonusminoraugments), which
//    player_has_augment() accepts, without using a selection slot - the
//    stock way perks, field upgrades and ammo mods grant extra augments.
// So: (1) Mocha Maul is given as a bonus augment, so with Melee Macchiato
// the stock code runs it next to the player's own augments; (2) without
// Melee Macchiato the same perk is given directly, with the same weapon
// exclusions, so the melee button uses the knife (classic knife) from spawn.

function private classic_knife_on_spawn()
{
    // One watcher per player; a respawn replaces the previous one.
    self notify( #"cursed_classic_knife" );
    self endon( #"cursed_classic_knife" );
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    // Stock loadout hand-out runs ~1 s after spawn (zombie_mode_modifiers).
    wait 1.5;
    self classic_knife_give_bonus_augment();
    self classic_knife_update( self getcurrentweapon() );

    // The perk is given back whenever it is missing (also after a down); it
    // is never force-removed and re-given, which would break the knife. The
    // stock Mocha Maul weapon-change handler also runs for every player
    // (see classic_knife_augment_check below).
    while ( supported_mode() )
    {
        wait 0.5;
        if ( isalive( self ) && !self hasperk( "specialty_melee_without_swap" ) )
        {
            self classic_knife_update( self getcurrentweapon() );
        }
    }
}

function private classic_knife_give_bonus_augment()
{
    if ( !istrue( level.zombie_augments_in_use ) || !isdefined( level.zombie_augments ) )
    {
        return;
    }
    bundle = level.zombie_augments[ #"m_mod_panic_knife" ];
    if ( !isdefined( bundle ) || !isdefined( self.zombie_augments ) || !isdefined( self.zombie_augments[ bundle.augmenttype ] ) )
    {
        return;
    }
    self zombie_augments::give_player_bonus_augment( #"m_mod_panic_knife", #"unknown" );
}

function private classic_knife_banned( weapon )
{
    if ( !isdefined( weapon ) || !isweapon( weapon ) )
    {
        return false;
    }
    if ( isdefined( level.var_37cff8154b47b497 ) )
    {
        foreach ( weapon_name in level.var_37cff8154b47b497 )
        {
            if ( weapon.basename == weapon_name )
            {
                return true;
            }
        }
    }
    return m_mod_augments::function_dc2626f05ee229f9( weapon );
}

// self = player
function private classic_knife_update( weapon )
{
    if ( !supported_mode() || !isalive( self ) )
    {
        return;
    }
    if ( self classic_knife_banned( weapon ) )
    {
        if ( self hasperk( "specialty_melee_without_swap" ) )
        {
            perk::removeperk( "specialty_melee_without_swap" );
        }
        return;
    }
    if ( !self hasperk( "specialty_melee_without_swap" ) )
    {
        perk::giveperk( "specialty_melee_without_swap" );
    }
}

// weapons.gsc watchchangeweapon(): self = player, params.weapon = new weapon.
function private classic_knife_on_weapon_change( params )
{
    if ( supported_mode() && isplayer( self ) )
    {
        weapon = undefined;
        if ( isdefined( params ) )
        {
            weapon = params.weapon;
        }
        self classic_knife_update( weapon );
    }
}

// Losing Melee Macchiato runs perk_m_mod::take_m_mod_perk(), which removes
// specialty_melee_without_swap; give it back on the next frame.
function private classic_knife_on_perk_lost( params )
{
    if ( supported_mode() && isplayer( self ) )
    {
        self thread classic_knife_restore();
    }
}

function private classic_knife_restore()
{
    self endon( #"disconnect" );
    waitframe();
    self classic_knife_update( self getcurrentweapon() );
}

// ---------- MOCHA MAUL WITHOUT MELEE MACCHIATO ----------
// Same technique as zm_armor_health_rework.gsc (Vulture Aid "replate"
// without the perk): wrap the stock shared function
//   #"zombie" / #"hash_3930894d8d2f0ee6" ( perkname, augmentname )
// which every script uses for "has this perk AND this augment"
// (m_mod_augments::m_mod_on_player_weapon_change, perk_m_mod give/think,
// zombie_damage::function_b1972eb8e4bd7e8f, ...). For
// ( "specialty_m_mod", #"m_mod_panic_knife" ) it answers yes, so the stock
// Mocha Maul code runs for every player without the perk:
//  - the weapon-change handler gives/removes specialty_melee_without_swap
//    with the stock weapon exclusions (classic knife on the melee button);
//  - Mocha Maul's stock knife damage applies (zombie_damage: a melee hit
//    deals a base zombie's full health up to the perk bundle's
//    maxdamageround, 20 by default).
//    For the White, non-PaP knife on unarmored normal zombies that
//    value is replaced by the classic hits-to-kill damage (later stage).
// Every other perk / augment question goes to the original function.
function private classic_knife_install_augment_check()
{
    level endon( #"game_ended" );
    while ( !utility::issharedfuncdefined( #"zombie", #"hash_3930894d8d2f0ee6" ) )
    {
        waitframe();
    }
    if ( istrue( level.cursed_classic_knife_check_wrapped ) )
    {
        return;
    }
    level.cursed_classic_knife_check_wrapped = 1;
    level.cursed_classic_knife_orig_check = level.sharedfuncs[ #"zombie" ][ #"hash_3930894d8d2f0ee6" ];
    level.sharedfuncs[ #"zombie" ][ #"hash_3930894d8d2f0ee6" ] = &classic_knife_augment_check;
}

function private classic_knife_augment_check( perkname, augmentname )
{
    if ( perkname === "specialty_m_mod" && augmentname === #"m_mod_panic_knife" && supported_mode() )
    {
        return 1;
    }
    return self [[ level.cursed_classic_knife_orig_check ]]( perkname, augmentname );
}

// ---------- ZOMBIE BUILD KEPT ON MELEE-SHARED BOX WEAPONS ----------
// Verified in mp/magicbox.gsc: meleeing the weapon in an open box runs
// drop_item_from_magicbox(), which spawns the dropped weapon with
// spawnoptions from function_535a73eae8edf8b7() (spawningentity = the
// player, var_90cdc5dbcd319e5d = 1 set just before the spawn) and NO
// spawnoptions.weapon - so the item falls back to the bundle's default
// weapon and the Zombie Build is lost. The normal box spawn sets
// spawnoptions.weapon = weaponmetadata::function_c68204eff69ed046( base ).
// common_item fires callback #"item_spawn_begin" { spawnoptions, itembundle }
// right before spawning (weap_hornetww edits it the same way), so the same
// Zombie Build is put on the dropped weapon there. Weapon item bundles carry
// .baseweapon (e.g. "sat_pi_alcor_mp"), the key of self.favoriteweapons.
function private keep_build_on_box_drop( params )
{
    if ( !supported_mode() || !isdefined( params ) || !isdefined( params.spawnoptions ) )
    {
        return;
    }
    spawnoptions = params.spawnoptions;
    if ( !istrue( spawnoptions.var_90cdc5dbcd319e5d ) || isdefined( spawnoptions.weapon ) )
    {
        return; // not a melee-shared box drop, or a weapon is already set
    }
    player = spawnoptions.spawningentity;
    if ( !isdefined( player ) || !isplayer( player ) )
    {
        return;
    }
    bundle = params.itembundle;
    if ( isdefined( bundle ) && isxhashasset( bundle ) )
    {
        bundle = getscriptbundle( bundle );
    }
    if ( !isdefined( bundle ) || !isdefined( bundle.baseweapon ) )
    {
        return; // not a weapon item (scorestreak, equipment, ...)
    }
    favoriteweapon = player weaponmetadata::function_c68204eff69ed046( bundle.baseweapon );
    if ( isdefined( favoriteweapon ) )
    {
        spawnoptions.weapon = favoriteweapon;
    }
}

// =====================================================================
// MAP WONDER WEAPONS - ONE HIT ON NORMAL ZOMBIES (PaP III+)
// =====================================================================
// Verified in the BO7 dump:
//  - Weapon names (scriptbundle scriptedweaponlist global_shared_mp and the
//    weapon scripts):
//      Ashes of the Damned  Necrofluid Gauntlet  sat_ww_firefly_zm
//                           (EE "long" version sat_ww_firefly_ee_zm,
//                           liquid grenade sat_ww_firefly_liquid_zm)
//      Kowakujo             Nekomancer           sat_ww_hornet_zm
//      Totenreich           Jotunn Star          sat_ww_locust_zm
//                           (fireball sub-weapon sat_ww_locust_fireball)
//      Paradox Junction     Blundergat           sat_ww_mantis_zm
//      Astra Malorum        LGM-1                sat_ww_ruby_zm
//      Rex Infernus         Warden's Blight      sat_ww_scarab_zm
//    Not listed (unchanged): sat_ww_raygun_mp, sat_ww_raygunmark2_mp,
//    sat_pi_ztronraygun.
//  - Every damage path of these weapons (projectile hits, scripted
//    dodamage() for AoE / DoT / recall / tornado / tendrils) carries the
//    weapon object and runs through br_damage::zombie_agent_damage_callback.
//    zombie_damage::function_23f0f83c55de1ad() calls the per-weapon map
//    (register_zombie_weapon_damage_callback on level) LAST, after the
//    weapons' own agent callbacks (VO, fx, penetration). No stock script
//    registers a level per-weapon callback for these names.
//  - Only the damage number is returned: effects, animations, ammo, PaP,
//    kill credit and points stay stock; no extra damage event is created.
//  - idamage <= 0 is left alone (Necrofluid returns 0 past its max enemy
//    penetration on purpose). MOD_MELEE (weapon bash) stays stock, except
//    Jotunn Star punches (sat_ww_locust_zm), which follow the rule.
//    bskipexposedhead keeps the head-modifier divide from lowering
//    the value. Normal zombies have no max-health damage cap (< 1).
//  - Only normal, unarmored zombies: aicategory "normal", subclass without
//    "armored", no armor health, no damage shield. Specials, elites, HVTs and
//    bosses keep stock damage.
//    (At PaP IV those, except bosses, take x1.7 damage instead.)
//  - PaP level: pack_a_punch get_pap_level() matches the full weapon object,
//    which sub-weapons (fireball, liquid grenade) never match, so the
//    attacker's a_n_current_pap_level list is read by weapon family.
// Threshold: level.cursed_ww_min_pap (3 = PaP III and IV; 0 = every tier).

function private install_ww_instakill()
{
    level.cursed_ww_min_pap = 3;
    // PaP tier at which non-boss enemies that are not one-hit take x1.7 damage.
    level.cursed_ww_double_pap = 4;
    level.cursed_ww_family = [];
    level.cursed_ww_family[ "sat_ww_firefly_zm" ] = "sat_ww_firefly";
    level.cursed_ww_family[ "sat_ww_firefly_ee_zm" ] = "sat_ww_firefly";
    level.cursed_ww_family[ "sat_ww_firefly_liquid_zm" ] = "sat_ww_firefly";
    level.cursed_ww_family[ "sat_ww_hornet_zm" ] = "sat_ww_hornet";
    level.cursed_ww_family[ "sat_ww_locust_zm" ] = "sat_ww_locust";
    level.cursed_ww_family[ "sat_ww_locust_fireball" ] = "sat_ww_locust";
    level.cursed_ww_family[ "sat_ww_mantis_zm" ] = "sat_ww_mantis";
    // LGM-1 follows the one-hit rule like the other map Wonder Weapons.
    level.cursed_ww_family[ "sat_ww_ruby_zm" ] = "sat_ww_ruby";
    level.cursed_ww_family[ "sat_ww_scarab_zm" ] = "sat_ww_scarab";

    foreach ( weapon_name, family in level.cursed_ww_family )
    {
        level zombie_utils::register_zombie_weapon_damage_callback( weapon_name, &ww_instakill_damage );
    }

    // Armored zombies (scriptbundle/ai_subclass), killed through the
    // stock killondamage flag.
    level.cursed_ww_armored_subclass = [];
    level.cursed_ww_armored_subclass[ "zombie_base_armored_light" ] = 1;
    level.cursed_ww_armored_subclass[ "zombie_base_armored_heavy" ] = 1;
    level.cursed_ww_armored_subclass[ "zombie_base_armored_heavy_no_armor" ] = 1;
}

function private ww_family_pap_level( player, family )
{
    best = 0;
    if ( !isdefined( player.a_n_current_pap_level ) )
    {
        return best;
    }
    foreach ( papstruct in player.a_n_current_pap_level )
    {
        if ( !isdefined( papstruct ) || !isweapon( papstruct.weapon ) )
        {
            continue;
        }
        if ( issubstr( papstruct.weapon.basename, family ) && ( papstruct.n_level ?? 0 ) > best )
        {
            best = papstruct.n_level;
        }
    }
    return best;
}

function private ww_instakill_damage( dmg_struct )
{
    // self = the zombie being damaged.
    if ( !supported_mode() )
    {
        return -1;
    }
    if ( !isdefined( dmg_struct.idamage ) || dmg_struct.idamage <= 0 )
    {
        return -1;
    }
    // MOD_MELEE stays stock (weapon bash), except the Jotunn Star: its
    // gauntlet punches ARE its main attack (weap_locustww.gsc: swings
    // dodamage 1750 / finisher 10000 as MOD_MELEE with sat_ww_locust_zm).
    if ( dmg_struct.smeansofdeath === "MOD_MELEE" && !( isdefined( dmg_struct.sweapon ) && dmg_struct.sweapon.basename == "sat_ww_locust_zm" ) )
    {
        return -1;
    }
    attacker = dmg_struct.eattacker;
    if ( isdefined( attacker ) && !isplayer( attacker ) && isdefined( attacker.owner ) && isplayer( attacker.owner ) )
    {
        attacker = attacker.owner;
    }
    if ( !isdefined( attacker ) || !isplayer( attacker ) )
    {
        return -1;
    }
    // Scripted invulnerability (damage shield) is always respected.
    if ( istrue( self.damageshield ) )
    {
        return -1;
    }
    if ( !isdefined( dmg_struct.sweapon ) || !isdefined( self.health ) )
    {
        return -1;
    }
    family = level.cursed_ww_family[ dmg_struct.sweapon.basename ];
    if ( !isdefined( family ) )
    {
        return -1;
    }
    n_pap = ww_family_pap_level( attacker, family );
    // LGM-1 PaP IV - first saucer hit of a shot starts the strike.
    if ( family == "sat_ww_ruby" && n_pap >= 4 )
    {
        self lgm_strike_check( attacker, dmg_struct.sweapon );
    }
    // Armored zombies (never HVT / boss variants).
    is_armored = isdefined( self.subclass ) && isdefined( level.cursed_ww_armored_subclass[ self.subclass ] ) && !( self.aicategory === "boss" ) && !( self.aicategory === "hvt" );
    // Normal, unarmored zombies.
    is_plain_normal = self.aicategory === "normal" && !issubstr( self.subclass ?? "", "armored" ) && !( isdefined( self.armorhealth ) && self.armorhealth > 0 );
    if ( ( is_armored || is_plain_normal ) && n_pap >= level.cursed_ww_min_pap )
    {
        dmg_struct.bskipexposedhead = 1;
        if ( is_armored )
        {
            // Armor-plate mitigation, shields and the max-health damage cap run
            // after this callback in zm_damage; the stock killondamage check runs
            // after them and sets the damage to the full remaining health, so the
            // zombie dies instead of only losing armor. Cleared at end of frame
            // if it somehow survived.
            if ( !istrue( self.killondamage ) )
            {
                self.killondamage = 1;
                self thread ww_killondamage_restore();
            }
        }
        return int( self.health ) + 1;
    }
    // PaP IV multiplies the damage by 1.7 on every other enemy
    // (specials, elites, HVTs, normal zombies the rule above skips).
    // Bosses keep stock damage.
    if ( n_pap >= level.cursed_ww_double_pap && !( self.aicategory === "boss" ) )
    {
        return int( dmg_struct.idamage * 1.7 );
    }
    return -1;
}

// =====================================================================
// RAY GUN / RAY GUN MARK II - x2 AT PaP I-III, x2.5 AT PaP IV
// =====================================================================
// Verified in the BO7 dump:
//  - br_damage zombie_agent_damage_callback order: adjustdamagerarity
//    (rarity x PaP multiplier, zombie_damage::function_968dcf03f8aacaae)
//    -> adjustdamagespecific (level.weapon_specific_damage_modifiers: the
//    Ray Gun remaps impact / splash to weap_raygun level.raygun_damage_structs
//    and does x0.1 on bosses) -> shields -> adjustdamagekillcallbacks, which
//    ends with the per-weapon map (register_zombie_weapon_damage_callback).
//    No stock script registers that map for these two weapons.
//  - PaP multipliers (weaponmetadataentry ingame_zm, used when the weapon
//    asset has no own papNdamagescale): Ray Gun sat_ww_raygun_mp 1 / 3.5 /
//    7.5 / 11, Mark II sat_ww_raygunmark2_mp 2 / 4 / 8 / 10 (PaP I-IV).
// So returning damage x2 here, after every stock step, doubles the final
// damage of each PaP tier (I-IV); unpacked weapons stay stock. MOD_MELEE
// (pistol bash) stays stock. The max-health damage cap and armor still run
// after this callback.
function private install_raygun_pap_double()
{
    level zombie_utils::register_zombie_weapon_damage_callback( "sat_ww_raygun_mp", &raygun_pap_double_damage );
    level zombie_utils::register_zombie_weapon_damage_callback( "sat_ww_raygunmark2_mp", &raygun_pap_double_damage );
}

function private raygun_pap_double_damage( dmg_struct )
{
    if ( !supported_mode() )
    {
        return -1;
    }
    if ( !isdefined( dmg_struct.idamage ) || dmg_struct.idamage <= 0 || dmg_struct.smeansofdeath === "MOD_MELEE" || !isdefined( dmg_struct.sweapon ) )
    {
        return -1;
    }
    attacker = dmg_struct.eattacker;
    if ( isdefined( attacker ) && !isplayer( attacker ) && isdefined( attacker.owner ) && isplayer( attacker.owner ) )
    {
        attacker = attacker.owner;
    }
    if ( !isdefined( attacker ) || !isplayer( attacker ) || !isdefined( attacker.a_n_current_pap_level ) )
    {
        return -1;
    }
    n_pap = 0;
    foreach ( papstruct in attacker.a_n_current_pap_level )
    {
        if ( isdefined( papstruct ) && isweapon( papstruct.weapon ) && papstruct.weapon.basename == dmg_struct.sweapon.basename )
        {
            n_pap = papstruct.n_level ?? 0;
            break;
        }
    }
    if ( n_pap < 1 )
    {
        return -1;
    }
    mult = 2.0;
    // PaP IV only: impact + splash x2.5, Mark II headshot +35%.
    if ( n_pap >= 4 )
    {
        mult = 2.5;
        mod = dmg_struct.smeansofdeath;
        if ( dmg_struct.sweapon.basename == "sat_ww_raygunmark2_mp" )
        {
            loc = dmg_struct.shitloc;
            if ( mod === "MOD_HEAD_SHOT" || loc === "head" || loc === "neck" || loc === "helmet" )
            {
                mult = 2.5 * 1.35;
            }
        }
    }
    return int( dmg_struct.idamage * mult );
}

function private ww_killondamage_restore()
{
    self endon( #"death" );
    waittillframeend();
    if ( isdefined( self ) && isalive( self ) )
    {
        self.killondamage = 0;
    }
}

// =====================================================================
// DEATH PERCEPTION "SIXTH SENSE" - NO ORANGE INDICATOR
// =====================================================================
// Verified in the BO7 dump (deathperception_augments.gsc, zm_player_damage.gsc):
//  - The indicator is watch_behind_thread(): a per-frame zombie scan started
//    from on_perk_get() ("zm_perk_obtained") that only drives
//    update_sixth_sense(): omnvar "ui_edge_glow" = 16 (orange screen-edge
//    glow) + scriptable part "sixthsense_audio" (warning sound).
//  - The augment's real effect (less damage from zombies behind you) is a
//    separate check in zm_player_damage.gsc that tests the augment and the
//    attacker direction on every hit. It does not use that thread.
//  - The thread ends on notify hash_39e453d8a791005f (only used for this,
//    stock on_perk_lost() sends it).
// So after every Death Perception grant the thread is ended at end of frame
// (after the stock callback started it, whatever the callback order), and
// the glow / sound are switched off once. No loop is added; the stock
// per-frame scan is removed. The damage reduction is untouched.
function private sixth_sense_no_glow( params )
{
    if ( !supported_mode() || !isplayer( self ) || !isdefined( params ) )
    {
        return;
    }
    if ( !( params.specialtyperk === "specialty_death_perception" ) )
    {
        return;
    }
    self endon( #"death_or_disconnect" );
    waittillframeend();
    self notify( #"hash_39e453d8a791005f" );
    self.var_12c1ab119730f01b = 0;
    self setclientomnvar( "ui_edge_glow", 0 );
    self setscriptablepartstate( "sixthsense_audio", "off", 0 );
}

// -------------------- BUILT-IN TURTLE SHELL --------------------
// Runs inside zm_armor::armor_damage_absorbed() through the stock
// self.callback_armor_damage_override hook. Return = armor share of the hit.
// With Jugger-Nog the stock plate mitigation is returned unchanged, and the
// stock Turtle Shell block after this hook still runs for augment owners.
function private cursed_plate_mitigation( eattacker )
{
    mit = 0;
    if ( self.platecarrierlevel === 1 )
    {
        mit = level.armormetadatabundle.var_6e36edafe33fcbbd ?? 0.45;
    }
    else if ( self.platecarrierlevel === 2 )
    {
        mit = level.armormetadatabundle.var_e1ccf0a99db550c ?? 0.58;
    }
    else if ( self.platecarrierlevel === 3 )
    {
        mit = level.armormetadatabundle.var_28630d21f2687b7b ?? 0.65;
    }
    else
    {
        return 0;
    }
    if ( utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_juggernog" ) && utility::callsharedfunc( #"zombie", #"player_has_augment", #"juggernog_thicker_plates" ) )
    {
        mit += level.zombie_augments[ #"juggernog_thicker_plates" ].var_fcd4c396ce615ccc ?? 0;
    }
    if ( isdefined( eattacker ) && isdefined( eattacker.armormitigationmultiplier ) )
    {
        mit *= eattacker.armormitigationmultiplier;
    }
    return mit;
}

// Stock BO7 armor (no rework) for every hit during a boss fight (without
// hard armor) and for every attacker that is not a normal zombie (specials,
// elites, HVTs, bosses, and entities with no AI category).
function private cursed_hard_armor()
{
    return istrue( level.rr_arnie_hard_armor );
}

function private cursed_armor_stock_hit( eattacker )
{
    // Without the relic: every hit during a boss fight uses stock armor.
    // With hard armor (Dancing Arnie) normal zombies keep hard armor there.
    if ( !cursed_hard_armor() && isdefined( level.cursed_boss_flags ) && cursed_boss_fight_active() )
    {
        return 1;
    }
    if ( !isdefined( eattacker ) || eattacker == self )
    {
        return 0;
    }
    category = eattacker.aicategory;
    if ( !isdefined( category ) && isdefined( eattacker.owner ) )
    {
        category = eattacker.owner.aicategory;
    }
    // Only normal zombies use the rework. Anything else is stock, including
    // attackers with no AI category (boss projectiles, hazards and other
    // scripted entities, e.g. Veytharion's attacks).
    return !( category === "normal" );
}

// Jugger-Nog major augments other than Turtle Shell (checked via the
// augment bundle's ismajor flag, so minors never count).
function private cursed_has_jugg_major()
{
    foreach ( name in [ #"juggernog_thicker_plates", #"juggernog_reactive_armor", #"juggernog_juggernaut", #"juggernog_retaliation", #"juggernog_iron_core", #"juggernog_shielded", #"juggernog_perfect_counter" ] )
    {
        b = level.zombie_augments[ name ];
        if ( isdefined( b ) && istrue( b.ismajor ) && utility::callsharedfunc( #"zombie", #"player_has_augment", name ) )
        {
            return 1;
        }
    }
    return 0;
}

// Armor table (normal zombies outside boss fights; everything else = stock):
//   No Jugg / Jugg, no major      : front 0,          back 100% (wear x0.75 / x0.5)
//   Jugg + other major augment    : front stock x0.70, back 100% (wear x0.5)
//   Jugg + Turtle Shell           : front stock x0.85, back stock Turtle Shell
function private cursed_shell_absorb( damage, eattacker, einflictor, smeansofdeath )
{
    // Stock: plate mitigation here, stock Turtle Shell block after this hook.
    if ( self cursed_armor_stock_hit( eattacker ) )
    {
        // Dancing Arnie (hard armor) in a boss fight: stock front, plus the
        // built-in Turtle Shell on back hits for every setup. Turtle Shell
        // augment owners already get the stock back block after this hook.
        if ( cursed_hard_armor() && isdefined( level.cursed_boss_flags ) && cursed_boss_fight_active() && !self cursed_has_shell_augment() && self cursed_is_back_hit( eattacker, einflictor, smeansofdeath ) )
        {
            eattacker.cursed_shell_back_hit = 1;
            eattacker.cursed_shell_back_any = 1;
            return damage;
        }
        return damage * self cursed_plate_mitigation( eattacker );
    }
    jugg = utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_juggernog" );
    // Jugger-Nog + Turtle Shell: reduced front share; the stock Turtle Shell
    // block after this hook handles back hits.
    if ( jugg && utility::callsharedfunc( #"zombie", #"player_has_augment", #"juggernog_turtle_shell" ) )
    {
        mult = level.cursed_shell_front_mult;
        if ( cursed_hard_armor() )
        {
            mult = level.cursed_arnie_shell_front_mult;
        }
        return damage * self cursed_plate_mitigation( eattacker ) * mult;
    }
    // Front share (also used for Turtle Shell bypasses: bleedout, self damage).
    front = 0;
    if ( jugg && !cursed_hard_armor() && self cursed_has_jugg_major() )
    {
        front = damage * self cursed_plate_mitigation( eattacker ) * level.cursed_front_armor_mult;
    }
    if ( !isdefined( eattacker ) || eattacker == self )
    {
        return front;
    }
    if ( smeansofdeath == "MOD_BLEEDOUT" && eattacker.var_f968344e6801d0c1 )
    {
        return front;
    }
    if ( eattacker.ignore_turtle_shell || ( isdefined( einflictor ) && einflictor.ignore_turtle_shell ) )
    {
        return front;
    }
    org = eattacker.turtle_shell_attack_origin ?? eattacker.origin;
    if ( !isdefined( org ) || org == self.origin )
    {
        return front;
    }
    dot = vectordot( vectornormalize( anglestoforward( self.angles ) ), vectornormalize( org - self.origin ) );
    if ( dot <= 0 )
    {
        eattacker.cursed_shell_back_hit = 1;
        return damage;
    }
    return front;
}

// Jugger-Nog + the Turtle Shell augment (the stock back block applies).
function private cursed_has_shell_augment()
{
    return utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_juggernog" ) && utility::callsharedfunc( #"zombie", #"player_has_augment", #"juggernog_turtle_shell" );
}

// Same back-hit test as the built-in Turtle Shell below (and stock zm_armor):
// attacker behind the player, no Turtle Shell bypass.
function private cursed_is_back_hit( eattacker, einflictor, smeansofdeath )
{
    if ( !isdefined( eattacker ) || eattacker == self )
    {
        return false;
    }
    if ( smeansofdeath === "MOD_BLEEDOUT" && istrue( eattacker.var_f968344e6801d0c1 ) )
    {
        return false;
    }
    if ( istrue( eattacker.ignore_turtle_shell ) || ( isdefined( einflictor ) && istrue( einflictor.ignore_turtle_shell ) ) )
    {
        return false;
    }
    org = eattacker.turtle_shell_attack_origin ?? eattacker.origin;
    if ( !isdefined( org ) || org == self.origin )
    {
        return false;
    }
    return vectordot( vectornormalize( anglestoforward( self.angles ) ), vectornormalize( org - self.origin ) ) <= 0;
}

// Runs inside zm_armor::armor_damage_post(): armor wear for built-in back hits.
function private cursed_shell_post( damageabsorbed, attacker, smeansofdeath )
{
    if ( isdefined( attacker ) && attacker.cursed_shell_back_hit )
    {
        attacker.cursed_shell_back_hit = undefined;
        // Boss-fight back hits (Dancing Arnie) get the wear reduction from any
        // attacker; normal back hits only from zombies, as before.
        any = istrue( attacker.cursed_shell_back_any );
        attacker.cursed_shell_back_any = undefined;
        if ( any || ( isdefined( attacker.type ) && attacker.type == "zombie" ) )
        {
            if ( utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_juggernog" ) )
            {
                damageabsorbed *= level.cursed_shell_armor_mult_jugg;
            }
            else
            {
                damageabsorbed *= level.cursed_shell_armor_mult;
            }
        }
    }
    return damageabsorbed;
}

// =====================================================================
// LGM-1 PaP IV - SAUCER STRIKE (level.cursed_lgm_strike_count ZOMBIES PER SHOT)
// =====================================================================
// Shots are counted from the player's weapon_fired notify (the same notify
// the stock LGM-1 script launches a squadron on). The first LGM-1 damage
// event after a shot (a saucer tick) starts one strike around the zombie it
// hit: the strike_count nearest normal / armored zombies within
// strike_radius (the hit zombie included) take a lethal LGM-1 hit, which
// goes through ww_instakill_damage (one-hit at PaP III+, killondamage for
// armored). Strike hits belong to the same shot, so they never start
// another strike.
function private install_lgm_strike()
{
    level.cursed_lgm_strike_count = 10;
    level.cursed_lgm_strike_radius = 400;
    level callback::add( #"player_spawned", &lgm_on_player_spawned );
}

function private lgm_on_player_spawned( params )
{
    if ( !supported_mode() || !isplayer( self ) )
    {
        return;
    }
    self thread lgm_shot_counter();
}

function private lgm_shot_counter()
{
    self notify( #"cursed_lgm_shot_counter" );
    self endon( #"cursed_lgm_shot_counter" );
    self endon( #"death_or_disconnect" );
    level endon( #"game_ended" );
    if ( !isdefined( self.cursed_lgm_shot ) )
    {
        self.cursed_lgm_shot = 0;
    }
    while ( true )
    {
        self waittill( #"weapon_fired", weapon );
        if ( isdefined( weapon ) && weapon.basename == "sat_ww_ruby_zm" )
        {
            self.cursed_lgm_shot = self.cursed_lgm_shot + 1;
        }
    }
}

// self = the zombie the saucer tick hit.
function private lgm_strike_check( attacker, weapon )
{
    shot = attacker.cursed_lgm_shot ?? 0;
    if ( attacker.cursed_lgm_strike_shot === shot )
    {
        return;
    }
    attacker.cursed_lgm_strike_shot = shot;
    level thread lgm_strike( self.origin, attacker, weapon );
}

// Runs a frame after the tick, outside the damage callback.
function private lgm_strike( origin, attacker, weapon )
{
    level endon( #"game_ended" );
    waitframe();
    if ( !isdefined( attacker ) || !isplayer( attacker ) || !isdefined( weapon ) )
    {
        return;
    }
    picked = [];
    for ( n = 0; n < level.cursed_lgm_strike_count; n++ )
    {
        best = undefined;
        best_dist = undefined;
        foreach ( ent in getaiarrayinradius( origin, level.cursed_lgm_strike_radius ) )
        {
            if ( !isdefined( ent ) || !isalive( ent ) || ent.team == attacker.team || arraycontains( picked, ent ) )
            {
                continue;
            }
            if ( !( ent.aicategory === "normal" ) || istrue( ent.damageshield ) || istrue( ent.ignore_ufogun ) )
            {
                continue;
            }
            dist = distancesquared( origin, ent.origin );
            if ( !isdefined( best_dist ) || dist < best_dist )
            {
                best = ent;
                best_dist = dist;
            }
        }
        if ( !isdefined( best ) )
        {
            break;
        }
        picked[ picked.size ] = best;
    }
    foreach ( ent in picked )
    {
        if ( isdefined( ent ) && isalive( ent ) )
        {
            ent dodamage( ent.health + 1, ent.origin, attacker, attacker, "MOD_RIFLE_BULLET", weapon, "torso_upper" );
        }
    }
}

// ---------------------------------------------------------------------------
// No super sprinters outside boss fights.
// Stock speed stack (zombie_utils::function_a8ce00e0448cb6f0): highest
// priority entry wins. A priority-100 cap entry is added only while the
// zombie's own winning speed is super_sprint, and removed when it is not or
// a boss fight is running, so walkers / runners / sprinters are untouched.
// level.cursed_opt_stock_zombies = 1 (zm_cursed_optional.gsc): treated like a
// boss fight all the time, so super sprinters and armored zombies are stock.
// Verified in the BO7 dump (scripts/mp/zm/systems/zm_round_spawning.gsc):
// clear_aitype_spawn_override() removes the armored -> zombie_base swap, and
// get_zombie_move_speed_for_round() gives super sprinters from round 40 on.
// ---------------------------------------------------------------------------
function private no_super_sprinters()
{
    level endon( #"game_ended" );

    // Each map's boss-fight-active flag (set on start, cleared on end).
    level.cursed_boss_flags = [ "firefly_boss_fight_start", "hornet_boss_fight_start", "boss_fight_start", "start_boss_fight", "ruby_boss_fight_start", "scarab_boss_fight_start" ];

    while ( true )
    {
        boss = cursed_boss_fight_active() || istrue( level.cursed_opt_stock_zombies );
        // No armored zombies outside boss fights (round spawn override).
        if ( !( level.cursed_armored_state === boss ) && cursed_set_armored_override( !boss ) )
        {
            level.cursed_armored_state = boss;
        }
        foreach ( zombie in getaiarray( zm_utility::get_zombie_team() ) )
        {
            if ( !isalive( zombie ) || !( zombie.aicategory === "normal" ) )
            {
                continue;
            }
            want = !boss && zombie cursed_base_move_speed() === "super_sprint";
            if ( want && !istrue( zombie.cursed_no_ss ) )
            {
                zombie.cursed_no_ss = 1;
                zombie zombie_utils::function_a8ce00e0448cb6f0( "sprint", "cursed_no_ss", 100 );
            }
            else if ( !want && istrue( zombie.cursed_no_ss ) )
            {
                zombie.cursed_no_ss = 0;
                zombie zombie_utils::function_a8ce00e0448cb6f0( undefined, "cursed_no_ss" );
            }
        }
        wait 0.2;
    }
}

// Round spawns of armored types become plain zombie_base while on is true.
// Returns 0 until round spawning is initialised, so the caller retries.
function private cursed_set_armored_override( on )
{
    if ( !isdefined( level.var_a009ab14ee0d3223 ) )
    {
        return 0;
    }
    foreach ( t in [ "zombie_base_armored_light", "zombie_base_armored_heavy", "zombie_base_armored_agni" ] )
    {
        zm_round_spawning::clear_aitype_spawn_override( t );
        if ( on )
        {
            zm_round_spawning::register_aitype_spawn_override( t, "zombie_base" );
        }
    }
    return 1;
}

function private cursed_boss_fight_active()
{
    foreach ( f in level.cursed_boss_flags )
    {
        if ( utility::flag( f ) )
        {
            return 1;
        }
    }
    return 0;
}

// Winning speed of the zombie's stock stack, ignoring our own entry.
function private cursed_base_move_speed()
{
    a = self.move_speed_priority_structs;
    if ( !isarray( a ) )
    {
        return undefined;
    }
    for ( i = a.size - 1; i >= 0; i-- )
    {
        if ( isdefined( a[ i ] ) && !( a[ i ].id === "cursed_no_ss" ) )
        {
            return a[ i ].move_speed_value;
        }
    }
    return undefined;
}

// ---------------------------------------------------------------------------
// Mister Peeks Mayhem - Ray Gun / Ray Gun Mk 2 box chance reduced: a roll
// keeps them level.cursed_peeks_raygun_keep % of the time.
// "magicbox_used" runs in the same frame as setup_magicbox_weapon_array().
// On a failed keep roll, both Ray Guns get item limit 0 for this one frame,
// so the stock limit check (function_239d5db0d6aabc4c) re-rolls them from
// the normal weapon list. Limits are restored the next frame.
// ---------------------------------------------------------------------------
function private box_half_rayguns_peeks( params )
{
    if ( game_utility::getgametype() != "zm_rb_rh_mod" || !isdefined( level.a_magicbox_item_limits ) )
    {
        return;
    }
    if ( !isdefined( level.cursed_peeks_raygun_keep ) )
    {
        level.cursed_peeks_raygun_keep = 80;
    }
    if ( randomfloat( 100 ) < level.cursed_peeks_raygun_keep )
    {
        return;
    }
    // Ray Gun, Ray Gun Mk 2 (Mk 2 entry name is hashed in the dump).
    keys = [ %"itemspawnentry:zm_sat_item_weapon_pi_raygun", %"hash_613157257e008eff" ];
    saved = [];
    foreach ( i, key in keys )
    {
        if ( isdefined( level.a_magicbox_item_limits[ key ] ) )
        {
            saved[ i ] = level.a_magicbox_item_limits[ key ].itemmax;
            level.a_magicbox_item_limits[ key ].itemmax = 0;
        }
        else
        {
            level.a_magicbox_item_limits[ key ] = { #itemmax:0, #spawneditems:[] };
        }
    }
    level thread box_restore_raygun_limits( keys, saved );
}

function private box_restore_raygun_limits( keys, saved )
{
    waitframe();
    foreach ( i, key in keys )
    {
        if ( isdefined( saved[ i ] ) )
        {
            level.a_magicbox_item_limits[ key ].itemmax = saved[ i ];
        }
        else
        {
            level.a_magicbox_item_limits[ key ] = undefined;
        }
    }
}

// =====================================================================
// FIELD UPGRADES - FIXED KILL COST PER FIELD UPGRADE
// =====================================================================
// Stock (field_upgrades.gsc): cost = the bundle's pointsNeeded + 10 more
// after each use. Stock pointsNeeded: Frost Blast 45, Tesla Storm 50,
// Energy Mine 50, Healing Aura 65, Mister Peeks 45, Dark Flare 60,
// Wild Fire 50, Toxic Growth 40, Aether Shroud 70, Frenzied Guard 50.
// Here each one has its own fixed cost (ones not on the chart: stock).
function private cursed_fu_cost_table()
{
    t = [];
    t[ "super_aether_shroud" ] = 85;
    t[ "super_frenzied_guard" ] = 75;
    t[ "super_healing_aura" ] = 70;
    t[ "super_frost_blast" ] = 60;
    t[ "super_wiley_fox" ] = 60;        // Wild Fire
    t[ "super_mary_paris" ] = 50;       // Mister Peeks
    t[ "super_tesla_storm" ] = 50;
    t[ "super_toxic_growth" ] = 70;
    t[ "super_dark_flare" ] = 40;
    t[ "super_dark_flare_shadow_ball" ] = 40;   // Dark Flare augment version
    t[ "super_energy_mine" ] = 40;
    return t;
}

// Sets the cost right when a Field Upgrade is equipped (the loop also
// keeps it set) and starts the test readout.
function private cursed_fu_setup()
{
    level endon( #"game_ended" );
    if ( !isdefined( level.cursed_fu_costs ) )
    {
        level.cursed_fu_costs = cursed_fu_cost_table();
    }
    // TEST: 1 = shows Field Upgrade cost / kills left on screen. 0 = off.
    if ( !isdefined( level.cursed_fu_debug ) )
    {
        level.cursed_fu_debug = 0;
    }
    level callback::add( "equipped_super", &cursed_fu_equipped );
    level callback::add( #"player_spawned", &cursed_fu_spawned );
}

function private cursed_fu_equipped( params )
{
    if ( !isdefined( params ) || !isplayer( params.player ) )
    {
        return;
    }
    params.player cursed_fu_set_cost();
    if ( istrue( level.cursed_fu_debug ) )
    {
        params.player thread cursed_fu_debug_watch();
    }
}

function private cursed_fu_spawned( params )
{
    if ( isplayer( self ) && istrue( level.cursed_fu_debug ) )
    {
        self thread cursed_fu_debug_watch();
    }
}

// TEST ONLY (level.cursed_fu_debug = 1): prints the Field Upgrade's name,
// cost and kills left every time the charge or cost changes, all game.
// self = player.
function private cursed_fu_debug_watch()
{
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    self notify( #"cursed_fu_debug_watch" );
    self endon( #"cursed_fu_debug_watch" );
    last = "";
    last_have = undefined;
    gain = undefined;
    fu_logs = 0;
    while ( istrue( level.cursed_fu_debug ) )
    {
        if ( isalive( self ) && isdefined( self.super ) && isdefined( self.super.staticdata ) && isdefined( self.super.staticdata.ref ) && self.super.staticdata.ref != "none" && self.super.staticdata.ref != "" )
        {
            needed = self supers_mp::getsuperpointsneeded();
            have = self supers_mp::getcurrentsuperpoints();
            // Real charge the last kill gave (Speed Cola's augment should make
            // it 20% bigger than without it).
            if ( isdefined( last_have ) && have > last_have && have < needed )
            {
                gain = have - last_have;
                if ( fu_logs < 15 )
                {
                    fu_logs++;
                    cursed_fu_log( "+" + gain + " charge, Speed Cola augment " + ( isdefined( self.zombie_augment_super_bonus ) && istrue( self.zombie_augment_super_bonus[ #"speedcola_faster_field_upgrade" ] ) ) +", faster FU perk " + isdefined( self.perks[ "specialty_faster_field_upgrade" ] ) + ", cap per kill " + ( level.superpointspereventmax ?? "none" ) + " / perk cap " + ( level.var_26c61fbdbc9fc246 ?? "none" ) );
                }
            }
            last_have = have;
            bonus = isdefined( self.zombie_augment_super_bonus ) && istrue( self.zombie_augment_super_bonus[ #"speedcola_faster_field_upgrade" ] );
            left = needed - have;
            if ( left < 0 )
            {
                left = 0;
            }
            per_kill = isdefined( gain ) && gain > 0 ? gain : 1;
            kills_left = int( ceil( left / per_kill ) );
            line = "^3FU ^7" + self.super.staticdata.ref + ": cost ^2" + int( ceil( needed ) ) + "^7, charged " + ( int( have * 100 ) / 100 ) + ", last kill +" + ( int( per_kill * 100 ) / 100 ) + ( bonus ? " ^2(Speed Cola aug)^7" : "" ) + ", ^3" + kills_left + "^7 kills left";
            if ( line != last )
            {
                self iprintln( line );
                last = line;
            }
        }
        wait 0.25;
    }
}

function private cursed_fu_log( text )
{
    level.cursed_fu_log_n = ( level.cursed_fu_log_n ?? 0 ) + 1;
    n = level.cursed_fu_log_n;
    nengine_store_set( "cursedlog", "f" + ( n < 10 ? "0" : "" ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "fieldupgrade" );
}

// Stock pointsNeeded of each Field Upgrade (game data, super bundles).
function private cursed_fu_stock_cost( ref )
{
    switch ( ref )
    {
        case "super_aether_shroud": return 70;
        case "super_frenzied_guard": return 50;
        case "super_healing_aura": return 65;
        case "super_frost_blast": return 45;
        case "super_wiley_fox": return 50;
        case "super_mary_paris": return 45;
        case "super_tesla_storm": return 50;
        case "super_toxic_growth": return 40;
        case "super_dark_flare": return 60;
        case "super_dark_flare_shadow_ball": return 60;
        case "super_energy_mine": return 50;
    }
    return undefined;
}

// self = player. Sets superincreasecost so stock cost = chart cost.
function private cursed_fu_set_cost()
{
    if ( !isdefined( self ) || !isdefined( self.super ) || !isdefined( self.super.staticdata ) )
    {
        return;
    }
    ref = self.super.staticdata.ref;
    if ( !isdefined( ref ) )
    {
        return;
    }
    if ( !isdefined( level.cursed_fu_costs ) )
    {
        level.cursed_fu_costs = cursed_fu_cost_table();
    }
    cost = level.cursed_fu_costs[ ref ];
    if ( !isdefined( cost ) )
    {
        return;   // v10.0: not on the chart: stock
    }
    // v10.0: the cost is now read from the chart directly. Stock
    // field_upgrades.gsc only sets its cost function on the Field Upgrade the
    // player has at spawn; one given later used the bare bundle pointsNeeded
    // (superincreasecost was ignored). The function is set on every check,
    // so the stock one put back at each spawn is replaced again.
    if ( !( self.super.staticdata.getpointsneededfunc === &cursed_fu_points_needed ) )
    {
        self.super.staticdata.getpointsneededfunc = &cursed_fu_points_needed;
    }
    // Backup for the stock cost function (bundle pointsNeeded +
    // superincreasecost): v10.0 reads pointsNeeded from the game's own
    // bundle, the same way field_upgrades.gsc does (the hard-coded table was
    // a guess; a wrong guess shifted the cost).
    base = cursed_fu_bundle_cost( ref );
    if ( !isdefined( base ) )
    {
        base = cursed_fu_stock_cost( ref );
    }
    if ( !isdefined( base ) )
    {
        return;
    }
    inc = self.superincreasecost ?? 0;
    want = cost - base;
    if ( inc != want )
    {
        self.superincreasecost = want;
    }
}

// v10.0: the game's pointsNeeded for a Field Upgrade (same lookup as
// field_upgrades::get_field_upgrade_points_needed, no #using needed).
function private cursed_fu_bundle_cost( ref )
{
    if ( !isdefined( level.var_b72c376264827891 ) )
    {
        supers_mp::setupsuperrefs();
    }
    if ( !isdefined( level.var_b72c376264827891 ) || !isdefined( level.var_b72c376264827891[ ref ] ) )
    {
        return undefined;
    }
    return getscriptbundlefieldvalue( level.var_b72c376264827891[ ref ], "pointsNeeded" );
}

// v10.0: cost function for chart Field Upgrades (supers_mp::getsuperpointsneeded
// calls it with self = player). TEDD tasks still win while they set a cost.
function private cursed_fu_points_needed( superinfo )
{
    if ( isnumber( level.var_750a1cea39c9abc8 ) )
    {
        return level.var_750a1cea39c9abc8;
    }
    ref = isdefined( superinfo ) && isdefined( superinfo.staticdata ) ? superinfo.staticdata.ref : undefined;
    if ( isdefined( ref ) && isdefined( level.cursed_fu_costs ) && isdefined( level.cursed_fu_costs[ ref ] ) )
    {
        return level.cursed_fu_costs[ ref ];
    }
    // not on the chart: stock (bundle pointsNeeded + increase)
    base = isdefined( ref ) ? cursed_fu_bundle_cost( ref ) : undefined;
    return ( base ?? 1 ) + ( self.superincreasecost ?? 0 );
}

// =====================================================================
// FIRE SALE - EXTRA BOXES USABLE RIGHT AWAY
// =====================================================================
// Stock magicbox::firesale_start() shows every other box with
// show_magicbox(), which plays the "arriving" animation and only enables
// the box's interact 5 s later (utility::delaythread( 5, &enable_interact )).
// Here the box is made usable as soon as the Fire Sale starts.
// v10.0: two ways, so it works on every Fire Sale, not just the first:
//  - the game's own "on_magicbox_shown" callback (end of show_magicbox):
//    during a Fire Sale the box is shown instantly (show_magicbox( 1 ),
//    what stock does for a moving box) and its interact enabled;
//  - a 0.1 s check for the whole Fire Sale as a backup.
// TEST: level.cursed_firesale_debug = 1 prints, on each Fire Sale, that the
// watcher runs and each shown box's state 1 s in (set 0 when it works).
function private firesale_instant_boxes()
{
    level endon( #"game_ended" );
    if ( !isdefined( level.cursed_firesale_debug ) )
    {
        level.cursed_firesale_debug = 0;
    }
    level callback::add( #"on_magicbox_shown", &firesale_box_shown );
    level.cursed_firesale_n = 0;
    while ( supported_mode() )
    {
        utility::flag_wait( "powerup_fire_sale_active" );
        level.cursed_firesale_n++;
        firesale_debug( "Fire Sale #" + level.cursed_firesale_n + ": watcher running" );
        start = gettime();
        reported = 0;
        while ( utility::flag( "powerup_fire_sale_active" ) )
        {
            if ( isdefined( level.a_s_magicboxes ) )
            {
                foreach ( s in level.a_s_magicboxes )
                {
                    s firesale_box_ready();
                }
            }
            if ( !reported && gettime() - start >= 1000 )
            {
                reported = 1;
                firesale_report();
            }
            wait 0.1;
        }
    }
}

// self = s_magicbox (callback from show_magicbox).
function private firesale_box_shown( params )
{
    if ( !supported_mode() || !utility::flag( "powerup_fire_sale_active" ) )
    {
        return;
    }
    self thread firesale_box_shown_next();
}

function private firesale_box_shown_next()
{
    waitframe();   // show_magicbox has finished
    self firesale_box_ready();
}

// self = s_magicbox. Shown box, idle (not open / spinning): instant + usable.
function private firesale_box_ready()
{
    if ( !isdefined( self ) || !istrue( self.b_magicbox_enabled ) || !isdefined( self.mdl_magicbox ) || !isdefined( self.mdl_magicbox.interact ) )
    {
        return;
    }
    if ( istrue( self.mdl_magicbox.interact.b_opened_magicbox ) )
    {
        return;
    }
    if ( self.mdl_magicbox getscriptablepartstate( "base" ) == "arriving" )
    {
        self magicbox::show_magicbox( 1 );
    }
    self.mdl_magicbox.interact magicbox::enable_interact();
}

function private firesale_report()
{
    if ( !istrue( level.cursed_firesale_debug ) || !isdefined( level.a_s_magicboxes ) )
    {
        return;
    }
    i = 0;
    foreach ( s in level.a_s_magicboxes )
    {
        i++;
        if ( !isdefined( s ) || !isdefined( s.mdl_magicbox ) || !istrue( s.b_magicbox_enabled ) )
        {
            continue;
        }
        it = s.mdl_magicbox.interact;
        text = "box " + i + ( istrue( s.b_current_magicbox ) ? " (current)" : "" ) + ": " + s.mdl_magicbox getscriptablepartstate( "base" );
        text += " open " + ( isdefined( it ) && istrue( it.b_opened_magicbox ) ? 1 : 0 );
        text += " spin " + ( s utility::ent_flag( "magicbox_weapon_roulette_active" ) ? 1 : 0 );
        text += " off " + ( istrue( s.b_magicbox_temp_disabled ) ? 1 : 0 );
        text += " interact " + ( isdefined( it ) ? 1 : 0 );
        firesale_debug( text );
    }
}

function private firesale_debug( text )
{
    if ( !istrue( level.cursed_firesale_debug ) || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^3[Fire Sale] ^7" + text );
        }
    }
}

// =====================================================================
// v10.0 BOX WEAPONS - EQUAL SHARE, NO WALL-BUY WEAPONS (per-map list)
// =====================================================================
// Stock picks a class first (main list weights: pistol 10, shotgun 10,
// SMG 20, AR 20, marksman 12, sniper 8, LMG 10, special 10), then a weapon
// in that class (all equal), so one weapon's chance depends on its class
// size. Here every box weapon gets the same share, like classic zombies:
// right before each box roll (callback "magicbox_used") each weapon is kept
// with a chance that cancels its class weight (smallest per-weapon share /
// its own share); the others get box item limit 0 for that roll, and stock
// setup_magicbox_weapon_array() re-rolls them (function_239d5db0d6aabc4c,
// up to 10 times). Wall-buy weapons of this map are also kept only on
// level.cursed_box_wall_chance % of rolls (0 = removed).
// Wonder rolls (Ray Gun, Ray Gun Mk 2, map Wonder Weapon) are a separate
// slice and are not touched. Maps not listed below (Survival maps, ...)
// still get the equal share, just with no wall-buys removed.
//
// Codenames (in-game name):
//  AR  condor Peacekeeper Mk1, eagle MXR-17, falcon X9 Maverick,
//      hawk M15 MOD 0, kite AK-27, vulture DS20 Mirage
//  DMR kara M34 Novaline, oman Warden 308, scotia M8A1
//  LMG hades MK.78, zeus XM325
//  PI  atlas CODA 9, orion Velox 5.7, timir Jager 45
//  SH  akita Akita, corso M10 Breacher, husky Echo 12
//  SMG cobra MPC-25, komodo Razor 9mm, orca Ryden 45K, otter RK-9,
//      puma Carbon 57, zebra Dravec 45
//  SN  baltic XR-3 Ion, caspian Shadow SK, drake VS Recon
function private box_wall_list()
{
    switch ( level.mapname )
    {
        case "zm_sat_firefly":   // Ashes of the Damned (19)
            return [ "pi_atlas", "dm_oman", "sh_husky", "sm_orca", "ar_condor", "lm_hades", "sh_corso", "sm_zebra", "dm_scotia", "sh_akita", "dm_kara", "ar_falcon", "sn_drake", "ar_kite", "sn_caspian", "lm_zeus", "ar_hawk", "ar_vulture", "sn_baltic" ];
        case "zm_sat_ruby":      // Astra Malorum (7)
            return [ "pi_timir", "dm_kara", "sn_caspian", "sm_puma", "sh_akita", "ar_falcon", "lm_zeus" ];
        case "zm_sat_mantis":    // Paradox Junction (12: 6 past + 6 future)
            return [ "pi_atlas", "sh_husky", "sm_zebra", "sm_puma", "sn_baltic", "lm_hades", "pi_orion", "sh_corso", "sm_komodo", "dm_scotia", "sn_drake", "ar_eagle" ];
        case "zm_sat_locust":    // Totenreich (14 + 3 secret)
            return [ "pi_atlas", "sh_husky", "sm_otter", "ar_falcon", "ar_eagle", "sn_drake", "ar_vulture", "dm_oman", "sm_cobra", "sh_corso", "ar_condor", "dm_scotia", "sn_caspian", "lm_zeus", "sm_zebra", "ar_kite", "dm_kara" ];
        case "zm_sat_hornet":    // Kowakujo (12)
            return [ "pi_timir", "sh_husky", "sm_cobra", "dm_oman", "sh_corso", "sm_orca", "dm_kara", "ar_condor", "ar_hawk", "lm_hades", "lm_zeus", "sn_baltic" ];
        case "zm_sat_scarab":    // Rex Infernus (19)
            return [ "dm_oman", "pi_atlas", "sm_orca", "lm_hades", "sh_husky", "ar_condor", "sn_drake", "sh_corso", "ar_falcon", "sm_zebra", "ar_kite", "dm_kara", "dm_scotia", "sh_akita", "sn_caspian", "ar_vulture", "ar_hawk", "lm_zeus", "sn_baltic" ];
    }
    return [];   // other maps: no wall-buys removed
}

// The box's normal weapon list: class weight + the class's weapons
// (scriptbundle itemspawnlist zm_sat_items_magicbox_weapon_*_list; inside a
// class every weapon has the same weight).
function private box_pool_classes()
{
    return [
        { #w:10, #names:[ "pi_atlas", "pi_orion", "pi_timir", "pi_alcor" ] },
        { #w:10, #names:[ "sh_akita", "sh_corso", "sh_husky", "sh_shepherd" ] },
        { #w:20, #names:[ "sm_cobra", "sm_komodo", "sm_orca", "sm_otter", "sm_puma", "sm_zebra", "sm_hyena", "sm_bengal", "sm_gecko", "sm_bear", "sm_marmot", "sm_serval" ] },
        { #w:20, #names:[ "ar_condor", "ar_eagle", "ar_falcon", "ar_hawk", "ar_kite", "ar_vulture", "ar_macaw", "ar_egret", "ar_heron", "ar_finch", "ar_kiwi", "ar_albatross", "ar_wren" ] },
        { #w:12, #names:[ "dm_kara", "dm_oman", "dm_scotia", "dm_solomon", "dm_samar" ] },
        { #w:8, #names:[ "sn_baltic", "sn_caspian", "sn_drake", "sn_aden", "sn_coral" ] },
        { #w:10, #names:[ "lm_hades", "lm_zeus", "lm_typhon", "lm_hildr" ] },
        { #w:10, #names:[ "me_shockbaton", "me_knife", "la_polis", "la_fang", "sl_crossbow", "sl_nembus", "sl_sargas", "sl_atria" ] }
    ];
}

function private box_no_wall_weapons()
{
    level endon( #"game_ended" );
    if ( !supported_mode() || !istrue( level.cursed_box_no_wall_weapons ) )
    {
        return;
    }
    utility::flag_wait( "magicbox_ready" );
    walls = box_wall_list();
    level.cursed_box_wall_names = walls;
    level.cursed_box_wall_saved = [];   // key -> stock limit (-1 = none)
    level.cursed_box_accept = [];       // weapon -> chance it is kept on a roll
    classes = box_pool_classes();

    // Smallest per-weapon share among the weapons that stay in the box.
    pmin = undefined;
    foreach ( c in classes )
    {
        p = c.w * 1.0 / c.names.size;
        foreach ( n in c.names )
        {
            if ( !arraycontains( walls, n ) && ( !isdefined( pmin ) || p < pmin ) )
            {
                pmin = p;
            }
        }
    }
    kept = 0;
    foreach ( c in classes )
    {
        p = c.w * 1.0 / c.names.size;
        foreach ( n in c.names )
        {
            a = 1.0;
            if ( istrue( level.cursed_box_equal ) && isdefined( pmin ) )
            {
                a = pmin / p;
            }
            if ( arraycontains( walls, n ) )
            {
                a = a * level.cursed_box_wall_chance / 100.0;
            }
            else
            {
                kept++;
            }
            level.cursed_box_accept[ n ] = a;
        }
    }
    // Weapons in the game but not in the box lists (only those with a green
    // box item, and not a wall-buy on this map).
    extras = [];
    if ( istrue( level.cursed_box_extras ) )
    {
        foreach ( n in box_extra_names() )
        {
            base = getscriptbundle( hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n ) );
            green = getscriptbundle( hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n + "_green" ) );
            if ( arraycontains( walls, n ) || !isdefined( base ) || !isdefined( green ) )
            {
                box_debug( "extra skipped: " + n + ( arraycontains( walls, n ) ? " (wall-buy)" : " (no box item)" ) );
                continue;
            }
            extras[ extras.size ] = n;
            box_debug( "extra added: " + n );
        }
    }
    level.cursed_box_extra_list = extras;
    level.cursed_box_n7 = kept + extras.size;
    level callback::add( "magicbox_used", &box_wall_roll );
    level callback::add( "magicbox_item_revealed", &box_recent_add );
    level thread box_bo6_setup();

    wait 5;   // let the readout show after the load messages
    text = "Box (" + level.mapname + "): " + ( istrue( level.cursed_box_equal ) ? "equal share" : "stock share" ) + ", " + kept + " weapons, " + walls.size + " wall-buys at " + level.cursed_box_wall_chance + "%";
    list = "";
    foreach ( n in walls )
    {
        list += " " + n;
    }
    if ( istrue( level.cursed_firesale_debug ) )
    {
        firesale_debug( text );
        firesale_debug( "Walls:" + list );
    }
}

// Right before each box roll: each weapon is kept with its chance
// (level.cursed_box_accept), otherwise blocked (limit 0) for this roll.
// Kept weapons get their stock limit back.
function private box_wall_roll( params )
{
    if ( !supported_mode() || !isdefined( level.cursed_box_accept ) || !isdefined( level.a_magicbox_item_limits ) )
    {
        return;
    }
    foreach ( n, a in level.cursed_box_accept )
    {
        box_limit_roll( hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n ), a );
    }
    if ( isdefined( level.cursed_box_accept6 ) )
    {
        foreach ( key, a in level.cursed_box_accept6 )
        {
            box_limit_roll( key, a );
        }
    }
    if ( isdefined( params ) )
    {
        box_block_held( params.player );
        box_roll_extra( params );
    }
}

// ---------- BOX: NO DUPLICATES + EXTRA WEAPONS ----------
// Stock setup_magicbox_weapon_array() re-rolls (up to 10 times) any item
// whose box limit is reached (function_239d5db0d6aabc4c), no matter which
// list it came from. Right before the roll, every box item the player is
// holding gets limit 0 here, so it is always re-rolled. box_limit_roll()
// puts the stock limit back on the next roll.
// Weapons missing from the box lists are forced in through
// s_magicbox.forced_magicbox_weapon ("itemspawnentry:" + name): the roll
// then adds the rarity ("_green", the box is locked green) like any
// regular weapon. Chance = extras / all box weapons, so each extra has the
// same share as any other weapon (equal share).
function private box_extra_names()
{
    return [ "me_ballisticknife", "ar_emu", "dm_tasman", "sh_terrier", "sl_carina", "sm_civet", "sm_mammoth", "sm_stoat" ];
}

function private box_held_ids( player )
{
    ids = [];
    if ( !isplayer( player ) )
    {
        return ids;
    }
    foreach ( w in player getweaponslistprimaries() )
    {
        if ( !isdefined( w ) )
        {
            continue;
        }
        ids[ ids.size ] = w.basename;
        ids[ ids.size ] = weapon::getweaponrootname( w );
    }
    return ids;
}

// Base weapon / root / ref of a box item, cached.
function private box_item_ids( key )
{
    if ( !isdefined( level.cursed_box_item_ids ) )
    {
        level.cursed_box_item_ids = [];
    }
    ids = level.cursed_box_item_ids[ key ];
    if ( isdefined( ids ) )
    {
        return ids;
    }
    ids = [];
    s = getscriptbundle( key );
    if ( isdefined( s ) )
    {
        if ( isdefined( s.baseweapon ) )
        {
            ids[ ids.size ] = s.baseweapon;
            if ( isstring( s.baseweapon ) )
            {
                ids[ ids.size ] = weapon::getweaponrootname( s.baseweapon );
            }
        }
        if ( isdefined( s.ref ) )
        {
            ids[ ids.size ] = s.ref;
        }
    }
    level.cursed_box_item_ids[ key ] = ids;
    return ids;
}

function private box_item_held( key, held )
{
    foreach ( id in box_item_ids( key ) )
    {
        foreach ( h in held )
        {
            if ( id === h )
            {
                return true;
            }
        }
    }
    return false;
}

function private box_block_held( player )
{
    if ( !istrue( level.cursed_box_no_dupes ) || !isdefined( level.a_magicbox_item_limits ) )
    {
        return;
    }
    held = box_held_ids( player );
    recent = box_recent_ids( player );
    if ( !held.size && !recent.size )
    {
        return;
    }
    keys = [];
    foreach ( n, a in level.cursed_box_accept )
    {
        keys[ keys.size ] = hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n );
    }
    if ( isdefined( level.cursed_box_accept6 ) )
    {
        foreach ( key, a in level.cursed_box_accept6 )
        {
            keys[ keys.size ] = key;
        }
    }
    blocked = 0;
    recent_blocked = 0;
    foreach ( key in keys )
    {
        if ( !box_item_held( key, held ) )
        {
            if ( !box_item_held( key, recent ) )
            {
                continue;
            }
            recent_blocked++;
        }
        if ( !isdefined( level.a_magicbox_item_limits[ key ] ) )
        {
            level.a_magicbox_item_limits[ key ] = { #itemmax:0, #spawneditems:[] };
        }
        level.a_magicbox_item_limits[ key ].itemmax = 0;
        blocked++;
    }
    box_debug( player.name + ": " + blocked + " weapon(s) blocked for this roll (" + recent_blocked + " recent)" );
}

function private box_roll_extra( params )
{
    list = level.cursed_box_extra_list;
    box = params.s_magicbox;
    if ( !isdefined( list ) || !list.size || !isdefined( box ) )
    {
        return;
    }
    if ( level.zm_bo6_box_mode === 2 )
    {
        return;   // Kronos box set to BO6 weapons only
    }
    // Another script already forces this roll (Maneki-neko, quest, ...).
    if ( isdefined( box.forced_magicbox_weapon ) || isdefined( level.forced_magicbox_weapon ) || isdefined( box.var_aef038a20b4915b3 ) || isdefined( level.var_aef038a20b4915b3 ) || isdefined( box.var_1eb327601c5d083f ) || isdefined( level.var_1eb327601c5d083f ) || isdefined( box.forced_magicbox_misc_item ) || isdefined( level.forced_magicbox_misc_item ) || isdefined( box.var_3c704de0975a27cf ) || isdefined( level.var_3c704de0975a27cf ) || isdefined( box.forced_magicbox_equipment ) || isdefined( level.forced_magicbox_equipment ) )
    {
        return;
    }
    total = level.cursed_box_n7 ?? 0;
    if ( level.zm_bo6_box_mode === 0 )
    {
        total += level.cursed_box_n6 ?? 0;
    }
    if ( total <= 0 || randomfloat( total ) >= list.size )
    {
        return;
    }
    n = list[ randomint( list.size ) ];
    if ( istrue( level.cursed_box_no_dupes ) && box_item_held( hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n ), box_held_ids( params.player ) ) )
    {
        box_debug( "extra " + n + " skipped (held)" );
        return;
    }
    if ( box_item_held( hashcat( %"itemspawnentry:", "zm_sat_item_weapon_" + n ), box_recent_ids( params.player ) ) )
    {
        box_debug( "extra " + n + " skipped (recent)" );
        return;
    }
    box.forced_magicbox_weapon = "zm_sat_item_weapon_" + n;
    box thread box_clear_forced_extra();
    box_debug( "extra rolled: " + n );
}

// ---------- BOX: RECENT GUNS ----------
// "magicbox_item_revealed" (mp/magicbox.gsc, self = the player who used the
// box, params.itembundle = the rolled item) runs once per buy. The ids of
// that item (base weapon, root, ref - same as box_item_ids) go to the front
// of the player's history; only the last block + reduce buys are kept.
function private box_recent_add( params )
{
    if ( !isplayer( self ) || !isdefined( params ) || !isdefined( params.itembundle ) )
    {
        return;
    }
    s = params.itembundle;
    ids = [];
    if ( isdefined( s.baseweapon ) )
    {
        ids[ ids.size ] = s.baseweapon;
        if ( isstring( s.baseweapon ) )
        {
            ids[ ids.size ] = weapon::getweaponrootname( s.baseweapon );
        }
    }
    if ( isdefined( s.ref ) )
    {
        ids[ ids.size ] = s.ref;
    }
    keep = ( level.cursed_box_recent_block ?? 0 ) + ( level.cursed_box_recent_reduce ?? 0 );
    hist = [ ids ];
    if ( isdefined( self.cursed_box_recent ) )
    {
        foreach ( h in self.cursed_box_recent )
        {
            if ( hist.size >= keep )
            {
                break;
            }
            hist[ hist.size ] = h;
        }
    }
    self.cursed_box_recent = hist;
    box_debug( self.name + ": box gave " + ( isdefined( s.ref ) ? "" + s.ref : "?" ) + " (history " + hist.size + ")" );
}

// Ids to block for this roll: the last cursed_box_recent_block buys always,
// the cursed_box_recent_reduce buys before them each with
// cursed_box_recent_cut % (rolled once per buy, per roll).
function private box_recent_ids( player )
{
    ids = [];
    if ( !isplayer( player ) || !isdefined( player.cursed_box_recent ) )
    {
        return ids;
    }
    block = level.cursed_box_recent_block ?? 0;
    reduce = level.cursed_box_recent_reduce ?? 0;
    foreach ( i, h in player.cursed_box_recent )
    {
        if ( i >= block + reduce )
        {
            break;
        }
        if ( i >= block && randomfloat( 100 ) >= ( level.cursed_box_recent_cut ?? 0 ) )
        {
            continue;
        }
        foreach ( id in h )
        {
            ids[ ids.size ] = id;
        }
    }
    return ids;
}

function private box_clear_forced_extra()
{
    waitframe();
    if ( isdefined( self ) )
    {
        self.forced_magicbox_weapon = undefined;
    }
}

function private box_debug( text )
{
    if ( !istrue( level.cursed_box_debug ) )
    {
        return;
    }
    level.cursed_box_log_n = ( level.cursed_box_log_n ?? 0 ) + 1;
    n = level.cursed_box_log_n;
    nengine_store_set( "cursedlog", "b" + ( n < 10 ? "00" : ( n < 100 ? "0" : "" ) ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "box" );
}

// One box item for this roll: kept with chance a (stock limit back),
// otherwise box limit 0 so the roll picks again.
function private box_limit_roll( key, a )
{
    {
        if ( !isdefined( level.cursed_box_wall_saved[ key ] ) )
        {
            if ( isdefined( level.a_magicbox_item_limits[ key ] ) )
            {
                level.cursed_box_wall_saved[ key ] = level.a_magicbox_item_limits[ key ].itemmax;
            }
            else
            {
                level.cursed_box_wall_saved[ key ] = -1;
            }
        }
        saved = level.cursed_box_wall_saved[ key ];
        if ( a < 1 && randomfloat( 1 ) >= a )
        {
            if ( !isdefined( level.a_magicbox_item_limits[ key ] ) )
            {
                level.a_magicbox_item_limits[ key ] = { #itemmax:0, #spawneditems:[] };
            }
            level.a_magicbox_item_limits[ key ].itemmax = 0;
        }
        else if ( saved < 0 )
        {
            level.a_magicbox_item_limits[ key ] = undefined;
        }
        else if ( isdefined( level.a_magicbox_item_limits[ key ] ) )
        {
            level.a_magicbox_item_limits[ key ].itemmax = saved;
        }
    }
}

// Kronos box option (custom_scripts/zm_bo6_box.gsc, dvar zm_box_weapons:
// 0 = both, 1 = BO7 only, 2 = BO6 only). Kronos swaps the regular box list
// (level.var_54989577c4e434aa) to the BO6 list (level.zm_bo6_box_bo6) for a
// roll. Here:
//  - the BO6 list gets the same equal share per weapon as the BO7 list
//    (read from its scriptbundles: class weight x weapon weight);
//  - in "both" mode the list is picked by weapon count (BO6 weapons vs BO7
//    weapons left after wall-buys are removed) instead of Kronos's 50/50, so
//    every weapon of both games has the same chance.
// Without the Kronos box script nothing here runs.
function private box_bo6_setup()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 40 && !isdefined( level.zm_bo6_box_bo6 ); i++ )
    {
        wait 0.5;
    }
    if ( !isdefined( level.zm_bo6_box_bo6 ) || !isdefined( level.zm_bo6_box_bo7 ) )
    {
        return;
    }
    top = getscriptbundle( level.zm_bo6_box_bo6 );
    if ( !isdefined( top ) || !isdefined( top.itemlistentries ) )
    {
        return;
    }
    share = [];   // item key -> chance of that item on a stock roll
    foreach ( c in top.itemlistentries )
    {
        if ( !isdefined( c.itemspawnlist ) || !isdefined( c.weight ) || c.weight <= 0 )
        {
            continue;
        }
        sub = getscriptbundle( hashcat( %"itemspawnlist:", c.itemspawnlist ) );
        if ( !isdefined( sub ) || !isdefined( sub.itementries ) )
        {
            continue;
        }
        total = 0;
        foreach ( e in sub.itementries )
        {
            if ( isdefined( e.itemspawnentry ) && isdefined( e.weight ) && e.weight > 0 )
            {
                total += e.weight;
            }
        }
        if ( total <= 0 )
        {
            continue;
        }
        foreach ( e in sub.itementries )
        {
            if ( isdefined( e.itemspawnentry ) && isdefined( e.weight ) && e.weight > 0 )
            {
                p = c.weight * e.weight * 1.0 / total;
                share[ e.itemspawnentry ] = ( isdefined( share[ e.itemspawnentry ] ) ? share[ e.itemspawnentry ] : 0 ) + p;
            }
        }
    }
    if ( !share.size )
    {
        return;
    }
    pmin = undefined;
    foreach ( p in share )
    {
        if ( !isdefined( pmin ) || p < pmin )
        {
            pmin = p;
        }
    }
    accept = [];
    foreach ( key, p in share )
    {
        accept[ key ] = istrue( level.cursed_box_equal ) ? pmin / p : 1.0;
    }
    level.cursed_box_n6 = share.size;
    level.cursed_box_accept6 = accept;

    // Kronos adds its list hook in the same frame it sets zm_bo6_box_bo6, so
    // this one runs after it and has the last word on the list.
    if ( !isdefined( level.var_cb8cece2b97f9dc ) )
    {
        level.var_cb8cece2b97f9dc = [];
    }
    level.var_cb8cece2b97f9dc[ level.var_cb8cece2b97f9dc.size ] = &box_both_pick;
}

// Box list hook (magicbox get_override_itemspawnlist), after Kronos's: in
// "both" mode, BO6 list with chance BO6 weapons / all weapons. Kronos puts
// the BO7 list back the next frame. Returns undefined, so the box still picks
// its slice (regular / wonder / misc ...) as stock.
function private box_both_pick( player, str_override_rarity, respin )
{
    if ( !supported_mode() || !( level.zm_bo6_box_mode === 0 ) )
    {
        return undefined;
    }
    n6 = level.cursed_box_n6 ?? 0;
    n7 = level.cursed_box_n7 ?? 0;
    if ( n6 <= 0 || n7 <= 0 )
    {
        return undefined;
    }
    if ( randomfloat( n6 + n7 ) < n6 )
    {
        level.var_54989577c4e434aa = level.zm_bo6_box_bo6;
    }
    else
    {
        level.var_54989577c4e434aa = level.zm_bo6_box_bo7;
    }
    return undefined;
}


// =====================================================================
// v10.0 ROUND TRANSITION SYNC (level.cursed_round_sync)
// =====================================================================
// Verified in mp/zm/systems/zm_round_logic.gsc (zm_round_loop, state 2):
// when the last zombie dies the round logic runs level.round_wait_func
// (stock round_wait_func = wait 3) BEFORE "on_round_end", where zm_music
// plays the round-end music and the round-end effects start. Then it waits
// the delay between rounds (delaybetweenrounds, override_zombie_round_delay,
// bgb_override_zombie_round_delay) before the next round.
// Here the 3 s wait is skipped, so the music and effects start on the last
// kill, and the same 3 s is added to the delay between rounds through
// bgb_override_zombie_round_delay (not used anywhere in the dump), which
// works out the stock delay first. The total transition length is the same.
function private round_sync_install()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 1200 && ( !isdefined( level.var_6781718da4f78d1c ) || !isdefined( level.round_wait_func ) ); i++ )
    {
        waitframe();
    }
    if ( !isdefined( level.var_6781718da4f78d1c ) || !isdefined( level.round_wait_func ) || istrue( level.cursed_round_sync_hooked ) )
    {
        return;
    }
    level.cursed_round_sync_hooked = 1;
    level.cursed_orig_round_wait = level.round_wait_func;
    level.round_wait_func = &round_sync_wait;
    level.cursed_orig_bgb_round_delay = level.bgb_override_zombie_round_delay;
    level.bgb_override_zombie_round_delay = &round_sync_delay;
}

function private round_sync_wait( params )
{
    if ( !istrue( level.cursed_round_sync ) )
    {
        [[ level.cursed_orig_round_wait ]]( params );
        return;
    }
    level.cursed_round_sync_owed = 1;
}

function private round_sync_delay()
{
    n_delay = 6;
    if ( isdefined( level.var_6781718da4f78d1c.delaybetweenrounds ) )
    {
        n_delay = [[ level.var_6781718da4f78d1c.delaybetweenrounds ]]();
    }
    if ( isdefined( level.override_zombie_round_delay ) )
    {
        n_delay = [[ level.override_zombie_round_delay ]]();
    }
    if ( isdefined( level.cursed_orig_bgb_round_delay ) )
    {
        n_bgb = [[ level.cursed_orig_bgb_round_delay ]]();
        if ( isdefined( n_bgb ) )
        {
            n_delay = n_bgb;
        }
    }
    if ( istrue( level.cursed_round_sync_owed ) )
    {
        level.cursed_round_sync_owed = 0;
        n_delay += level.cursed_round_sync_time;
    }
    return n_delay;
}

// =====================================================================
// v10.0 MISTER PEEKS HEADPHONES CAN BE USED AGAIN (level.cursed_headphones_rounds)
// =====================================================================
// Verified in mp/zm/systems/zm_ee_headphones.gsc: three scriptables
// (targetname "ee_headphones", type "zm_t10_ee_headphones"). The stock
// used-callback sets scriptable.b_used = 1 and notifies "headphones_used";
// the quest sets part "body" to "activated_<n>" after each one and, after
// the third, plays musicbank event "headphone_song" 2 s later. It never
// resets. Here, once all three are used, they are reset to "useable"
// level.cursed_headphones_rounds rounds later; using all three again plays
// the song again (and so on, every time).
function private headphones_retoggle()
{
    level endon( #"game_ended" );
    if ( !isdefined( level.cursed_headphones_rounds ) || level.cursed_headphones_rounds < 1 )
    {
        return;
    }
    utility::flag_wait( "scriptables_ready" );
    // The headphones are not always there at "scriptables_ready" (Scarab
    // returned none): keep looking. The stock quest's own references
    // (level.ee_headphones_quest.headphone_1/2/3) are used first.
    a_headphones = undefined;
    tries = 0;
    while ( !isdefined( a_headphones ) )
    {
        a_headphones = headphones_find();
        if ( !isdefined( a_headphones ) )
        {
            tries++;
            if ( tries == 1 || tries % 30 == 0 )
            {
                hp_debug( "headphones not found yet (try " + tries + "), quest " + isdefined( level.ee_headphones_quest ) + ", map " + level.mapname );
            }
            wait 2;
        }
    }
    hp_debug( "headphones found: " + a_headphones.size + " (after " + tries + " retries), map " + level.mapname );
    last_state = "";
    while ( true )
    {
        // Wait until all three were used (stock quest or the last reset).
        while ( !headphones_all_used( a_headphones ) )
        {
            st = headphones_state( a_headphones );
            if ( st != last_state )
            {
                last_state = st;
                hp_debug( "round " + ( level.round_number ?? 0 ) + " " + st );
            }
            wait 1;
        }
        used_round = level.round_number ?? 0;
        hp_debug( "all three used in round " + used_round + ", usable again in round " + ( used_round + level.cursed_headphones_rounds ) );
        while ( ( level.round_number ?? 0 ) < used_round + level.cursed_headphones_rounds )
        {
            wait 1;
        }
        foreach ( hp in a_headphones )
        {
            hp.b_used = 0;
            hp setscriptablepartstate( "body", "useable" );
        }
        hp_debug( "round " + ( level.round_number ?? 0 ) + ": reset to useable, now " + headphones_state( a_headphones ) );
        // Same as the stock quest: each use lights up the next number, the
        // third plays the song.
        count = 0;
        while ( count < 3 )
        {
            wait 0.1;
            foreach ( hp in a_headphones )
            {
                if ( istrue( hp.b_used ) && !istrue( hp.cursed_hp_lit ) )
                {
                    hp.cursed_hp_lit = 1;
                    count++;
                    hp setscriptablepartstate( "body", "activated_" + count );
                    hp_debug( "headphones used again (" + count + "/3)" );
                }
            }
        }
        foreach ( hp in a_headphones )
        {
            hp.cursed_hp_lit = 0;
        }
        wait 2;
        level musicbank_utility::setmusicbankevent( level.players, #"headphone_song" );
        hp_debug( "song played again" );
        last_state = "";
    }
}

function private headphones_state( a_headphones )
{
    st = "";
    foreach ( hp in a_headphones )
    {
        st += "[" + ( hp.script_noteworthy ?? "?" ) + " used " + istrue( hp.b_used ) + " useable " + istrue( hp utility::scriptable_getpartstate( "body", "useable" ) ) + "] ";
    }
    return st;
}

function private hp_debug( text )
{
    if ( !istrue( level.cursed_hp_debug ) )
    {
        return;
    }
    level.cursed_hp_log_n = ( level.cursed_hp_log_n ?? 0 ) + 1;
    n = level.cursed_hp_log_n;
    nengine_store_set( "cursedlog", ( n < 10 ? "00" : ( n < 100 ? "0" : "" ) ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "headphones" );
}

function private headphones_find()
{
    q = level.ee_headphones_quest;
    if ( isdefined( q ) && isdefined( q.headphone_1 ) && isdefined( q.headphone_2 ) && isdefined( q.headphone_3 ) )
    {
        return [ q.headphone_1, q.headphone_2, q.headphone_3 ];
    }
    a = getentitylessscriptablearray( "ee_headphones", #targetname );
    if ( isdefined( a ) && a.size >= 3 )
    {
        return a;
    }
    return undefined;
}

function private headphones_all_used( a_headphones )
{
    foreach ( hp in a_headphones )
    {
        if ( !istrue( hp.b_used ) )
        {
            return 0;
        }
    }
    return 1;
}


// =====================================================================
// v10.0 GOBBLEGUM MACHINE - BO3 PRICES (level.cursed_bgb_prices)
// =====================================================================
// Verified in the BO7 dump:
//  - script_4478f81b31480314 (bgb_machine): on_use_bgb_machine() refuses
//    when player.var_71280c614e54bce2 (uses) >= level.var_acc09d0960bca0cc
//    (max uses, from the mode's GobbleGum bundle), then calls shared func
//    bgb_machine / hash_aafc637a8f249873 (self = the machine's interact).
//  - script_3fd1ccf8cac96cfa (bgb_machine_zm) registers that function: it
//    charges the price (1st free, then a bundle cost that grows every 10
//    rounds, x a multiplier for the 3rd), starts bgb_machine::cooldown_timer()
//    (which sets the uses back to 0 after 10 s) and counts the use.
//  - script_aa3bac81ad4fc8e (bgb) bgb_player_monitor() sets the uses back to
//    0 at every round end.
// Here the same function is replaced by a copy that charges
// level.cursed_bgb_prices[ uses ] (0 / 1500 / 4500) and does not start the
// 10 s cooldown, so after the 3rd gum the machine waits for the next round
// (round-end reset above). Max uses = the number of prices.
function private bgb_bo3_install()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 600; i++ )
    {
        if ( utility::issharedfuncdefined( #"bgb_machine", #"hash_aafc637a8f249873" ) && isdefined( level.var_acc09d0960bca0cc ) )
        {
            break;
        }
        wait 0.5;
    }
    if ( !utility::issharedfuncdefined( #"bgb_machine", #"hash_aafc637a8f249873" ) || !isdefined( level.var_acc09d0960bca0cc ) )
    {
        return; // GobbleGums off in this match
    }
    level.var_acc09d0960bca0cc = level.cursed_bgb_prices.size;
    utility::registersharedfunc( #"bgb_machine", #"hash_aafc637a8f249873", &bgb_bo3_use );
    utility::registersharedfunc( #"bgb_machine", #"hash_de9e76cf8acd3fb6", &bgb_bo3_cost );
    level thread bgb_bo3_hint_watch();
}

// The stock prompt shows no price. Every machine's interact hint callback
// (interaction::set_interact_hint_callback -> interact.interact_hint_callback,
// stock bgb_machine function_9c5101ff52fa4cef) is wrapped: when the stock
// prompt is the "use" one (not the gum-take, full, in use or cooldown ones),
// the price is added like other buy prompts, and it is greyed out without
// enough Essence. Checked every second (machines can spawn later).
function private bgb_bo3_hint_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( isdefined( level.a_s_bgb_locations ) )
        {
            foreach ( s_machine in level.a_s_bgb_locations )
            {
                if ( !isdefined( s_machine ) || !isdefined( s_machine.mdl_bgb_machine ) || !isdefined( s_machine.mdl_bgb_machine.interact ) )
                {
                    continue;
                }
                interact = s_machine.mdl_bgb_machine.interact;
                if ( !isdefined( interact.interact_hint_callback ) || interact.interact_hint_callback === &bgb_bo3_hint )
                {
                    continue;
                }
                interact.cursed_orig_hint = interact.interact_hint_callback;
                interact.interact_hint_callback = &bgb_bo3_hint;
            }
        }
        wait 1;
    }
}

function private bgb_bo3_hint( usable, player )
{
    if ( !isdefined( usable ) || !isdefined( usable.cursed_orig_hint ) )
    {
        return undefined;
    }
    obj = usable [[ usable.cursed_orig_hint ]]( usable, player );
    if ( !isdefined( obj ) || !isdefined( player ) || !isdefined( obj.buttoncallout ) || isdefined( obj.item_amount ) || isdefined( obj.interactable ) )
    {
        return obj;
    }
    cost = bgb_bo3_cost( player );
    obj.icon_text_value = cost;
    obj.icon_text = &"shared_hintstrings/cost_essence";
    obj.params = [ cost, &"" ];
    if ( player currency::get_currency_amount( #"essence" ) < cost )
    {
        obj.aux_text = &"shared_hintstrings/not_enough_essence";
        obj.interactable = 0;
    }
    return obj;
}

function private bgb_bo3_cost( player, base_cost )
{
    uses = player.var_71280c614e54bce2 ?? 0;
    if ( uses < 0 )
    {
        uses = 0;
    }
    if ( uses >= level.cursed_bgb_prices.size )
    {
        uses = level.cursed_bgb_prices.size - 1;
    }
    return level.cursed_bgb_prices[ uses ];
}

// Same as stock bgb_machine_zm function_714b45076a2319e, without the
// 10 s cooldown and with the BO3 price.
function private bgb_bo3_use( player )
{
    if ( istrue( self.disabled ) )
    {
        wait 0.1;
        return;
    }
    cost = bgb_bo3_cost( player );
    if ( zm_player::is_player_valid( player ) && player currency::attempt_purchase( #"essence", cost ) )
    {
        self.bgb_machine_user = player;
        self.current_cost = cost;
    }
    else
    {
        return;
    }
    if ( isdefined( level.bgb_machine_used_vo ) )
    {
        player thread [[ level.bgb_machine_used_vo ]]();
    }
    player.var_71280c614e54bce2 = ( player.var_71280c614e54bce2 ?? 0 ) + 1;
    self.bgb_machine_user = player;
    self.bgb_machine_open = 1;
    self.b_bgb_is_available = bgb_machine::bgb_machine_select_bgb( player );
    thread bgb_machine::set_bgb_machine_state( "open" );
    if ( self.b_bgb_is_available && isdefined( self.selected_bgb ) )
    {
        player callback::callback( "on_gobblegum_purchased", { #cost:cost, #name:self.selected_bgb } );
    }
    self waittill( #"gumball_available" );
    self.grab_bgb_hint = 1;
}

// =====================================================================
// v10.0 NO ROUND TIMEOUT (level.cursed_no_round_timeout)
// =====================================================================
// Verified in the BO7 dump (mp/zm/systems/zm_round_logic.gsc): at each round
// start the round logic runs watch_round_timeout() unless
// level.var_6781718da4f78d1c.disableroundtimeout is set. That timer waits
// until the round has spawned all its zombies, counts down
// level.n_round_timeout_override (600 s by default) and then kills every
// zombie left (zm_cleanup_manager function_ff2f735d3abb2ce0( 1 )), which
// ends the round. Here disableroundtimeout is kept on, so the timer never
// starts and the last zombies stay alive until you kill them. Normal
// cleanup (far-away zombies respawning closer) is a different system and is
// not changed.
function private no_round_timeout()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( supported_mode() && istrue( level.cursed_no_round_timeout ) && isdefined( level.var_6781718da4f78d1c ) && !istrue( level.var_6781718da4f78d1c.disableroundtimeout ) )
        {
            level.var_6781718da4f78d1c.disableroundtimeout = 1;
        }
        wait 0.5;
    }
}
