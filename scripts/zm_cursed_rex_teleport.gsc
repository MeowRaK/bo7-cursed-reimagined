// zm_cursed_rex_teleport.gsc - Cursed Reimagined: Rex Infernus stock teleport back
// Used by the Rex Infernus height limit in zm_cursed_rex_fixes.gsc
// (cursed_rex_height_below, cursed_rex_use_stock_teleport): falling under the
// low limit in an out-of-bounds
// spot sends you back with the map's own teleport back (fade, effect, small
// hit, the map's checkpoint spot), the same as a stock teleport-back zone.
//
// Its own file because it links Rex Infernus' teleport-back script
// (script_1dcff6bbe8de311c, only on that map): if Kronos can't load this file
// on another map, zm_cursed_rex_fixes.gsc still works (it then moves you
// directly to your last safe spot instead).
//
// Verified in the BO7 dump (hashed/script/script_1dcff6bbe8de311c.gsc):
//  - execute_teleport_back( check_volume ) is what the map's teleport-back
//    zones run (watch_trigger_volume sets player.b_teleport_back = 1 first,
//    execute_teleport_back sets it back to 0 at the end).
//  - The spot is player.last_nearby_checkpoint (kept up to date by the map
//    while you're on the navmesh), else the closest checkpoint.

#using scripts\common\system;
#using script_1dcff6bbe8de311c;

#namespace zm_cursed_rex_teleport;

function private autoexec __init__system__()
{
    system::register( #"zm_cursed_rex_teleport", undefined, &init, undefined );
}

function init()
{
    level.cursed_rex_stock_teleport = &stock_teleport;
}

// self = player
function stock_teleport()
{
    self.b_teleport_back = 1;
    self namespace_c23a90831c0cb043::execute_teleport_back( undefined );
}
