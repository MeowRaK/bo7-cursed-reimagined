// ============================================================================
//  zm_boss_blessings_fix.gsc  -  TEMPORARY (delete when Kronos fixes it)
//
//  The boss fight blessings (Caltheris' revive blessing on Totenreich, the
//  Neptune power-up on Astra Malorum, the Kowakujo and Rex Infernus blessing
//  pedestals) only appear if the game reads that you finished the earlier
//  maps' main quests. It reads that from your achievements
//  (playerachievements::getstate -> level.completed_<map>_mq). Since Kronos's
//  last update those reads come back empty, so every blessing is skipped.
//
//  This marks every main quest as done for the match and turns on the game's
//  own "requirements met" switches, so the blessings show up again.
//
//  On / off: level.cursed_opt_boss_blessings in zm_cursed_optional.gsc
//  (SETTINGS, on by default). Turn it off once Kronos fixes blessings, so
//  the two never clash. Dvars stay set for the whole game session, so when
//  it's off this also puts back the three switches, but only if this fix
//  set them (marker dvar cursed_bbf_set), never ones Kronos set.
//
//  Checked in the dump:
//   - zm_sat_locust_caltheris_blessing.gsc: level.completed_ruby_mq, or dvar
//     hash_cd26af899a846383
//   - zm_sat_ruby_boss_fight.gsc spawn_blessing(): level.completed_firefly_mq,
//     or dvar hash_f2661b0abc7dfb2c
//   - zm_sat_hornet_boss_fight.gsc init_pedestals(): level.completed_firefly_mq
//     / ruby / locust
//   - scarab boss fight (script_1a3d9725d6c67b95) init_pedestals():
//     completed firefly / ruby / locust / hornet, or dvar hash_c65289e4a2e66470
//  Zombies maps only; nothing else is changed.
// ============================================================================

#using scripts\common\utility;

autoexec zm_bbf_autoexec()
{
    // On / off is level.cursed_opt_boss_blessings in zm_cursed_optional.gsc.
    // 1 = write one line to kronos/cursedlog/blessings.json when it starts.
    level.zm_bbf_debug = 0;
    level thread zm_bbf_main();
}

function zm_bbf_main()
{
    level endon( #"game_ended" );

    for ( i = 0; i < 1200 && !isdefined( level.mapname ); i++ )
    {
        waitframe();
    }

    // let zm_cursed_optional.gsc's init set the switch first
    wait 0.5;

    if ( !isdefined( level.mapname ) || getsubstr( level.mapname, 0, 7 ) != "zm_sat_" )
    {
        return;
    }

    if ( !istrue( level.cursed_opt_boss_blessings ?? 1 ) )
    {
        // off: undo the switches a match with the fix on left behind
        if ( getdvarint( @"cursed_bbf_set", 0 ) == 1 )
        {
            setdvar( @"hash_cd26af899a846383", 0 );
            setdvar( @"hash_f2661b0abc7dfb2c", 0 );
            setdvar( @"hash_c65289e4a2e66470", 0 );
            setdvar( @"cursed_bbf_set", 0 );
            zm_bbf_log( "blessings fix off, switches put back (" + level.mapname + ")" );
        }
        else
        {
            zm_bbf_log( "blessings fix off (" + level.mapname + ")" );
        }
        return;
    }

    // the game's own "requirements met" switches
    setdvar( @"hash_cd26af899a846383", 1 );   // Caltheris blessing (Totenreich)
    setdvar( @"hash_f2661b0abc7dfb2c", 1 );   // Neptune blessing (Astra Malorum)
    setdvar( @"hash_c65289e4a2e66470", 1 );   // blessing pedestals (Rex Infernus)
    setdvar( @"cursed_bbf_set", 1 );           // marker: these three were set by this fix

    zm_bbf_log( "blessings fix on (" + level.mapname + ")" );

    // kept set for the whole match (cheap): the boss fights read these when
    // they start, and nothing in the game ever sets them back to 0
    while ( true )
    {
        level.completed_firefly_mq = 1;
        level.completed_ruby_mq = 1;
        level.completed_mantis_mq = 1;
        level.completed_locust_mq = 1;
        level.completed_hornet_mq = 1;
        level.completed_scarab_mq = 1;
        wait 1;
    }
}

function zm_bbf_log( text )
{
    if ( !istrue( level.zm_bbf_debug ) )
    {
        return;
    }
    nengine_store_set( "cursedlog", "b1", "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "blessings" );
}
