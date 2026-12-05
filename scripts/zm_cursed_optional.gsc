// zm_cursed_optional.gsc - Cursed Reimagined v10.0: optional features
// All the optional parts of Cursed Reimagined in one file. Turn each one on
// or off in SETTINGS right below (1 = on, 0 = off / stock).
// Active in Cursed, Cursed Survival and Mister Peeks Mayhem.

#using scripts\common\callbacks;
#using scripts\common\powerups;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\common\values;
#using scripts\mp\armor;
#using scripts\mp\common\utility\game_utility;
#using scripts\mp\common\utility\perk;
#using scripts\mp\playerhealth;
#using scripts\mp\weapons;
#using scripts\mp\zm\systems\zm_quest;

#namespace zm_cursed_optional;

function private autoexec __init__system__()
{
    system::register( #"zm_cursed_optional", undefined, &init, undefined );
}

function init()
{
    // =================================================================
    // SETTINGS  (1 = on, 0 = off)
    // =================================================================
    level.cursed_opt_perk_changes = 1;   // Perk & augment changes (details below)
    level.cursed_opt_builds_pap = 1;     // Zombie Builds attachments only when Pack-a-Punched
    level.cursed_opt_oscar = 1;          // Oscar drops a Random Perk + comes back every round
    level.cursed_opt_ww_box_skip = 1;    // Box Wonder Weapon skips its build quest
    level.cursed_opt_no_peeks = 1;       // No More Peeks: Mister Peeks relic event off

    // ---------------- Perk & augment changes: each one ----------------
    level.cur_aug_medical_marvel = 1;     // Dying Wish -> Medical Marvel
    level.cur_aug_adrenaline = 1;         // Adrenaline Rush rework
    level.cur_aug_karmic = 1;             // Karmic Return + Swift Recovery
    level.cur_aug_slow_death = 1;         // Slow Death buff
    level.cur_aug_partial_recovery = 1;   // Swift Recovery -> Partial Recovery
    level.cur_aug_deadshot = 1;           // Deadshot Daiquiri base perk
    level.cur_aug_icu = 1;                // Iron Core -> ICU
    level.cur_aug_double_dealer = 1;      // Double Dealer: + free round chance (stock effect kept)
    level.cur_aug_persistence = 1;        // Healing Aura Persistence: keep all perks

    // values
    level.cur_aug_marvel_revive = 0.85;   // revive time x 0.85 (15% faster)
    level.cur_aug_marvel_regen = 1.15;    // health regen rate x 1.15
    level.cur_aug_adrenaline_speed = 0.15; // +15% movement while regenerating
    level.cur_aug_slow_death_time = 4;    // seconds ignored by enemies
    level.cur_aug_icu_max = 0.5;          // regen delay cut at (near) 0 health: 50%
    level.cur_aug_deadshot_recoil = 25;   // recoil reduced by 25%
    level.cur_aug_dealer_chance = 25;     // % of shots that cost no ammo

    // ---------------- Zombie Builds = PaP ----------------
    // 1 = blueprint weapons keep their full build (their look), 0 = stripped too.
    level.builds_pap_blueprints = 1;

    // ---------------- Oscar ----------------
    // 1 = killing Oscar yourself (not with a Wonder Weapon quest trap) also
    // drops a Random Perk. 0 = stock.
    level.cursed_oscar_perk = 1;
    // 1 = Oscar comes back every round after he dies until the Wonder Weapon
    // is built (then stock respawn timing). 0 = stock.
    level.cursed_oscar_every_round = 1;

    // ---------------- Box Wonder Weapon skip ----------------
    // TEST: 1 = what the quest skip sees is written to kronos/cursedlog/ww.json.
    level.cursed_ww_debug = 0;
    // =================================================================

    level.builds_pap = level.cursed_opt_builds_pap;
    level.cursed_ww_box_skip = level.cursed_opt_ww_box_skip;
    if ( istrue( level.cursed_opt_perk_changes ) )
    {
        aug_init();
    }
    builds_pap_init();
    if ( istrue( level.cursed_opt_oscar ) )
    {
        oscar_init();
    }
    ww_box_skip_init();
    if ( istrue( level.cursed_opt_no_peeks ) )
    {
        no_peeks_init();
    }
}

function private supported_mode()
{
    mode = game_utility::getgametype();
    return mode == "zm_rb_r_mod" || mode == "zm_rb_r_mod_survival" || mode == "zm_rb_rh_mod";
}

// =====================================================================
// PERK CHANGES (Quick Revive / Deadshot / Juggernog / Double Tap / Healing Aura augments)
// =====================================================================
// zm_cursed_augments.gsc - Cursed Reimagined optional: Perk Changes
// Each change has its own toggle in init() (1 = on, 0 = stock).
// Active in Cursed, Cursed Survival and Mister Peeks Mayhem.
//
// Quick Revive
//  Major
//   EMT, Equivalent Exchange         no changes
//   Medical Marvel (Dying Wish slot): slightly faster revives and
//                                    health regeneration
//   Adrenaline Rush (rework):        faster movement while regenerating health
//  Minor
//   Karmic Return (+ Swift Recovery): after reviving or being revived, both
//                                    players get full health and a speed boost
//   Emergency Medkit                 no changes
//   Slow Death (buff):               after being revived, enemies ignore you
//                                    for a few seconds (stock longer bleed out
//                                    is kept)
//   Partial Recovery (Swift Recovery slot): one armor plate back after being
//                                    revived or reviving a teammate
// Deadshot Daiquiri (base perk): no ADS / scope sway, less recoil
// Juggernog: ICU (Iron Core slot):   health regeneration starts sooner the
//                                    lower your health is
// Double Tap: Double Dealer (+ new ability): stock every 4th bullet double
//   damage, plus a chance for a shot to cost no ammo
// Healing Aura: Persistence (healingaura_keep_perks, rework): a player
//   revived by your Healing Aura keeps ALL of their perks (stock only
//   stops further loss; the perks taken on going down are given back here,
//   as zombie_perks_revived_ui does for Equivalent Exchange).
//
// Verified in the BO7 dump:
//  - Augment checks go through shared funcs zombie / hash_3930894d8d2f0ee6
//    ( perk, augment ) and zombie / player_has_augment ( augment ). A stock
//    effect that is replaced is switched off by answering "no" for that
//    augment there (the real answer is still used here).
//    Stock effects switched off: Dying Wish (its damage check calls
//    player_has_augment directly, so the damage shared func is wrapped and
//    holds var_6f9595e5de90c2aa at 3 during the call; its "chances left"
//    shared func answers 0), Adrenaline Rush heal on
//    special kills (on_quick_revive_killed), Karmic Return invulnerability and
//    Swift Recovery speed (perk_quick_revive on_revived), Iron Core bonus
//    health (zm_armor zm_armor_broken_bonus_health). Double Dealer keeps its
//    stock effect (the refund is added on top).
//  - Revive time: laststand multiplies it by the downed player's and the
//    reviver's var_3e398b71be70e3c6.
//  - Health regeneration: playerhealth calls every function registered with
//    function_d7d82c8b22e0a4fe for a regen rate scale; regen delay =
//    base x ( 1 - sum of the player's regen delay modifiers ), set with
//    function_fd91e6d94cab77e7 / removed with function_b1fb4d148779580e.
//  - Swift Recovery stock values (bundle): speed +0.5 (hash_6f880eb5fce58e4b)
//    for 3 s (hash_ca380a47a1121cec). Slow Death: +20 s bleed out (kept).
function private aug_init()
{
    if ( !supported_mode() )
    {
        return;
    }
    level thread cur_aug_install();
    level callback::add( #"player_spawned", &cur_aug_spawned );
    level callback::add( #"player_laststand_revived", &cur_aug_revived );
    level callback::add( #"player_fired_shot", &cur_aug_shot );
    playerhealth::function_d7d82c8b22e0a4fe( &cur_aug_regen_scale );
}

// ---------------------------------------------------------------------------
// Augment checks: stock effects of replaced augments answer "no".
// ---------------------------------------------------------------------------
function private cur_aug_install()
{
    level endon( #"game_ended" );
    while ( !utility::issharedfuncdefined( #"zombie", #"hash_3930894d8d2f0ee6" ) || !utility::issharedfuncdefined( #"zombie", #"player_has_augment" ) )
    {
        waitframe();
    }
    if ( istrue( level.cur_aug_wrapped ) )
    {
        return;
    }
    level.cur_aug_wrapped = 1;
    level.cur_aug_orig_check = level.sharedfuncs[ #"zombie" ][ #"hash_3930894d8d2f0ee6" ];
    level.cur_aug_orig_has = level.sharedfuncs[ #"zombie" ][ #"player_has_augment" ];
    level.sharedfuncs[ #"zombie" ][ #"hash_3930894d8d2f0ee6" ] = &cur_aug_check;
    level.sharedfuncs[ #"zombie" ][ #"player_has_augment" ] = &cur_aug_has;

    // Dying Wish is checked inside zombie_augments without the shared func.
    if ( utility::issharedfuncdefined( #"zombie", #"hash_555f057b4e2d44f8" ) )
    {
        level.cur_aug_orig_dmg = level.sharedfuncs[ #"zombie" ][ #"hash_555f057b4e2d44f8" ];
        level.sharedfuncs[ #"zombie" ][ #"hash_555f057b4e2d44f8" ] = &cur_aug_dmg;
    }
    if ( utility::issharedfuncdefined( #"zombie", #"hash_4f9869dbac8ed658" ) )
    {
        level.cur_aug_orig_dw_left = level.sharedfuncs[ #"zombie" ][ #"hash_4f9869dbac8ed658" ];
        level.sharedfuncs[ #"zombie" ][ #"hash_4f9869dbac8ed658" ] = &cur_aug_dw_left;
    }
}

// Player damage (self = player): Dying Wish only fires while
// var_6f9595e5de90c2aa < 3, so hold it at 3 for this call only.
function private cur_aug_dmg( sparams )
{
    if ( !istrue( level.cur_aug_medical_marvel ) || !isplayer( self ) )
    {
        return self [[ level.cur_aug_orig_dmg ]]( sparams );
    }
    saved = self.var_6f9595e5de90c2aa;
    self.var_6f9595e5de90c2aa = 3;
    result = self [[ level.cur_aug_orig_dmg ]]( sparams );
    self.var_6f9595e5de90c2aa = saved;
    return result;
}

// Dying Wish chances left (used by the Scarab boss fight).
function private cur_aug_dw_left( player_requires_perk )
{
    if ( istrue( level.cur_aug_medical_marvel ) )
    {
        return 0;
    }
    return self [[ level.cur_aug_orig_dw_left ]]( player_requires_perk );
}

// 1 = the stock effect of this augment is replaced (toggle on).
function private cur_aug_replaced( augmentname )
{
    switch ( augmentname )
    {
        case #"quick_revive_dying_wish":
            return istrue( level.cur_aug_medical_marvel );
        case #"quick_revive_adrenaline_rush":
            return istrue( level.cur_aug_adrenaline );
        case #"quick_revive_payback":
            return istrue( level.cur_aug_karmic );
        case #"quick_revive_escape_plan":
            return istrue( level.cur_aug_partial_recovery );
        case #"juggernog_iron_core":
            return istrue( level.cur_aug_icu );
    }
    return 0;
}

function private cur_aug_check( perkname, augmentname )
{
    if ( isdefined( augmentname ) && cur_aug_replaced( augmentname ) )
    {
        return 0;
    }
    return self [[ level.cur_aug_orig_check ]]( perkname, augmentname );
}

function private cur_aug_has( augmentname )
{
    if ( isdefined( augmentname ) && cur_aug_replaced( augmentname ) )
    {
        return 0;
    }
    return self [[ level.cur_aug_orig_has ]]( augmentname );
}

// self = player. The real answer (perk held and augment equipped).
function private cur_aug_real( perkname, augmentname )
{
    if ( !isplayer( self ) || !isdefined( level.cur_aug_orig_check ) )
    {
        return 0;
    }
    return istrue( self [[ level.cur_aug_orig_check ]]( perkname, augmentname ) );
}

function private cur_aug_qr( augmentname )
{
    return self cur_aug_real( "specialty_quickrevive", augmentname );
}

// ---------------------------------------------------------------------------
// Per player loop: Medical Marvel revive speed, Adrenaline Rush speed,
// ICU regen delay, Deadshot sway / recoil.
// ---------------------------------------------------------------------------
function private cur_aug_spawned( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    self thread cur_aug_player_loop();
}

function private cur_aug_player_loop()
{
    self notify( #"cur_aug_player_loop" );
    self endon( #"cur_aug_player_loop" );
    self endon( #"disconnect" );
    level endon( #"game_ended" );
    prev_health = self.health;
    regen_until = 0;
    while ( true )
    {
        wait 0.2;
        if ( !isalive( self ) )
        {
            prev_health = self.health;
            regen_until = 0;
            self cur_aug_set_speed( 0 );
            continue;
        }
        // Medical Marvel: faster revives (as reviver and while downed).
        self cur_aug_marvel_revive( istrue( level.cur_aug_medical_marvel ) && self cur_aug_qr( #"quick_revive_dying_wish" ) );
        // Adrenaline Rush: faster while health is going up.
        downed = istrue( self.inlaststand );
        if ( self.health > prev_health && !downed )
        {
            regen_until = gettime() + 700;
        }
        prev_health = self.health;
        want = istrue( level.cur_aug_adrenaline ) && !downed && gettime() < regen_until && self.health < self.maxhealth && self cur_aug_qr( #"quick_revive_adrenaline_rush" );
        self cur_aug_set_speed( want );
        // ICU
        self cur_aug_icu_update();
        // Deadshot base perk
        self cur_aug_deadshot( istrue( level.cur_aug_deadshot ) && istrue( self utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_deadshot" ) ) );
    }
}

function private cur_aug_marvel_revive( want )
{
    if ( want && !istrue( self.cur_aug_marvel_on ) )
    {
        self.cur_aug_marvel_on = 1;
        self.var_3e398b71be70e3c6 = ( self.var_3e398b71be70e3c6 ?? 1 ) * level.cur_aug_marvel_revive;
    }
    else if ( !want && istrue( self.cur_aug_marvel_on ) )
    {
        self.cur_aug_marvel_on = 0;
        self.var_3e398b71be70e3c6 = ( self.var_3e398b71be70e3c6 ?? level.cur_aug_marvel_revive ) / level.cur_aug_marvel_revive;
        if ( abs( self.var_3e398b71be70e3c6 - 1 ) < 0.001 )
        {
            self.var_3e398b71be70e3c6 = undefined;
        }
    }
}

// Health regen rate scale (playerhealth), self = player.
function private cur_aug_regen_scale( healthperframe )
{
    // Runs every frame while regenerating: use the flag the player loop sets.
    if ( istrue( self.cur_aug_marvel_on ) )
    {
        return level.cur_aug_marvel_regen;
    }
    return undefined;
}

function private cur_aug_set_speed( want )
{
    if ( want && !istrue( self.cur_aug_speed_on ) )
    {
        self.cur_aug_speed_on = 1;
        self weapons::addextramovespeed( "cur_aug_adrenaline", level.cur_aug_adrenaline_speed );
        self weapons::updatemovespeedscale();
    }
    else if ( !want && istrue( self.cur_aug_speed_on ) )
    {
        self.cur_aug_speed_on = 0;
        self weapons::removeextramovespeed( "cur_aug_adrenaline" );
        self weapons::updatemovespeedscale();
    }
}

// ICU: regen delay x ( 1 - cut ), cut grows as health drops (0 at full
// health, level.cur_aug_icu_max at 0 health).
function private cur_aug_icu_update()
{
    cut = 0;
    if ( istrue( level.cur_aug_icu ) && !istrue( self.inlaststand ) && self.maxhealth > 0 && self cur_aug_real( "specialty_juggernog", #"juggernog_iron_core" ) )
    {
        missing = 1 - self.health / self.maxhealth;
        if ( missing < 0 )
        {
            missing = 0;
        }
        // 0.05 steps so the delay is only re-set a few times per fight.
        cut = int( missing * level.cur_aug_icu_max * 20 ) / 20.0;
    }
    if ( cut === ( self.cur_aug_icu_cut ?? 0 ) )
    {
        return;
    }
    self playerhealth::function_b1fb4d148779580e( #"cur_aug_icu" );
    if ( cut > 0 )
    {
        self playerhealth::function_fd91e6d94cab77e7( #"cur_aug_icu", cut * 1.0 );
    }
    self.cur_aug_icu_cut = cut;
}

// Deadshot: the game's sway perks + recoil scale. specialty_reducedsway
// only lowers sway; scope (sniper) sway is cut by the code hold-breath perks:
// holdbreathwhileads = scope stays steady while aiming, no button needed.
function private cur_aug_deadshot_perks()
{
    return [ "specialty_reducedsway", "specialty_holdbreath", "specialty_holdbreathwhileads", "specialty_improvedholdbreath", "specialty_ads_bob_scale" ];
}

function private cur_aug_deadshot( want )
{
    if ( want && !istrue( self.cur_aug_deadshot_on ) )
    {
        self.cur_aug_deadshot_on = 1;
        foreach ( perk in cur_aug_deadshot_perks() )
        {
            self perk::giveperk( perk );
        }
        self utility::setrecoilscale( level.cur_aug_deadshot_recoil );
    }
    else if ( !want && istrue( self.cur_aug_deadshot_on ) )
    {
        self.cur_aug_deadshot_on = 0;
        foreach ( perk in cur_aug_deadshot_perks() )
        {
            self perk::removeperk( perk );
        }
        self utility::setrecoilscale( -1 * level.cur_aug_deadshot_recoil );
    }
}

// ---------------------------------------------------------------------------
// Revives: Karmic Return, Slow Death, Partial Recovery.
// self = the player who got up, params.reviver = who revived (self for a
// self revive).
// ---------------------------------------------------------------------------
function private cur_aug_revived( params )
{
    if ( !isplayer( self ) || !isdefined( params ) )
    {
        return;
    }
    reviver = params.reviver;
    teammate = isplayer( reviver ) && reviver != self;
    // Karmic Return: if either player has it, both get full health + speed.
    if ( istrue( level.cur_aug_karmic ) )
    {
        if ( self cur_aug_qr( #"quick_revive_payback" ) || ( teammate && reviver cur_aug_qr( #"quick_revive_payback" ) ) )
        {
            self thread cur_aug_karmic_boost();
            if ( teammate )
            {
                reviver thread cur_aug_karmic_boost();
            }
        }
    }
    // Slow Death: ignored by enemies for a few seconds.
    if ( istrue( level.cur_aug_slow_death ) && self cur_aug_qr( #"quick_revive_die_hard" ) )
    {
        self thread cur_aug_slow_death();
    }
    // Partial Recovery: one plate for the revived player and for a teammate
    // reviver who has it.
    if ( istrue( level.cur_aug_partial_recovery ) )
    {
        if ( self cur_aug_qr( #"quick_revive_escape_plan" ) )
        {
            self thread cur_aug_plate();
        }
        if ( teammate && reviver cur_aug_qr( #"quick_revive_escape_plan" ) )
        {
            reviver thread cur_aug_plate();
        }
    }
    // Persistence: revived by a Healing Aura whose user has it -> all perks back.
    if ( istrue( level.cur_aug_persistence ) && params.reason === "last_stand_revived_healing_aura" && isplayer( reviver ) )
    {
        if ( istrue( reviver utility::callsharedfunc( #"zombie", #"player_has_augment", #"healingaura_keep_perks" ) ) )
        {
            self thread cur_aug_persistence();
        }
    }
}

// Gives back every perk lost on going down (a_laststand_lost_perks).
function private cur_aug_persistence()
{
    self endon( #"death_or_disconnect" );
    waitframe();
    lost = self.a_laststand_lost_perks;
    if ( !isarray( lost ) )
    {
        return;
    }
    bought = self.var_f1650ed763b03141;
    if ( !isarray( bought ) )
    {
        bought = [];
    }
    foreach ( perk in lost )
    {
        if ( !istrue( utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", perk ) ) )
        {
            utility::callsharedfunc( #"loot_perks", #"give_perk", perk, arraycontains( bought, perk ) );
            waitframe();
        }
    }
}

function private cur_aug_karmic_boost()
{
    self endon( #"death_or_disconnect" );
    self notify( #"cur_aug_karmic_boost" );
    self endon( #"cur_aug_karmic_boost" );
    waitframe();
    if ( !isalive( self ) )
    {
        return;
    }
    self.health = self.maxhealth;
    aug = isdefined( level.zombie_augments ) ? level.zombie_augments[ #"quick_revive_escape_plan" ] : undefined;
    speedup = isdefined( aug ) ? ( aug.var_6f880eb5fce58e4b ?? 0.5 ) : 0.5;
    duration = isdefined( aug ) ? ( aug.var_ca380a47a1121cec ?? 3 ) : 3;
    self weapons::addextramovespeed( "cur_aug_karmic", speedup );
    self weapons::updatemovespeedscale();
    self playlocalsound( "evt_perk_aug_revive_escapeplan_oneshot" );
    wait duration;
    self weapons::removeextramovespeed( "cur_aug_karmic" );
    self weapons::updatemovespeedscale();
}

function private cur_aug_slow_death()
{
    self endon( #"disconnect" );
    self notify( #"cur_aug_slow_death" );
    self endon( #"cur_aug_slow_death" );
    self val::set( "cur_aug_slow_death", "ignoreme", 1 );
    wait level.cur_aug_slow_death_time;
    self val::reset_all( "cur_aug_slow_death" );
}

// One armor plate back (armor health of one plate, up to the max).
function private cur_aug_plate()
{
    self endon( #"death_or_disconnect" );
    waitframe();
    maxarmor = self.maxarmorhealth ?? 0;
    level_n = self.platecarrierlevel ?? 0;
    if ( maxarmor <= 0 || level_n <= 0 )
    {
        return;
    }
    current = self.armorhealth ?? 0;
    if ( current >= maxarmor )
    {
        return;
    }
    plate = maxarmor / level_n;
    self armor::setarmorhealth( min( current + plate, maxarmor ) );
}

// ---------------------------------------------------------------------------
// Double Dealer: stock every 4th bullet double damage stays, plus a chance for
// a shot to cost no ammo (one round added back to the magazine).
// As stock zombie_mode_modifiers::add_extra_bullet: the shot's weapon, one
// frame after the shot. Clip ammo can't be read from script here, so the
// round is just added (the game doesn't let the magazine go over full).
// ---------------------------------------------------------------------------
function private cur_aug_shot( params )
{
    if ( !istrue( level.cur_aug_double_dealer ) || !isplayer( self ) )
    {
        return;
    }
    if ( randomint( 100 ) >= level.cur_aug_dealer_chance )
    {
        return;
    }
    if ( !self cur_aug_real( "specialty_d_mod", #"d_mod_double_dealer" ) )
    {
        return;
    }
    weapon = isdefined( params ) ? params.objweapon : undefined;
    if ( !isweapon( weapon ) || isnullweapon( weapon ) || istrue( weapon.isdualwield ) )
    {
        return;
    }
    self endon( #"disconnect" );
    waitframe();
    self addweaponammoclip( weapon, 1 );
}

// =====================================================================
// ZOMBIE BUILDS = PAP
// =====================================================================
// zm_builds_pap.gsc - Cursed Reimagined optional: Zombies Builds = PaP
// Attachments from your Zombie Builds only go on a weapon when it is
// Pack-a-Punched. The base weapon (Mystery Box, wall-buys, starting 1911,
// ...) still gets the build's camo, reticle, charm, stickers and chroma.
// Active in Cursed, Cursed Survival and Mister Peeks Mayhem.
// Toggle: level.builds_pap below (1 = on, 0 = stock builds).
//
// Verified in the BO7 dump:
//  - weaponmetadata::function_f5a4ca68b5d36e7e() (player_connect) fills
//    self.favoriteweapons[ "<weapon>_mp" ] with the build: .attachments and
//    .attachmentvariantids (17 slots each, "none" / 0 when empty), .camoref,
//    .reticle, .variantid, .cosmeticattachment, .stickers, .chroma.
//  - weaponmetadata::function_c68204eff69ed046( name ) builds the weapon
//    from that struct; the box, wall-buys, the starting 1911 and quests use it.
//  - pack_a_punch::rebuild_pap_weapon() rebuilds the weapon from the weapon's
//    own attachments, then runs the player callback "on_add_pap_attachments"
//    { usedlevel, attachments, cosmeticattachmentids, weapon }, whose
//    attachments list can be changed (weap_scarabww does the same).
// Here the build's attachments are moved out of the struct (empty slots
// left), so every base weapon is built without them, and they are added back
// in "on_add_pap_attachments" whenever the weapon is Pack-a-Punched.
// Blueprints (build with a variantid, e.g. the 1911 "The Classic"): the
// blueprint's look is made of its attachments, so taking them off breaks the
// model. With level.builds_pap_blueprints = 1 blueprint builds are left as
// they are (attachments on the base weapon too).
function private builds_pap_init()
{
    if ( !supported_mode() || !istrue( level.builds_pap ) )
    {
        return;
    }
    level callback::add( "on_add_pap_attachments", &builds_pap_add );
    level thread builds_pap_watch();
}

// Strips the build attachments as soon as the builds are loaded (and again
// if the game reloads them).
function private builds_pap_watch()
{
    level endon( #"game_ended" );
    frames = 0;
    while ( true )
    {
        if ( isdefined( level.players ) )
        {
            foreach ( player in level.players )
            {
                if ( isdefined( player ) )
                {
                    player builds_pap_strip();
                }
            }
        }
        // Every frame early on (before the starting 1911 is built), then 1 s.
        if ( frames < 1200 )
        {
            frames++;
            waitframe();
        }
        else
        {
            wait 1;
        }
    }
}

function private builds_pap_strip()
{
    if ( !isdefined( self.favoriteweapons ) || !isarray( self.favoriteweapons ) )
    {
        return;
    }
    foreach ( weaponstruct in self.favoriteweapons )
    {
        if ( !isdefined( weaponstruct ) || isdefined( weaponstruct.builds_pap_att ) || !isarray( weaponstruct.attachments ) )
        {
            continue;
        }
        if ( istrue( level.builds_pap_blueprints ) && builds_pap_is_blueprint( weaponstruct ) )
        {
            continue;
        }
        weaponstruct.builds_pap_att = weaponstruct.attachments;
        weaponstruct.builds_pap_ids = weaponstruct.attachmentvariantids;
        empty_att = [];
        empty_ids = [];
        for ( i = 0; i < weaponstruct.attachments.size; i++ )
        {
            empty_att[ i ] = "none";
            empty_ids[ i ] = 0;
        }
        weaponstruct.attachments = empty_att;
        weaponstruct.attachmentvariantids = empty_ids;
    }
}

function private builds_pap_is_blueprint( weaponstruct )
{
    v = weaponstruct.variantid;
    return isdefined( v ) && !( v === 0 ) && !( v === "0" ) && !( v === "none" ) && !( v === "" );
}

function private builds_pap_find( weapon )
{
    if ( !isdefined( self.favoriteweapons ) || !isdefined( weapon.basename ) )
    {
        return undefined;
    }
    name = weapon.basename;
    if ( isdefined( self.favoriteweapons[ name ] ) )
    {
        return self.favoriteweapons[ name ];
    }
    if ( isstring( name ) && isdefined( self.favoriteweapons[ name + "_mp" ] ) )
    {
        return self.favoriteweapons[ name + "_mp" ];
    }
    return undefined;
}

// self = the player, during Pack-a-Punch (every level).
function private builds_pap_add( params )
{
    if ( !istrue( level.builds_pap ) || !isplayer( self ) || !isdefined( params ) || !isweapon( params.weapon ) || !isarray( params.attachments ) )
    {
        return;
    }
    weaponstruct = self builds_pap_find( params.weapon );
    if ( !isdefined( weaponstruct ) || !isarray( weaponstruct.builds_pap_att ) )
    {
        return;
    }
    if ( !isdefined( params.cosmeticattachmentids ) )
    {
        params.cosmeticattachmentids = [];
    }
    for ( i = 0; i < weaponstruct.builds_pap_att.size; i++ )
    {
        att = weaponstruct.builds_pap_att[ i ];
        if ( !isdefined( att ) || att === "none" || att === "" )
        {
            continue;
        }
        if ( arraycontains( params.attachments, att ) || !params.weapon canuseattachment( att ) )
        {
            continue;
        }
        params.attachments[ params.attachments.size ] = att;
        variant_id = 0;
        if ( isarray( weaponstruct.builds_pap_ids ) && isdefined( weaponstruct.builds_pap_ids[ i ] ) )
        {
            variant_id = weaponstruct.builds_pap_ids[ i ];
        }
        params.cosmeticattachmentids[ att ] = variant_id;
    }
}

// =====================================================================
// OSCAR (Astra Malorum)
// =====================================================================
// zm_oscar.gsc - Cursed Reimagined optional: Astra Malorum Oscar changes
//  - Killing Oscar yourself (not with a Wonder Weapon quest trap) also drops
//    a Random Perk power-up.
//  - Oscar comes back every round after he dies until the Wonder Weapon is
//    built, then stock respawn timing.
// Active in Cursed, Cursed Survival and Mister Peeks Mayhem.
// Toggles in init() below.
function private oscar_init()
{
    if ( level.mapname != "zm_sat_ruby" || !supported_mode() )
    {
        return;
    }
    level callback::add( "on_zombie_ai_killed", &oscar_perk_drop );
}

// =====================================================================
// v10.0 OSCAR - RANDOM PERK DROP (Astra Malorum, level.cursed_oscar_perk)
// =====================================================================
// Verified in the BO7 dump:
//  - Oscar is the "zombie_galileo" AI (zm_sat_ruby_galileo::spawn_galileo).
//    on_galileo_death() drops the Death Machine item bundle
//    (itemspawnentry hash_5b85de4a6165089f, zm_sat_items_streaks) on every
//    death.
//  - The Wonder Weapon quest traps (zm_sat_ruby_quest_wwq
//    function_2dfdc65b0a07a785) set oscar.var_b2712afddb13f3a4 (1, or 2 on
//    the last trap) before killing him; a normal kill leaves it unset.
// So when Oscar dies without that mark, a Random Perk power-up (free_perk,
// the same drop the Simon Says Easter egg uses) is dropped where he died.
function private oscar_perk_drop( params )
{
    if ( !( self.subclass === "zombie_galileo" ) )
    {
        return;
    }
    level thread oscar_every_round( self );
    if ( !istrue( level.cursed_oscar_perk ) )
    {
        return;
    }
    if ( isdefined( self.var_b2712afddb13f3a4 ) || !supported_mode() )
    {
        return; // Wonder Weapon quest kill
    }
    if ( !powerups::is_powerup_registered( "free_perk" ) )
    {
        return;
    }
    level thread powerups::powerup_drop( "free_perk", self.origin + ( 0, 0, 40 ) );
}

// =====================================================================
// v10.0 OSCAR EVERY ROUND UNTIL THE WONDER WEAPON IS BUILT
// =====================================================================
// Verified in the BO7 dump (zm_sat_ruby_galileo.gsc): on_galileo_death()
// sets level.var_be5dd4426af70bdb (rounds to wait) to
// oscar.var_b2712afddb13f3a4 ?? 1 and adds check_to_respawn_galileo() to
// "on_round_start"; that respawns Oscar when the count is 0 or less, and
// counts it down otherwise. So a normal kill skips a round before he is back.
// Here, while "ruby_wwq_complete" is not set (Wonder Weapon not built), the
// count is set to 0 right after he dies, so he is back next round. The last
// quest trap (mark 2, Wonder Weapon dropped) keeps the stock timing.
function private oscar_every_round( zombie )
{
    level endon( #"game_ended" );
    if ( !istrue( level.cursed_oscar_every_round ) || level.mapname != "zm_sat_ruby" || !supported_mode() )
    {
        return;
    }
    if ( zombie.var_b2712afddb13f3a4 === 2 || utility::flag( "ruby_wwq_complete" ) )
    {
        return;
    }
    waitframe(); // after the stock death handler set its count
    if ( !utility::flag( "ruby_wwq_complete" ) )
    {
        level.var_be5dd4426af70bdb = 0;
    }
}

// =====================================================================
// BOX WONDER WEAPON SKIPS ITS QUEST
// =====================================================================
// zm_ww_box_skip.gsc - Cursed Reimagined optional: Box Wonder Weapon skips
// its build quest.
// Active in Cursed, Cursed Survival and Mister Peeks Mayhem.
// Toggles in init() below: level.cursed_ww_box_skip (1 = on, 0 = stock
// quests), level.cursed_ww_debug (1 = log to kronos/cursedlog/ww.json).
function private ww_box_skip_init()
{
    if ( !istrue( level.cursed_ww_box_skip ) )
    {
        return;
    }
    level thread ww_box_skip();
}

// =====================================================================
// v10.0 BOX WONDER WEAPON SKIPS ITS QUEST (level.cursed_ww_box_skip)
// =====================================================================
// Same idea as Classic Zombies (zm_classic_plus zmp_ww_skip_quest): when a
// player holds the map's Wonder Weapon (Mystery Box or any other way) while
// its build quest is not done, every remaining quest step is completed as
// skipped with the game's own zm_quest::complete_step( step, 0, 1 ). Each
// map's step cleanup handles skipped steps itself (sets its step flags,
// removes quest items). Quests: Astra Malorum ruby_wwq (sat_ww_ruby),
// zm_sat_mantis mantis_ww_quest (sat_ww_mantis), zm_sat_scarab scarab_ww_quest
// (sat_ww_scarab). Totenreich (locust_quest_ww) is left stock.
// Astra Malorum: the main quest waits for "ruby_wwq_complete" and
// "wwq_oscar_gone", which stock sets only when the quest's own Wonder Weapon
// is picked up (or Oscar is gone), so they are set here once the quest is
// done.
function private ww_box_skip()
{
    level endon( #"game_ended" );
    quest_ref = undefined;
    ww_key = undefined;
    switch ( level.mapname )
    {
        case "zm_sat_ruby":
            quest_ref = #"ruby_wwq";
            ww_key = "sat_ww_ruby";
            break;
        case "zm_sat_mantis":
            quest_ref = #"mantis_ww_quest";
            ww_key = "sat_ww_mantis";
            break;
        case "zm_sat_scarab":
            quest_ref = #"scarab_ww_quest";
            ww_key = "sat_ww_scarab";
            break;
    }
    if ( !isdefined( quest_ref ) )
    {
        return;
    }
    skipping = 0;
    last_state = "";
    target = makeweapon( ww_key + "_zm" );
    ww_debug( "map " + level.mapname + ", Wonder Weapon " + ww_key + "_zm found " + ( isdefined( target ) && !isnullweapon( target ) ) );
    while ( true )
    {
        wait 1;
        quest_dbg = isarray( level.zm_quests ) ? level.zm_quests[ quest_ref ] : undefined;
        held = 0;
        foreach ( player in level.players )
        {
            if ( isdefined( player ) && player ww_box_has( ww_key ) )
            {
                held = 1;
            }
        }
        state = "mode " + supported_mode() + ", quest found " + isdefined( quest_dbg ) + ", started " + ( isdefined( quest_dbg ) && istrue( quest_dbg.started ) ) + ", step " + ( isdefined( quest_dbg ) ? ( quest_dbg.current_step ?? "?" ) : "?" ) + ", completed " + ( isdefined( quest_dbg ) && istrue( quest_dbg.completed ) ) + ", Wonder Weapon held " + held;
        if ( state != last_state )
        {
            last_state = state;
            ww_debug( state );
        }
        if ( !supported_mode() || !istrue( level.cursed_ww_box_skip ) || !isarray( level.zm_quests ) )
        {
            continue;
        }
        quest = level.zm_quests[ quest_ref ];
        if ( !isdefined( quest ) )
        {
            continue;
        }
        if ( istrue( quest.completed ) )
        {
            if ( skipping && level.mapname == "zm_sat_ruby" )
            {
                wait 2;
                utility::flag_set( "ruby_wwq_complete" );
                utility::flag_set( "wwq_oscar_gone" );
            }
            return;
        }
        if ( !skipping )
        {
            holder = undefined;
            foreach ( player in level.players )
            {
                if ( isdefined( player ) && player ww_box_has( ww_key ) )
                {
                    holder = player;
                    break;
                }
            }
            if ( !isdefined( holder ) )
            {
                continue;
            }
            skipping = 1;
            foreach ( player in level.players )
            {
                player iprintlnbold( "Wonder Weapon counted as built: its quest is complete" );
            }
        }
        if ( istrue( quest.started ) && isarray( quest.steps ) && isdefined( quest.current_step ) && quest.current_step >= 0 )
        {
            step = quest.steps[ quest.current_step ];
            if ( isdefined( step ) && !istrue( step.completed ) )
            {
                zm_quest::complete_step( step, 0, 1 );
            }
        }
    }
}

// self = player. Holds the map's Wonder Weapon (any version). weapon.basename
// is not always a script string, so it is compared with == against the
// weapon made from the name (as Classic Zombies does), with the text check
// only when it is a string.
function private ww_box_has( ww_key )
{
    if ( !isdefined( level.cursed_ww_target ) )
    {
        level.cursed_ww_target = makeweapon( ww_key + "_zm" );
    }
    target = level.cursed_ww_target;
    if ( isdefined( target ) && !isnullweapon( target ) && self hasweapon( target ) )
    {
        return 1;
    }
    foreach ( weapon in self getweaponslistprimaries() )
    {
        if ( !isdefined( weapon ) || !isdefined( weapon.basename ) )
        {
            continue;
        }
        if ( isdefined( target ) && !isnullweapon( target ) && weapon.basename == target.basename )
        {
            return 1;
        }
        if ( isstring( weapon.basename ) && issubstr( tolower( weapon.basename ), ww_key ) )
        {
            return 1;
        }
    }
    return 0;
}

// TEST (level.cursed_ww_debug): writes kronos/cursedlog/ww.json.
function private ww_debug( text )
{
    if ( !istrue( level.cursed_ww_debug ) )
    {
        return;
    }
    level.cursed_ww_log_n = ( level.cursed_ww_log_n ?? 0 ) + 1;
    n = level.cursed_ww_log_n;
    nengine_store_set( "cursedlog", "w" + ( n < 10 ? "00" : ( n < 100 ? "0" : "" ) ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "ww" );
}

// =====================================================================
// NO MORE PEEKS (Mister Peeks relic event off)
// =====================================================================
// zm_no_mrpeeks_eggs.gsc
// Disables the Mister Peeks relic event (per-round Peeks spawn + egg reward).
//
// Verified in the BO7 dump (scripts\mp\zm\systems\relics\zm_relic_mrp_events.gsc):
//  - post_init_mrp_events() fills level.var_103d11662a9d894b (spawn structs),
//    then sets level.relic_mrp_event_bundle and adds on_round_start.
//  - on_round_start() returns when level.var_103d11662a9d894b.size == 0.
//  - Eggs only come from a spawned Peeks (spawn_mr_peeks / launch_mrp_event_egg),
//    so no spawn points = no Peeks = no eggs.
function private no_peeks_init()
{
    level thread disable_mrp_events();
}

function private disable_mrp_events()
{
    level endon( #"game_ended" );

    // Stock post-init waits up to ~125 s (create_script + cursed validation).
    for ( i = 0; i < 300 && !isdefined( level.relic_mrp_event_bundle ); i++ )
    {
        wait 1;
    }

    level.var_103d11662a9d894b = [];
}
