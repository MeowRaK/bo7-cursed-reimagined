// =====================================================================
// zm_relic_rebalance.gsc  v10.0  -  BO7 Zombies (Kronos)
// (formerly zm_golden_spork_rework.gsc - delete the old file)
// =====================================================================
//
// Relic Rebalance.
//
// GOLDEN SPORK: points 1-4 below only happen while the Golden Spork is
// active; without it they are untouched.
//
// ROUND DAMAGE SCALING (point 5): applies in every match, relic or not.
//
//  1. ENEMY DAMAGE: +50% instead of +100% (x1.5 instead of x2).
//     Only normal zombies, armored zombies, hellhounds and the other common
//     zombie types get the +50%. Specials, elites, HVTs and every boss
//     (Veytharion, Caltheris, The Dark Heart, Dravakar, the Warden, Nyxara,
//     the Guardian, Z-Rex) hit you for normal damage.
//
//  2. HEALTH: without Juggernog your max health is 100 (stock 150).
//     Juggernog stays at 250, and 300 with the Probiotic augment
//     (stock values: the game sets those from the match base, not from
//     your current health, so the 100 does not lower them).
//
//  3. ARMORED ZOMBIES (v10.0): they spawn as normal again and hit your
//     health exactly as hard as a normal zombie (50 -> 75 with the relic for
//     both). Stock armored zombies hit harder than normal ones (base melee
//     35 vs 30, steeper round tables), so their health damage is brought
//     down to what a normal zombie deals at the same round. Their damage to
//     your ARMOR stays stock armored (harder than normal zombies) and is
//     +50% on top (level.gsr_armored_armor_wear_mult).
//     Covers light, heavy and agni armored zombies, Nyxara's included.
//     (The v10.0 spawn block is still in the file, switched off:
//     level.gsr_block_armored_spawns = 1 turns it back on.)
//
//  4. ARMOR:
//     - Durability: your armor wears down as if the relic were not there
//       (except armored zombies' hits, point 3)
//       (the +50% does not chew through plates faster, and the mitigation
//       nerf below does not either).
//     - Mitigation nerf: armor blocks less of each hit. Tuned to your
//       example: a 50 damage hit becomes 75 with the Golden Spork, and with
//       full armor + Hardened Plates + Durable Plates you take 35.
//       (Stock with the relic would be about 26.)
//
//  5. ROUND DAMAGE SCALING: zombie damage keeps its stock round steps up to
//     round 51. After that the steps come half as often: the step the game
//     gives at round 61 comes at 71, round 71's at 91, and so on (every 20
//     rounds instead of every 10). Only damage changes; how many zombies can
//     attack you at once still follows the real round.
//     With Cursed Reimagined running, CR's own damage tiers are kept for
//     everything EXCEPT bosses: bosses always get this mod's scaling
//     (level.rr_scaling_cr_priority).
//
// LAWYER'S PEN (v10.0, level.rr_lawyers_pen):
//  - Killed zombies only leave Mimic props behind every other round (odd
//    rounds by default: 1, 3, 5...). On the other rounds none drop.
//  - When a round ends, every Mimic prop the relic left on the map
//    disappears (a Mimic that already jumped out keeps fighting).
//  How the game does it (zombie_mode_modifiers.gsc): with the relic on,
//  each zombie kill has a 10% chance (mimic_spawn_chance) to spawn a
//  disguised Mimic prop, max 5 at once, each cleaned up after 20 s. The
//  props are tagged from_zmmodifier_prop and listed in
//  level.mimic_trap_props / level.spawned_mimic_props
//  (zombie_mimic_prop_spawn.gsc), and removed with its clean_up_prop.
//
// DRAGON WINGS (v10.0, level.rr_dragon_wings):
//  Stock Dragon Wings turns power-ups off. Reworked:
//  - Exactly 1 power-up per round. It can drop from a kill as usual; if
//    none has dropped by the time the round's last zombie dies, it drops
//    there instead.
//  - Max ammo rounds (rounds that end with the max ammo reward): only that
//    max ammo at the end, no other power-up that round.
//  - Cycle: a power-up cannot drop again until every power-up has dropped
//    once. The end-of-round max ammo does not count; max ammo still has
//    to come up in the cycle on its own turn. A power-up that cannot drop
//    right now (e.g. Fire Sale while the box is not usable) keeps its place
//    and comes up later in the same cycle instead of being skipped.
//  How the game does it (zm_powerups.gsc, powerups.gsc): the relic sets
//  zmmodedisablepowerups, which blocks kill drops and the round-end reward.
//  Kill drops are capped by powerup var "powerup_drop_max_per_round" and
//  picked by get_next_powerup(), which takes level.var_1972d2e9730827d4
//  first if set. Rounds with a round-end power-up reward turn kill drops off
//  until that reward drops.
//
// ROCKET (v10.0, level.rr_rocket) - the "no scorestreaks" relic:
//  - Scorestreaks are back in the loot pool: zombie drops, T.E.D.D. task
//    reward chests, O.S.C.A.R.'s Golden Death Machine on Astra Malorum, any
//    other drop list. The scorestreak HUD is shown again.
//  - The crafting table still refuses scorestreaks, EXCEPT Totenreich's own
//    two: the Glocke (zm_bernard_primary) and the Wunderbarrage
//    (zm_bernard_secondary). They still need whatever the map normally
//    needs before they show up there.
//  - Kowakujo's Remote Robot ("Rhino", 1750 salvage at its interact) is
//    given straight to the player, not through the loot pool or the
//    crafting table, so the relic never blocked buying it; it only hid the
//    scorestreak HUD, which is back on.
//  How the game does it (zombie_mode_modifiers.gsc, relic on):
//    ui_show_killstreaks = 0; item type "killstreak" banned (checked by the
//    crafting table through level.var_71b6079fc23545cd); an item-spawn
//    callback (hash_8e2728470d1fa87a) rejects scorestreaks from drop lists;
//    and an item-spawned callback deletes any scorestreak that appears in the
//    world unless it is a quest item or a player dropped it.
//
// POWER SWITCH (v10.0, level.rr_power_switch):
//  At the end of every round your lethal and tactical still switch, but only
//  to a DIFFERENT item of the SAME rarity:
//    Tactical rarity 3: Kazimir <-> Monkey Bomb <-> Psych (gas) Grenade
//    Tactical rarity 2: Concussion, Stim, Decoy, Shock Charge
//    Lethal (all rarity 2): Frag, Semtex, C4, Molotov, Combat Axe, Cluster,
//                           Thermobaric, Impact, Mini Sentry
//  Items the relic never touched (Grapple Hook, Europa remote, trinkets...)
//  are still left alone, an empty slot stays empty, and ammo carries over
//  capped at the new item's max, like stock.
//  How the game does it (zombie_mode_modifiers.gsc): with the relic on
//  (var_d3644cfcd25048c2), every round end gives each player a random item
//  from a lethal list and a tactical list (any rarity). Rarities from the
//  item spawn entries (itemspawnentry #rarity).
//
// GRAMOPHONE (v10.0, level.rr_gramophone) - the "extra bullet cost" relic:
//  - Every weapon you fire costs the extra ammo, not just bullet guns:
//    launchers, projectile guns, wonder weapons (the Astra Malorum wonder
//    weapon included, which stock skipped), scorestreak guns.
//  - All damage you deal is doubled (stock +25%), every weapon type.
//  How the game does it (zombie_mode_modifiers.gsc): set_extra_bullet_cost
//  takes 1 extra round per "player_fired_shot" (add_extra_bullet) and adds a
//  player damage modifier "extra_bullet_cost" (+extradamage, 0.25), both
//  skipping sat_ww_ruby_zm. This mod charges on "weapon_fired" instead
//  (every weapon) and replaces the damage modifier with x2.
//
// VRILL SPHERE (level.rr_vrill_sphere) - the "4 Perk-a-Colas" relic, reworked:
//  - No perk limit: the relic's limit flag (zombie_mode_modifiers.gsc
//    function_976a35587fc99fb5 sets level.zm_mode_modifiers.
//    var_89fa68db4cdb1044) is kept at 0, so zombie_perks never calls the
//    limit tracker or perk_limit_reached (stock "has every perk" rule only).
//  - The Monkeys / Kazimirs rework (was Druid Stone): see VRILL SPHERE
//    REWORK at the end of this file.
//
// STUFFED ELEPHANT (v10.0, level.rr_stuffed_elephant) - longer regen delay:
//  - Health regen now starts 3 seconds after damage instead of ~6.
//  How the game does it (zombie_mode_modifiers.gsc set_delay_health_regen,
//  playerhealth.gsc): the relic adds a regen-delay modifier of -3.333
//  ("regen_delay_relics"); the delay is base x (1 - modifiers), so about
//  4.3x the match's base delay. This mod swaps that modifier for one that
//  gives level.rr_elephant_delay_seconds total, worked out from the match's
//  own base delay. Other regen buffs / debuffs still stack on top as usual.
//
// VALKYRIE HELMET (v10.0, level.rr_valkyrie_helmet) - electric fields:
//  - At most 1 electric field spawns per round (all players together;
//    level.rr_valk_max_per_round). Once a round's field has spawned, staying still is safe until the next
//    round. Fields already on the ground keep working as normal.
//  How the game does it (zombie_mode_modifiers.gsc thread_electric_fields):
//  every 20 s, each player still within 300 units of where they were 20 s
//  earlier (player.prev_electric_field_loc) gets a field; a 5 s warning
//  (electric_field_warning + screen fx) runs before each check. No cap.
//  This mod lets only as many players qualify as there are slots left
//  this round; the others count as having moved (no field, no warning fx).
//
// FILM REEL (v10.0, level.rr_film_reel) - "only one Pack-a-Punch weapon":
//  - You can Pack-a-Punch every weapon again, but only ONE can be at the
//    max PaP level; every other weapon tops out one level below.
//      PaP 4 unlocked (Mr. Peeks mayhem or relic Tier 3): one weapon PaP 4,
//        the rest up to PaP 3.
//      Otherwise: one weapon PaP 3, the rest up to PaP 2.
//  - If a second weapon reaches the max (packed, picked up...), your OTHER
//    max weapon is knocked down one level (it is not dropped).
//  How the game does it (zombie_mode_modifiers.gsc, relic flag
//  var_63da2ef147f344a4): any second weapon with ANY PaP level gets
//  dropped. Max level = level.max_pack_a_punch_level (3, or 4 from relic
//  Tier 3 in zm_relics.gsc / the PaP-level increase in pack_a_punch.gsc).
//  This mod switches the stock rule off (its own disable function) and
//  re-packs the extra max weapon one level lower with pack_a_punch's
//  pap_weapon (target level override).
//
// BLOOD VIALS (v10.0, level.rr_blood_vials) - stock: "All Augments off":
//  - Instead of turning augments off, each player's augments are shuffled
//    once when they load into the match: every perk / ammo mod / field
//    upgrade gets a random major and a random minor augment (a different
//    one from your loadout when there is a choice).
//  - Only the in-match augments change. The augment setup saved in your
//    menu / loadout is never touched; next match you start from it again.
//  - Bonus augment slots are left as they are.
//  How the game does it (zombie_mode_modifiers.gsc set_no_augments,
//  zombie_augments.gsc): the relic flag zmmodenoaugments makes every spawn
//  wipe the in-match augment slots (take_all_player_augments), plus a 30 s
//  loop that keeps wiping them. Slots live in player.zombie_augments[type]
//  (majorname / minorname), filled from the loadout on connect; augments
//  are given with give_player_augment.
//
// CIVIL PROTECTOR HEAD (v10.0, level.rr_civil_protector) - perk decay:
//  - You lose a perk every 350 kills instead of every 100 (still your
//    oldest perk, Quick Revive skipped when it is first, like stock).
//  How the game does it (zombie_mode_modifiers.gsc): each kill adds 1 to a
//  per-player counter and compares it with the relic setting
//  level.zm_relic_modifiers[ hash_3385fa4802fa103e ].var_c7936ba2a928b771
//  (bundle value 100), read fresh on every kill. This mod sets it to 350.
//
// MANGLER HELMET (v10.0, level.rr_mangler_helmet) - "No Arsenal":
//  - The Arsenal stays off (stock). Added to the loot pool:
//      Ultra aether tool  (sat_aethertool5,    zmloot_aether_tool_5)
//      PaP 4 aether crystal (sat_aethercrystal4, zmloot_aether_crystal_4)
//    Before round 40 every Legendary (gold) aether tool that spawns has a
//    level.rr_mh_upgrade_chance % chance to be the Ultra one instead, and
//    every PaP 3 crystal the same chance to be the PaP 4 one.
//  - From round 40 they fully replace them: no more Legendary tools or
//    PaP 3 crystals, always Ultra tools / PaP 4 crystals.
//  - Cursed Reimagined: while it runs, this mod never creates an aether
//    tool, so only the PaP 4 crystal part applies (menu text says so) (and CR blocks every tool tier anyway,
//    the Ultra one included). Crystals still get the PaP 4 upgrade.
//  Notes from the dump (common_item_upgrade.gsc): the Ultra tool works on
//  any weapon below Ultra. The PaP 4 crystal works on any weapon below
//  PaP 3 (it jumps it straight to PaP 4); a PaP 3 weapon can only take it
//  once PaP 4 is unlocked (can_pap checks the max PaP level).
//
// AGARTHAN DEVICE (v10.0, level.rr_agarthan) - elemental zombie rounds:
//  - Odd rounds (1, 3, 5...) have normal zombies. Even rounds (2, 4, 6...)
//    can swap the normal zombies for one random elemental type (Luna or
//    Toxic; the armored Agni type is left out, see below). It uses the type
//    the stock relic rolled that round, or one it rolled before; if neither
//    exists yet (early game), that even round stays normal.
//  - Those elemental zombies never super sprint: when the round would make
//    them super sprint they sprint instead (they can still walk / run /
//    sprint as the round decides).
//  - On the elemental rounds armored zombies do not spawn: light, heavy and
//    Agni armored zombies from the spawn lists become that round's
//    elemental type instead. Bosses' own summons are not touched.
//  How the game does it (zombie_mode_modifiers.gsc): every round start the
//  relic picks one of [default, Luna, Toxic, armored Agni] at random and
//  swaps "zombie_base" for it (zm_round_spawning aitypeoverridemap). Speed
//  is a priority list per zombie (zombie_utils function_a8ce00e0448cb6f0);
//  the highest priority request wins.
//
// MUSIC BOX (v10.0, level.rr_music_box) - "Enemies only take critical damage":
//  - Every wonder weapon ignores the relic (full damage, any hit). Stock only
//    let map wonder weapons and two named ones through.
//  - Critical kills give double points (100 -> 200; the Double Points
//    power-up still doubles on top).
//  How the game does it (zombie_mode_modifiers.gsc set_only_critical_damage):
//  a player damage modifier "only_critical_dmg" zeroes any non-critical hit
//  unless the weapon is a map wonder weapon / listed. Points go through
//  points.gsc zm_modify_points, which calls shared func
//  zombie/hash_f2c6034e2393f380( eventinfo, points ) if one is registered.
//
//  MENU TEXT: the Golden Spork's description in the relic menu is changed by
//  the companion file relic_rebalance_post.lua (install it with this one).
//
// Standalone. Works in vanilla Cursed and alongside Cursed Reimagined.
//
// HOW THE GAME DOES IT (verified in the BO7 script dump)
//  - Relic effect sets val "zombie_damage_to_player_multiplier" = 2, stored
//    in level.var_3f27e31a208b760f; zm_player_damage.gsc multiplies AI hits
//    by it, then calls attacker.ai_attack_damage_override.
//  - perk_juggernaut.gsc: Jug health = matchrules maxHealth (150) + 100;
//    Probiotic (juggernog_juggernaut) adds +50.
//  - zm_armor.gsc: mitigation 0.45 / 0.58 / 0.65 by armor level, Hardened
//    Plates (juggernog_thicker_plates) +0.05; Durable Plates
//    (juggernog_well_constructed) -20% armor wear. Per-player hooks
//    self.callback_armor_damage_override and
//    self.callback_armor_post_damage_override are used by this mod.
//  - zm_round_spawning.gsc: aitypeoverridemap swaps a spawn-list subclass
//    for another one in normal rounds.
//
// v10.0: Veytharion lasers / missiles verified.
// v10.0: Nyxara verified (fan fire, tornado, projectile; her beam was never
//       doubled because the game credits it to the player).
// v10.0: x1.5, 100 health without Jug, no armored zombies outside boss
//       fights, armor wear as without the relic, armor mitigation nerf.
// v10.0: renamed to Relic Rebalance; round damage scaling slowed after 51;
//       relic menu description (Lua add-on).
// v10.0: scaling hook installs once (no loop with Cursed Reimagined's own
//       wrapper of the same function); skipped when CR is running.
// v10.0: bosses get this mod's round scaling even with CR running.
// v10.0: armored zombies spawn again; no health bonus, +50% armor wear.
// v10.0: armored zombies get the +50% like normal zombies and their health
//       damage matches a normal zombie's; armor damage stays higher.
// v10.0: Crash diagnostics: every part counts its runs; summary in dvar
//       rr_diag each second (shown by the Lua file in a match).
// v10.0: On/off switches for the Golden Spork rework and the round damage
//       scaling change (crash hunt).
// v10.0: Compile fix: removed the hash-named engine call added in v10.0;
//       Agarthan uses the type the stock relic picked each round.
// v10.0: Agarthan Device: elemental types taken from the relic's own list for
//       the map (no hard-coded types).
// v10.0: Dragon Wings: max ammo rounds drop nothing from kills (only the
//       round's max ammo), bonus drops respect the 1-per-round cap, drops
//       from other things don't change the cycle order, final encounters
//       (a boss alive) drop power-ups like normal. Power Switch: new item's
//       count capped by its real max. Mr Peeks test now off by default.
// v10.0: Music Box: critical-kill bonus paid through the game's own kill
//       points function (shows a +100 popup, Double Points applies).
// v10.0: Rocket: scorestreaks hidden in the crafting table again (the HUD
//       switch also controls that list; it's now off near crafting tables).
// v10.0: Music Box: critical-kill bonus now given on the zombie's death
//       (the old points hook was never called for kills).
// v10.0: Load fix: replaced the !== operator, which this game's compiler
//       likely rejects (it would make the whole file get skipped).
// v10.0: Menu text fix (Lua now hooks the text elements themselves) and a
//       pause-menu list of the reworked relics that are active (dvar
//       rr_relics). TEST setting: Mr Peeks spawns every round.
// v10.0: Music Box: all wonder weapons ignore it, critical kills x2 points.
// v10.0: Agarthan Device: elemental zombies every other round, no super
//       sprint for them, no armored zombies on those rounds.
// v10.0: Mangler Helmet: Ultra tools / PaP 4 crystals in the loot pool,
//       replacing Legendary tools / PaP 3 crystals from round 40.
// v10.0: Civil Protector Head: lose a perk every 350 kills (stock 100).
// v10.0: Blood Vials: augments shuffled once in-match instead of removed.
// v10.0: Film Reel: one max-PaP weapon, the rest one level below.
// v10.0: Valkyrie Helmet: max electric fields per round (v10.0: 1).
// v10.0: Stuffed Elephant: regen delay 3 s instead of ~6.
// Vrill Sphere: no perk limit + Mystery Box Monkeys / Kazimirs (was the Druid Stone rework).
// v10.0: Gramophone: extra ammo cost on every weapon, double damage.
// v10.0: Power Switch: equipment only switches within its own rarity.
// v10.0: Rocket: scorestreaks back in the loot pool, crafting only for
//       Totenreich's Glocke / Wunderbarrage, Rhino HUD back.
// v10.0: Dragon Wings: 1 power-up per round, max ammo rounds only give the
//       end max ammo, every power-up once before any repeats.
// v10.0: Lawyer's Pen: Mimic props every other round, cleared at round end.
// v10.0: 100 max health without Jug fixed (no longer needs the max health to
//       equal the match-rules value); health debug line.
//  - damage_scaling_round.gsc: shared func zombie/hash_e27e55920dabe660
//    sets each zombie's melee/ranged/leap/armor damage multipliers from
//    step tables (startround -> multiplier). This mod wraps it and feeds
//    it a slower round number past 51.
//
// DEBUG: level.gsr_debug = 1 prints, once per enemy type, whether it gets
// the +50% or not, plus a line when armored spawns are blocked / allowed.
// =====================================================================

#using scripts\common\callbacks;
#using scripts\common\system;
#using scripts\common\utility;
#using scripts\mp\zm\zm_utility;
#using scripts\mp\loot\common_item;
#using scripts\mp\equipment;
#using scripts\common\values;
#using scripts\mp\playerhealth;
#using scripts\mp\armor;
#using scripts\mp\zm\systems\zm_armor;
#using scripts\common\ai\aitypes\shared\zombie\zombie_utils;
#using scripts\common\weapon;
#using scripts\mp\zm\points;
#using scripts\mp\zm\systems\zombie_mode_modifiers;
#using scripts\mp\supers;
#using scripts\mp\laststand;
#using scripts\mp\perk_machines;
#using scripts\mp\zm\systems\zm_laststand;
#using scripts\mp\common\utility\outline;
#using scripts\mp\magicbox;

#namespace zm_relic_rebalance;

function private autoexec __init__system__()
{
    system::register( #"zm_relic_rebalance", undefined, &init, undefined );
}

function init()
{
    // ---------------- SETTINGS ----------------
    // Enemy categories that do NOT get the Golden Spork's damage bonus.
    level.gsr_exempt_categories = [];
    level.gsr_exempt_categories[ "special" ] = 1;
    level.gsr_exempt_categories[ "elite" ] = 1;
    level.gsr_exempt_categories[ "hvt" ] = 1;
    level.gsr_exempt_categories[ "boss" ] = 1;

    // Lower-case name parts that ALWAYS get the damage bonus, whatever
    // their category (hellhounds may be tagged "special" by the game).
    level.gsr_always_doubled = [];
    level.gsr_always_doubled[ level.gsr_always_doubled.size ] = "hellhound";
    level.gsr_always_doubled[ level.gsr_always_doubled.size ] = "dog";

    // Lower-case name parts that NEVER get the damage bonus, whatever their
    // category (add an enemy here if debug shows it as "normal").
    // v10.0: every boss by its internal name (from the dump's boss health bar
    // and AI type files), as a backup to the "boss" category check.
    level.gsr_never_doubled = [];
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "caltheris";
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "hermes";    // Veytharion
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "neptune";   // Caltheris / Ascendant / the Needle
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "uranus";    // Caltheris
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "aeon";      // The Dark Heart
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "virgil";    // Dravakar
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "weyward";   // Warden (and its stingers)
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "diana";     // Nyxara (hornet boss)
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "triton";    // The Guardian
    level.gsr_never_doubled[ level.gsr_never_doubled.size ] = "phobos";    // Z-Rex

    // 1 = zombies summoned by a boss (Nyxara's armored agni zombies) keep the
    // +50% like normal armored zombies. 0 = they deal normal damage.
    level.gsr_boss_summons_doubled = 1;

    // v10.0 ------------------------------------
    // Enemy damage multiplier with the Golden Spork (stock 2 = +100%).
    level.gsr_enemy_damage_mult = 1.5;

    // Max health without Juggernog while the Golden Spork is on (stock 150).
    level.gsr_base_health_no_jug = 100;

    // 1 = no armored zombies in normal rounds (they can spawn while a boss
    // is alive). 0 = stock spawning. v10.0: off.
    level.gsr_block_armored_spawns = 0;

    // v10.0: armored zombies deal normal damage to your health, and wear
    // your armor down this much faster (1.5 = +50%, 1 = stock).
    level.gsr_armored_armor_wear_mult = 1.5;
    level.gsr_armored_names = [];
    level.gsr_armored_names[ level.gsr_armored_names.size ] = "armored";
    // v10.0: 1 = armored zombies hit your health exactly as hard as a normal
    // zombie of the same round. 0 = their stock (harder) hits.
    level.gsr_armored_match_normal = 1;
    // Subclass used as the "normal zombie" reference.
    level.gsr_normal_ref_subclass = "zombie_base";
    level.gsr_armored_subclasses = [];
    level.gsr_armored_subclasses[ level.gsr_armored_subclasses.size ] = "zombie_base_armored_light";
    level.gsr_armored_subclasses[ level.gsr_armored_subclasses.size ] = "zombie_base_armored_heavy";
    level.gsr_armored_subclasses[ level.gsr_armored_subclasses.size ] = "zombie_base_armored_agni";
    level.gsr_armored_replacement = "zombie_base";

    // Armor mitigation is multiplied by this (1 = stock). 0.762 gives your
    // example: 50 -> 75 with the relic -> 35 taken with top armor level +
    // Hardened Plates (0.65 + 0.05 = 0.70 stock -> 0.533).
    level.gsr_armor_mitigation_scale = 0.762;

    // 1 = armor wears as if the relic were not there (no extra wear from
    // the +50% or from the mitigation nerf). 0 = no change to wear.
    level.gsr_armor_wear_as_no_relic = 1;

    // v10.0 ------------------------------------
    // Round damage scaling: stock up to this round, slower after it.
    level.rr_scaling_slow_from_round = 51;
    // 2 = steps come every 20 rounds instead of 10. 1 = stock.
    level.rr_scaling_slowdown = 2;
    // 1 = only slow the scaling while the Golden Spork is on. 0 = always.
    level.rr_scaling_spork_only = 0;
    // 1 = when Cursed Reimagined is running, do not touch round scaling at
    // all (its own damage tiers stay exactly as it made them). 0 = slow down
    // whatever scaling Cursed Reimagined leaves on (specials / elites /
    // bosses after 51, and normal zombies' armor damage up to its round-61
    // cap, which would then be reached at round 71).
    level.rr_scaling_skip_cursed_reimagined = 1;
    // v10.0: enemy categories that ALWAYS get this mod's round scaling, even
    // with Cursed Reimagined running (the mod's change wins over CR's for
    // them). Add "elite" / "special" here to include those too.
    level.rr_scaling_cr_priority = [];
    level.rr_scaling_cr_priority[ level.rr_scaling_cr_priority.size ] = "boss";

    // v10.0 LAWYER'S PEN ----------------------
    // 1 = rework on. 0 = stock Lawyer's Pen.
    level.rr_lawyers_pen = 1;
    // 1 = Mimic props drop on odd rounds (1, 3, 5...). 0 = even rounds.
    level.rr_pen_odd_rounds = 1;
    // 1 = clear the relic's Mimic props when a round ends.
    level.rr_pen_clear_on_round_end = 1;

    // v10.0 DRAGON WINGS ----------------------
    // 1 = rework on. 0 = stock Dragon Wings (no power-ups).
    level.rr_dragon_wings = 1;
    // 1 = if no power-up dropped during the round, the round's last zombie
    // drops one. 0 = at most 1 per round, but a round can have none.
    level.rr_wings_guarantee = 0;   // v10.0: no guaranteed last-zombie drop

    // v10.0 ROCKET (no scorestreaks relic) -----
    // 1 = rework on. 0 = stock Rocket.
    level.rr_rocket = 1;
    // Scorestreaks the crafting table may still make with the relic on.
    level.rr_rocket_craft_ok = [];
    level.rr_rocket_craft_ok[ level.rr_rocket_craft_ok.size ] = "zm_bernard_primary";     // Totenreich: Glocke
    level.rr_rocket_craft_ok[ level.rr_rocket_craft_ok.size ] = "zm_bernard_secondary";   // Totenreich: Wunderbarrage
    level.rr_rocket_craft_ok[ level.rr_rocket_craft_ok.size ] = "combat_bow";             // v10.0: Combat Bow (Kowakujo)
    // The scorestreak HUD is hidden while a player is this close to a
    // crafting table (that same switch hides scorestreaks in its list).
    level.rr_rocket_craft_radius = 250;
    // v10.0: maps where the crafting table keeps showing scorestreaks, so the
    // quest ones (Glocke, Wunderbarrage, Combat Bow) can be seen and bought.
    // The menu can only show or hide ALL scorestreaks at once (one switch for
    // the whole type), so the others show there too, but the crafting filter
    // refuses them (only the three above can be crafted).
    level.rr_rocket_show_maps = [];
    level.rr_rocket_show_maps[ level.rr_rocket_show_maps.size ] = "zm_sat_locust";   // Totenreich
    level.rr_rocket_show_maps[ level.rr_rocket_show_maps.size ] = "zm_sat_hornet";   // Kowakujo

    // v10.0 POWER SWITCH ----------------------
    // 1 = rework on. 0 = stock Power Switch.
    level.rr_power_switch = 1;
    // Pools: ref, rarity. Rarities from the game's item spawn entries.
    level.rr_ps_lethals = [];
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_frag", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_semtex", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_c4", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_molotov", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_combataxe", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_cluster_grenade", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_thermobaric_grenade", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_impact_grenade", 2 );
    level.rr_ps_lethals[ level.rr_ps_lethals.size ] = rr_ps_item( "equip_mini_sentry", 2 );
    level.rr_ps_tacticals = [];
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_concussion", 2 );
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_adrenaline", 2 );
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_decoy", 2 );
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_shockstick", 2 );
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_blackhole_bomb", 3 );   // Kazimir
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_monkey_bomb", 3 );
    level.rr_ps_tacticals[ level.rr_ps_tacticals.size ] = rr_ps_item( "equip_gas_grenade", 3 );      // Psych grenade
    // Rarity of items that are not in the pools above (only used to find
    // which pool to switch into).
    level.rr_ps_other_rarity = [];
    level.rr_ps_other_rarity[ "equip_smart_seeker" ] = 2;
    level.rr_ps_other_rarity[ "equip_smoke" ] = 2;

    // v10.0 GRAMOPHONE ------------------------
    // 1 = rework on. 0 = stock Gramophone.
    level.rr_gramophone = 1;
    // Damage multiplier for everything you deal with the relic on (stock 1.25).
    level.rr_gramo_damage_mult = 2;

    // VRILL SPHERE (level.rr_vrill_sphere) -----
    // 1 = reworked (code: VRILL SPHERE REWORK at the end of this file, was
    // the Druid Stone rework): no perk limit; the Mystery Box can give Cymbal
    // Monkeys / LT53 Kazimirs (never one you're holding); they can't be
    // crafted; T.E.D.D. rewards give them half as often. 0 = stock Vrill Sphere.
    level.rr_vrill_sphere = 1;

    // v10.0 STUFFED ELEPHANT ------------------
    // 1 = rework on. 0 = stock Stuffed Elephant.
    level.rr_stuffed_elephant = 1;
    // Regen delay with the relic, in seconds (stock is about 6).
    level.rr_elephant_delay_seconds = 3;

    // v10.0 VALKYRIE HELMET -------------------
    // 1 = rework on. 0 = stock Valkyrie Helmet.
    level.rr_valkyrie_helmet = 1;
    // Max electric fields per round, all players together.
    level.rr_valk_max_per_round = 1;
    // Must match the relic's spawn radius (bundle: 300).
    level.rr_valk_radius = 300;
    // v10.0: 1 = the mod spawns the fields itself (same effect, same damage
    // as stock) and logs each step. 0 = the game spawns them (v10.0 and older).
    level.rr_valk_own_spawn = 0;

    // v10.0 FILM REEL -------------------------
    // 1 = rework on. 0 = stock Film Reel.
    level.rr_film_reel = 1;

    // v10.0 BLOOD VIALS -----------------------
    // 1 = rework on. 0 = stock Blood Vials (augments off).
    level.rr_blood_vials = 1;

    // v10.0 CIVIL PROTECTOR HEAD --------------
    // 1 = rework on. 0 = stock (every 100 kills).
    level.rr_civil_protector = 1;
    // Kills per lost perk.
    level.rr_cph_kills = 350;

    // v10.0 MANGLER HELMET --------------------
    // 1 = rework on. 0 = stock Mangler Helmet.
    level.rr_mangler_helmet = 1;
    // Chance (%) before the swap round that a Legendary tool / PaP 3
    // crystal spawns as an Ultra tool / PaP 4 crystal instead.
    level.rr_mh_upgrade_chance = 25;
    // From this round on it is always swapped.
    level.rr_mh_full_swap_round = 40;

    // v10.0 AGARTHAN DEVICE -------------------
    // 1 = rework on. 0 = stock Agarthan Device.
    level.rr_agarthan = 1;
    // Elemental types used on the changed rounds (armored Agni left out).
    level.rr_ag_types = [];
    level.rr_ag_types[ level.rr_ag_types.size ] = "zombie_base_luna";
    level.rr_ag_types[ level.rr_ag_types.size ] = "zombie_base_toxic";

    // v10.0 MUSIC BOX -------------------------
    // 1 = rework on. 0 = stock Music Box.
    level.rr_music_box = 1;
    // Extra points for a critical kill with the relic on (stock critical
    // kill is 100, so 100 extra = 200). Double Points doubles the bonus too.
    level.rr_mb_crit_kill_bonus = 100;

    // v10.0 MANNEQUIN TURRET -----
    // 1 = the relic only disables TEDD tasks (armor is normal).
    // 0 = stock Mannequin Turret (no armor).
    level.rr_mannequin = 1;

    // v10.0 TEDDY BEAR (level.rr_teddy) -----
    // 1 = round start delay still cut by 75% (stock), but the normal
    // round-end music plays instead of the short relic one.
    level.rr_teddy = 1;

    // v10.0 WRESTLING BELT ------------------
    // 1 = rework on: weapon wall-buys randomize every round even with
    // Cursed Reimagined's Green lock (the stock relic skips locked walls).
    level.rr_wrestling_belt = 1;

    // v10.0 MENU / PAUSE MENU TEXT -----------
    // 1 = tell the Lua file which reworked relics are active (dvar
    // rr_relics), so the pause menu can show their new descriptions.
    level.rr_ui_relic_list = 1;

    // v10.0 DANCING ARNIE (level.rr_dancing_arnie) -----
    // 1 = Dancing Arnie no longer makes perk machines give random perks.
    // Instead it turns on Cursed Reimagined's hard armor (needs CR running):
    // vs normal zombies Turtle Shell blocks half its normal front share and
    // other majors block nothing from the front (back hits unchanged);
    // specials / elites and the boss's own attacks use stock BO7 armor.
    level.rr_dancing_arnie = 1;

    // v10.0 SEED (level.rr_seed) -----
    // 1 = Mystery Box stays on, but each player can only buy from it
    // level.rr_seed_buys times; after that the box stops working for him.
    level.rr_seed = 1;
    level.rr_seed_buys = 2;

    // v10.0 SPIDER FANG (level.rr_spider_fang) -----
    // 1 = perk prices work normally again; Der Wunderfizz is disabled.
    level.rr_spider_fang = 1;

    // v10.0 GONG (level.rr_gong) -----
    // 1 = "No Field Upgrade": while the relic is on, every player's Field
    // Upgrade is removed (and given back on the next spawn if it turns off).
    // 0 = stock Gong (starts charged, only Full Power charges it).
    level.rr_gong = 1;

    // DRUID STONE: stock for now (its rework moved to Vrill Sphere).
    // Kept at 0 so the relic menu shows the stock text.
    level.rr_druid_stone = 0;
    // VRILL SPHERE REWORK values (Monkeys / Kazimirs):
    // % of box rolls for each (1.25 = 1.25%). -1 = one Wonder Weapon's share.
    level.cdt_box_monkey = 1.25;
    level.cdt_box_kazimir = 1.25;
    // % of Monkeys / Kazimirs left out of T.E.D.D. reward chests (50 = half).
    level.cdt_tedd_cut = 50;
    // floating item glow in the box: 3 = Epic (purple)
    level.cdt_box_rarity = 3;
    // box entry used under the hood (Shlogbobble's way)
    level.cdt_box_item = "zm_sat_item_combataxe";
    // 1 = write what happens to kronos/cursedlog/vrill.json (testing)
    level.cdt_box_debug = 0;
    level thread cdt_main();

    // v10.0 FOCUSING STONE (level.rr_stone) -----
    // 1 = classic Quick Revive with the relic: Dying Wish / Last Chance off,
    // QR revives you (solo 3, +1 with Emergency Medkit; coop 1 only with
    // Emergency Medkit), no self revives, solo QR needs no power,
    // QR 500 solo / 1500 coop. 0 = stock Focusing Stone.
    level.rr_stone = 1;
    level.rr_stone_qr_revives = 3;   // Quick Revive revives per match (solo, +1 with Emergency Medkit)
    level.rr_stone_qr_delay = 8;     // seconds down before Quick Revive gets you up
    level.rr_stone_take_qr = 1;      // 1 = Quick Revive perk is lost when it revives you (classic)
    level.rr_stone_revive_text = 0;  // 1 = "Reviving <name>" in the middle of the screen when QR picks you up
    level.rr_stone_revive_bar = 1;   // 1 = stock revive bar fills during the QR wait
    level.rr_stone_revive_bar_state = 6;   // revive bar style (6 = being revived by <name>; try 16 = self revive bar)
    // v10.0 CURSED REIMAGINED REVIVE SYSTEM (on/off: level.cursed_revive in
    // zm_cursed_reimagined.gsc). Solo self revives per match from Quick
    // Revive (+1 with Emergency Medkit).
    level.rr_crr_max = 3;
    level.rr_stone_debug = 0;        // 1 = "[Revive]" lines saved to kronos/revivelog/revive.json
    level.rr_stone_debug_screen = 0; // 1 = also show them on screen

    // 1 = show "Relic Rebalance v10.0 loaded" on screen when you spawn, so you
    // can tell the file is running.
    level.rr_show_loaded = 0;

    // v10.0 TEST: 1 = print what the reworks do on screen as it happens
    // (only on events, never on a timer). 0 = off.
    level.rr_test_print = 0;
    // v10.0 TEST: 1 = one Power Switch line per swap (what you had, what you
    // got). Set to 0 once the counts are right.
    level.rr_ps_print = 0;   // 1 = Power Switch / Mannequin Turret test lines


    // 1 = on-screen list of which enemy types keep / lose the +50%.
    level.gsr_debug = 0;

    // v10.0 CRASH DIAGNOSTICS -----------------
    // 1 = count what every part of the mod does and send a summary to the Lua
    // file each second (shown on screen in a match when its DIAG_HUD = 1).
    level.rr_diag = 0;   // v10.0: debug line off (it builds text every second). 1 = on

    // v10.0 TESTING SWITCHES (crash hunt) -----
    // 1 = Golden Spork rework on (armor / health / zombie damage hooks; these
    //     run in every match, with or without the relic). 0 = all of it off.
    level.rr_spork_rework = 1;
    // 1 = round damage scaling change on (every 20 rounds after 51).
    level.rr_round_scaling = 1;
    // CRASH TEST: 0 = everything as set above.
    //   1 = only GROUP A on:  Golden Spork, round scaling, Rocket, Music Box
    //   2 = only GROUP B on:  Film Reel, Power Switch, Stuffed Elephant,
    //       Dragon Wings, Vrill Sphere, Agarthan, menu relic list
    level.rr_test_half = 0;
    // ------------------------------------------

    if ( level.rr_test_half == 1 )
    {
        level.rr_film_reel = 0;
        level.rr_power_switch = 0;
        level.rr_stuffed_elephant = 0;
        level.rr_dragon_wings = 0;
        level.rr_vrill_sphere = 0;
        level.rr_agarthan = 0;
        level.rr_ui_relic_list = 0;
        level.rr_lawyers_pen = 0;
        level.rr_gramophone = 0;
        level.rr_valkyrie_helmet = 0;
        level.rr_blood_vials = 0;
        level.rr_civil_protector = 0;
        level.rr_mangler_helmet = 0;
    }
    else if ( level.rr_test_half == 2 )
    {
        level.rr_spork_rework = 0;
        level.rr_round_scaling = 0;
        level.rr_rocket = 0;
        level.rr_music_box = 0;
    }

    level.gsr_debug_seen = [];
    level.gsr_spork_on = 0;
    level.rr_dc = [];
    level.rr_dlast = "init";
    level thread rr_diag_watch();
    if ( level.rr_spork_rework >= 1 )
    {
        callback::add( "on_agent_spawned", &gsr_on_agent_spawned );
        callback::add( #"player_spawned", &gsr_on_player_spawned );
        level thread gsr_existing_ai();
        level thread gsr_relic_watch();
        level thread gsr_existing_players();
        level thread gsr_armored_spawn_watch();
        level thread gsr_install_exempt_undo();
    }
    if ( level.rr_round_scaling >= 1 )
    {
        level thread rr_scaling_hook_watch();
    }
    level thread rr_pen_watch();
    level thread rr_wings_watch();
    level thread rr_rocket_watch();
    level thread rr_ps_watch();
    level thread rr_gramo_watch();
    level thread rr_vrill_watch();
    level thread rr_elephant_watch();
    level thread rr_valk_watch();
    level thread rr_film_watch();
    level thread rr_bv_watch();
    level thread rr_cph_watch();
    level thread rr_mh_watch();
    level thread rr_mb_watch();
    level thread rr_wcb_watch();
    level thread rr_mq_hook();
    level thread rr_teddy_hook();
    // v10.0: zm_music picks the round-end music in "on_round_end";
    // "on_round_end_immediate" runs just before it.
    callback::add( "on_round_end_immediate", &rr_teddy_round_end );
    // v10.0: zm_music plays the round-start music here (see rr_teddy_round_end).
    callback::add( "on_round_ai_spawn_started", &rr_teddy_round_music_start );
    level callback::add( #"player_used_item", &rr_egg_used );
    callback::add( "on_round_end", &rr_wb_on_round_end );
    callback::add( "on_zombie_ai_killed", &rr_mb_on_zombie_killed );
    level thread rr_ui_watch();
    level thread rr_arnie_watch();
    level thread rr_seed_hook();
    level thread rr_fang_hook();
    level thread rr_gong_hook();
    level thread rr_stone_watch();
    level thread rr_stone_power_watch();
    level thread rr_crr_watch();
    level thread rr_aug_debug_watch();
    callback::add( "magicbox_used", &rr_seed_box_used );
    callback::add( #"player_spawned", &rr_loaded_message );
    callback::add( "on_round_start", &rr_ag_on_round_start );
    callback::add( "on_agent_spawned", &rr_ag_on_agent_spawned );
    callback::add( "on_round_end", &rr_ps_on_round_end );
    callback::add( "on_round_ai_spawn_started", &rr_wings_on_round_start );
    callback::add( "on_agent_spawned", &rr_wings_on_agent_spawned );
    callback::add( "on_round_last_ai_killed", &rr_wings_on_last_ai_killed );
    callback::add( "on_round_end", &rr_pen_on_round_end );
}

// -------------------- WHO GETS THE +50% --------------------

function private gsr_names( ai )
{
    names = [];
    names[ 0 ] = tolower( "" + ( ai.subclass ?? "" ) );
    names[ 1 ] = tolower( "" + ( ai.archetype ?? "" ) );
    names[ 2 ] = tolower( "" + ( ai.aitype ?? "" ) );
    return names;
}

function private gsr_name_in( ai, list )
{
    names = gsr_names( ai );
    foreach ( key in list )
    {
        foreach ( n in names )
        {
            if ( n != "" && issubstr( n, key ) )
            {
                return true;
            }
        }
    }
    return false;
}

function private gsr_category( ai )
{
    category = ai.aicategory;
    if ( !isdefined( category ) && isdefined( ai.zombieaisettings ) )
    {
        category = ai.zombieaisettings.aicategory;
    }
    return category;
}

// v10.0: armored zombie (zombie_base_armored_light / _heavy / _agni ...).
function private gsr_is_armored( ai )
{
    return isdefined( ai ) && gsr_name_in( ai, level.gsr_armored_names );
}

// True = this enemy should NOT get the Golden Spork's damage bonus.
function private gsr_is_exempt( ai )
{
    if ( !isdefined( ai ) )
    {
        return false;
    }
    if ( gsr_name_in( ai, level.gsr_never_doubled ) )
    {
        return true;
    }
    if ( level.gsr_boss_summons_doubled < 1 && isdefined( ai.spawn_source ) && issubstr( tolower( "" + ai.spawn_source ), "diana" ) )
    {
        return true;   // Nyxara's summoned zombies (spawn_source "diana_summon_zombies_spawn")
    }
    if ( gsr_name_in( ai, level.gsr_always_doubled ) )
    {
        return false;
    }
    category = gsr_category( ai );
    return isdefined( category ) && isdefined( level.gsr_exempt_categories[ category ] );
}

// -------------------- SETUP PER ENEMY --------------------

function private gsr_on_agent_spawned( params )
{
    ent = params.agent;
    if ( isdefined( ent ) )
    {
        ent thread gsr_setup();
    }
}

function private gsr_existing_ai()
{
    wait 1;
    foreach ( ai in getaiarray() )
    {
        if ( isdefined( ai ) && isalive( ai ) )
        {
            ai thread gsr_setup();
        }
    }
}

// Waits for the enemy's own setup (category, stock override), then wraps.
// Re-checks now and then in case the game sets a new override later.
function private gsr_setup()
{
    rr_d( "zombie_setup" );
    self endon( #"death" );
    if ( istrue( self.gsr_watching ) )
    {
        return;
    }
    self.gsr_watching = 1;

    wait 0.5;
    exempt = gsr_is_exempt( self );
    self gsr_debug_report( exempt );
    self gsr_record_normal_ref();
    if ( !exempt && !gsr_is_armored( self ) )
    {
        return;   // normal / hellhound: keeps the +50%, untouched
    }
    // v10.0: bosses, elites and specials are never wrapped. Their own damage
    // override (Veytharion's missile / Tessie rules, ...) stays untouched;
    // the Golden Spork x2 is undone for them in gsr_exempt_undo() instead.
    if ( !gsr_is_armored( self ) )
    {
        return;
    }

    while ( true )
    {
        // v10.0: no Golden Spork -> the enemy keeps its own damage override
        // (e.g. Veytharion's Tessie / missile rules), not wrapped by us.
        if ( !istrue( level.gsr_spork_on ) )
        {
            if ( self.ai_attack_damage_override === &gsr_override )
            {
                self.ai_attack_damage_override = self.gsr_orig_override;
            }
            self.gsr_wrapped = 0;
            wait 0.25;
            continue;
        }
        if ( !istrue( self.gsr_wrapped ) || !( self.ai_attack_damage_override === &gsr_override ) )
        {
            // Keep whatever the game put there (if anything) and call it first.
            if ( isdefined( self.ai_attack_damage_override ) && !( self.ai_attack_damage_override === &gsr_override ) )
            {
                self.gsr_orig_override = self.ai_attack_damage_override;
            }
            self.ai_attack_damage_override = &gsr_override;
            self.gsr_wrapped = 1;
        }
        // v10.0: bosses set their own override during the fight (Veytharion's
        // missiles: zombie_hermes_missile.gsc), so re-check quickly.
        wait 0.25;
    }
}

// v10.0: remember what a normal zombie hits for (it changes with the round,
// and Cursed Reimagined pins it), from the latest normal zombie to spawn.
function private gsr_record_normal_ref()
{
    if ( tolower( "" + ( self.subclass ?? "" ) ) != level.gsr_normal_ref_subclass )
    {
        return;
    }
    if ( isdefined( self.melee_damage ) && self.melee_damage > 0 )
    {
        level.gsr_ref_melee = self.melee_damage;
    }
}

// v10.0: multiplier that turns this armored zombie's hit into a normal
// zombie's hit. Fallback before any normal zombie spawned: base 30 / 35.
function private gsr_armored_ratio( attacker )
{
    if ( level.gsr_armored_match_normal < 1 )
    {
        return 1;
    }
    if ( isdefined( level.gsr_ref_melee ) && isdefined( attacker.melee_damage ) && attacker.melee_damage > 0 )
    {
        ratio = level.gsr_ref_melee / attacker.melee_damage;
    }
    else
    {
        ratio = 30 / 35;
    }
    if ( ratio > 1 )
    {
        ratio = 1;   // never make an armored zombie hit harder than stock
    }
    return ratio;
}

// Called by zm_player_damage.gsc right after the relic multiplier:
// [[ override ]]( idamage, attacker, objweapon, smeansofdeath, vpoint )
// v10.0: zm_player_damage::on_zm_player_damage() multiplies AI hits by the
// relic's value (level.var_3f27e31a208b760f), runs the attacker's own
// ai_attack_damage_override, then takes
//   callsharedfunc( #"zm", #"hash_364bf98dfc68dd24", dmg_struct ) ?? idamage
// (no stock script registers that one). It is used here to give bosses,
// elites and specials back their normal damage while the Golden Spork is on,
// without wrapping their override. Any function already registered there is
// kept and called first.
function private gsr_install_exempt_undo()
{
    level endon( #"game_ended" );
    wait 1;
    if ( istrue( level.gsr_exempt_undo_hooked ) )
    {
        return;
    }
    if ( utility::issharedfuncdefined( #"zm", #"hash_364bf98dfc68dd24" ) )
    {
        level.gsr_orig_exempt_hook = utility::getsharedfunc( #"zm", #"hash_364bf98dfc68dd24" );
    }
    utility::registersharedfunc( #"zm", #"hash_364bf98dfc68dd24", &gsr_exempt_undo );
    level.gsr_exempt_undo_hooked = 1;
}

function private gsr_exempt_undo( dmg_struct )
{
    idamage = dmg_struct.idamage;
    if ( isdefined( level.gsr_orig_exempt_hook ) )
    {
        idamage = self [[ level.gsr_orig_exempt_hook ]]( dmg_struct ) ?? idamage;
    }
    mult = level.var_3f27e31a208b760f;
    if ( !istrue( level.gsr_spork_on ) || !isdefined( idamage ) || !isdefined( mult ) || mult <= 1 )
    {
        return idamage;
    }
    attacker = dmg_struct.eattacker;
    if ( isdefined( attacker ) && isdefined( attacker.gunner ) )
    {
        attacker = attacker.gunner;
    }
    if ( !isdefined( attacker ) || !isai( attacker ) || gsr_is_armored( attacker ) || !gsr_is_exempt( attacker ) )
    {
        return idamage;
    }
    undone = int( idamage / mult );
    if ( idamage > 0 && undone < 1 )
    {
        undone = 1;
    }
    return undone;
}

function gsr_override( idamage, attacker, objweapon, smeansofdeath, vpoint )
{
    rr_d( "spork_hit" );
    if ( isdefined( attacker ) && isdefined( attacker.gsr_orig_override ) )
    {
        // self = the player who was hit (stock overrides such as Veytharion's
        // missile scaling read self.origin / self.vehicle).
        idamage = self [[ attacker.gsr_orig_override ]]( idamage, attacker, objweapon, smeansofdeath, vpoint );
    }

    mult = level.var_3f27e31a208b760f;
    if ( !isdefined( idamage ) || !isdefined( mult ) || mult <= 1 )
    {
        return idamage;   // no Golden Spork: unchanged
    }

    // v10.0: armored zombie -> same health damage as a normal zombie. The
    // ratio is remembered so the armor code can keep their armor damage.
    if ( isdefined( attacker ) && gsr_is_armored( attacker ) )
    {
        ratio = gsr_armored_ratio( attacker );
        self.gsr_eq_ratio = ratio;
        self.gsr_eq_attacker = attacker;
        self.gsr_eq_time = gettime();
        if ( ratio != 1 )
        {
            scaled = int( idamage * ratio );
            if ( idamage > 0 && scaled < 1 )
            {
                scaled = 1;
            }
            idamage = scaled;
        }
        return idamage;   // keeps the relic's +50%
    }

    if ( !isdefined( attacker ) || !gsr_is_exempt( attacker ) )
    {
        return idamage;
    }

    undone = int( idamage / mult );
    if ( idamage > 0 && undone < 1 )
    {
        undone = 1;
    }
    return undone;
}

// -------------------- DEBUG --------------------

function private gsr_debug_report( exempt )
{
    if ( level.gsr_debug < 1 )
    {
        return;
    }
    key = "" + ( self.subclass ?? "?" );
    if ( isdefined( level.gsr_debug_seen[ key ] ) )
    {
        return;
    }
    level.gsr_debug_seen[ key ] = 1;

    msg = "^2gets +50%";
    if ( gsr_is_armored( self ) )
    {
        msg = "^6+50% (normal zombie damage), more armor wear";
    }
    else if ( exempt )
    {
        msg = "^3normal damage";
    }
    cat = gsr_category( self );
    if ( !isdefined( cat ) )
    {
        cat = "?";
    }
    text = "^5[Relic Rebalance] ^7" + key + " (" + cat + ") -> " + msg;
    if ( isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p iprintln( text );
            }
        }
    }
}

// =====================================================================
// v10.0: RELIC WATCH  (x2 -> x1.5, and "is the Golden Spork on?")
// =====================================================================

function private gsr_relic_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        val = level.var_3f27e31a208b760f;
        if ( isdefined( val ) && val == 2 )
        {
            // The relic just switched on (or the game re-applied it).
            level.var_3f27e31a208b760f = level.gsr_enemy_damage_mult;
            level.gsr_spork_on = 1;
        }
        else if ( istrue( level.gsr_spork_on ) && isdefined( val ) && val == level.gsr_enemy_damage_mult )
        {
            // still on, already ours
        }
        else
        {
            level.gsr_spork_on = isdefined( val ) && val > 1;
        }
        wait 0.1;
    }
}

// =====================================================================
// v10.0: PLAYERS  (100 health without Jug, armor hooks)
// =====================================================================

function private gsr_existing_players()
{
    level endon( #"game_ended" );
    // v10.0: keeps checking, so a player whose spawn callback was missed
    // (joined during load, hot join) still gets the health / armor loop.
    while ( true )
    {
        if ( isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                if ( isdefined( p ) && !istrue( p.gsr_loop_running ) )
                {
                    p thread gsr_player_loop();
                }
            }
        }
        wait 2;
    }
}

function private gsr_on_player_spawned( params )
{
    self thread gsr_player_loop();
}

function private gsr_has_jug()
{
    if ( !utility::issharedfuncdefined( #"zombie_perks", #"has_zombie_perk" ) )
    {
        return undefined;   // perks not ready yet
    }
    return istrue( self utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_juggernog" ) );
}

function private gsr_has_augment( name )
{
    if ( !utility::issharedfuncdefined( #"zombie", #"player_has_augment" ) )
    {
        return false;
    }
    return istrue( self utility::callsharedfunc( #"zombie", #"player_has_augment", name ) );
}

function private gsr_player_loop()
{
    self endon( #"disconnect" );
    self notify( #"gsr_player_loop" );
    self endon( #"gsr_player_loop" );
    self.gsr_loop_running = 1;

    while ( true )
    {
        if ( isalive( self ) )
        {
            self gsr_health_tick();
            // v10.0: the armor hooks are only installed while the Golden Spork
            // is on; otherwise the game's / Cursed Reimagined's own armor
            // hooks are put back untouched.
            if ( istrue( level.gsr_spork_on ) )
            {
                self gsr_armor_hook_tick();
            }
            else
            {
                self gsr_armor_unhook();
            }
        }
        wait 0.25;
    }
}

function private gsr_set_max_health( n )
{
    self.maxhealth = n;
    if ( self.health > n )
    {
        self.health = n;
    }
    self callback::callback( "on_player_max_health_change", { #new_max_health:n } );
}

function private gsr_health_tick()
{
    rr_d( "health_tick" );
    has_jug = self gsr_has_jug();
    if ( !isdefined( has_jug ) )
    {
        self gsr_health_debug( "perks not ready" );
        return;
    }
    target = level.gsr_base_health_no_jug;

    if ( istrue( level.gsr_spork_on ) && !has_jug )
    {
        // v10.0: no longer needs the max health to equal the match-rules
        // value. Anything above 100 is cut, unless an overheal (health
        // overcharge) is running right now - that one cleans itself up and
        // the next tick cuts it then.
        overcharged = isdefined( self.health_overcharge_data ) && isnumber( self.health_overcharge_data.overcharged_max_health );
        if ( !overcharged && isdefined( self.maxhealth ) && self.maxhealth > target )
        {
            self gsr_set_max_health( target );
            self.gsr_health_cut = 1;
            self gsr_health_debug( "cut to " + target );
        }
    }
    else if ( istrue( self.gsr_health_cut ) )
    {
        // Relic switched off: give the stock base back (Jug sets its own).
        if ( !has_jug && self.maxhealth == target )
        {
            stock_base = int( getmatchrulesdata( "commonOption", "maxHealth" ) );
            if ( !isdefined( stock_base ) || stock_base <= target )
            {
                stock_base = 150;
            }
            self gsr_set_max_health( stock_base );
        }
        self.gsr_health_cut = undefined;
    }
    self gsr_health_debug( "" );
}

// v10.0: level.gsr_debug = 1 shows what the health check sees (when it
// changes), so a wrong max health can be traced.
function private gsr_health_debug( note )
{
    if ( level.gsr_debug < 1 )
    {
        return;
    }
    jug = self gsr_has_jug();
    text = "^5[Relic Rebalance] ^7health: spork " + ( istrue( level.gsr_spork_on ) ? "^2on" : "^1off" )
        + "^7 (mult " + ( level.var_3f27e31a208b760f ?? "none" ) + ") jug " + ( isdefined( jug ) ? ( jug ? "yes" : "no" ) : "?" )
        + " max " + ( self.maxhealth ?? "?" );
    if ( note != "" )
    {
        text += " -> " + note;
    }
    if ( self.gsr_last_health_debug === text )
    {
        return;
    }
    self.gsr_last_health_debug = text;
    self iprintln( text );
}

// v10.0: removes our armor wrappers and gives back what they wrapped.
function private gsr_armor_unhook()
{
    if ( self.callback_armor_damage_override === &gsr_armor_absorb )
    {
        self.callback_armor_damage_override = self.gsr_orig_armor_absorb;
        self.gsr_orig_armor_absorb = undefined;
    }
    if ( self.callback_armor_post_damage_override === &gsr_armor_post )
    {
        self.callback_armor_post_damage_override = self.gsr_orig_armor_post;
        self.gsr_orig_armor_post = undefined;
    }
    self.gsr_wear_scale = undefined;
}

// Keeps our armor hooks installed, wrapping anything the game put there.
function private gsr_armor_hook_tick()
{
    rr_d( "armor_hook_tick" );
    if ( !( self.callback_armor_damage_override === &gsr_armor_absorb ) )
    {
        if ( isdefined( self.callback_armor_damage_override ) )
        {
            self.gsr_orig_armor_absorb = self.callback_armor_damage_override;
        }
        self.callback_armor_damage_override = &gsr_armor_absorb;
    }
    if ( !( self.callback_armor_post_damage_override === &gsr_armor_post ) )
    {
        if ( isdefined( self.callback_armor_post_damage_override ) )
        {
            self.gsr_orig_armor_post = self.callback_armor_post_damage_override;
        }
        self.callback_armor_post_damage_override = &gsr_armor_post;
    }
}

// =====================================================================
// v10.0: ARMOR
// =====================================================================

// Stock zm_armor.gsc armor_damage_absorbed() mitigation, recomputed.
function private gsr_stock_mitigation( eattacker )
{
    b = level.armormetadatabundle;
    lv1 = 0.45;
    lv2 = 0.58;
    lv3 = 0.65;
    if ( isdefined( b ) )
    {
        lv1 = b.var_6e36edafe33fcbbd ?? 0.45;
        lv2 = b.var_e1ccf0a99db550c ?? 0.58;
        lv3 = b.var_28630d21f2687b7b ?? 0.65;
    }
    mit = lv1;
    if ( self.platecarrierlevel === 2 )
    {
        mit = lv2;
    }
    else if ( self.platecarrierlevel === 3 )
    {
        mit = lv3;
    }
    if ( istrue( self gsr_has_jug() ) && self gsr_has_augment( #"juggernog_thicker_plates" ) )
    {
        mit += level.zombie_augments[ #"juggernog_thicker_plates" ].var_fcd4c396ce615ccc ?? 0;
    }
    if ( isdefined( eattacker ) && isdefined( eattacker.armormitigationmultiplier ) )
    {
        mit *= eattacker.armormitigationmultiplier;
    }
    return mit;
}

// Did the game multiply this hit by the relic (and leave it multiplied)?
function private gsr_hit_mult( eattacker )
{
    if ( !isdefined( eattacker ) || !isai( eattacker ) || isplayer( eattacker ) )
    {
        return 1;
    }
    mult = level.var_3f27e31a208b760f;
    if ( !isdefined( mult ) || mult <= 1 )
    {
        return 1;
    }
    attacker = eattacker.gunner ?? eattacker;
    if ( gsr_is_exempt( attacker ) )
    {
        return 1;   // our override already took the bonus back off
    }
    return mult;
}

// Same test zm_armor.gsc uses for Turtle Shell (hit from behind = full block).
function private gsr_turtle_shell_hit( eattacker, einflictor, smeansofdeath )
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
    if ( !istrue( self gsr_has_jug() ) || !self gsr_has_augment( #"juggernog_turtle_shell" ) )
    {
        return false;
    }
    org = eattacker.turtle_shell_attack_origin ?? eattacker.origin;
    if ( !isdefined( org ) || org == self.origin )
    {
        return false;
    }
    dir = vectornormalize( org - self.origin );
    fwd = vectornormalize( anglestoforward( self.angles ) );
    return vectordot( fwd, dir ) <= 0;
}

// self = player. Returns how much of the hit the armor absorbs.
// zm_armor.gsc: damagepassed = damage - absorbed.
function gsr_armor_absorb( damage, eattacker, einflictor, smeansofdeath )
{
    rr_d( "armor_absorb" );
    if ( isdefined( eattacker ) && eattacker == self )
    {
        rr_ev( "armor: self hit " + ( smeansofdeath ?? "?" ) + " " + ( isdefined( damage ) ? int( damage ) : -1 ) );
    }
    self.gsr_wear_scale = undefined;

    if ( isdefined( self.gsr_orig_armor_absorb ) )
    {
        absorbed = self [[ self.gsr_orig_armor_absorb ]]( damage, eattacker, einflictor, smeansofdeath );
    }
    else
    {
        absorbed = damage * self gsr_stock_mitigation( eattacker );
    }

    if ( !istrue( level.gsr_spork_on ) || !isdefined( absorbed ) || !isdefined( damage ) || damage <= 0 )
    {
        return absorbed;
    }

    hit_mult = gsr_hit_mult( eattacker );
    new_absorbed = absorbed * level.gsr_armor_mitigation_scale;

    // v10.0: armored zombies wear armor faster than stock.
    // v10.0: and their armor damage is based on their stock (pre-match) hit.
    wear_bonus = 1;
    real_attacker = undefined;
    if ( isdefined( eattacker ) )
    {
        real_attacker = eattacker.gunner ?? eattacker;
    }
    if ( isdefined( real_attacker ) && gsr_is_armored( real_attacker ) )
    {
        wear_bonus = level.gsr_armored_armor_wear_mult;
        if ( isdefined( self.gsr_eq_ratio ) && self.gsr_eq_ratio > 0 && self.gsr_eq_attacker === real_attacker && self.gsr_eq_time === gettime() )
        {
            wear_bonus /= self.gsr_eq_ratio;
        }
    }
    self.gsr_eq_ratio = undefined;
    self.gsr_eq_attacker = undefined;

    if ( level.gsr_armor_wear_as_no_relic >= 1 )
    {
        if ( self gsr_turtle_shell_hit( eattacker, einflictor, smeansofdeath ) )
        {
            // Turtle Shell blocks the whole hit; only undo the relic bonus.
            self.gsr_wear_scale = wear_bonus / hit_mult;
        }
        else if ( new_absorbed > 0 )
        {
            // Wear = what this hit would have worn without the relic.
            self.gsr_wear_scale = ( absorbed * wear_bonus / hit_mult ) / new_absorbed;
        }
    }
    return new_absorbed;
}

// self = player. Returns how much armor health the hit removes. Runs after
// the game's own adjustments (Durable Plates, Turtle Shell halving, ...).
function gsr_armor_post( damageabsorbed, attacker, smeansofdeath )
{
    rr_d( "armor_post" );
    if ( isdefined( self.gsr_orig_armor_post ) )
    {
        damageabsorbed = self [[ self.gsr_orig_armor_post ]]( damageabsorbed, attacker, smeansofdeath );
    }
    if ( isdefined( self.gsr_wear_scale ) && isdefined( damageabsorbed ) )
    {
        damageabsorbed *= self.gsr_wear_scale;
    }
    self.gsr_wear_scale = undefined;
    return damageabsorbed;
}

// =====================================================================
// v10.0: NO ARMORED ZOMBIES OUTSIDE BOSS FIGHTS
// =====================================================================

function private gsr_boss_alive()
{
    foreach ( ai in getaiarray() )
    {
        if ( !isdefined( ai ) || !isalive( ai ) )
        {
            continue;
        }
        if ( gsr_category( ai ) === "boss" )
        {
            return true;
        }
        // Boss names as a backup ("weyward" also matches the Warden's
        // stingers, which only exist during its fight).
        if ( gsr_name_in( ai, level.gsr_never_doubled ) )
        {
            return true;
        }
    }
    return false;
}

function private gsr_armored_spawn_watch()
{
    level endon( #"game_ended" );
    level.gsr_armored_blocked = 0;
    level.gsr_saved_overrides = [];

    while ( !isdefined( level.var_a009ab14ee0d3223 ) )
    {
        wait 0.5;
    }

    while ( true )
    {
        want = level.gsr_block_armored_spawns >= 1 && istrue( level.gsr_spork_on ) && !gsr_boss_alive();
        if ( want && !level.gsr_armored_blocked )
        {
            gsr_block_armored( 1 );
        }
        else if ( !want && level.gsr_armored_blocked )
        {
            gsr_block_armored( 0 );
        }
        wait 0.5;
    }
}

function private gsr_block_armored( on )
{
    rs = level.var_a009ab14ee0d3223;
    if ( !isdefined( rs.aitypeoverridemap ) )
    {
        rs.aitypeoverridemap = [];
    }

    foreach ( sub in level.gsr_armored_subclasses )
    {
        if ( on )
        {
            // Keep whatever the game had there so it can be put back.
            level.gsr_saved_overrides[ sub ] = rs.aitypeoverridemap[ sub ];
            rs.aitypeoverridemap[ sub ] = [ level.gsr_armored_replacement ];
        }
        else
        {
            rs.aitypeoverridemap[ sub ] = level.gsr_saved_overrides[ sub ];
        }
    }
    gsr_fog_armored( on );
    level.gsr_armored_blocked = on;

    if ( level.gsr_debug >= 1 && isdefined( level.players ) )
    {
        text = "^5[Relic Rebalance] ^7armored zombie spawns " + ( on ? "^3blocked" : "^2allowed" );
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p iprintln( text );
            }
        }
    }
}

// Fog spawning (zm_fog_spawning.gsc) rolls its own armored chance.
function private gsr_fog_armored( on )
{
    fog = level.var_33df283475cc8d48;
    if ( !isdefined( fog ) )
    {
        return;
    }
    if ( on )
    {
        if ( !isdefined( level.gsr_fog_saved ) )
        {
            level.gsr_fog_saved = [ fog.var_796d2c1d76f03505, fog.var_323e6700f1834c22, fog.lategamearmoredzombiechance ];
        }
        fog.var_796d2c1d76f03505 = 0;
        fog.var_323e6700f1834c22 = 0;
        fog.lategamearmoredzombiechance = 0;
    }
    else if ( isdefined( level.gsr_fog_saved ) )
    {
        fog.var_796d2c1d76f03505 = level.gsr_fog_saved[ 0 ];
        fog.var_323e6700f1834c22 = level.gsr_fog_saved[ 1 ];
        fog.lategamearmoredzombiechance = level.gsr_fog_saved[ 2 ];
        level.gsr_fog_saved = undefined;
    }
}

// =====================================================================
// v10.0: ROUND DAMAGE SCALING  (every 20 rounds instead of 10 after 51)
// =====================================================================

// v10.0: true = this enemy always gets this mod's round scaling, even with
// Cursed Reimagined running. self = the enemy being scaled.
function rr_scaling_has_priority()
{
    category = gsr_category( self );
    if ( isdefined( category ) && arraycontains( level.rr_scaling_cr_priority, category ) )
    {
        return true;
    }
    // Boss names as a backup, in case the category is not readable yet.
    return arraycontains( level.rr_scaling_cr_priority, "boss" ) && gsr_name_in( self, level.gsr_never_doubled );
}

// The round number the game's step tables should see. self = the enemy.
function rr_scaled_round( real_round )
{
    start = level.rr_scaling_slow_from_round;
    slow = level.rr_scaling_slowdown;
    if ( !isdefined( real_round ) || real_round <= start || slow <= 1 )
    {
        return real_round;
    }
    if ( level.rr_scaling_spork_only >= 1 && !istrue( level.gsr_spork_on ) )
    {
        return real_round;
    }
    // v10.0: Cursed Reimagined runs its own damage tiers; leave them alone...
    // v10.0: ...except for bosses (and any category listed in
    // level.rr_scaling_cr_priority), which always get this mod's scaling.
    if ( level.rr_scaling_skip_cursed_reimagined >= 1 && istrue( level.cursed_damage_tier_hooked ) && !( self rr_scaling_has_priority() ) )
    {
        return real_round;
    }
    return start + int( ( real_round - start ) / slow );
}

// Installs our wrapper on the game's damage scaling function ONCE, keeping
// whatever was there (stock, or Cursed Reimagined's wrapper) and calling it.
// v10.0: never re-wraps. Cursed Reimagined also wraps this function; if it
// installs after us it wraps OUR wrapper, and re-wrapping it again would make
// the two call each other forever. Installing once avoids that.
function private rr_scaling_hook_watch()
{
    level endon( #"game_ended" );
    if ( istrue( level.rr_scaling_hooked ) )
    {
        return;
    }
    for ( i = 0; i < 600 && !utility::issharedfuncdefined( #"zombie", #"hash_e27e55920dabe660" ); i++ )
    {
        waitframe();
    }
    if ( !utility::issharedfuncdefined( #"zombie", #"hash_e27e55920dabe660" ) )
    {
        return;
    }
    current = utility::getsharedfunc( #"zombie", #"hash_e27e55920dabe660" );
    if ( !isdefined( current ) || current === &rr_damage_scaling )
    {
        return;
    }
    level.rr_orig_scaling = current;
    utility::registersharedfunc( #"zombie", #"hash_e27e55920dabe660", &rr_damage_scaling );
    level.rr_scaling_hooked = 1;
}

// self = the zombie. Same signature as damage_scaling_round.gsc.
function rr_damage_scaling( fixed_round_number )
{
    rr_d( "round_scaling" );
    if ( !isdefined( level.rr_orig_scaling ) )
    {
        return;
    }
    scaled = self rr_scaled_round( fixed_round_number );
    if ( !isdefined( scaled ) || scaled === fixed_round_number )
    {
        return self [[ level.rr_orig_scaling ]]( fixed_round_number );
    }

    // Real round first, to keep the non-damage values (max attackers and
    // the round-55 flag) exactly stock...
    self [[ level.rr_orig_scaling ]]( fixed_round_number );
    keep_attackers = self.var_577dec43cf1caedf;
    keep_flag = self.var_f1cb4f6133640cfe;

    // ...then the damage multipliers from the slower round.
    result = self [[ level.rr_orig_scaling ]]( scaled );
    self.var_577dec43cf1caedf = keep_attackers;
    self.var_f1cb4f6133640cfe = keep_flag;
    return result;
}

// =====================================================================
// v10.0: LAWYER'S PEN  (Mimic props every other round, cleared at round end)
// =====================================================================

// The relic's Mimic settings struct, if the Lawyer's Pen is active.
function private rr_pen_params()
{
    mm = level.zm_mode_modifiers;
    if ( !isdefined( mm ) || !istrue( mm.var_17778bfafdc97691 ) )
    {
        return undefined;
    }
    return mm.var_893592d56948086f;
}

function private rr_pen_round_allows( round )
{
    odd = ( round % 2 ) == 1;
    if ( level.rr_pen_odd_rounds >= 1 )
    {
        return odd;
    }
    return !odd;
}

// Turns the relic's drop chance off on the rounds without Mimics and puts
// the stock chance back on the rounds with them.
function private rr_pen_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        params = rr_pen_params();
        if ( isdefined( params ) && !istrue( level.rr_pen_seen ) )
        {
            level.rr_pen_seen = 1;
            rr_ev( "Pen: relic active, chance " + ( params.mimic_spawn_chance ?? "?" ) + " limit " + ( params.mimic_spawn_limit ?? "?" ) + " on map " + ( level.var_7376e4ac664af8e0 ?? "undef" ) + " prop system " + utility::issharedfuncdefined( #"mimic_prop", #"hash_652981ac6cb6e8c9" ) );
        }
        if ( isdefined( params ) )
        {
            // Remember the relic's own chance once (stock 10).
            if ( !isdefined( level.rr_pen_stock_chance ) && isdefined( params.mimic_spawn_chance ) && params.mimic_spawn_chance > 0 )
            {
                level.rr_pen_stock_chance = params.mimic_spawn_chance;
            }
            stock = level.rr_pen_stock_chance ?? 10;

            want = stock;
            if ( level.rr_lawyers_pen >= 1 && !rr_pen_round_allows( zm_utility::get_round_number() ) )
            {
                want = 0;
            }
            if ( !( params.mimic_spawn_chance === want ) )
            {
                params.mimic_spawn_chance = want;
                rr_pen_debug( "round " + zm_utility::get_round_number() + ": mimic drops " + ( want > 0 ? "^2on" : "^1off" ) );
            }
        }
        wait 0.5;
    }
}

function private rr_pen_on_round_end( params )
{
    if ( level.rr_lawyers_pen < 1 || level.rr_pen_clear_on_round_end < 1 )
    {
        return;
    }
    if ( !isdefined( rr_pen_params() ) )
    {
        return;
    }
    level thread rr_pen_clear_props();
}

// Removes every Mimic prop the relic left on the map.
function rr_pen_clear_props()
{
    rr_d( "pen_clear" );
    if ( !utility::issharedfuncdefined( #"mimic_prop", #"clean_up_prop" ) )
    {
        return;
    }
    props = [];
    if ( isdefined( level.mimic_trap_props ) )
    {
        props = arraycombine( props, level.mimic_trap_props );
    }
    if ( isdefined( level.spawned_mimic_props ) )
    {
        props = arraycombine( props, level.spawned_mimic_props );
    }

    cleared = 0;
    seen = [];
    foreach ( prop in props )
    {
        if ( !isdefined( prop ) || !istrue( prop.from_zmmodifier_prop ) || isdefined( seen[ prop getentitynumber() ] ) )
        {
            continue;
        }
        seen[ prop getentitynumber() ] = 1;
        // Same bookkeeping the game does before its own cleanup.
        if ( isdefined( level.var_7376e4ac664af8e0 ) )
        {
            level.var_7376e4ac664af8e0 = maxint( 0, level.var_7376e4ac664af8e0 - 1 );
        }
        level thread utility::callsharedfunc( #"mimic_prop", #"clean_up_prop", prop, 1 );
        cleared++;
    }
    if ( cleared > 0 )
    {
        rr_pen_debug( "round end: cleared " + cleared + " mimic prop(s)" );
    }
}

function private rr_pen_debug( text )
{
    rr_ev( "Pen: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Lawyer's Pen: " + text );
        }
    }
}

// =====================================================================
// v10.0: DRAGON WINGS  (1 power-up per round, full cycle before repeats)
// =====================================================================

function private rr_wings_on()
{
    return level.rr_dragon_wings >= 1 && istrue( level.rr_wings_active );
}

// Watches for the relic, takes over from its "no power-ups" switch, keeps
// the per-round cap at 1 and keeps the next pick queued from the cycle.
function private rr_wings_watch()
{
    level endon( #"game_ended" );
    level.rr_wings_round_drops = 0;
    level thread rr_wings_drop_listener();

    while ( true )
    {
        mm = level.zm_mode_modifiers;
        root = level.powerups_root;
        if ( isdefined( mm ) && istrue( mm.zmmodedisablepowerups ) && level.rr_dragon_wings >= 1 )
        {
            // The relic just switched power-ups off: power-ups back on,
            // this mod limits them instead.
            level.rr_wings_active = 1;
            mm.zmmodedisablepowerups = 0;
            rr_wings_debug( "active" );
        }

        if ( rr_wings_on() && isdefined( root ) && isdefined( root.powerup_vars ) )
        {
            if ( !isdefined( level.rr_wings_stock_max ) )
            {
                level.rr_wings_stock_max = root.powerup_vars[ "powerup_drop_max_per_round" ];
            }
            // v10.0: the ORDER is the game's own classic cycle (WaW / BO1 /
            // BO3: the list is shuffled, dropped in order, reshuffled when it
            // runs out, never starting with the one that just dropped). This
            // only sets how many can drop.
            if ( rr_wings_boss_active() )
            {
                // v10.0: final encounters drop power-ups like normal.
                root.powerup_vars[ "powerup_drop_max_per_round" ] = level.rr_wings_stock_max;
            }
            else if ( istrue( level.rr_wings_reward_round ) )
            {
                // v10.0: max ammo round: nothing drops from kills, only the
                // round's max ammo at the end.
                root.powerup_vars[ "powerup_drop_max_per_round" ] = 0;
            }
            else
            {
                root.powerup_vars[ "powerup_drop_max_per_round" ] = 1;
            }
            rr_wings_hook_bonus_drops();
        }
        wait 0.25;
    }
}

// v10.0: true while a final encounter (boss fight) is on: a boss is alive.
function private rr_wings_boss_active()
{
    if ( !isdefined( level.rr_wings_bosses ) )
    {
        return false;
    }
    level.rr_wings_bosses = arrayremoveundefined( level.rr_wings_bosses );
    foreach ( b in level.rr_wings_bosses )
    {
        if ( isdefined( b ) && isalive( b ) )
        {
            return true;
        }
    }
    return false;
}

function private rr_wings_on_agent_spawned( params )
{
    rr_d( "wings_agent" );
    agent = undefined;
    if ( isdefined( params ) && isdefined( params.agent ) )
    {
        agent = params.agent;
    }
    else
    {
        agent = self;
    }
    if ( !isdefined( agent ) || !( agent.aicategory === "boss" ) )
    {
        return;
    }
    if ( !isdefined( level.rr_wings_bosses ) )
    {
        level.rr_wings_bosses = [];
    }
    level.rr_wings_bosses[ level.rr_wings_bosses.size ] = agent;
}

// v10.0: special "bonus" drops (elites etc.) ignore the per-round cap. With
// the relic they only happen when no power-up has dropped yet this round
// (they use the cycle's pick, so the order holds), never on max ammo rounds;
// in final encounters they work like normal.
function private rr_wings_hook_bonus_drops()
{
    rr_d( "wings_hookcheck" );
    list = level.var_1db3142b2dbcd1a9;
    if ( !isdefined( list ) || !isarray( list ) )
    {
        return;
    }
    if ( list.size == 1 && list[ 0 ] === &rr_wings_bonus_check )
    {
        return;
    }
    if ( !isdefined( level.rr_wings_bonus_funcs ) )
    {
        level.rr_wings_bonus_funcs = [];
    }
    foreach ( f in list )
    {
        if ( isdefined( f ) && !( f === &rr_wings_bonus_check ) && !arraycontains( level.rr_wings_bonus_funcs, f ) )
        {
            level.rr_wings_bonus_funcs[ level.rr_wings_bonus_funcs.size ] = f;
        }
    }
    level.var_1db3142b2dbcd1a9 = [ &rr_wings_bonus_check ];
}

function rr_wings_bonus_check( params )
{
    rr_d( "wings_bonus" );
    result = undefined;
    if ( isdefined( level.rr_wings_bonus_funcs ) )
    {
        foreach ( f in level.rr_wings_bonus_funcs )
        {
            result = [[ f ]]( params );
            if ( istrue( result ) )
            {
                break;
            }
        }
    }
    if ( !istrue( result ) || !rr_wings_on() || rr_wings_boss_active() )
    {
        return result;
    }
    if ( istrue( level.rr_wings_reward_round ) || level.rr_wings_round_drops > 0 )
    {
        return false;
    }
    return result;
}

// Every power-up the map can drop as a regular kill drop.
function private rr_wings_all_powerups()
{
    root = level.powerups_root;
    all = [];
    if ( !isdefined( root ) || !isdefined( root.powerup_drop_array ) )
    {
        return all;
    }
    foreach ( ref in root.powerup_drop_array )
    {
        if ( isdefined( ref ) && !arraycontains( all, ref ) )
        {
            all[ all.size ] = ref;
        }
    }
    return all;
}

function private rr_wings_can_drop_now( ref )
{
    root = level.powerups_root;
    if ( !isdefined( root.powerups ) || !isdefined( root.powerups[ ref ] ) )
    {
        return false;
    }
    info = root.powerups[ ref ];
    if ( !isdefined( info.func_should_drop_with_regular_powerups ) )
    {
        return true;
    }
    ok = [[ info.func_should_drop_with_regular_powerups ]]();
    return istrue( ok );
}

// v10.0: next power-up from the game's own cycle (same as the game's
// get_available_next_powerup: step through the shuffled list, reshuffle at
// the end so the new order never starts with the last one, skip any that
// can't drop right now).
function private rr_wings_cycle_next()
{
    root = level.powerups_root;
    if ( !isdefined( root ) || !isdefined( root.powerup_drop_array ) || root.powerup_drop_array.size == 0 )
    {
        return undefined;
    }
    if ( !isdefined( root.powerup_index ) )
    {
        root.powerup_index = 0;
    }
    for ( n = root.powerup_drop_array.size * 2; n > 0; n-- )
    {
        ref = root.powerup_drop_array[ root.powerup_index ];
        root.powerup_index++;
        if ( root.powerup_index >= root.powerup_drop_array.size )
        {
            root.powerup_index = 0;
            root.powerup_drop_array = arrayrandomize( root.powerup_drop_array );
            last = root.powerup_drop_array.size - 1;
            if ( last > 0 && root.powerup_drop_array[ 0 ] === ref )
            {
                first = root.powerup_drop_array[ 0 ];
                root.powerup_drop_array[ 0 ] = root.powerup_drop_array[ last ];
                root.powerup_drop_array[ last ] = first;
            }
        }
        if ( isdefined( ref ) && rr_wings_can_drop_now( ref ) )
        {
            return ref;
        }
    }
    return undefined;
}

// Power-ups still waiting for their turn this cycle (refills when empty).
function private rr_wings_pending()
{
    if ( !isdefined( level.rr_wings_pending ) || level.rr_wings_pending.size == 0 )
    {
        level.rr_wings_pending = rr_wings_all_powerups();
        // A new cycle never starts with the one that just ended the old one.
        if ( isdefined( level.rr_wings_last ) && level.rr_wings_pending.size > 1 )
        {
            level.rr_wings_block_first = level.rr_wings_last;
        }
        if ( level.rr_wings_pending.size > 0 )
        {
            rr_wings_debug( "new cycle (" + level.rr_wings_pending.size + " power-ups)" );
        }
    }
    return level.rr_wings_pending;
}


// Counts drops and ticks power-ups off the cycle as they appear.
function private rr_wings_drop_listener()
{
    level endon( #"game_ended" );
    while ( true )
    {
        level waittill( #"powerup_dropped" );
        if ( !rr_wings_on() )
        {
            continue;
        }
        // v10.0: the order is the game's own cycle, so this only counts the
        // round's drop (used to allow the last-zombie drop / bonus drops).
        if ( istrue( level.rr_wings_reward_round ) && istrue( level.rr_wings_reward_dropping ) )
        {
            continue;   // the end-of-round max ammo is not the round's power-up
        }
        level.rr_wings_forcing = undefined;
        level.rr_wings_round_drops++;
        rr_wings_debug( "power-up dropped (" + level.rr_wings_round_drops + " this round)" );
    }
}

function private rr_wings_on_round_start( params )
{
    rr_ev( "ROUND " + zm_utility::get_round_number() + " spawning" );
    rr_d( "wings_round" );
    level.rr_wings_round_drops = 0;
    level.rr_wings_reward_round = 0;
    level.rr_wings_reward_dropping = 0;
    if ( isdefined( params ) && isdefined( params.roundendrewardlist ) )
    {
        foreach ( rer in params.roundendrewardlist )
        {
            if ( isdefined( rer ) && rer.rewardtype === #"hash_f2ed8a54cbe19f9b" )
            {
                level.rr_wings_reward_round = 1;   // ends with a power-up reward (max ammo)
            }
        }
    }
    if ( rr_wings_on() && level.rr_wings_reward_round )
    {
        rr_wings_debug( "max ammo round: only the end-of-round max ammo" );
    }
}

function private rr_wings_on_last_ai_killed( params )
{
    if ( !rr_wings_on() || rr_wings_boss_active() )
    {
        return;
    }
    if ( level.rr_wings_reward_round )
    {
        // The game drops the max ammo right after this; mark it so the
        // listener leaves it out of the cycle.
        level.rr_wings_reward_dropping = 1;
        return;
    }
    if ( level.rr_wings_guarantee < 1 || level.rr_wings_round_drops > 0 )
    {
        return;
    }
    level thread rr_wings_guaranteed_drop( params );
}

// No power-up this round yet: the last zombie drops the next one in the cycle.
function private rr_wings_guaranteed_drop( params )
{
    rr_d( "wings_lastzombie" );
    level endon( #"game_ended" );
    pos = undefined;
    if ( isdefined( params ) && isdefined( params.ai ) )
    {
        pos = params.ai.nonfloatingorigin ?? params.ai.origin;
    }
    if ( !isdefined( pos ) && isdefined( params ) && isdefined( params.attacker ) && isplayer( params.attacker ) )
    {
        pos = params.attacker.origin + anglestoforward( params.attacker.angles ) * 100;
    }
    if ( !isdefined( pos ) && isdefined( level.players ) && isdefined( level.players[ 0 ] ) )
    {
        pos = level.players[ 0 ].origin + anglestoforward( level.players[ 0 ].angles ) * 100;
    }
    if ( !isdefined( pos ) )
    {
        return;
    }
    nav = getclosestpointonnavmesh( pos );
    if ( isdefined( nav ) )
    {
        pos = nav;
    }

    // v10.0: the next power-up in the game's own cycle.
    ref = rr_wings_cycle_next();
    if ( !isdefined( ref ) )
    {
        return;
    }

    height = 0;
    if ( isdefined( level.powerups_root ) && isdefined( level.powerups_root.powerup_vars ) )
    {
        height = level.powerups_root.powerup_vars[ "drop_height_offset" ] ?? 0;
    }
    if ( utility::issharedfuncdefined( #"powerups", #"droppowerup" ) )
    {
        rr_wings_debug( "no drop this round: last zombie drops " + ref );
        level.rr_wings_forcing = ref;
        level utility::callsharedfunc( #"powerups", #"droppowerup", ref, pos + ( 0, 0, height ) );
    }
}

function private rr_wings_debug( text )
{
    rr_ev( "Wings: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Dragon Wings: " + text );
        }
    }
}

// =====================================================================
// v10.0: ROCKET  (scorestreaks from loot; crafting only map exceptions)
// =====================================================================

function private rr_rocket_relic_on()
{
    mm = level.zm_mode_modifiers;
    if ( !isdefined( mm ) || !isdefined( mm.var_1339a4e02399cb52 ) )
    {
        return false;
    }
    return istrue( mm.var_1339a4e02399cb52[ #"killstreak" ] );
}

function private rr_rocket_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( level.rr_rocket >= 1 && rr_rocket_relic_on() )
        {
            if ( !istrue( level.rr_rocket_undone ) )
            {
                // Loot pool: stop rejecting scorestreaks from drop lists...
                level callback::remove( #"hash_8e2728470d1fa87a", &zombie_mode_modifiers::function_55d3d1d98d7e61a2 );
                // ...and stop deleting the ones that spawn in the world.
                common_item::function_134b9624f3886a06( "killstreak", &zombie_mode_modifiers::on_item_spawned_killstreak );
                level.rr_rocket_undone = 1;
                rr_rocket_debug( "scorestreaks back in the loot pool" );
            }
            // v10.0: ui_show_killstreaks controls BOTH the scorestreak HUD and
            // the scorestreaks in the crafting table list. Keep it off (stock
            // relic) while anyone is at a crafting table, so the list stays
            // hidden; on everywhere else so the HUD shows streaks you pick up.
            // Items without the scorestreak flag (Totenreich's Glocke and
            // Wunderbarrage) still show in the list, as with the stock relic.
            want = 1;
            // v10.0: Kowakujo's Combat Bow is a scorestreak, so hiding the
            // scorestreaks also hid the Bow from the table list. On Kowakujo
            // the list stays on; the other scorestreaks are still blocked
            // by the crafting filter.
            if ( rr_rocket_near_crafting() && !rr_rocket_show_map() )
            {
                want = 0;
            }
            if ( !isdefined( level.rr_rocket_hud_state ) || level.rr_rocket_hud_state != want )
            {
                rr_ev( "Rocket: scorestreak HUD " + want );
                setomnvar( "ui_show_killstreaks", want );
                level.rr_rocket_hud_state = want;
            }
            // Crafting table: wrap its item filter for the map exceptions.
            if ( isdefined( level.var_71b6079fc23545cd ) && !( level.var_71b6079fc23545cd === &rr_rocket_craft_filter ) )
            {
                level.rr_rocket_orig_filter = level.var_71b6079fc23545cd;
                level.var_71b6079fc23545cd = &rr_rocket_craft_filter;
            }
        }
        wait 0.1;
    }
}

// v10.0: true on maps whose quest scorestreaks must stay in the table list.
function private rr_rocket_show_map()
{
    if ( !isdefined( level.mapname ) || !isdefined( level.rr_rocket_show_maps ) )
    {
        return false;
    }
    foreach ( m in level.rr_rocket_show_maps )
    {
        if ( level.mapname == m )
        {
            return true;
        }
    }
    return false;
}

// True while any player is at (or using) a crafting table.
function private rr_rocket_near_crafting()
{
    rr_d( "rocket_near" );
    if ( !isdefined( level.players ) )
    {
        return false;
    }
    foreach ( p in level.players )
    {
        if ( !isdefined( p ) || !isalive( p ) )
        {
            continue;
        }
        if ( isdefined( p.crafting_table_active ) )
        {
            return true;
        }
        if ( isdefined( level.a_s_crafting_tables ) )
        {
            foreach ( t in level.a_s_crafting_tables )
            {
                if ( isdefined( t ) && isdefined( t.model_table ) && distancesquared( p.origin, t.model_table.origin ) < level.rr_rocket_craft_radius * level.rr_rocket_craft_radius )
                {
                    return true;
                }
            }
        }
    }
    return false;
}

function private rr_rocket_is_exception( itemref )
{
    if ( !isdefined( itemref ) )
    {
        return false;
    }
    foreach ( ok in level.rr_rocket_craft_ok )
    {
        if ( isstring( itemref ) )
        {
            if ( tolower( itemref ) == ok )
            {
                return true;
            }
        }
        else if ( itemref == getxhashasset( ok ) || itemref == getxhash( ok ) )
        {
            return true;
        }
    }
    return false;
}

// Same signature as zombie_mode_modifiers::function_a35b515309ed4c69.
// Keeps every stock ban, except that the listed map scorestreaks are let
// through the "no scorestreaks" type ban (never through an item banned by
// name).
function rr_rocket_craft_filter( s_item, current_response )
{
    rr_d( "rocket_craft" );
    allowed = 1;
    if ( isdefined( level.rr_rocket_orig_filter ) )
    {
        allowed = self [[ level.rr_rocket_orig_filter ]]( s_item, current_response );
    }
    if ( istrue( allowed ) || level.rr_rocket < 1 || !rr_rocket_relic_on() || !isdefined( s_item ) )
    {
        return allowed;
    }
    if ( !rr_rocket_is_exception( s_item.itemref ) )
    {
        return allowed;
    }
    mm = level.zm_mode_modifiers;
    if ( isdefined( mm.var_24a8fa99110eda39 ) && istrue( mm.var_24a8fa99110eda39[ getxhashasset( s_item.itemref ) ] ) )
    {
        return allowed;   // banned by name by something else: keep it banned
    }
    return true;
}

function private rr_rocket_debug( text )
{
    rr_ev( "Rocket: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Rocket: " + text );
        }
    }
}

// =====================================================================
// v10.0: POWER SWITCH  (equipment only switches within its own rarity)
// =====================================================================

function rr_ps_item( ref, rarity )
{
    return { #ref:ref, #rarity:rarity };
}

// Takes over from the relic: its own round-end switch is turned off and
// this mod does the switch instead.
function private rr_ps_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        mm = level.zm_mode_modifiers;
        if ( isdefined( mm ) && istrue( mm.var_d3644cfcd25048c2 ) && level.rr_power_switch >= 1 )
        {
            mm.var_d3644cfcd25048c2 = 0;
            level.rr_ps_active = 1;
            rr_ps_debug( "active" );
        }
        wait 0.5;
    }
}

function private rr_ps_on_round_end( params )
{
    rr_ev( "round end" );
    if ( level.rr_power_switch < 1 || !istrue( level.rr_ps_active ) )
    {
        return;
    }
    if ( !isdefined( params ) || !isdefined( params.roundnumber ) || params.roundnumber < 1 || istrue( level.scripted_pause_round_logic ) )
    {
        return;
    }
    if ( isdefined( level.players ) && isdefined( level.players[ 0 ] ) )
    {
        level.players[ 0 ] playsoundtoteam( "evt_plr_oob_impact_laugh", "allies" );   // stock relic cue
    }
    foreach ( player in level.players )
    {
        if ( isdefined( player ) )
        {
            player thread rr_ps_switch_player();
        }
    }
}

function private rr_ps_find( pool, ref )
{
    foreach ( e in pool )
    {
        if ( e.ref == ref )
        {
            return e;
        }
    }
    return undefined;
}

// A different item of the same rarity from the pool (equal chance each).
function private rr_ps_pick( pool, current )
{
    rarity = undefined;
    e = rr_ps_find( pool, current );
    if ( isdefined( e ) )
    {
        rarity = e.rarity;
    }
    else if ( isdefined( level.rr_ps_other_rarity[ current ] ) )
    {
        rarity = level.rr_ps_other_rarity[ current ];
    }
    else
    {
        rarity = 2;
    }

    options = [];
    foreach ( item in pool )
    {
        if ( item.rarity == rarity && item.ref != current )
        {
            options[ options.size ] = item.ref;
        }
    }
    if ( options.size == 0 )
    {
        return undefined;   // nothing else in that rarity: keep it
    }
    return options[ randomint( options.size ) ];
}

function private rr_ps_never_switch( ref )
{
    mm = level.zm_mode_modifiers;
    if ( isdefined( mm ) && isdefined( mm.var_346079b6c9b0a9c6 ) && isdefined( mm.var_346079b6c9b0a9c6.var_783b84ee4ce237e3 ) )
    {
        return arraycontains( mm.var_346079b6c9b0a9c6.var_783b84ee4ce237e3, ref );
    }
    exclusions = [ "equip_europa_remote_control", "equip_decoy_trinket_sat_zm", "equip_attractor", "equip_grappling_hook", "equip_grappling_hook_dreadspinner_ee_sat", "equip_grappling_hook_upgraded_sat" ];
    return arraycontains( exclusions, ref );
}

function private rr_ps_switch_slot( slot, pool )
{
    current = self equipment_mp::getcurrentequipment( slot );
    if ( !isdefined( current ) )
    {
        return;
    }
    never = rr_ps_never_switch( current );
    if ( istrue( never ) )
    {
        return;
    }
    new_ref = rr_ps_pick( pool, current );
    if ( !isdefined( new_ref ) )
    {
        return;
    }

    // v10.0: what you had, if it can be read in this build...
    ammo = self rr_ps_count( current, slot );
    // ...and the new item's max (this read works: equipment_mp's max).
    gamemax = self equipment_mp::getequipmentmaxammo( new_ref, undefined, slot );

    newammo = 1;
    how = "full";
    if ( isdefined( ammo ) && ammo > 0 )
    {
        newammo = ammo;   // you keep exactly this many
        how = "kept";
    }
    else if ( isdefined( gamemax ) && gamemax > 0 )
    {
        newammo = gamemax;   // count not readable: the new item's full amount
    }
    hudmax = newammo;
    if ( isdefined( gamemax ) && gamemax > hudmax )
    {
        hudmax = gamemax;
    }

    self equipment_mp::giveequipment( new_ref, slot );
    waitframe();
    waitframe();
    // The game's own setter, given a real number (the stock relic gave it
    // the failed read, so the item kept its default of 1).
    self equipment_mp::setequipmentammo( new_ref, newammo );
    self rr_ps_hud( slot, newammo, hudmax );
    // v10.0: the re-sets below run on their own, so the player is only locked
    // out of interactions for the 2 frames of the swap itself.
    self thread rr_ps_reapply( slot, current, new_ref, newammo, hudmax, ammo, how );
}

// v10.0: sets the count again twice so nothing that runs after the swap can
// undo it (was inline, which kept interactions off for ~3 s).
function private rr_ps_reapply( slot, current, new_ref, newammo, hudmax, ammo, how )
{
    self endon( #"disconnect" );
    delays = [ 0.5, 1.0 ];
    foreach ( d in delays )
    {
        wait d;
        if ( !isdefined( self ) )
        {
            return;
        }
        now_ref = self equipment_mp::getcurrentequipment( slot );
        if ( !( now_ref === new_ref ) )
        {
            return;   // you changed equipment yourself
        }
        self equipment_mp::setequipmentammo( new_ref, newammo );
        self rr_ps_hud( slot, newammo, hudmax );
    }
    had = "?";
    if ( isdefined( ammo ) && ammo > 0 )
    {
        had = ammo;
    }
    self rr_ps_debug( "had " + had + " " + rr_ps_name( current ) + ", gave " + newammo + " " + rr_ps_name( new_ref ) + " (" + how + ")" );
}

// v10.0: readable item names for the Power Switch line.
function private rr_ps_name( ref )
{
    switch ( ref )
    {
        case "equip_frag": return "Frag";
        case "equip_semtex": return "Semtex";
        case "equip_c4": return "C4";
        case "equip_molotov": return "Molotov";
        case "equip_combataxe": return "Combat Axe";
        case "equip_cluster_grenade": return "Cluster Grenade";
        case "equip_thermobaric_grenade": return "Thermobaric";
        case "equip_impact_grenade": return "Impact Grenade";
        case "equip_mini_sentry": return "Mini Sentry";
        case "equip_concussion": return "Stun Grenade";
        case "equip_adrenaline": return "Stim Shot";
        case "equip_decoy": return "Decoy";
        case "equip_shockstick": return "Shock Charge";
        case "equip_blackhole_bomb": return "Kazimir";
        case "equip_monkey_bomb": return "Monkey Bomb";
        case "equip_gas_grenade": return "Psych Grenade";
    }
    return "" + ref;
}

// v10.0: the equipment weapon for ref, found the way the game's own
// setequipmentammo finds it: walk your offhand weapons and match by name.
// Each step is its own small function: if one errors in this build, the
// caller just gets nothing back and tries the next way.
function private rr_ps_weapon( ref, slot )
{
    w = self rr_ps_weapon_offhand( ref );
    if ( isdefined( w ) )
    {
        level.rr_ps_src = "offhand";
        return w;
    }
    w = self rr_ps_weapon_table( ref );
    if ( isdefined( w ) )
    {
        level.rr_ps_src = "table";
        return w;
    }
    w = self rr_ps_weapon_slot( slot );
    if ( isdefined( w ) )
    {
        level.rr_ps_src = "slot";
        return w;
    }
    level.rr_ps_src = "none";
    return undefined;
}

// v10.0: the item's plain table weapon - what the game's own count read
// (equipment_mp::getequipmentammo) is built on, minus its failing step.
function private rr_ps_weapon_table( ref )
{
    info = equipment_mp::getequipmenttableinfo( ref );
    if ( !isdefined( info ) )
    {
        return undefined;
    }
    return info.objweapon;
}

function private rr_ps_weapon_offhand( ref )
{
    list = self getweaponslistoffhands();
    if ( !isdefined( list ) )
    {
        return undefined;
    }
    foreach ( w in list )
    {
        if ( !isdefined( w ) )
        {
            continue;
        }
        if ( self rr_ps_matches( w, ref ) )
        {
            return w;
        }
    }
    return undefined;
}

function private rr_ps_matches( w, ref )
{
    // v10.0: compare names directly (a weapon name can't be turned into
    // text in this build - that made every match fail).
    info = equipment_mp::getequipmenttableinfo( ref );
    if ( isdefined( info ) && isdefined( info.objweapon ) && info.objweapon.basename == w.basename )
    {
        return true;
    }
    r = equipment_mp::getequipmentreffromweaponname( w.basename );
    return isdefined( r ) && r == ref;
}

function private rr_ps_weapon_slot( slot )
{
    if ( !isdefined( self.equipmentweaponobjs ) )
    {
        return undefined;
    }
    return self.equipmentweaponobjs[ slot ];
}

function private rr_ps_clip( w )
{
    return self getweaponammoclip( w );
}

function private rr_ps_total( w )
{
    return self getammocount( w );
}

// How many of ref you hold (-1 = could not read).
function private rr_ps_count( ref, slot )
{
    w = self rr_ps_weapon( ref, slot );
    if ( !isdefined( w ) )
    {
        return -1;
    }
    // The game reads the total (getammocount), so that first.
    n = self rr_ps_total( w );
    if ( isdefined( n ) && n > 0 )
    {
        return n;
    }
    c = self rr_ps_clip( w );
    if ( isdefined( c ) && c > 0 )
    {
        level.rr_ps_src = level.rr_ps_src + "/clip";
        return c;
    }
    // Same as the game: if that weapon says 0, look for the held copy.
    if ( isdefined( self.offhandinventory ) )
    {
        foreach ( h in self.offhandinventory )
        {
            if ( isdefined( h ) && isdefined( w.basename ) && h.basename == w.basename )
            {
                m = self rr_ps_total( h );
                if ( isdefined( m ) && m > 0 )
                {
                    level.rr_ps_src = level.rr_ps_src + "/held";
                    return m;
                }
            }
        }
    }
    if ( isdefined( n ) )
    {
        return n;
    }
    if ( isdefined( c ) )
    {
        return c;
    }
    return -1;
}

function private rr_ps_hud( slot, count, maxammo )
{
    if ( slot == "primary" )
    {
        self setclientomnvar( "ui_power_num_charges", count );
        if ( self hasclientomnvar( "ui_power_max_charges" ) )
        {
            self setclientomnvar( "ui_power_max_charges", maxammo );
        }
        self setpowerammo( "primary", count, maxammo );
    }
    else if ( slot == "secondary" )
    {
        self setclientomnvar( "ui_power_secondary_num_charges", count );
        if ( self hasclientomnvar( "ui_power_secondary_max_charges" ) )
        {
            self setclientomnvar( "ui_power_secondary_max_charges", maxammo );
        }
        self setpowerammo( "secondary", count, maxammo );
    }
}

function private rr_ps_switch_player()
{
    rr_d( "pswitch" );
    self endon( #"disconnect" );
    self notify( #"rr_ps_switch" );
    self endon( #"rr_ps_switch" );
    // Same guards the stock relic uses while it swaps.
    self.crafting_table_disabled = 1;
    self.interactions_disabled = 1;
    val::set( "modifier_equipment_carousel", "disallow_loot_but_auto_loot", 1 );

    self rr_ps_switch_slot( "primary", level.rr_ps_lethals );
    self rr_ps_switch_slot( "secondary", level.rr_ps_tacticals );

    self.crafting_table_disabled = 0;
    self.interactions_disabled = 0;
    val::reset( "modifier_equipment_carousel", "disallow_loot_but_auto_loot" );
}

function private rr_ps_debug( text )
{
    rr_ev( "PowerSwitch: " + text );
    if ( level.rr_ps_print >= 1 && !( level.rr_test_print >= 1 ) && isplayer( self ) )
    {
        self iprintln( "^5[Power Switch] ^7" + text );
    }
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Power Switch: " + text );
        }
    }
}

// =====================================================================
// v10.0: GRAMOPHONE  (extra ammo cost on every weapon, double damage)
// =====================================================================

function private rr_gramo_relic_on()
{
    mm = level.zm_mode_modifiers;
    return isdefined( mm ) && istrue( mm.var_ac12b3bfd707875b );
}

function private rr_gramo_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( level.rr_gramophone >= 1 && rr_gramo_relic_on() )
        {
            if ( !istrue( level.rr_gramo_hooked ) )
            {
                // Stop the stock per-bullet charge; this mod charges every
                // weapon from "weapon_fired" instead (no double charge).
                level callback::remove( #"player_fired_shot", &zombie_mode_modifiers::add_extra_bullet );
                // Replace the stock +25% damage modifier with x2.
                zombie_mode_modifiers::function_9c9da0455f2c2a45( "extra_bullet_cost", &rr_gramo_damage );
                level.rr_gramo_hooked = 1;
                rr_gramo_debug( "active" );
            }
            if ( isdefined( level.players ) )
            {
                foreach ( p in level.players )
                {
                    if ( isdefined( p ) && !istrue( p.rr_gramo_watching ) )
                    {
                        p thread rr_gramo_fire_watch();
                    }
                }
            }
        }
        wait 0.5;
    }
}

// Damage modifier (same signature as the stock one). Every weapon, x2.
function rr_gramo_damage( dmg_struct )
{
    if ( !isdefined( dmg_struct.eattacker ) || !isplayer( dmg_struct.eattacker ) )
    {
        return dmg_struct.idamage;
    }
    return int( dmg_struct.idamage * level.rr_gramo_damage_mult );
}

function private rr_gramo_fire_watch()
{
    self endon( #"disconnect" );
    self.rr_gramo_watching = 1;
    while ( true )
    {
        self waittill( #"weapon_fired", weapon );
        if ( level.rr_gramophone < 1 || !rr_gramo_relic_on() )
        {
            continue;
        }
        if ( !isdefined( weapon ) || isnullweapon( weapon ) )
        {
            weapon = self getcurrentweapon();
        }
        if ( !isdefined( weapon ) || isnullweapon( weapon ) )
        {
            continue;
        }
        if ( weapon.basename == "sat_ww_ruby_zm" )
        {
            // Stock skips this one entirely; charge it here.
            self thread rr_gramo_charge_simple( weapon );
        }
        else
        {
            // Stock charge logic (dual wield, scorestreak guns, stock ammo).
            self thread zombie_mode_modifiers::add_extra_bullet( { #objweapon:weapon } );
        }
    }
}

function private rr_gramo_charge_simple( weapon )
{
    rr_d( "gramo_charge" );
    self endon( #"disconnect" );
    waitframe();
    extra = level.zm_mode_modifiers.extrabullets ?? 1;
    clip = self getweaponammoclip( weapon );
    if ( clip > 0 )
    {
        self addweaponammoclip( weapon, extra * -1 );
        return;
    }
    stock = self getweaponammostock( weapon );
    self setweaponammostock( weapon, int( max( stock - extra, 0 ) ) );
}

function private rr_gramo_debug( text )
{
    rr_ev( "Gramophone: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Gramophone: " + text );
        }
    }
}

// =====================================================================
// VRILL SPHERE  (no perk limit; Monkeys / Kazimirs at the end of the file)
// =====================================================================

// Keeps the relic's perk-limit flag off while the rework is on.
function private rr_vrill_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( level.rr_vrill_sphere >= 1 && isdefined( level.zm_mode_modifiers ) && istrue( level.zm_mode_modifiers.var_89fa68db4cdb1044 ) )
        {
            level.zm_mode_modifiers.var_89fa68db4cdb1044 = 0;
            rr_vrill_debug( "perk limit off" );
        }
        wait 1;
    }
}

function private rr_vrill_debug( text )
{
    rr_ev( "Vrill: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Vrill Sphere: " + text );
        }
    }
}

// =====================================================================
// v10.0: STUFFED ELEPHANT  (regen delay 3 s instead of ~6)
// =====================================================================

// The modifier value that makes the relic's delay come out to the target.
// delay = base x ( 1 - modifier )  ->  modifier = 1 - target / base.
function private rr_elephant_value()
{
    rr_d( "elephant" );
    base = level.healthregendelayms;
    if ( !isdefined( base ) || base <= 0 )
    {
        return -1.1667;   // half of the stock -3.333 effect, if base unknown
    }
    value = 1.0 - ( level.rr_elephant_delay_seconds * 1000.0 ) / base;
    if ( value > 0 )
    {
        value = 0.0;   // never make regen faster than normal
    }
    return float( value );
}

function private rr_elephant_watch()
{
    level endon( #"game_ended" );
    key = getxhash( #"regen_delay_relics" );
    while ( true )
    {
        mm = level.zm_mode_modifiers;
        if ( level.rr_stuffed_elephant >= 1 && isdefined( mm ) && istrue( mm.var_fc36798e78798216 ) && isdefined( mm.regen_delay ) )
        {
            want = rr_elephant_value();
            // Players who spawn later get this value from the relic itself.
            if ( mm.regen_delay != want )
            {
                mm.regen_delay = want;
                rr_elephant_debug( "regen delay set to " + level.rr_elephant_delay_seconds + " s (modifier " + want + ")" );
            }
            if ( isdefined( level.players ) )
            {
                foreach ( p in level.players )
                {
                    if ( !isdefined( p ) || !isdefined( p.regendelaymodifiers ) || !isdefined( p.regendelaymodifiers[ key ] ) )
                    {
                        continue;
                    }
                    if ( p.regendelaymodifiers[ key ] != want )
                    {
                        // v10.0: the right remove (tryremovehealthregendelay clears a
                        // different list, so the add was refused and nothing changed).
                        p playerhealth::function_b1fb4d148779580e( #"regen_delay_relics" );
                        p playerhealth::function_fd91e6d94cab77e7( #"regen_delay_relics", want );
                        rr_elephant_debug( p.name + ": regen delay now " + level.rr_elephant_delay_seconds + " s" );
                    }
                }
            }
        }
        wait 0.5;
    }
}

function private rr_elephant_debug( text )
{
    rr_ev( "Elephant: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Stuffed Elephant: " + text );
        }
    }
}

// =====================================================================
// v10.0: VALKYRIE HELMET  (max 1 electric field per round since v10.0)
// =====================================================================

function private rr_valk_watch()
{
    level endon( #"game_ended" );
    level.rr_valk_round = -1;
    level.rr_valk_spawned = 0;
    was_warning = 0;
    warn_start = 0;
    far = ( 100000, 100000, 100000 );

    while ( true )
    {
        mm = level.zm_mode_modifiers;
        if ( level.rr_valkyrie_helmet < 1 || !isdefined( mm ) || !istrue( mm.var_d6f68a024fbc3ffe ) || !isdefined( level.players ) )
        {
            was_warning = 0;
            waitframe();
            continue;
        }

        round = zm_utility::get_round_number();
        if ( round != level.rr_valk_round )
        {
            level.rr_valk_round = round;
            level.rr_valk_spawned = 0;
        }

        warning = istrue( mm.electric_field_warning );

        if ( warning && !was_warning )
        {
            // A check is 5 s away: remember everyone's real "20 s ago" spot.
            foreach ( p in level.players )
            {
                if ( isdefined( p ) )
                {
                    p.rr_valk_real_prev = p.prev_electric_field_loc;
                    p.rr_valk_allowed = undefined;
                }
            }
            warn_start = gettime();
            // v10.0 diag (v10.0: only built when debugging is on - no text
            // is made on a timer otherwise)
            if ( level.rr_diag >= 1 || level.rr_test_print >= 1 )
            {
                note = "";
                foreach ( p in level.players )
                {
                    if ( isdefined( p ) && isdefined( p.rr_valk_real_prev ) )
                    {
                        note = " dist " + int( distance2d( p.origin, p.rr_valk_real_prev ) );
                    }
                }
                rr_ev( "Valk warn r" + round + " used " + level.rr_valk_spawned + "/" + level.rr_valk_max_per_round + note );
            }
        }

        if ( warning )
        {
            slots = level.rr_valk_max_per_round - level.rr_valk_spawned;
            allowed = 0;
            foreach ( p in level.players )
            {
                if ( !isdefined( p ) )
                {
                    continue;
                }
                in_range = isdefined( p.rr_valk_real_prev ) && isalive( p ) && distance2dsquared( p.origin, p.rr_valk_real_prev ) < level.rr_valk_radius * level.rr_valk_radius;
                if ( in_range && allowed < slots )
                {
                    allowed++;
                    p.rr_valk_allowed = 1;
                    if ( level.rr_valk_own_spawn >= 1 && gettime() >= warn_start + 4500 )
                    {
                        p.prev_electric_field_loc = far;   // v10.0: the mod spawns this one itself
                    }
                    else
                    {
                        p.prev_electric_field_loc = p.rr_valk_real_prev;   // warning fx (and stock spawn when own_spawn is 0)
                    }
                }
                else
                {
                    p.rr_valk_allowed = undefined;
                    if ( isdefined( p.rr_valk_real_prev ) )
                    {
                        p.prev_electric_field_loc = far;   // counts as moved: no field, no warning fx
                    }
                }
            }
        }
        else if ( was_warning )
        {
            // The game's check ran on this frame or the last one: count the
            // fields it was allowed to spawn.
            n = 0;
            foreach ( p in level.players )
            {
                if ( isdefined( p ) && istrue( p.rr_valk_allowed ) )
                {
                    if ( level.rr_valk_own_spawn >= 1 )
                    {
                        if ( rr_valk_can_spawn( p ) )
                        {
                            n++;
                            level thread rr_valk_field( p.origin );
                        }
                    }
                    else
                    {
                        n++;
                    }
                }
                if ( isdefined( p ) )
                {
                    p.rr_valk_allowed = undefined;
                    p.rr_valk_real_prev = undefined;
                }
            }
            level.rr_valk_spawned += n;
            if ( n > 0 )
            {
                rr_valk_debug( n + " field(s) this check, " + level.rr_valk_spawned + "/" + level.rr_valk_max_per_round + " this round" );
            }
            else
            {
                rr_ev( "Valk check: no field" );
            }
        }

        was_warning = warning;
        waitframe();
    }
}

// v10.0: same tests the game's check uses.
function private rr_valk_can_spawn( p )
{
    b = level.zm_relic_modifiers[ #"electric_fields" ];
    r = level.rr_valk_radius;
    if ( isdefined( b ) && isdefined( b.spawnradius ) )
    {
        r = b.spawnradius;
    }
    if ( !isdefined( p.rr_valk_real_prev ) || !isalive( p ) || istrue( p.electric_field_immune ) || !p val::get( "allow_movement" ) )
    {
        return false;
    }
    return distance2dsquared( p.origin, p.rr_valk_real_prev ) < r * r;
}

// v10.0: copy of the game's spawn_electric_field, with each step logged.
function private rr_valk_field( position )
{
    level endon( #"game_ended" );
    b = level.zm_relic_modifiers[ #"electric_fields" ];
    r = 300;
    first = 50;
    tick = 5;
    rate = 0.5;
    dur = 20;
    if ( isdefined( b ) )
    {
        r = b.damageradius ?? 300;
        first = b.electricfieldinitialdamage ?? 50;
        tick = b.electricfieldtickdamage ?? 5;
        rate = b.tickrate ?? 0.5;
        dur = b.electricfieldduration ?? 20;
    }
    rr_ev( "Valk field 1: effect" );
    field = spawnscriptable( %"zm_sat_hornet_relic_electricity", position );
    rr_ev( "Valk field 2: first hit" );
    rr_valk_field_hit( position, r, first );
    rr_ev( "Valk field 3: hit ok" );
    level thread rr_valk_field_ticks( field, position, r, tick, rate );
    level utility::waittill_notify_or_timeout( "cancel_all_electric_fields", dur );
    if ( isdefined( field ) )
    {
        field setscriptablepartstate( "explosion", "delete" );
        wait 1;
        if ( isdefined( field ) )
        {
            field freescriptable();
        }
    }
    rr_ev( "Valk field 5: removed" );
}

function private rr_valk_field_hit( position, r, dmg )
{
    players = getplayersinradius( position, r );
    foreach ( p in players )
    {
        if ( !isdefined( p ) || !isalive( p ) || istrue( p.electric_field_immune ) || istrue( p.var_d1c4c78b9fb7d153 ) )
        {
            continue;
        }
        if ( abs( position[ 2 ] - p.origin[ 2 ] ) > 100 || !p val::get( "allow_movement" ) )
        {
            continue;
        }
        p dodamage( dmg, p.origin, p, undefined, "MOD_ELEMENTAL_ELEC" );
    }
}

function private rr_valk_field_ticks( field, position, r, dmg, rate )
{
    level endon( #"game_ended" );
    wait rate;
    logged = 0;
    while ( isdefined( field ) )
    {
        mm = level.zm_mode_modifiers;
        if ( !isdefined( mm ) || !istrue( mm.var_d6f68a024fbc3ffe ) )
        {
            return;
        }
        rr_valk_field_hit( position, r, dmg );
        if ( !logged )
        {
            logged = 1;
            rr_ev( "Valk field 4: tick ok" );
        }
        wait rate;
    }
}

function private rr_valk_debug( text )
{
    rr_ev( "Valkyrie: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Valkyrie Helmet: " + text );
        }
    }
}

// =====================================================================
// v10.0: FILM REEL  (one max-PaP weapon; the rest one level below)
// =====================================================================

function private rr_film_max()
{
    return level.max_pack_a_punch_level ?? 3;
}

function private rr_film_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        mm = level.zm_mode_modifiers;
        if ( level.rr_film_reel >= 1 && isdefined( mm ) && istrue( mm.var_63da2ef147f344a4 ) )
        {
            // The relic just switched on: turn the stock "one packed weapon"
            // rule off (its own disable function) and use this one instead.
            zombie_mode_modifiers::function_483ce4653e168eff();
            if ( !istrue( level.rr_film_active ) )
            {
                level.rr_film_active = 1;
                level callback::add( #"item_weapon_picked_up", &rr_film_on_pickup );
                rr_film_debug( "active (max PaP " + rr_film_max() + ")" );
            }
        }

        if ( istrue( level.rr_film_active ) && level.rr_film_reel >= 1 && isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                if ( !isdefined( p ) )
                {
                    continue;
                }
                if ( !istrue( p.rr_film_cb ) )
                {
                    p callback::add( "zm_packed_weapon", &rr_film_on_packed );
                    p.rr_film_cb = 1;
                }
                // Safety net (max level changed, weapon given by a script...).
                if ( isalive( p ) && !istrue( p.rr_film_busy ) )
                {
                    p thread rr_film_enforce( undefined );
                }
            }
        }
        wait 1;
    }
}

function private rr_film_on_packed( params )
{
    if ( level.rr_film_reel < 1 || !istrue( level.rr_film_active ) || istrue( self.rr_film_demoting ) )
    {
        return;
    }
    keep = undefined;
    if ( isdefined( params ) && isdefined( params.w_new ) )
    {
        keep = params.w_new;
    }
    self thread rr_film_enforce( keep );
}

function private rr_film_on_pickup( params )
{
    if ( level.rr_film_reel < 1 || !istrue( level.rr_film_active ) || !isplayer( self ) )
    {
        return;
    }
    keep = undefined;
    if ( isdefined( params ) && isdefined( params.newweaponobj ) )
    {
        keep = params.newweaponobj;
    }
    self thread rr_film_enforce( keep );
}

function private rr_film_level( weapon )
{
    lvl = self utility::callsharedfunc( #"pack_a_punch", #"get_pap_level", weapon );
    if ( !isdefined( lvl ) )
    {
        lvl = 0;
    }
    return lvl;
}

// Keeps one weapon at max PaP (the one just packed / picked up, else the
// one in hand, else the first), and re-packs every other max weapon one
// level lower.
function private rr_film_enforce( keep )
{
    rr_d( "film" );
    self endon( #"disconnect" );
    if ( istrue( self.rr_film_busy ) )
    {
        return;
    }
    self.rr_film_busy = 1;
    wait 0.25;   // let the pack / pickup finish

    m = rr_film_max();
    full = [];
    foreach ( w in self getweaponslist( "primary" ) )
    {
        if ( isdefined( w ) && !isnullweapon( w ) && self rr_film_level( w ) >= m )
        {
            full[ full.size ] = w;
        }
    }

    if ( full.size > 1 )
    {
        keeper = undefined;
        if ( isdefined( keep ) )
        {
            foreach ( w in full )
            {
                if ( w.basename == keep.basename )
                {
                    keeper = w;
                    break;
                }
            }
        }
        if ( !isdefined( keeper ) )
        {
            current = self getcurrentweapon();
            foreach ( w in full )
            {
                if ( isdefined( current ) && w.basename == current.basename )
                {
                    keeper = w;
                    break;
                }
            }
        }
        if ( !isdefined( keeper ) )
        {
            keeper = full[ 0 ];
        }

        foreach ( w in full )
        {
            if ( w == keeper )
            {
                continue;
            }
            lvl = self rr_film_level( w );
            rr_film_debug( self.name + ": " + w.basename + " PaP " + lvl + " -> " + ( m - 1 ) + " (only one PaP " + m + ")" );
            self.rr_film_demoting = 1;
            // pap_weapon( weapon, current level, cost, _, currency,
            //             switch to it, packed by augment, target level )
            self utility::callsharedfunc( #"pack_a_punch", #"pap_weapon", w, lvl, 0, undefined, undefined, 0, 1, m - 1 );
            self.rr_film_demoting = undefined;
            waitframe();
        }
        utility::callsharedfunc( #"pack_a_punch", #"update_pap_level_hud" );
    }
    self.rr_film_busy = undefined;
}

function private rr_film_debug( text )
{
    rr_ev( "FilmReel: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Film Reel: " + text );
        }
    }
}

// =====================================================================
// v10.0: BLOOD VIALS  (augments shuffled once in-match, loadout untouched)
// =====================================================================

function private rr_bv_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        mm = level.zm_mode_modifiers;
        if ( level.rr_blood_vials >= 1 && isdefined( mm ) && istrue( mm.zmmodenoaugments ) )
        {
            // Stop the relic from wiping augments: flag off (spawns stop
            // wiping) and its 30 s wipe loop ended (it ends on this notify).
            mm.zmmodenoaugments = 0;
            level notify( #"hash_5f4b5f62807cae10" );
            level.rr_bv_active = 1;
            rr_bv_debug( "active: augments will be shuffled" );
        }
        if ( istrue( level.rr_bv_active ) && level.rr_blood_vials >= 1 && isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                if ( isdefined( p ) && !istrue( p.rr_bv_started ) )
                {
                    p.rr_bv_started = 1;
                    p thread rr_bv_shuffle_player();
                }
            }
        }
        wait 0.25;
    }
}

// All usable augments of one type, major or minor (no bonus-slot unlocks).
function private rr_bv_candidates( type, want_major )
{
    list = [];
    if ( !isdefined( level.zombie_augments ) )
    {
        return list;
    }
    foreach ( name, bundle in level.zombie_augments )
    {
        if ( !isdefined( bundle ) || !isdefined( bundle.augmenttype ) || bundle.augmenttype != type )
        {
            continue;
        }
        if ( istrue( bundle.var_2012f7482a2d1b2d ) )
        {
            continue;   // "bonus minor slot" unlock, not a real augment
        }
        if ( istrue( bundle.ismajor ) != want_major )
        {
            continue;
        }
        list[ list.size ] = name;
    }
    return list;
}

function private rr_bv_pick( list, current )
{
    if ( list.size == 0 )
    {
        return undefined;
    }
    options = [];
    foreach ( n in list )
    {
        if ( !( n === current ) )
        {
            options[ options.size ] = n;
        }
    }
    if ( options.size == 0 )
    {
        options = list;
    }
    return options[ randomint( options.size ) ];
}

// Once per player per match, after their loadout augments are in.
function private rr_bv_shuffle_player()
{
    rr_d( "vials" );
    self endon( #"disconnect" );
    level endon( #"game_ended" );

    // Wait for the loadout augments to be given (or up to ~10 s).
    for ( i = 0; i < 40; i++ )
    {
        if ( isdefined( self.zombie_augments ) && self.zombie_augments.size > 0 && !self utility::ent_flag( "loadout_augments_setup_in_progress" ) )
        {
            break;
        }
        wait 0.25;
    }
    wait 0.5;
    if ( !isdefined( self.zombie_augments ) || !utility::issharedfuncdefined( #"zombie", #"give_player_augment" ) )
    {
        return;
    }

    changed = 0;
    picks = [];
    types = getarraykeys( self.zombie_augments );
    foreach ( type in types )
    {
        slot = self.zombie_augments[ type ];
        if ( !isdefined( type ) || !isdefined( slot ) )
        {
            continue;
        }
        // v10.0: always give a fresh slot marked augments_erased. The relic's
        // own wipe loop (2 s, first 30 s of the match) skips slots with that
        // mark, so the new augments are never wiped again. Nothing else in
        // the game reads the mark.
        fresh = spawnstruct();
        fresh.majorname = "none";
        fresh.minorname = "none";
        fresh.bonusmajoraugments = [];
        fresh.bonusminoraugments = [];
        if ( !istrue( slot.augments_erased ) )
        {
            if ( isdefined( slot.majorname ) )
            {
                fresh.majorname = slot.majorname;
            }
            if ( isdefined( slot.minorname ) )
            {
                fresh.minorname = slot.minorname;
            }
            if ( isdefined( slot.bonusmajoraugments ) )
            {
                fresh.bonusmajoraugments = slot.bonusmajoraugments;
            }
            if ( isdefined( slot.bonusminoraugments ) )
            {
                fresh.bonusminoraugments = slot.bonusminoraugments;
            }
        }
        fresh.augments_erased = 1;
        self.zombie_augments[ type ] = fresh;
        slot = fresh;

        major = rr_bv_pick( rr_bv_candidates( type, 1 ), slot.majorname );
        minor = rr_bv_pick( rr_bv_candidates( type, 0 ), slot.minorname );
        if ( isdefined( major ) )
        {
            self utility::callsharedfunc( #"zombie", #"give_player_augment", major, 0, #"rr_blood_vials" );
            picks[ picks.size ] = major;
            changed++;
        }
        if ( isdefined( minor ) )
        {
            self utility::callsharedfunc( #"zombie", #"give_player_augment", minor, 0, #"rr_blood_vials" );
            picks[ picks.size ] = minor;
            changed++;
        }
    }
    rr_bv_debug( self.name + ": " + changed + " augment slot(s) shuffled" );

    // v10.0 backstop: for 40 s, if anything still clears a slot, give the
    // pick back (the stock relic also wipes ~2 s after a spawn).
    for ( t = 0; t < 20; t++ )
    {
        wait 2;
        foreach ( a in picks )
        {
            b = level.zombie_augments[ a ];
            if ( !isdefined( b ) || !isdefined( self.zombie_augments ) )
            {
                continue;
            }
            cur = self.zombie_augments[ b.augmenttype ];
            if ( !isdefined( cur ) )
            {
                continue;
            }
            have = cur.minorname;
            if ( istrue( b.ismajor ) )
            {
                have = cur.majorname;
            }
            if ( !( have === a ) )
            {
                if ( !istrue( cur.augments_erased ) )
                {
                    cur.augments_erased = 1;
                }
                self utility::callsharedfunc( #"zombie", #"give_player_augment", a, 0, #"rr_blood_vials" );
            }
        }
    }
}

function private rr_bv_debug( text )
{
    rr_ev( "BloodVials: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Blood Vials: " + text );
        }
    }
}

// =====================================================================
// v10.0: CIVIL PROTECTOR HEAD  (lose a perk every 350 kills)
// =====================================================================

function private rr_cph_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( level.rr_civil_protector >= 1 && isdefined( level.zm_relic_modifiers ) )
        {
            relic = level.zm_relic_modifiers[ #"hash_3385fa4802fa103e" ];
            if ( isdefined( relic ) && !( relic.var_c7936ba2a928b771 === level.rr_cph_kills ) )
            {
                relic.var_c7936ba2a928b771 = level.rr_cph_kills;
                if ( level.gsr_debug >= 1 && isdefined( level.players ) )
                {
                    foreach ( p in level.players )
                    {
                        if ( isdefined( p ) )
                        {
                            p iprintln( "^5[Relic Rebalance] ^7Civil Protector Head: a perk every " + level.rr_cph_kills + " kills" );
                        }
                    }
                }
            }
        }
        wait 1;
    }
}

// =====================================================================
// v10.0: MANGLER HELMET  (Ultra tools / PaP 4 crystals in the loot pool)
// =====================================================================

function private rr_mh_on()
{
    mm = level.zm_mode_modifiers;
    return level.rr_mangler_helmet >= 1 && isdefined( mm ) && istrue( mm.zmmodenoarsenal );
}

// Cursed Reimagined's "no Aether Tools" rule (and its other rules) set
// these when they install; if any is set, never create an aether tool.
function private rr_mh_cr_blocks_tools()
{
    return istrue( level.cursed_damage_tier_hooked ) || istrue( level.cursed_arsenal_prompt_watch ) || istrue( level.cursed_classic_knife_check_wrapped );
}

function private rr_mh_watch()
{
    level endon( #"game_ended" );
    while ( !rr_mh_on() )
    {
        wait 1;
    }
    // Hook the two items by name as they spawn in the world.
    common_item::function_c7bbbfcefe78f798( "t10_aethertool4", &rr_mh_on_tool4_spawned );
    common_item::function_c7bbbfcefe78f798( "t10_aethercrystal3", &rr_mh_on_crystal3_spawned );
    rr_mh_debug( "active" );
}

function private rr_mh_should_swap()
{
    if ( zm_utility::get_round_number() >= level.rr_mh_full_swap_round )
    {
        return true;
    }
    return randomint( 100 ) < level.rr_mh_upgrade_chance;
}

function rr_mh_on_tool4_spawned( params )
{
    if ( !rr_mh_on() || rr_mh_cr_blocks_tools() )
    {
        return;
    }
    level thread rr_mh_swap( params, %"zmloot_aether_tool_5", "Legendary tool -> Ultra tool" );
}

function rr_mh_on_crystal3_spawned( params )
{
    if ( !rr_mh_on() )
    {
        return;
    }
    level thread rr_mh_swap( params, %"zmloot_aether_crystal_4", "PaP 3 crystal -> PaP 4 crystal" );
}

function private rr_mh_swap( params, new_scriptable, label )
{
    rr_d( "mangler_swap" );
    waittillframeend();
    if ( !isdefined( params ) || !isdefined( params.item ) )
    {
        return;
    }
    item = params.item;
    // Leave items a player dropped and quest items alone.
    if ( istrue( item.quest_item ) )
    {
        return;
    }
    if ( isdefined( params.spawnoptions ) && isdefined( params.spawnoptions.spawningentity ) && isplayer( params.spawnoptions.spawningentity ) )
    {
        return;
    }
    if ( !rr_mh_should_swap() )
    {
        return;
    }
    origin = item.origin;
    angles = item.angles ?? ( 0, 0, 0 );
    if ( !isdefined( origin ) )
    {
        return;
    }
    common_item::items_scriptable_cleanup( item );
    common_item::items_spawnnewitemfromscriptable( new_scriptable, origin, angles );
    rr_mh_debug( label + " (round " + zm_utility::get_round_number() + ")" );
}

function private rr_mh_debug( text )
{
    rr_ev( "Mangler: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Mangler Helmet: " + text );
        }
    }
}

// =====================================================================
// v10.0: AGARTHAN DEVICE  (elemental every other round, no super sprint,
//                         no armored zombies on those rounds)
// =====================================================================

function private rr_ag_on()
{
    return level.rr_agarthan >= 1 && isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"elemental_base_zombies" ] );
}

// v10.0: the elemental type is the one the stock relic itself picked this
// round (its own round-start callback registers it before this runs), so
// it's always a type the map has. Agni / plain picks are swapped for an
// elemental type it picked on an earlier round. No engine lookups needed.
function private rr_ag_pick_type( rs )
{
    if ( !isdefined( level.rr_ag_seen ) )
    {
        level.rr_ag_seen = [];
    }
    pick = undefined;
    list = rs.aitypeoverridemap[ "zombie_base" ];
    if ( isdefined( list ) && isarray( list ) && list.size > 0 )
    {
        pick = list[ list.size - 1 ];
    }
    if ( isdefined( pick ) )
    {
        name = tolower( "" + pick );
        if ( name != "zombie_base" && !issubstr( name, "agni" ) && !issubstr( name, "armored" ) )
        {
            if ( !arraycontains( level.rr_ag_seen, pick ) )
            {
                level.rr_ag_seen[ level.rr_ag_seen.size ] = pick;
            }
            return pick;
        }
    }
    if ( level.rr_ag_seen.size > 0 )
    {
        return level.rr_ag_seen[ randomint( level.rr_ag_seen.size ) ];
    }
    return undefined;
}

function private rr_ag_on_round_start( params )
{
    if ( !rr_ag_on() )
    {
        return;
    }
    level thread rr_ag_apply_round();
}

// Runs right after the relic's own round-start pick and overrides it.
function private rr_ag_apply_round()
{
    rr_d( "agarthan_round" );
    level endon( #"game_ended" );
    waittillframeend();
    waitframe();
    if ( !isdefined( level.var_a009ab14ee0d3223 ) )
    {
        return;
    }
    rs = level.var_a009ab14ee0d3223;
    if ( !isdefined( rs.aitypeoverridemap ) )
    {
        rs.aitypeoverridemap = [];
    }
    round = zm_utility::get_round_number();
    armored = [ "zombie_base_armored_light", "zombie_base_armored_heavy", "zombie_base_armored_agni" ];
    type = undefined;
    if ( ( round % 2 ) == 0 )
    {
        type = rr_ag_pick_type( rs );
    }

    if ( ( round % 2 ) == 1 || !isdefined( type ) )
    {
        // Default round: normal zombies, armored back to normal.
        rs.aitypeoverridemap[ "zombie_base" ] = undefined;
        if ( istrue( level.rr_ag_armored_swapped ) )
        {
            foreach ( sub in armored )
            {
                rs.aitypeoverridemap[ sub ] = level.rr_ag_saved[ sub ];
            }
            level.rr_ag_armored_swapped = undefined;
        }
        level.rr_ag_type = undefined;
        rr_ag_debug( "round " + round + ": normal zombies" );
        return;
    }

    level.rr_ag_type = type;
    rs.aitypeoverridemap[ "zombie_base" ] = [ type ];
    // No armored zombies this round: they become the elemental type.
    if ( !istrue( level.rr_ag_armored_swapped ) )
    {
        level.rr_ag_saved = [];
        foreach ( sub in armored )
        {
            level.rr_ag_saved[ sub ] = rs.aitypeoverridemap[ sub ];
        }
        level.rr_ag_armored_swapped = 1;
    }
    foreach ( sub in armored )
    {
        rs.aitypeoverridemap[ sub ] = [ type ];
    }
    rr_ag_debug( "round " + round + ": " + type + " (no armored, no super sprint)" );
}

function private rr_ag_on_agent_spawned( params )
{
    rr_d( "agarthan_spawn" );
    if ( !rr_ag_on() || !isdefined( level.rr_ag_type ) || !isdefined( params ) || !isdefined( params.agent ) )
    {
        return;
    }
    params.agent thread rr_ag_speed_cap();
}

// Elemental zombies on these rounds: super sprint -> sprint.
function private rr_ag_speed_cap()
{
    rr_d( "agarthan_zombie" );
    self endon( #"death" );
    wait 0.5;   // let the zombie finish its setup
    sub = "" + ( self.subclass ?? "" );
    if ( !isdefined( level.rr_ag_type ) || tolower( sub ) != tolower( "" + level.rr_ag_type ) )
    {
        return;
    }
    capped = 0;
    while ( true )
    {
        structs = self.move_speed_priority_structs;
        top = undefined;
        if ( isarray( structs ) )
        {
            // Highest request that is not this mod's own.
            for ( i = structs.size - 1; i >= 0; i-- )
            {
                if ( isstruct( structs[ i ] ) && !( structs[ i ].id === "rr_agarthan" ) )
                {
                    top = structs[ i ];
                    break;
                }
            }
        }
        wants_super = isdefined( top ) && top.move_speed_value === "super_sprint";
        if ( wants_super && !capped )
        {
            self zombie_utils::function_a8ce00e0448cb6f0( "sprint", "rr_agarthan", 50 );
            capped = 1;
        }
        else if ( !wants_super && capped )
        {
            self zombie_utils::function_a8ce00e0448cb6f0( undefined, "rr_agarthan", 50 );
            capped = 0;
        }
        wait 0.25;
    }
}

function private rr_ag_debug( text )
{
    rr_ev( "Agarthan: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Agarthan Device: " + text );
        }
    }
}

// =====================================================================
// v10.0: MR PEEKS EGG - MAP WONDER WEAPON
// zm_relic_mrp_events on_item_used: an egg whose reward has
// "map_wonder_weapon" picks from getscriptbundle( level.var_8b6bf63f61fe01f9 ),
// keeping entries flagged ismapwonderweapon. In this mode that lookup comes
// back empty (Cursed box list), so the egg never gave the Wonder Weapon. If
// the game's own lookup finds nothing, this spawns the map's Wonder Weapon at
// the egg instead. Same quest rules as the game; never doubles up.
// =====================================================================

function private rr_egg_ww_item()
{
    switch ( level.mapname )
    {
        case "zm_sat_firefly": return "zm_sat_item_weapon_ww_firefly";
        case "zm_sat_hornet": return "zm_sat_item_weapon_ww_hornet";
        case "zm_sat_locust": return "zm_sat_item_weapon_ww_locust";
        case "zm_sat_mantis": return "zm_sat_item_weapon_ww_mantis";
        case "zm_sat_ruby": return "zm_sat_item_weapon_ww_ruby";
        case "zm_sat_scarab": return "zm_sat_item_weapon_ww_scarab";
    }
    return undefined;
}

// True only if the game's own lookup would find a map Wonder Weapon.
function private rr_egg_stock_ok()
{
    name = level.var_8b6bf63f61fe01f9;
    if ( !isdefined( name ) )
    {
        return false;
    }
    wb = getscriptbundle( name );
    if ( !isdefined( wb ) )
    {
        return false;
    }
    if ( !isdefined( wb.itementries ) )
    {
        return false;
    }
    foreach ( item in wb.itementries )
    {
        if ( !isdefined( item ) || !isdefined( item.itemspawnentry ) )
        {
            continue;
        }
        ib = getscriptbundle( item.itemspawnentry );
        if ( !isdefined( ib ) || !isdefined( ib.ref ) )
        {
            continue;
        }
        wn = getxhashasset( ib.ref );
        md = level.weaponmetadata[ wn ];
        if ( isdefined( md ) )
        {
            if ( istrue( md.ismapwonderweapon ) )
            {
                return true;
            }
        }
    }
    return false;
}

function private rr_egg_used( params )
{
    if ( !isdefined( params ) || !isdefined( params.item ) )
    {
        return;
    }
    tier = params.item.relic_mrp_item_tier;
    if ( !isdefined( tier ) || tier < 1 )
    {
        return;
    }
    origin = params.item.origin;
    b = level.relic_mrp_event_bundle;
    if ( !isdefined( b ) || !isdefined( origin ) )
    {
        return;
    }
    reward = undefined;
    if ( tier == 1 )
    {
        reward = b.rewardstier1;
    }
    else if ( tier == 2 )
    {
        reward = b.rewardstier2;
    }
    else if ( tier == 3 )
    {
        reward = b.rewardstier3;
    }
    if ( !isdefined( reward ) || !isdefined( reward.reliceventscriptreward ) )
    {
        return;
    }
    wants = 0;
    foreach ( r in reward.reliceventscriptreward )
    {
        if ( isdefined( r ) && r.reliceventscriptreward === #"map_wonder_weapon" )
        {
            wants = 1;
        }
    }
    if ( !wants )
    {
        return;
    }
    // Same quest rules as the game.
    if ( level.mapname == "zm_sat_ruby" )
    {
        done = level utility::flag( "ruby_wwq_complete" );
        if ( !istrue( done ) )
        {
            return;
        }
    }
    if ( level.mapname == "zm_sat_locust" )
    {
        done = level utility::flag( "ww_step_08" );
        if ( !istrue( done ) )
        {
            return;
        }
    }
    item = rr_egg_ww_item();
    if ( !isdefined( item ) )
    {
        return;
    }
    ok = rr_egg_stock_ok();
    if ( istrue( ok ) )
    {
        return;   // the game's own reward works here: nothing to add
    }
    spawnoptions = common_item::items_initspawnoptions_spawnfromposition( origin );
    common_item::function_57b88e025e5fb03e( hashcat( %"itemspawnentry:", item ), undefined, spawnoptions );
    rr_ev( "Mr Peeks egg: map Wonder Weapon given" );
}

// =====================================================================
// v10.0: WRESTLING BELT  (weapon wall-buys randomize each round)
// The stock relic (zombie_mode_modifiers on_round_end_randomize_wallbuy)
// skips every wall whose wallbuy_scriptable.disable_upgrade is set, and
// Cursed Reimagined sets it on every weapon wall for its Green lock, so
// nothing changed. This runs the same swap for exactly those walls (the
// ones stock skipped), so it never doubles up with the stock relic.
// =====================================================================

function private rr_wb_on()
{
    mm = level.zm_mode_modifiers;
    return level.rr_wrestling_belt >= 1 && isdefined( mm ) && istrue( mm.var_15a59900eb1cb459 );
}

function private rr_wb_on_round_end( params )
{
    if ( !rr_wb_on() || !isdefined( level.a_s_wallbuy_locations ) )
    {
        return;
    }
    level thread rr_wb_randomize();
}

function private rr_wb_randomize()
{
    level endon( #"game_ended" );
    level notify( #"rr_wb_randomize" );
    level endon( #"rr_wb_randomize" );
    waitframe();   // let the stock randomizer go first (it skips locked walls)

    info = level.zm_mode_modifiers.var_baa2e34a68beadf7;
    if ( !isdefined( info ) )
    {
        return;
    }
    if ( !isdefined( info.excluded_item_weapons ) || info.excluded_item_weapons.size == 0 )
    {
        info.excluded_item_weapons = zombie_mode_modifiers::function_89b2528b4a999090();
    }

    swapped = 0;
    locations = level.a_s_wallbuy_locations;
    foreach ( wallbuy_struct in locations )
    {
        if ( !isdefined( wallbuy_struct ) )
        {
            continue;
        }
        ws = wallbuy_struct.wallbuy_scriptable;
        // Only walls Cursed Reimagined locked (it marks them cursed_white_chalk).
        // Without CR the stock relic randomizes the walls itself, and walls a
        // map locks for its own events stay skipped like stock.
        if ( !isdefined( ws ) || !isdefined( ws.weapon_root_name ) || istrue( ws.b_disable_randomize_wallbuy ) || !isdefined( ws.disable_upgrade ) || !istrue( ws.cursed_white_chalk ) )
        {
            continue;
        }
        new_name = ws zombie_mode_modifiers::choose_random_wallbuy();
        if ( !isdefined( new_name ) || new_name === ws.weapon )
        {
            continue;
        }
        if ( !isdefined( wallbuy_struct.original_script_noteworthy ) )
        {
            wallbuy_struct.original_script_noteworthy = wallbuy_struct.script_noteworthy;
        }
        rarity = ws.rarity;   // keeps the wall's rarity (Green with Cursed Reimagined)
        ws freescriptable();
        if ( isdefined( ws.gunmodel ) )
        {
            ws.gunmodel delete();
        }
        wallbuy_struct.script_noteworthy = new_name;
        wallbuy_struct utility::callsharedfunc( #"wallbuy", #"spawn_wallbuy_internal", wallbuy_struct, rarity );
        nws = wallbuy_struct.wallbuy_scriptable;
        if ( isdefined( nws ) )
        {
            if ( !( wallbuy_struct.script_noteworthy === wallbuy_struct.original_script_noteworthy ) )
            {
                zombie_mode_modifiers::function_8aee443ce950d61d( wallbuy_struct );
            }
            fxdir = anglestoright( nws.angles );
            updir = anglestoup( nws.angles );
            playfx( utility::getfx( "vfx_wallbuy_upgrade" ), nws.origin, fxdir, updir );
            swapped++;
        }
        waitframe();
    }
    level callback::callback( #"hash_6e3acfc32f60c580" );
    rr_ev( "Wrestling Belt: " + swapped + " wall-buy(s) randomized" );
}

// =====================================================================
// v10.0: PER-WEAPON DAMAGE CALLBACKS (Cursed Reimagined's classic 1911)
// zombie_damage runs relic damage modifiers first and per-weapon callbacks
// (zombie_utils::register_zombie_weapon_damage_callback) after them. A
// callback that returns a value SETS the damage, so the Music Box and the
// Gramophone were undone for those weapons (CR's white 1911). Each
// callback is wrapped: it runs first, then the relics are applied to the
// value it set.
// =====================================================================

function private rr_wcb_watch()
{
    level endon( #"game_ended" );
    level.rr_wcb_orig = [];
    while ( true )
    {
        map = level.var_ad4a0c0e90a75e96;
        if ( isdefined( map ) && isarray( map ) )
        {
            todo = [];
            foreach ( name, f in map )
            {
                if ( isdefined( f ) && !( f === &rr_wcb_wrap ) )
                {
                    todo[ todo.size ] = name;
                }
            }
            foreach ( name in todo )
            {
                level.rr_wcb_orig[ name ] = level.var_ad4a0c0e90a75e96[ name ];
                level.var_ad4a0c0e90a75e96[ name ] = &rr_wcb_wrap;
                rr_ev( "weapon damage rule wrapped: " + name );
            }
        }
        wait 2;
    }
}

// self = the zombie. Same signature as the game's weapon callbacks.
function rr_wcb_wrap( dmg_struct )
{
    if ( !isdefined( dmg_struct ) )
    {
        return -1;
    }
    w = dmg_struct.objweapon;
    if ( !isdefined( w ) || !isweapon( w ) )
    {
        w = dmg_struct.sweapon;
    }
    if ( !isdefined( w ) || !isdefined( w.basename ) )
    {
        return -1;
    }
    orig = level.rr_wcb_orig[ w.basename ];
    if ( !isdefined( orig ) )
    {
        return -1;
    }
    result = self [[ orig ]]( dmg_struct );
    if ( !isdefined( result ) || result < 0 )
    {
        return result;   // it left the damage alone: relics already applied
    }

    // Music Box: same filter as every other hit.
    if ( rr_mb_relic_on() )
    {
        dmg_struct.idamage = result;
        if ( level.rr_music_box >= 1 )
        {
            if ( !rr_mb_is_wonder( dmg_struct.sweapon ) )
            {
                result = self rr_mb_filter( dmg_struct );
            }
        }
        else
        {
            result = self zombie_mode_modifiers::function_309ee76ffd6083c2( dmg_struct );
        }
    }
    // Gramophone: same multiplier as every other hit.
    if ( rr_gramo_relic_on() && isdefined( result ) && result > 0 && isdefined( dmg_struct.eattacker ) && isplayer( dmg_struct.eattacker ) )
    {
        if ( level.rr_gramophone >= 1 )
        {
            result = int( result * level.rr_gramo_damage_mult );
        }
        else
        {
            result = int( result * ( 1 + ( level.zm_mode_modifiers.extradamage ?? 0.25 ) ) );
        }
    }
    return result;
}

// =====================================================================
// v10.0: MUSIC BOX  (wonder weapons exempt, critical kills x2 points)
// =====================================================================

function private rr_mb_relic_on()
{
    mm = level.zm_mode_modifiers;
    return isdefined( mm ) && istrue( mm.var_ec86147eb5afdfe );
}

function private rr_mb_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        if ( level.rr_music_box >= 1 && rr_mb_relic_on() )
        {
            if ( !istrue( level.rr_mb_hooked ) )
            {
                // Damage: run wonder weapons past the relic's filter.
                zombie_mode_modifiers::function_9c9da0455f2c2a45( "only_critical_dmg", &rr_mb_damage );
                level.rr_mb_hooked = 1;
                rr_mb_debug( "active" );
            }
        }
        wait 1;
    }
}

// v10.0: wonder weapons only. weapon::iswonderweapon also let normal guns
// (the 1911) through, so this checks the weapon name instead: every
// wonder weapon is named "sat_ww_..." (Ray Gun sat_ww_raygun, sat_ww_ruby_zm...).
function private rr_mb_is_wonder( w )
{
    if ( !isdefined( w ) || isnullweapon( w ) || !isdefined( w.basename ) )
    {
        return false;
    }
    // v10.0: the game's own checks (a weapon name can't be turned into text
    // in this build, so the old name test never matched anything).
    if ( weapon::iswonderweapon( w ) )
    {
        return true;
    }
    return istrue( weapon::ismapwonderweapon( w ) );
}

// Same signature as the stock modifier. self = the zombie being hit.
function rr_mb_damage( dmg_struct )
{
    rr_d( "mubox_hit" );
    if ( level.rr_test_print >= 1 && ( level.rr_mb_logged ?? 0 ) < 8 && isdefined( dmg_struct ) && isdefined( self ) )
    {
        level.rr_mb_logged = ( level.rr_mb_logged ?? 0 ) + 1;
        wn = "none";
        if ( isdefined( dmg_struct.sweapon ) && !isnullweapon( dmg_struct.sweapon ) )
        {
            wn = "weapon";
        }
        rr_ev( "MusicBox filter: " + ( self.subclass ?? "?" ) + " crit " + istrue( dmg_struct.biscritical ) + " " + wn + " ai " + isai( self ) + " agent " + isagent( self ) );
    }
    if ( isdefined( dmg_struct ) && rr_mb_is_wonder( dmg_struct.sweapon ) )
    {
        if ( isdefined( self ) && isagent( self ) )
        {
            self zombie_mode_modifiers::disable_zombie_damage_invuln();
        }
        return dmg_struct.idamage;   // wonder weapon: relic ignored
    }
    return self rr_mb_filter( dmg_struct );
}

// v10.0: the game's own critical-only check, but for every zombie AI. The
// stock check skips anything that isn't an "agent", and normal zombies on
// some maps are spawned as actors, so they took full body-shot damage.
function private rr_mb_filter( dmg_struct )
{
    if ( !isdefined( self ) || !isdefined( dmg_struct ) || !( isai( self ) || isagent( self ) ) )
    {
        return dmg_struct.idamage;
    }
    w = dmg_struct.sweapon;
    info = level.zm_mode_modifiers.var_26d1ac1d9963c5ba;

    ignored = 0;
    if ( isdefined( w ) && !isnullweapon( w ) && isdefined( info ) && isdefined( info.var_b3c8a091451e9502 ) && isdefined( w.basenamehash ) )
    {
        ignored = istrue( info.var_b3c8a091451e9502[ w.basenamehash ] );
    }
    map_ww = isdefined( w ) && !isnullweapon( w ) && weapon::ismapwonderweapon( w );

    trap = 0;
    if ( ( isdefined( dmg_struct.einflictor ) && dmg_struct.einflictor.targetname === "trap_attacker" ) || ( isdefined( dmg_struct.eattacker ) && dmg_struct.eattacker.targetname === "trap_attacker" ) )
    {
        trap = 1;
    }

    bad_attacker = 0;
    if ( ( isdefined( dmg_struct.eattacker ) && ( dmg_struct.eattacker.classname === "script_vehicle" || dmg_struct.eattacker.classname === "script_origin" ) )
        || ( isdefined( dmg_struct.einflictor ) && dmg_struct.einflictor.classname === "script_vehicle" ) )
    {
        bad_attacker = !( isdefined( dmg_struct.einflictor ) && istrue( dmg_struct.einflictor.streakinfo ) );
    }

    bad_ai = 0;
    if ( isdefined( self.zombieaisetting ) && isstring( self.zombieaisetting ) && isdefined( info ) && isdefined( info.var_4e4d555d3a43a778 ) )
    {
        bad_ai = istrue( info.var_4e4d555d3a43a778[ self.zombieaisetting ] );
    }

    if ( !istrue( dmg_struct.biscritical ) && !( self.aicategory === "boss" ) && !map_ww && !ignored && !bad_ai && !trap && !bad_attacker )
    {
        if ( isdefined( dmg_struct.metabonename ) )
        {
            // Armor piece hit: the game breaks it for 1 damage (stock).
            self zombie_mode_modifiers::disable_zombie_damage_invuln();
            utility::callsharedfunc( #"zombie", #"damagemetabone", dmg_struct );
            dmg_struct.idamage = 1;
        }
        else
        {
            dmg_struct.idamage = 0;
            self zombie_mode_modifiers::set_zombie_damage_invuln();
        }
    }
    else
    {
        self zombie_mode_modifiers::disable_zombie_damage_invuln();
    }
    return dmg_struct.idamage;
}

// v10.0: kill points are handed out by the game engine, not through the
// script points hook, so instead the killer gets a bonus on top when a
// zombie dies from a critical hit. self = the zombie that died.
function private rr_mb_on_zombie_killed( params )
{
    rr_d( "zombie_died" );
    // v10.0 TEST: the Pen's mimic roll values on the first kills of each round.
    if ( level.rr_test_print >= 1 && isdefined( rr_pen_params() ) )
    {
        r = zm_utility::get_round_number();
        if ( !( level.rr_pen_log_round === r ) )
        {
            level.rr_pen_log_round = r;
            level.rr_pen_log_n = 0;
        }
        if ( level.rr_pen_log_n < 3 )
        {
            level.rr_pen_log_n++;
            pp = rr_pen_params();
            rr_ev( "Pen kill: chance " + ( pp.mimic_spawn_chance ?? "?" ) + " on map " + ( level.var_7376e4ac664af8e0 ?? "undef" ) + "/" + ( pp.mimic_spawn_limit ?? "?" ) + " fog " + istrue( self.b_is_fog_zombie ) + " nodrops " + istrue( self.disable_zombie_drops ) );
        }
    }
    rr_d( "mubox_kill" );
    if ( level.rr_music_box < 1 || !rr_mb_relic_on() || !isdefined( params ) )
    {
        return;
    }
    attacker = params.eattacker;
    if ( !isdefined( attacker ) || !isplayer( attacker ) )
    {
        return;
    }
    crit = istrue( params.biscritical );
    if ( !crit && isdefined( self ) && isdefined( self.last_dmg_struct ) )
    {
        crit = istrue( self.last_dmg_struct.biscritical );
    }
    if ( !crit )
    {
        return;
    }
    if ( level.rr_mb_crit_kill_bonus <= 0 )
    {
        return;
    }
    // v10.0: same path the game's own kill points use in this mode
    // (zombie_mode_modifiers classic points): Double Points applies and a
    // "+100" popup shows next to the stock one.
    if ( utility::issharedfuncdefined( #"points", #"zm_give_points_override" ) )
    {
        utility::callsharedfunc( #"points", #"zm_give_points_override", attacker, level.rr_mb_crit_kill_bonus, #"zombie_kia_r_mod", spawnstruct() );
        if ( level.rr_diag >= 1 || level.rr_test_print >= 1 || level.gsr_debug >= 1 )
        {
            rr_mb_debug( "critical kill bonus +" + level.rr_mb_crit_kill_bonus + " (popup path)" );
        }
        return;
    }
    bonus = int( level.rr_mb_crit_kill_bonus * attacker points::get_point_scalar() );
    attacker points::zm_add_points( bonus );
    if ( utility::issharedfuncdefined( #"points", #"display_points_gained" ) )
    {
        attacker utility::callsharedfunc( #"points", #"display_points_gained", #"zombie_kia_r_mod", bonus, undefined, undefined, 0, 1 );
    }
    if ( level.rr_diag >= 1 || level.rr_test_print >= 1 || level.gsr_debug >= 1 )
    {
        rr_mb_debug( "critical kill bonus +" + bonus + " (direct)" );
    }
}

function private rr_mb_debug( text )
{
    rr_ev( "MusicBox: " + text );
    if ( level.gsr_debug < 1 || !isdefined( level.players ) )
    {
        return;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) )
        {
            p iprintln( "^5[Relic Rebalance] ^7Music Box: " + text );
        }
    }
}

// =====================================================================
// v10.0: RELIC LIST FOR THE MENU TEXT (Lua reads dvar rr_relics)
// =====================================================================

function private rr_ui_on( id )
{
    switch ( id )
    {
        case "spork": return 1;
        case "pen": return level.rr_lawyers_pen;
        case "wings": return level.rr_dragon_wings;
        case "rocket": return level.rr_rocket;
        case "pswitch": return level.rr_power_switch;
        case "gramo": return level.rr_gramophone;
        case "vrill": return level.rr_vrill_sphere;
        case "elephant": return level.rr_stuffed_elephant;
        case "valk": return level.rr_valkyrie_helmet;
        case "film": return level.rr_film_reel;
        case "vials": return level.rr_blood_vials;
        case "cph": return level.rr_civil_protector;
        case "mangler": return level.rr_mangler_helmet;
        case "agarthan": return level.rr_agarthan;
        case "mubox": return level.rr_music_box;
        case "belt": return level.rr_wrestling_belt;
        case "mannequin": return level.rr_mannequin;
        case "arnie": return level.rr_dancing_arnie;
        case "seed": return level.rr_seed;
        case "fang": return level.rr_spider_fang;
        case "gong": return level.rr_gong;
        case "teddy": return level.rr_teddy;
        case "stone": return level.rr_stone;
        case "druid": return level.rr_druid_stone;   // stock for now (rework moved to Vrill Sphere)
    }
    return 0;
}

function private rr_ui_add( id, modifier )
{
    e = spawnstruct();
    e.id = id;
    e.modifier = modifier;
    level.rr_ui_entries[ level.rr_ui_entries.size ] = e;
}

function private rr_ui_watch()
{
    rr_d( "ui_watch" );
    level endon( #"game_ended" );
    level.rr_ui_entries = [];
    rr_ui_add( "spork", #"hash_811ac96901a51875" );
    rr_ui_add( "pen", #"mimics_infiltrate" );
    rr_ui_add( "wings", #"disable_powerups" );
    rr_ui_add( "rocket", #"no_score_streaks" );
    rr_ui_add( "pswitch", #"equipment_change_carousel" );
    rr_ui_add( "gramo", #"extra_bullet_cost" );
    rr_ui_add( "vrill", #"perk_limit_wrapped" );
    rr_ui_add( "elephant", #"delay_health_regen" );
    rr_ui_add( "valk", #"electric_fields" );
    rr_ui_add( "film", #"hash_45b90ec96daab099" );
    rr_ui_add( "vials", #"no_augments" );
    rr_ui_add( "cph", #"hash_3385fa4802fa103e" );
    rr_ui_add( "mangler", #"no_arsenal" );
    rr_ui_add( "agarthan", #"elemental_base_zombies" );
    rr_ui_add( "mubox", #"only_critical_damage" );
    rr_ui_add( "belt", #"randomize_wallbuys" );
    rr_ui_add( "mannequin", #"no_armor" );
    rr_ui_add( "arnie", #"perk_machines_give_random_perks" );
    rr_ui_add( "seed", #"no_mystery_box" );
    rr_ui_add( "fang", #"hash_36bc7ab5ef9c8d9f" );
    rr_ui_add( "gong", #"hash_f3e8a30323baa1f4" );
    rr_ui_add( "teddy", #"hash_d8b0d1a0c6dd54d6" );
    rr_ui_add( "stone", #"no_self_revives" );
    rr_ui_add( "druid", #"no_bleedout_bar" );
    // v10.0: no text is built while nothing changes. Each check only makes
    // a number (one bit per active rework); the text is built and sent
    // only when that number changes (normally once per match).
    last = -1;
    while ( true )
    {
        mask = 0;
        bit = 1;
        if ( level.rr_ui_relic_list >= 1 && isdefined( level.zm_relic_modifiers ) )
        {
            foreach ( e in level.rr_ui_entries )
            {
                if ( isdefined( level.zm_relic_modifiers[ e.modifier ] ) && rr_ui_on( e.id ) >= 1 )
                {
                    mask += bit;
                }
                bit *= 2;
            }
        }
        if ( mask != last )
        {
            // v10.0: plain checks again (no bit operators) to build the list.
            text = "";
            if ( level.rr_ui_relic_list >= 1 && isdefined( level.zm_relic_modifiers ) )
            {
                foreach ( e in level.rr_ui_entries )
                {
                    if ( isdefined( level.zm_relic_modifiers[ e.modifier ] ) && rr_ui_on( e.id ) >= 1 )
                    {
                        text = text + e.id + " ";
                    }
                }
            }
            setdvar( "rr_relics", text );
            rr_ev( "relic list for menu/Lua: " + text );
            last = mask;
        }
        wait 5;
    }
}

// =====================================================================
// v10.0: DANCING ARNIE - HARD ARMOR (replaces random perks)
// =====================================================================
// Stock (zm_relic_perk_machines_give_random_perks.gsc -> zombie_mode_
// modifiers set_perk_machines_give_random_perks()): the relic sets
// level.var_3ae3959c37a85611 (read by perk_machines.gsc), registers the
// "override_perk_machine_hint" shared func and puts an fx on every machine
// (stopped by notify hash_57459154b9c4e898). The relic counts as on while
// level.zm_relic_modifiers[ "perk_machines_give_random_perks" ] is set
// (zm_relics is_relic_modifier_active). While it is on, all three are
// undone (machines sell their own perk again) and
// level.rr_arnie_hard_armor tells Cursed Reimagined to use hard armor.
function private rr_arnie_relic_on()
{
    if ( isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"perk_machines_give_random_perks" ] ) )
    {
        return true;
    }
    // v10.0: relic challenge fights switch every relic off for the fight
    // (zm_relics::deactivate_all_relics only clears zm_relic_modifiers;
    // the picked relic stays in level.active_relics). Hard armor stays on.
    if ( isdefined( level.active_relics ) )
    {
        if ( !isdefined( level.rr_arnie_relic_hash ) )
        {
            level.rr_arnie_relic_hash = getxhashasset( "relic:sat_zm_locust_gamma_cr" );
        }
        foreach ( r in level.active_relics )
        {
            if ( r === level.rr_arnie_relic_hash )
            {
                return true;
            }
        }
    }
    return false;
}

function private rr_arnie_watch()
{
    level endon( #"game_ended" );
    level.rr_arnie_hard_armor = 0;
    while ( true )
    {
        on = level.rr_dancing_arnie >= 1 && rr_arnie_relic_on();
        if ( on && istrue( level.var_3ae3959c37a85611 ) )
        {
            level.var_3ae3959c37a85611 = undefined;
            utility::clearsharedfunc( #"perk_machine", #"override_perk_machine_hint" );
            level notify( #"hash_57459154b9c4e898" );
            rr_ev( "Dancing Arnie: random perks removed, hard armor on" );
        }
        level.rr_arnie_hard_armor = on;
        wait 0.1;
    }
}

// Shown once per player so you can see the file is running.
function private rr_loaded_message( params )
{
    if ( level.rr_show_loaded < 1 || !isplayer( self ) || istrue( self.rr_loaded_shown ) )
    {
        return;
    }
    self.rr_loaded_shown = 1;
    self iprintlnbold( "^5Relic Rebalance v10.0 ^7loaded" );
}

// =====================================================================
// v10.0: CRASH DIAGNOSTICS
// Every hooked part calls rr_d( name ) when it runs. Once a second a
// summary goes into dvar rr_diag (the Lua file shows it in a match):
// time, round, last part that ran, how often each part ran in the last
// second and in total, and the sizes of everything the mod keeps.
// =====================================================================

function rr_d( name )
{
    if ( !isdefined( level.rr_diag ) || level.rr_diag < 1 )
    {
        return;
    }
    if ( !isdefined( level.rr_dc ) )
    {
        level.rr_dc = [];
    }
    if ( !isdefined( level.rr_dc[ name ] ) )
    {
        level.rr_dc[ name ] = 0;
    }
    level.rr_dc[ name ]++;
    level.rr_dlast = name;
}

function private rr_diag_cut( text, n )
{
    if ( text.size > n )
    {
        return getsubstr( text, 0, n );
    }
    return text;
}

// Last few notable events, with the match time they happened at.
function rr_ev( text )
{
    if ( isdefined( level.rr_test_print ) && level.rr_test_print >= 1 && isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p iprintln( "^5[RR] ^7" + text );
            }
        }
    }
    if ( !isdefined( level.rr_diag ) || level.rr_diag < 1 )
    {
        return;
    }
    if ( !isdefined( level.rr_events ) )
    {
        level.rr_events = [];
    }
    secs = int( gettime() / 1000 );
    if ( isdefined( level.rr_diag_start ) )
    {
        secs = int( ( gettime() - level.rr_diag_start ) / 1000 );
    }
    entry = int( secs / 60 ) + "m" + ( secs % 60 ) + "s " + text;
    if ( entry.size > 70 )
    {
        entry = getsubstr( entry, 0, 70 );
    }
    // keep the last 4
    if ( level.rr_events.size >= 4 )
    {
        level.rr_events = [ level.rr_events[ 1 ], level.rr_events[ 2 ], level.rr_events[ 3 ] ];
    }
    level.rr_events[ level.rr_events.size ] = entry;
    rr_diag_write();   // v10.0: show it right away (a freeze can stop the 1 s update)
}

// v10.0: writes the 4 status lines from the last second plus the events now.
function rr_diag_write()
{
    line5 = "events: ";
    if ( isdefined( level.rr_events ) )
    {
        foreach ( ev in level.rr_events )
        {
            line5 += ev + "  ;  ";
        }
    }
    head = level.rr_diag_head ?? "starting|||";
    setdvar( "rr_diag", head + "|" + rr_diag_cut( line5, 300 ) );
}

// v10.0: entity count (total, and the 3 kinds that grew most since the
// first count) - an entity leak runs the game out of entities and crashes it.
function private rr_diag_ents()
{
    ents = getentarray();
    byc = [];
    foreach ( e in ents )
    {
        if ( !isdefined( e ) )
        {
            continue;
        }
        c = "" + ( e.classname ?? "?" );
        if ( !isdefined( byc[ c ] ) )
        {
            byc[ c ] = 0;
        }
        byc[ c ]++;
    }
    if ( !isdefined( level.rr_ent_base ) )
    {
        level.rr_ent_base = byc;
        level.rr_ent_base_total = ents.size;
    }
    used = [];
    top = "";
    for ( k = 0; k < 3; k++ )
    {
        best = undefined;
        bestd = -100000;
        foreach ( c, n in byc )
        {
            if ( isdefined( used[ c ] ) )
            {
                continue;
            }
            d = n - ( level.rr_ent_base[ c ] ?? 0 );
            if ( d > bestd )
            {
                bestd = d;
                best = c;
            }
        }
        if ( !isdefined( best ) )
        {
            break;
        }
        used[ best ] = 1;
        top += " " + best + " " + byc[ best ] + "(" + ( bestd >= 0 ? "+" : "" ) + bestd + ")";
    }
    return "ENTS " + ents.size + " (start " + level.rr_ent_base_total + ") grew:" + top;
}

function private rr_diag_size( a )
{
    if ( isdefined( a ) && isarray( a ) )
    {
        return a.size;
    }
    return -1;
}

function private rr_diag_watch()
{
    level endon( #"game_ended" );
    start = gettime();
    level.rr_diag_start = start;
    prev = [];
    while ( true )
    {
        wait 1;
        if ( level.rr_diag < 1 )
        {
            continue;
        }
        secs = int( ( gettime() - start ) / 1000 );
        line1 = "t " + int( secs / 60 ) + "m" + ( secs % 60 ) + "s  round " + zm_utility::get_round_number() + "  last: " + level.rr_dlast;
        // per second | total, only parts that ran
        line2 = "";
        line3 = "";
        count = 0;
        foreach ( name, total in level.rr_dc )
        {
            before = prev[ name ] ?? 0;
            entry = name + " " + ( total - before ) + "/s (" + total + ")  ";
            if ( count < 8 )
            {
                line2 += entry;
            }
            else
            {
                line3 += entry;
            }
            prev[ name ] = total;
            count++;
        }
        ai = 0;
        if ( isdefined( level.var_a009ab14ee0d3223 ) && isdefined( level.var_a009ab14ee0d3223.aitypeoverridemap ) )
        {
            ai = level.var_a009ab14ee0d3223.aitypeoverridemap.size;
        }
        line4 = rr_diag_ents() + "  |  sizes: bosses " + rr_diag_size( level.rr_wings_bosses ) + "  bonus funcs " + rr_diag_size( level.rr_wings_bonus_funcs )
            + "  bonus list " + rr_diag_size( level.var_1db3142b2dbcd1a9 ) + "  wings pending " + rr_diag_size( level.rr_wings_pending )
            + "  ag seen " + rr_diag_size( level.rr_ag_seen ) + "  type overrides " + ai + "  players " + rr_diag_size( level.players );
        // Keep each line short (dvar strings have a length limit).
        level.rr_diag_head = rr_diag_cut( line1, 200 ) + "|" + rr_diag_cut( line2, 240 ) + "|" + rr_diag_cut( line3, 240 ) + "|" + rr_diag_cut( line4, 240 );
        rr_diag_write();
    }
}

// =====================================================================
// v10.0: SEED / SPIDER FANG / GONG
// =====================================================================

function private rr_relic_on( modifier )
{
    return isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ modifier ] );
}

// ---- Seed: box stays on, N buys per player ----
// The relic's own on/off functions are replaced, so the stock "no box"
// code never runs (nothing to undo, no polling).
function private rr_seed_hook()
{
    level endon( #"game_ended" );
    if ( level.rr_seed < 1 )
    {
        return;
    }
    while ( !utility::issharedfuncdefined( #"no_mystery_box", #"hash_3802c55cdf341a6b" ) )
    {
        waitframe();
    }
    utility::registersharedfunc( #"no_mystery_box", #"hash_3802c55cdf341a6b", &rr_seed_on );
    utility::registersharedfunc( #"no_mystery_box", #"hash_eb4ac69bf458f466", &rr_seed_off );
    level thread rr_seed_watch();
}

function private rr_seed_on()
{
    if ( istrue( level.rr_seed_wrapping ) )
    {
        return;
    }
    level.rr_seed_wrapping = 1;
    rr_ev( "Seed: box limited to " + level.rr_seed_buys + " buys per player" );
    level thread rr_seed_wrap_boxes();
}

function private rr_seed_off()
{
    level.rr_seed_wrapping = 0;
    level notify( #"rr_seed_off" );
}

// v10.0: the relic is turned on at host connect and can beat the swap in
// rr_seed_hook. The stock on-function then waits for "magicbox_ready" and
// runs zombie_mode_modifiers set_no_mystery_box(): every box is taken away
// and its callbacks take the box away again each time it moves or a Fire
// Sale ends (no box at all). While the relic is on, this checks once a
// second: if that stock flag is set, the stock disable_no_mystery_box()
// shows the current box again and removes those callbacks; the per-player
// buy limit is made sure to be running.
function private rr_seed_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        wait 1;
        if ( !rr_relic_on( #"no_mystery_box" ) || !isdefined( level.zm_mode_modifiers ) )
        {
            continue;
        }
        if ( !istrue( level.rr_seed_wrapping ) )
        {
            rr_seed_on();
        }
        if ( istrue( level.zm_mode_modifiers.var_7d3d84e96a1a43b5 ) )
        {
            rr_ev( "Seed: stock no-box effect undone" );
            level thread utility::callsharedfunc( #"zm_mode_modifiers", #"disable_no_mystery_box" );
            wait 2;   // disable_no_mystery_box waits a frame per box
        }
    }
}

// v10.0: buys are counted; once a player has used his buys, every Mystery
// Box stops offering itself to him (no prompt, Use does nothing). Weapons
// from the box are a separate interact, so they can always be picked up.
// Box interacts are created lazily (box moves, fire sale): re-checked each
// second while the relic is on; wrapping is done once per interact.
function private rr_seed_wrap_boxes()
{
    level endon( #"game_ended" );
    level endon( #"rr_seed_off" );
    while ( true )
    {
        if ( isdefined( level.a_s_magicboxes ) )
        {
            foreach ( s in level.a_s_magicboxes )
            {
                it = isdefined( s ) && isdefined( s.mdl_magicbox ) ? s.mdl_magicbox.interact : undefined;
                if ( !isdefined( it ) || istrue( it.rr_seed_wrapped ) || !isdefined( it.interact_use_callbacks ) )
                {
                    continue;
                }
                it.rr_seed_wrapped = 1;
                it.rr_seed_orig_uses = it.interact_use_callbacks;
                it.rr_seed_orig_hint = it.interact_hint_callback;
                it.interact_use_callbacks = [ &rr_seed_box_use ];
                it.interact_hint_callback = &rr_seed_box_hint;
            }
        }
        wait 1;
    }
}

// self = box interact.
function private rr_seed_box_use( player )
{
    if ( isdefined( player ) && istrue( player.rr_seed_locked ) )
    {
        return;
    }
    foreach ( cb in self.rr_seed_orig_uses )
    {
        if ( isfunction( cb ) )
        {
            self thread [[ cb ]]( player );
        }
    }
}

function private rr_seed_box_hint( usable, player )
{
    if ( isdefined( player ) && istrue( player.rr_seed_locked ) )
    {
        return { #string:&"", #type:"HINT_NOICON" };
    }
    it = usable;
    if ( isdefined( usable ) && isdefined( usable.interact ) )
    {
        it = usable.interact;
    }
    if ( isdefined( it ) && isfunction( it.rr_seed_orig_hint ) )
    {
        return [[ it.rr_seed_orig_hint ]]( usable, player );
    }
    return undefined;
}

function private rr_seed_box_used( params )
{
    if ( level.rr_seed < 1 || !rr_relic_on( #"no_mystery_box" ) )
    {
        return;
    }
    if ( !isdefined( params ) || !isdefined( params.player ) )
    {
        return;
    }
    player = params.player;
    player.rr_seed_count = ( player.rr_seed_count ?? 0 ) + 1;
    rr_ev( "Seed: box buy " + player.rr_seed_count + "/" + level.rr_seed_buys );
    if ( player.rr_seed_count >= level.rr_seed_buys )
    {
        player.rr_seed_locked = 1;   // no more buys; pickups still work
    }
}

// ---- Spider Fang: stock perk prices, no Wunderfizz ----
// The relic's own on/off functions are replaced, so the stock perk price
// rule never runs. Wunderfizz machines are switched off when the relic
// turns on, and any that spawn later are switched off as they spawn
// (wrapped think_choice, which every Wunderfizz runs once at spawn).
function private rr_fang_hook()
{
    level endon( #"game_ended" );
    if ( level.rr_spider_fang < 1 )
    {
        return;
    }
    while ( !utility::issharedfuncdefined( #"hash_36bc7ab5ef9c8d9f", #"hash_3802c55cdf341a6b" ) )
    {
        waitframe();
    }
    utility::registersharedfunc( #"hash_36bc7ab5ef9c8d9f", #"hash_3802c55cdf341a6b", &rr_fang_on );
    utility::registersharedfunc( #"hash_36bc7ab5ef9c8d9f", #"hash_eb4ac69bf458f466", &rr_fang_off );
}

function private rr_fang_on()
{
    rr_ev( "Spider Fang: Wunderfizz disabled" );
    if ( isdefined( level.perk_machine_func ) && !( level.perk_machine_func[ "think_choice" ] === &rr_fang_think ) )
    {
        level.rr_fang_orig_think = level.perk_machine_func[ "think_choice" ];
        level.perk_machine_func[ "think_choice" ] = &rr_fang_think;
    }
    if ( isdefined( level.a_s_perk_machines ) )
    {
        foreach ( s in level.a_s_perk_machines )
        {
            if ( isdefined( s ) && istrue( s.is_wunderfizz ) && isdefined( s.mdl_perk_machine ) )
            {
                rr_fang_block( s.mdl_perk_machine.interact );
            }
        }
    }
}

function private rr_fang_off()
{
    if ( isdefined( level.perk_machine_func ) && ( level.perk_machine_func[ "think_choice" ] === &rr_fang_think ) )
    {
        level.perk_machine_func[ "think_choice" ] = level.rr_fang_orig_think;
    }
}

// self = Wunderfizz model.
function private rr_fang_think( interact )
{
    rr_fang_block( interact );
    if ( isdefined( level.rr_fang_orig_think ) )
    {
        self [[ level.rr_fang_orig_think ]]( interact );
    }
}

function private rr_fang_block( it )
{
    if ( !isdefined( it ) )
    {
        return;
    }
    it.interact_hint_callback = &rr_fang_no_hint;
    it.interact_use_callbacks = [ &rr_fang_no_use ];
}

function private rr_fang_no_hint( usable, player )
{
    // Same "no prompt" hint the stock machine uses (undefined falls back
    // to the default button prompt).
    return { #string:&"", #type:"HINT_NOICON" };
}

function private rr_fang_no_use( player )
{
}

// ---- Gong: No Field Upgrade ----
// The relic's own on/off functions are replaced, so the stock "starts
// charged / only Full Power" effect never runs. Instead each player's Field
// Upgrade is removed with the game's own call (supers_mp::givesuper "none",
// used the same way by the stock Survival loadout code). The loadout gives
// it back on every spawn, so it is removed again after each spawn.
function private rr_gong_hook()
{
    level endon( #"game_ended" );
    if ( level.rr_gong < 1 )
    {
        return;
    }
    while ( !utility::issharedfuncdefined( #"hash_f3e8a30323baa1f4", #"hash_3802c55cdf341a6b" ) )
    {
        waitframe();
    }
    utility::registersharedfunc( #"hash_f3e8a30323baa1f4", #"hash_3802c55cdf341a6b", &rr_gong_on );
    utility::registersharedfunc( #"hash_f3e8a30323baa1f4", #"hash_eb4ac69bf458f466", &rr_gong_off );
    level callback::add( #"player_spawned", &rr_gong_spawned );
    // v10.0: supers_mp::givesuper() fires "equipped_super" every time a Field
    // Upgrade is handed out (spawn, loadout, later re-gives): removed again.
    level callback::add( "equipped_super", &rr_gong_equipped );
    level thread rr_gong_full_power_watch();
    level thread rr_gong_first_check();
}

// Backup if the relic was applied before the swap above: one-shot wait
// (max 10 min) for the relic to show up in the relic list, then stops.
function private rr_gong_first_check()
{
    level endon( #"game_ended" );
    for ( i = 0; i < 1200 && !rr_gong_relic_on(); i++ )
    {
        wait 0.5;
    }
    if ( rr_gong_relic_on() )
    {
        rr_gong_on();
    }
}

function private rr_gong_relic_on()
{
    return level.rr_gong >= 1 && isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"hash_f3e8a30323baa1f4" ] );
}

function private rr_gong_on()
{
    rr_ev( "Gong: Field Upgrades removed" );
    // v10.0: the relic is turned on at host connect and can beat the swap in
    // rr_gong_hook, so the stock effect (Full Power on every spawn + no
    // charging) may already be running. Undo it with the stock off-function
    // (zombie_mode_modifiers function_72789ed1f1c172de); harmless otherwise.
    if ( utility::callsharedfunc( #"zm_mode_modifiers", #"hash_d0e6560a86f1d651" ) )
    {
        utility::callsharedfunc( #"zm_mode_modifiers", #"hash_a6783edcfb547925" );
    }
    if ( isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p thread rr_gong_strip( 0 );
            }
        }
    }
}

function private rr_gong_off()
{
    if ( isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p val::reset( "rr_gong", "allow_give_super_point" );
            }
        }
    }
}

function private rr_gong_spawned( params )
{
    if ( isplayer( self ) && rr_gong_relic_on() )
    {
        self thread rr_gong_strip( 0 );   // v10.0: right away, then keeps checking 15 s
    }
}

// v10.0: a Field Upgrade was just given (params.player = self).
function private rr_gong_equipped( params )
{
    player = isdefined( params ) && isplayer( params.player ) ? params.player : self;
    if ( isplayer( player ) && rr_gong_relic_on() )
    {
        player thread rr_gong_remove_now();
    }
}

// self = player. One frame later (givesuper() finishes its own setup after
// the callback), the Field Upgrade is removed. givesuper() writes the HUD
// ref one frame after a give (waitsetsuperref), so "none" is written again
// after that: empty slot and widget.
function private rr_gong_remove_now()
{
    self endon( #"disconnect" );
    self notify( #"rr_gong_remove_now" );
    self endon( #"rr_gong_remove_now" );
    waitframe();
    if ( !rr_gong_relic_on() )
    {
        return;
    }
    self val::set( "rr_gong", "allow_give_super_point", 0 );
    if ( isdefined( self.super ) && isdefined( self.super.staticdata ) && !istrue( self.super.isinuse ) )
    {
        self supers_mp::givesuper( "none", undefined, 0 );
        rr_ev( "Gong: Field Upgrade removed (equipped)" );
    }
    waitframe();
    waitframe();
    if ( rr_gong_relic_on() && !isdefined( self.super ) )
    {
        self supers_mp::givesuper( "none", undefined, 0 );   // HUD only: slot already empty
    }
}

// v10.0: Full Power gives no charge while Gong is on. full_power.gsc gives
// every player the points (skipping the "no charge" block) and then sends
// this level notify; the charge is set back to 0 right after.
function private rr_gong_full_power_watch()
{
    level endon( #"game_ended" );
    while ( true )
    {
        level waittill( #"hash_1254b8d07b365821" );
        if ( !rr_gong_relic_on() || !isdefined( level.players ) )
        {
            continue;
        }
        foreach ( p in level.players )
        {
            if ( isdefined( p ) && isalive( p ) && isdefined( p.super ) && isdefined( p.super.staticdata ) && !istrue( p.super.isinuse ) )
            {
                p supers_mp::setsuperbasepoints( 0 );
            }
        }
        rr_ev( "Gong: Full Power charge removed" );
    }
}

// self = player.
function private rr_gong_strip( delay )
{
    self endon( #"disconnect" );
    if ( delay > 0 )
    {
        wait delay;
    }
    if ( !rr_gong_relic_on() )
    {
        return;
    }
    self val::set( "rr_gong", "allow_give_super_point", 0 );
    // v10.0: the game can hand the Field Upgrade out later than 1.5 s after
    // spawn (or again), so keep removing it for 15 s after spawn, then stop.
    for ( i = 0; i < 30; i++ )
    {
        if ( !rr_gong_relic_on() )
        {
            return;
        }
        if ( isdefined( self.super ) && isdefined( self.super.staticdata ) )
        {
            if ( istrue( self.super.isinuse ) )
            {
                i--;   // v10.0: in use right now: wait, remove it once it ends
            }
            else
            {
                self supers_mp::givesuper( "none", undefined, 0 );
                rr_ev( "Gong: Field Upgrade removed" );
            }
        }
        wait 0.5;
    }
}

// ---- Mannequin Turret: no TEDD tasks, nothing else ----
// The relic's own on/off functions are replaced, so the stock no-armor
// effect never runs. TEDD only runs while level val "task_logic_activate"
// is on; its own watcher hides the idle task as soon as it turns off.
function private rr_mq_hook()
{
    level endon( #"game_ended" );
    if ( level.rr_mannequin < 1 )
    {
        return;
    }
    while ( !utility::issharedfuncdefined( #"no_armor", #"hash_3802c55cdf341a6b" ) )
    {
        waitframe();
    }
    utility::registersharedfunc( #"no_armor", #"hash_3802c55cdf341a6b", &rr_mq_on );
    utility::registersharedfunc( #"no_armor", #"hash_eb4ac69bf458f466", &rr_mq_off );
}

function private rr_mq_on()
{
    level val::set( "rr_mannequin_tedd", "task_logic_activate", 0 );
    rr_ev( "Mannequin Turret: TEDD tasks disabled" );
}

function private rr_mq_off()
{
    level val::reset( "rr_mannequin_tedd", "task_logic_activate" );
}

// ---- Teddy Bear: shorter round start delay, normal round-end music ----
// Stock (zombie_mode_modifiers function_add23b128d832ec4): cuts the delay
// between rounds by 75% AND sets level.zm_mode_modifiers.
// var_12d1573e5e613c31, which zm_music reads at every round end to play the
// short "relic_round_end_fast" music instead of the normal round-end music.
// Rampage Inducer shortens the delay without that flag, so its music plays
// normally. Here the relic's own on-function is replaced: the stock delay
// change runs, then the music flag is cleared.
function private rr_teddy_hook()
{
    level endon( #"game_ended" );
    if ( level.rr_teddy < 1 )
    {
        return;
    }
    while ( !utility::issharedfuncdefined( #"hash_d8b0d1a0c6dd54d6", #"hash_3802c55cdf341a6b" ) )
    {
        waitframe();
    }
    utility::registersharedfunc( #"hash_d8b0d1a0c6dd54d6", #"hash_3802c55cdf341a6b", &rr_teddy_on );
    // v10.0: the relic can switch on before this hook is in place (the stock
    // on-function already ran). Clear the short-music flag in that case.
    for ( i = 0; i < 1200; i++ )
    {
        if ( isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"hash_d8b0d1a0c6dd54d6" ] ) && isdefined( level.zm_mode_modifiers ) )
        {
            if ( istrue( level.zm_mode_modifiers.var_12d1573e5e613c31 ) )
            {
                level.zm_mode_modifiers.var_12d1573e5e613c31 = 0;
                rr_ev( "Teddy Bear: normal music (late hook)" );
            }
            return;
        }
        wait 0.5;
    }
}

function private rr_teddy_on()
{
    if ( !utility::callsharedfunc( #"zm_mode_modifiers", #"hash_d0e6560a86f1d651" ) )
    {
        return;
    }
    perc = undefined;
    if ( isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"hash_d8b0d1a0c6dd54d6" ] ) )
    {
        perc = level.zm_relic_modifiers[ #"hash_d8b0d1a0c6dd54d6" ].var_11f4dca635b1fc55;
    }
    level utility::callsharedfunc( #"zm_mode_modifiers", #"hash_16b8fb81542b725d", perc );
    if ( isdefined( level.zm_mode_modifiers ) )
    {
        level.zm_mode_modifiers.var_12d1573e5e613c31 = 0;   // normal round-end music
    }
    rr_ev( "Teddy Bear: short round delay, normal music" );
}

// v10.0: right before every round end with Teddy Bear on, the short-music
// flag is cleared, so zm_music plays the base game music (full "round_end"
// up to round 10, "round_end_short" after, same as without the relic).
function private rr_teddy_round_end( params )
{
    if ( level.rr_teddy < 1 || !isdefined( level.zm_mode_modifiers ) )
    {
        return;
    }
    if ( isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"hash_d8b0d1a0c6dd54d6" ] ) )
    {
        level.zm_mode_modifiers.var_12d1573e5e613c31 = 0;
        // v10.0: stock delay between rounds is 15 s; Teddy Bear makes it 3 s,
        // so the next round's start music (zm_music round_start_music, about
        // 4 s after the round ends) cut the base round-end music off after a
        // few seconds: it still sounded short. The next round-start music is
        // skipped once (musicbank_utility skips events listed in
        // disabled_events), so the base round-end music plays in full.
        // (Not after a special round: zm_music plays no round-end music then.)
        if ( !istrue( level.sndmusicspecialround ) && isdefined( level.musicbankglobalparams ) && isdefined( level.musicbankglobalparams.disabled_events ) )
        {
            rr_teddy_music_event( #"round_start", 1 );
            rr_teddy_music_event( #"round_start_short", 1 );
            level.rr_teddy_music_held = 1;
        }
    }
}

// v10.0: one frame after the round-start music was asked for (and skipped),
// the round-start events are allowed again.
function private rr_teddy_round_music_start( params )
{
    if ( !istrue( level.rr_teddy_music_held ) )
    {
        return;
    }
    waitframe();
    level.rr_teddy_music_held = 0;
    rr_teddy_music_event( #"round_start", 0 );
    rr_teddy_music_event( #"round_start_short", 0 );
}

// Same as musicbank_utility disablemusicbankeventid / enablemusicbankeventid
// (no #using musicbank_utility needed).
function private rr_teddy_music_event( eventid, disable )
{
    if ( !isdefined( level.musicbankglobalparams ) || !isdefined( level.musicbankglobalparams.disabled_events ) )
    {
        return;
    }
    list = level.musicbankglobalparams.disabled_events;
    if ( disable )
    {
        foreach ( e in list )
        {
            if ( e === eventid )
            {
                return;
            }
        }
        list[ list.size ] = eventid;
        level.musicbankglobalparams.disabled_events = list;
        return;
    }
    kept = [];
    foreach ( e in list )
    {
        if ( !( e === eventid ) )
        {
            kept[ kept.size ] = e;
        }
    }
    level.musicbankglobalparams.disabled_events = kept;
}

// =====================================================================
// v10.0 FOCUSING STONE (REWORKED) - CLASSIC QUICK REVIVE
// =====================================================================
// Stock relic (kept): no self revives at all (drops, T.E.D.D. rewards and
// the crafting table; counts set to 0 on spawn).
// Rework (level.rr_stone = 1), while the relic is on:
//  - Dying Wish and Last Chance (Equivalent Exchange) never trigger (their
//    per-match use counts are held at the max; restored if the relic is off).
//  - Buying Quick Revive gives one self revive (none at the start). Going
//    down uses it by itself after level.rr_stone_qr_delay s and Quick
//    Revive is taken, like classic zombies:
//      solo: level.rr_stone_qr_revives (3) per match, +1 with the
//            Emergency Medkit augment;
//      coop: only with the Emergency Medkit augment, once per match.
//    After that Quick Revive can still be bought for its other effects.
//  - Self revive kits never spawn and can't be crafted.
//  - Solo: the Quick Revive machine works without the power.
//  - Quick Revive costs 500 solo / 1500 coop (also without the relic, see
//    zm_classic_perks_2500.gsc).
// DEBUG: level.rr_stone_debug = 1 prints every revive event ("[Revive]").

function rr_stone_debug( text )
{
    if ( !istrue( level.rr_stone_debug ) )
    {
        return;
    }
    // v10.0: also saved to kronos/revivelog/revive.json (newest line last).
    level.rr_stone_log_n = ( level.rr_stone_log_n ?? 0 ) + 1;
    n = level.rr_stone_log_n;
    nengine_store_set( "revivelog", ( n < 10 ? "00" : ( n < 100 ? "0" : "" ) ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "revivelog", "revive" );
    if ( istrue( level.rr_stone_debug_screen ) && isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) )
            {
                p iprintln( "^5[Revive] ^7" + text );
            }
        }
    }
}

function private rr_stone_on()
{
    return level.rr_stone >= 1 && rr_relic_on( #"no_self_revives" );
}

function private rr_stone_solo()
{
    return isdefined( level.players ) && level.players.size == 1;
}

function private rr_stone_has_qr()
{
    return istrue( self utility::callsharedfunc( #"zombie_perks", #"has_zombie_perk", "specialty_quickrevive" ) );
}

function private rr_stone_has_emk()
{
    return istrue( self utility::callsharedfunc( #"zombie", #"hash_3930894d8d2f0ee6", "specialty_quickrevive", #"quick_revive_emergency_medical_kit" ) );
}

// How many Quick Revive revives this player gets in this match.
function private rr_stone_max()
{
    emk = self rr_stone_has_emk();
    if ( rr_stone_solo() )
    {
        return level.rr_stone_qr_revives + ( emk ? 1 : 0 );
    }
    return emk ? 1 : 0;
}

function private rr_stone_can_qr()
{
    return self rr_stone_has_qr() && ( self.rr_stone_qr_used ?? 0 ) < self rr_stone_max();
}

function private rr_stone_watch()
{
    level endon( #"game_ended" );
    if ( level.rr_stone < 1 )
    {
        return;
    }
    hooked = 0;
    stone_was_on = 0;
    while ( true )
    {
        stone_on = ( rr_stone_on() ? 1 : 0 );
        if ( stone_on && !hooked )
        {
            level callback::add( #"player_laststand", &rr_stone_down );
            level callback::add( #"player_laststand_revived", &rr_stone_log_revived );
            level thread rr_stone_log_game_end();
            level callback::add( #"hash_bf2f3d5470c22e57", &rr_stone_keep_alive );
            level callback::add( #"item_spawn_allowed", &rr_stone_item_spawn );
            hooked = 1;
        }
        if ( stone_on != stone_was_on )
        {
            rr_stone_debug( "Focusing Stone " + ( stone_on ? "ON" : "OFF" ) + ( rr_stone_solo() ? " (solo)" : " (coop)" ) );
            stone_was_on = stone_on;
        }
        if ( isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                if ( isdefined( p ) )
                {
                    p rr_stone_block_augments( stone_on );
                    p rr_stone_token( stone_on );
                }
            }
        }
        // v10.0: our own "anyone still alive?" check (the stock one ended the
        // match while a Quick Revive was on the way). Only when no map /
        // exfil / boss fight check is set.
        if ( stone_on && !isdefined( level.func_zm_laststand_alive_check ) )
        {
            level.func_zm_laststand_alive_check = &rr_stone_alive_check;
            rr_stone_debug( "Game over check: Quick Revive version on" );
        }
        else if ( !stone_on && level.func_zm_laststand_alive_check === &rr_stone_alive_check )
        {
            level.func_zm_laststand_alive_check = undefined;
        }
        if ( stone_on || rr_crr_on() )
        {
            // Show the self revive slot (stock relic hides it). The same
            // switch shows Self-Revive in the crafting table, so it's off
            // while anyone is at a crafting table: self revives come from
            // Quick Revive (relic and Cursed revive system), so the crafting
            // table never lists it (crafting it is refused anyway).
            show = rr_rocket_near_crafting() ? 0 : 1;
            if ( !( level.rr_stone_ui_show === show ) )
            {
                level.rr_stone_ui_show = show;
                setomnvar( "ui_show_self_revive", show );
            }
        }
        else
        {
            level.rr_stone_ui_show = undefined;
        }
        // Quick Revive price: 500 solo / 1500 co-op (with or without the relic).
        if ( isdefined( level.zm_classic_perk_prices ) )
        {
            price = rr_stone_solo() ? 500 : 1500;
            if ( !( level.zm_classic_perk_prices[ "specialty_quickrevive" ] === price ) )
            {
                level.zm_classic_perk_prices[ "specialty_quickrevive" ] = price;
                rr_stone_debug( "Quick Revive price " + price );
            }
        }
        wait 0.5;
    }
}

// Dying Wish (var_6f9595e5de90c2aa < 3) and Last Chance
// (numlastchancerevives < 3) only trigger below 3 uses: hold both at 3.
function private rr_stone_block_augments( stone_on )
{
    if ( stone_on )
    {
        if ( !istrue( self.rr_stone_aug_blocked ) )
        {
            self.rr_stone_saved_dw = self.var_6f9595e5de90c2aa ?? 0;
            self.rr_stone_saved_lc = self.numlastchancerevives ?? 0;
            self.rr_stone_aug_blocked = 1;
            rr_stone_debug( self.name + ": Dying Wish / Last Chance blocked" );
        }
        self.var_6f9595e5de90c2aa = 3;
        self.numlastchancerevives = 3;
    }
    else if ( istrue( self.rr_stone_aug_blocked ) )
    {
        self.var_6f9595e5de90c2aa = self.rr_stone_saved_dw;
        self.numlastchancerevives = self.rr_stone_saved_lc;
        self.rr_stone_aug_blocked = 0;
        rr_stone_debug( self.name + ": Dying Wish / Last Chance back" );
    }
}

// Solo: Quick Revive machines work without the power.
// v10.0: runs in its own thread (rr_stone_power_watch) so a problem here
// can never stop the self revive code, and only uses safe state reads
// (utility::scriptable_getpartstate checks the object is scriptable first).
// The stock "start on" list gets Quick Revive and the machine's think thread
// is restarted: it powers the machine on and never turns it off again (like
// Scarab / Locust).
function private rr_stone_power_watch()
{
    level endon( #"game_ended" );
    if ( level.rr_stone < 1 )
    {
        return;
    }
    while ( true )
    {
        // v10.0: also with the Cursed Reimagined revive system (no relic).
        if ( ( rr_stone_on() || rr_crr_on() ) && rr_stone_solo() )
        {
            rr_stone_qr_power();
        }
        wait 1;
    }
}

// v10.0: Quick Revive machines from every list the game keeps (same
// sources as the classic zombies mod): level.a_s_perk_machines,
// level.var_2ad433898c7f6057 and level.interacts (script_notify key).
function private rr_stone_qr_machines()
{
    list = [];
    if ( isarray( level.a_s_perk_machines ) )
    {
        foreach ( m in level.a_s_perk_machines )
        {
            s = rr_stone_qr_struct( m );
            if ( isdefined( s ) && !arraycontains( list, s ) )
            {
                list[ list.size ] = s;
            }
        }
    }
    if ( isarray( level.var_2ad433898c7f6057 ) )
    {
        foreach ( m in level.var_2ad433898c7f6057 )
        {
            s = rr_stone_qr_struct( m );
            if ( isdefined( s ) && !arraycontains( list, s ) )
            {
                list[ list.size ] = s;
            }
        }
    }
    if ( isarray( level.interacts ) )
    {
        foreach ( m in level.interacts )
        {
            s = rr_stone_qr_struct( m );
            if ( isdefined( s ) && !arraycontains( list, s ) )
            {
                list[ list.size ] = s;
            }
        }
    }
    return list;
}

// The machine struct (the one with mdl_perk_machine) for a list entry, if
// it is a Quick Revive machine.
// v10.0: true if a machine key (string, "talent_" name or hash) is Quick Revive.
function private rr_stone_is_qr_key( k )
{
    if ( !isdefined( k ) )
    {
        return false;
    }
    if ( isstring( k ) )
    {
        kl = tolower( k );
        return issubstr( kl, "quickrevive" ) || issubstr( kl, "quick_revive" );
    }
    return k == #"specialty_quickrevive" || k == #"talent_quickrevive" || k == #"talent_quick_revive";
}

function private rr_stone_qr_struct( m )
{
    if ( !isdefined( m ) )
    {
        return undefined;
    }
    s = m;
    if ( isdefined( m.s_perk_machine ) )
    {
        s = m.s_perk_machine;
    }
    it = undefined;
    if ( isdefined( s.mdl_perk_machine ) )
    {
        it = s.mdl_perk_machine.interact;
    }
    is_qr = rr_stone_is_qr_key( m.script_notify ) || rr_stone_is_qr_key( m.script_noteworthy ) || rr_stone_is_qr_key( s.script_noteworthy ) || rr_stone_is_qr_key( s.str_scriptable ) || rr_stone_is_qr_key( m.zm_cp_perk );
    if ( !is_qr && isdefined( it ) )
    {
        is_qr = rr_stone_is_qr_key( it.script_notify ) || rr_stone_is_qr_key( it.zm_cp_perk );
    }
    if ( !is_qr )
    {
        return undefined;
    }
    if ( isdefined( s.mdl_perk_machine ) )
    {
        return s;
    }
    if ( !isdefined( m.rr_stone_s ) )
    {
        m.rr_stone_s = { #mdl_perk_machine:m };
    }
    return m.rr_stone_s;
}

// v10.0 debug: the raw names of the first perk machines, once.
function private rr_stone_log_machine_keys()
{
    if ( istrue( level.rr_stone_keys_logged ) || !isarray( level.a_s_perk_machines ) || level.a_s_perk_machines.size < 1 )
    {
        return;
    }
    level.rr_stone_keys_logged = 1;
    i = 0;
    foreach ( m in level.a_s_perk_machines )
    {
        i++;
        if ( i > 16 || !isdefined( m ) )
        {
            continue;
        }
        it = undefined;
        if ( isdefined( m.mdl_perk_machine ) )
        {
            it = m.mdl_perk_machine.interact;
        }
        rr_stone_debug( "Machine " + i + ": noteworthy " + ( m.script_noteworthy ?? "-" ) + ", scriptable " + ( m.str_scriptable ?? "-" ) + ", notify " + ( isdefined( it ) ? ( it.script_notify ?? "-" ) : "no interact" ) + ", cp " + ( isdefined( it ) ? ( it.zm_cp_perk ?? "-" ) : "-" ) );
    }
}

function private rr_stone_qr_power()
{
    level thread rr_stone_log_machine_keys();   // own thread: a bad name cannot stop the power code
    found = 0;
    foreach ( s in rr_stone_qr_machines() )
    {
        found++;
        mdl = s.mdl_perk_machine;
        if ( !isdefined( mdl ) )
        {
            continue;
        }
        key = s.script_noteworthy ?? "specialty_quickrevive";
        if ( !isdefined( level.var_1d3d915cc555bf38 ) )
        {
            level.var_1d3d915cc555bf38 = [];
        }
        level.var_1d3d915cc555bf38[ key ] = 1;
        if ( !istrue( s.rr_stone_power_logged ) )
        {
            s.rr_stone_power_logged = 1;
            sc = ( isent( mdl ) && mdl isscriptable() ) || ( !isent( mdl ) && mdl isscriptableinstance() );
            st = "?";
            if ( sc && mdl getscriptablehaspart( "base" ) )
            {
                st = "" + mdl getscriptablepartstate( "base", 1 );
            }
            rr_stone_debug( "QR machine " + found + ": key " + ( isstring( key ) ? key : "(hash)" ) + ", ent " + isent( mdl ) + ", scriptable " + sc + ", base " + st + ", interact " + isdefined( mdl.interact ) );
        }
        if ( mdl utility::scriptable_getpartstate( "base", "power_activate" ) || mdl utility::scriptable_getpartstate( "base", "power_on" ) )
        {
            if ( !istrue( s.rr_stone_power_ok ) )
            {
                s.rr_stone_power_ok = 1;
                rr_stone_debug( "Quick Revive machine is powered" );
            }
            continue;
        }
        s.rr_stone_power_ok = 0;
        if ( isdefined( s.rr_stone_power_time ) && gettime() - s.rr_stone_power_time < 3000 )
        {
            continue;
        }
        s.rr_stone_power_tries = ( s.rr_stone_power_tries ?? 0 ) + 1;
        if ( s.rr_stone_power_tries > 5 )
        {
            continue;
        }
        s.rr_stone_power_time = gettime();
        // The machine's think thread is waiting for the power flag here, so
        // powering it on now sticks until the real power comes on.
        mdl perk_machines::perk_machine_power_on( key, mdl.interact );
        level notify( key + "_power_on" );
        rr_stone_debug( "Quick Revive machine: power on (try " + s.rr_stone_power_tries + ")" );
    }
    if ( !( level.rr_stone_power_found_last === found ) )
    {
        level.rr_stone_power_found_last = found;
        rr_stone_debug( "Quick Revive machines found: " + found );
    }
}

// Response hook used by zm_laststand before letting a player go down /
// ending the game: true keeps him in last stand while a Quick Revive comes.
function private rr_stone_keep_alive( params )
{
    if ( !rr_stone_on() || !isdefined( level.players ) )
    {
        return false;
    }
    foreach ( p in level.players )
    {
        if ( isdefined( p ) && ( istrue( p.rr_stone_reviving ) || ( istrue( p.rr_stone_token ) && isalive( p ) ) ) )
        {
            return true;
        }
    }
    return false;
}

// v10.0: buying Quick Revive gives one self revive (while you still have
// Quick Revive revives left). Going down uses it automatically after
// level.rr_stone_qr_delay seconds. Losing Quick Revive removes it.
// v10.0: same trick as the classic zombies mod: while you have a Quick
// Revive revive you hold a real self revive (count 1), so the game lets you
// go down and does not end the match. It can't be used by hand (blocked in
// rr_stone_qr_revive); Quick Revive uses it after the wait.
// The game takes your perks the moment you go down, so losing Quick Revive
// only removes the revive if it stays gone for 2 s without a down.
function private rr_stone_token( stone_on )
{
    if ( istrue( self.rr_stone_reviving ) || istrue( self.inlaststand ) || !isalive( self ) )
    {
        self.rr_stone_noqr_ms = undefined;
        return;
    }
    // Druid Stone fix: with Druid Stone (no bleed-out bar) a lethal hit
    // while holding a self revive does not put you down: the game uses the
    // self revive for a Dying Wish style save (zombie_augments.gsc damage
    // hook). That is the Quick Revive revive: it counts and Quick Revive
    // is lost (before: the self revive was given back, unlimited saves).
    if ( stone_on && istrue( self.rr_stone_token ) && istrue( level.b_laststand_bleedout_now ) && self laststand::getselfrevivecount() < 1 )
    {
        self.rr_stone_qr_used = ( self.rr_stone_qr_used ?? 0 ) + 1;
        self.rr_stone_token = 0;
        self.rr_stone_noqr_ms = undefined;
        if ( level.rr_stone_take_qr >= 1 && self rr_stone_has_qr() )
        {
            self utility::callsharedfunc( #"zombie_perks", #"take_perk", "specialty_quickrevive" );
        }
        rr_stone_debug( self.name + ": saved by Druid Stone, Quick Revive revive " + self.rr_stone_qr_used + "/" + self rr_stone_max() + " used, Quick Revive taken" );
        return;
    }
    want = stone_on && self rr_stone_can_qr();
    if ( want )
    {
        self.rr_stone_noqr_ms = undefined;
        if ( !istrue( self.rr_stone_token ) )
        {
            self.rr_stone_token = 1;
            rr_stone_debug( self.name + ": Quick Revive revive ready (" + ( self.rr_stone_qr_used ?? 0 ) + "/" + self rr_stone_max() + " used)" );
        }
        if ( self laststand::getselfrevivecount() < 1 )
        {
            self laststand::setselfrevivecount( 1 );
        }
        return;
    }
    if ( istrue( self.rr_stone_token ) )
    {
        if ( stone_on && !isdefined( self.rr_stone_noqr_ms ) )
        {
            self.rr_stone_noqr_ms = gettime();
            return;
        }
        if ( stone_on && gettime() - self.rr_stone_noqr_ms < 2000 )
        {
            return;
        }
        self.rr_stone_noqr_ms = undefined;
        self.rr_stone_token = 0;
        self laststand::setselfrevivecount( 0 );
        rr_stone_debug( self.name + ": Quick Revive revive removed (no Quick Revive)" );
        return;
    }
    if ( stone_on && self laststand::getselfrevivecount() > 0 )
    {
        self laststand::setselfrevivecount( 0 );
    }
}

function private rr_stone_down( params )
{
    if ( !isplayer( self ) || !rr_stone_on() )
    {
        return;
    }
    rr_stone_debug( self.name + " DOWN: health " + self.health + ", self revives " + self laststand::getselfrevivecount() + ", token " + istrue( self.rr_stone_token ) + ", QR " + self rr_stone_has_qr() );
    self thread rr_stone_log_down_state();
    used = self.rr_stone_qr_used ?? 0;
    mx = self rr_stone_max();
    // v10.0: decided here (like v10.0), not only by the self revive token.
    if ( !istrue( self.rr_stone_token ) && !( self rr_stone_has_qr() && used < mx ) )
    {
        rr_stone_debug( self.name + " down, no Quick Revive self revive (" + used + "/" + mx + " used" + ( self rr_stone_has_qr() ? "" : ", no Quick Revive" ) + ")" );
        return;
    }
    self.rr_stone_qr_used = used + 1;
    self.rr_stone_reviving = 1;
    self.isselfreviving = 1;   // blocks the self revive button (laststand::selfrevivethink)
    self laststand::allowselfrevive( 0 );   // v10.0: hides the "Hold to Self-Revive" prompt
    rr_stone_debug( self.name + " Quick Revive " + self.rr_stone_qr_used + "/" + mx + ": up in " + level.rr_stone_qr_delay + "s" );
    self thread rr_stone_qr_revive();
}

function private rr_stone_qr_revive()
{
    self endon( #"death_or_disconnect" );
    level endon( #"game_ended" );
    if ( level.rr_stone_revive_text >= 1 )
    {
        self iprintlnbold( "Reviving " + self.name );
    }
    // v10.0: clock based wait (the counter loop did not wait at all).
    wait 0.1;
    delay_ms = int( level.rr_stone_qr_delay * 1000 );
    start_ms = gettime();
    while ( gettime() - start_ms < delay_ms )
    {
        if ( !istrue( self.inlaststand ) )
        {
            break;
        }
        self.isselfreviving = 1;
        self laststand::allowselfrevive( 0 );
        self rr_stone_revive_bar( ( gettime() - start_ms ) / delay_ms );
        wait 0.1;
    }
    self.isselfreviving = 0;
    rr_stone_debug( self.name + " Quick Revive wait done after " + ( ( gettime() - start_ms ) / 1000.0 ) + "s, in last stand " + istrue( self.inlaststand ) );
    self rr_stone_revive_bar_clear();
    if ( istrue( self.inlaststand ) )
    {
        self thread laststand::auto_revive( self, "last_stand_revived" );
        rr_stone_debug( self.name + " revived by Quick Revive" );
        start_ms = gettime();
        while ( istrue( self.inlaststand ) && gettime() - start_ms < 3000 )
        {
            wait 0.05;
        }
        if ( istrue( self.inlaststand ) )
        {
            // Same fallback as the classic mod: force the self revive exit.
            rr_stone_debug( self.name + ": auto revive stuck, forcing the self revive" );
            self thread laststand::exit( laststand::getlaststandexitselfrevive(), self );
            start_ms = gettime();
            while ( istrue( self.inlaststand ) && gettime() - start_ms < 1000 )
            {
                wait 0.05;
            }
        }
    }
    else if ( istrue( level.b_laststand_bleedout_now ) )
    {
        // Druid Stone fix: Druid Stone (no bleed-out bar) makes the game use the
        // Quick Revive self revive at once. It still counts and Quick Revive
        // is still lost (before: not counted, so unlimited instant revives).
        rr_stone_debug( self.name + " got up at once (Druid Stone), Quick Revive revive used" );
    }
    else
    {
        // A teammate got him up first: this revive is not used.
        self.rr_stone_qr_used--;
        self.rr_stone_reviving = 0;
        rr_stone_debug( self.name + " was revived by a teammate first, Quick Revive revive kept" );
        return;
    }
    self.rr_stone_token = 0;
    self laststand::setselfrevivecount( 0 );
    // v10.0: Quick Revive is lost the moment you are up (classic). Only
    // here: buying it again afterwards is never undone.
    if ( level.rr_stone_take_qr >= 1 && self rr_stone_has_qr() )
    {
        self utility::callsharedfunc( #"zombie_perks", #"take_perk", "specialty_quickrevive" );
        rr_stone_debug( "Quick Revive perk taken" );
    }
    else
    {
        rr_stone_debug( "Quick Revive already gone after the revive" );
    }
    self.rr_stone_reviving = 0;
}

// v10.0: zm_laststand runs this (self = player who went down / died)
// instead of its own check. While a Quick Revive is on the way the match
// does not end; otherwise the stock check runs as normal.
function rr_stone_alive_check()
{
    self endon( #"disconnect" );
    waitframe();
    if ( isdefined( level.players ) )
    {
        foreach ( p in level.players )
        {
            if ( isdefined( p ) && istrue( p.rr_stone_reviving ) && isalive( p ) )
            {
                rr_stone_debug( "Game over check skipped: Quick Revive coming for " + p.name );
                return;
            }
        }
    }
    self zm_laststand::function_939a1c1c651dca54( 0, 0 );
}

// v10.0 debug: what the down looks like after 1 and 4 seconds.
function private rr_stone_log_down_state()
{
    self endon( #"death_or_disconnect" );
    wait 1;
    rr_stone_debug( self.name + " 1s after down: in last stand " + istrue( self.inlaststand ) + ", alive " + isalive( self ) + ", health " + self.health );
    wait 3;
    rr_stone_debug( self.name + " 4s after down: in last stand " + istrue( self.inlaststand ) + ", alive " + isalive( self ) );
}

function private rr_stone_log_revived( params )
{
    reason = "?";
    if ( isdefined( params ) && isdefined( params.reason ) )
    {
        reason = "" + params.reason;
    }
    rr_stone_debug( ( isplayer( self ) ? self.name : "player" ) + " got up, reason: " + reason );
    // Druid Stone fix, backup: an instant self revive that rr_stone_down
    // did not see (not reviving yet) still uses the Quick Revive revive.
    if ( isplayer( self ) && rr_stone_on() && istrue( level.b_laststand_bleedout_now ) && reason == "last_stand_self_revive" && !istrue( self.rr_stone_reviving ) && istrue( self.rr_stone_token ) )
    {
        self.rr_stone_qr_used = ( self.rr_stone_qr_used ?? 0 ) + 1;
        self.rr_stone_token = 0;
        self laststand::setselfrevivecount( 0 );
        if ( level.rr_stone_take_qr >= 1 && self rr_stone_has_qr() )
        {
            self utility::callsharedfunc( #"zombie_perks", #"take_perk", "specialty_quickrevive" );
        }
        rr_stone_debug( self.name + " got up at once (Druid Stone), Quick Revive " + self.rr_stone_qr_used + "/" + self rr_stone_max() + " used" );
    }
}

function private rr_stone_log_game_end()
{
    level waittill( #"game_ended" );
    rr_stone_debug( "GAME ENDED" );
}

// The stock revive bar, filled over the Quick Revive wait, with this player
// as the reviver (so it reads "Reviving" + his name like a teammate revive).
function private rr_stone_revive_bar( progress )
{
    if ( level.rr_stone_revive_bar < 1 )
    {
        return;
    }
    self setclientomnvar( "ui_reviver_id", self getentitynumber() );
    self laststand::setstateomnvar( level.rr_stone_revive_bar_state );
    self laststand::setprogressomnvar( max( progress, 0.01 ) );
}

function private rr_stone_revive_bar_clear()
{
    if ( level.rr_stone_revive_bar < 1 )
    {
        return;
    }
    self setclientomnvar( "ui_reviver_id", -1 );
    self laststand::setstateomnvar( 0 );
    self laststand::setprogressomnvar( 0 );
}

// No self revive kit spawns while the relic is on (drops, T.E.D.D., ...).
function private rr_stone_item_spawn( params )
{
    if ( !rr_stone_on() || !isdefined( params ) || !isdefined( params.itembundle ) || !isdefined( params.itembundle.ref ) )
    {
        return true;
    }
    ref = params.itembundle.ref;
    if ( isstring( ref ) && issubstr( ref, "self_revive" ) )
    {
        rr_stone_debug( "Blocked self revive spawn: " + ref );
        return false;
    }
    return true;
}


// =====================================================================
// v10.0 CURSED REIMAGINED REVIVE SYSTEM (no Focusing Stone)
// =====================================================================
// Switch: level.cursed_revive in zm_cursed_reimagined.gsc (set only in the
// Cursed Reimagined modes). With the Focusing Stone on, its rework above
// is used instead.
//  - Self revives only come from Quick Revive: no kits from loot, crafting,
//    T.E.D.D. tasks or rewards; no starting self revive.
//  - Solo: buying Quick Revive gives one self revive (one held at a time).
//    It is a normal self revive (hold the button). Using it removes Quick
//    Revive, so you buy it again for the next one. Limit per match:
//    level.rr_crr_max (3), +1 with the Emergency Medkit augment.
//    Quick Revive works without the power.
//  - Co-op: no self revives (teammates, Dying Wish, Last Chance), except
//    with the Emergency Medkit augment: buying Quick Revive gives one self
//    revive, once per match (same rules as solo, limit 1).
//  - Quick Revive costs 500 solo / 1500 co-op. Dying Wish / Last Chance work as stock.

function private rr_crr_on()
{
    return istrue( level.cursed_revive ) && !rr_stone_on();
}

function private rr_crr_watch()
{
    level endon( #"game_ended" );
    hooked = 0;
    while ( true )
    {
        wait 0.25;
        if ( !rr_crr_on() )
        {
            continue;
        }
        if ( !hooked )
        {
            hooked = 1;
            level callback::add( #"player_laststand_revived", &rr_crr_revived );
            level callback::add( #"player_laststand", &rr_crr_down );
            level callback::add( #"item_spawn_allowed", &rr_crr_item_spawn );
            rr_stone_debug( "Cursed revive system ON" );
        }
        // Self revive drops (loot, T.E.D.D. rewards) become nothing.
        if ( isdefined( level.commonitem ) && isarray( level.commonitem.var_60b382bc384e5620 ) && !isdefined( level.commonitem.var_60b382bc384e5620[ %"itemspawnentry:zm_sat_item_revive_self_revive" ] ) )
        {
            common_item::function_f77c7eedea4fc99f( %"itemspawnentry:zm_sat_item_revive_self_revive", %"none" );
        }
        // Crafting table: no self revive (kept in the chain with Rocket).
        cur = level.var_71b6079fc23545cd;
        if ( !( cur === &rr_crr_craft_filter ) )
        {
            if ( cur === &rr_rocket_craft_filter )
            {
                if ( !( level.rr_rocket_orig_filter === &rr_crr_craft_filter ) )
                {
                    level.rr_crr_orig_filter = level.rr_rocket_orig_filter;
                    level.rr_rocket_orig_filter = &rr_crr_craft_filter;
                }
            }
            else
            {
                level.rr_crr_orig_filter = cur;
                level.var_71b6079fc23545cd = &rr_crr_craft_filter;
            }
        }
        if ( isdefined( level.players ) )
        {
            foreach ( p in level.players )
            {
                if ( isdefined( p ) )
                {
                    p rr_crr_player();
                }
            }
        }
    }
}

// Self revives this player can get in this match: solo level.rr_crr_max
// (+1 with Emergency Medkit), co-op only 1 with Emergency Medkit (as the
// Focusing Stone's rr_stone_max).
function private rr_crr_max()
{
    emk = self rr_stone_has_emk();
    if ( rr_stone_solo() )
    {
        return level.rr_crr_max + ( emk ? 1 : 0 );
    }
    return emk ? 1 : 0;
}

function private rr_crr_player()
{
    // No starting / hot-join self revives from the game.
    self.n_solo_self_revives = 0;
    self.n_coop_self_revives = 0;
    if ( !isalive( self ) || istrue( self.inlaststand ) )
    {
        // Quick Revive lost by going down is not a removal (below).
        self.rr_crr_had_qr = self rr_stone_has_qr();
        return;
    }
    count = self laststand::getselfrevivecount();
    if ( !rr_stone_solo() && !self rr_stone_has_emk() )
    {
        // Co-op without Emergency Medkit (+ Quick Revive): no self revives.
        self.rr_crr_held = 0;
        self.rr_crr_had_qr = self rr_stone_has_qr();
        if ( count > 0 )
        {
            self laststand::setselfrevivecount( 0 );
            rr_stone_debug( self.name + ": co-op, self revive removed" );
        }
        return;
    }
    has = self rr_stone_has_qr();
    if ( has && !istrue( self.rr_crr_had_qr ) )
    {
        // Quick Revive just bought: one self revive (if none is held and the
        // limit is not reached).
        self.rr_crr_had_qr = 1;
        used = self.rr_crr_used ?? 0;
        mx = self rr_crr_max();
        if ( count < 1 && used < mx )
        {
            self laststand::setselfrevivecount( 1 );
            self.rr_crr_held = 1;
            count = 1;
            rr_stone_debug( self.name + ": Quick Revive bought, self revive given (" + used + "/" + mx + " used)" );
        }
        else
        {
            rr_stone_debug( self.name + ": Quick Revive bought, no self revive (" + used + "/" + mx + " used, held " + count + ")" );
        }
    }
    else if ( !has )
    {
        // Quick Revive lost while up (Perk Remove, ...): its self revive
        // goes with it, not counted as used; buying Quick Revive again gives
        // it back. Using the self revive / a Druid Stone save already set
        // the count to 0 first, and going down is handled above.
        if ( istrue( self.rr_crr_had_qr ) && istrue( self.rr_crr_held ) && count > 0 )
        {
            self laststand::setselfrevivecount( 0 );
            self.rr_crr_held = 0;
            count = 0;
            rr_stone_debug( self.name + ": Quick Revive removed, its self revive removed (not counted, " + ( self.rr_crr_used ?? 0 ) + "/" + self rr_crr_max() + " used)" );
        }
        self.rr_crr_had_qr = 0;
    }
    if ( count > 0 && !istrue( self.rr_crr_held ) )
    {
        // Not from Quick Revive (starting one, ...): removed.
        self laststand::setselfrevivecount( 0 );
        rr_stone_debug( self.name + ": self revive not from Quick Revive removed" );
    }
    else if ( count < 1 && istrue( self.rr_crr_held ) )
    {
        self.rr_crr_held = 0;
        // Druid Stone fix: a Druid Stone save (lethal hit, no down) used the
        // self revive: it counts and Quick Revive is lost, like a self revive.
        if ( istrue( level.b_laststand_bleedout_now ) )
        {
            self.rr_crr_used = ( self.rr_crr_used ?? 0 ) + 1;
            if ( self rr_stone_has_qr() )
            {
                self utility::callsharedfunc( #"zombie_perks", #"take_perk", "specialty_quickrevive" );
            }
            self.rr_crr_had_qr = 0;
            rr_stone_debug( self.name + ": saved by Druid Stone, self revive used (" + self.rr_crr_used + "/" + self rr_crr_max() + "), Quick Revive removed" );
        }
    }
}

// A self revive was used: it counts, and Quick Revive is lost.
function private rr_crr_revived( params )
{
    if ( !isplayer( self ) || !rr_crr_on() || !isdefined( params ) )
    {
        return;
    }
    // Equivalent Exchange: drop the Quick Revive mark kept while down.
    if ( istrue( self.rr_crr_qr_mark ) )
    {
        self.rr_crr_qr_mark = 0;
        if ( isdefined( self.a_perks ) )
        {
            self.a_perks[ "specialty_quickrevive" ] = undefined;
        }
        if ( params.reason === "last_stand_revived_quick_revive_augment" )
        {
            self thread rr_crr_qr_return();
        }
    }
    if ( !( params.reason === "last_stand_self_revive" ) )
    {
        return;
    }
    self.rr_crr_used = ( self.rr_crr_used ?? 0 ) + 1;
    self.rr_crr_held = 0;
    if ( self rr_stone_has_qr() )
    {
        self utility::callsharedfunc( #"zombie_perks", #"take_perk", "specialty_quickrevive" );
    }
    self.rr_crr_had_qr = 0;
    rr_stone_debug( self.name + ": self revive used (" + self.rr_crr_used + "/" + self rr_crr_max() + "), Quick Revive removed" );
}

function private rr_crr_item_spawn( params )
{
    if ( !rr_crr_on() || !isdefined( params ) || !isdefined( params.itembundle ) || !isdefined( params.itembundle.ref ) )
    {
        return true;
    }
    ref = params.itembundle.ref;
    if ( isstring( ref ) && issubstr( ref, "self_revive" ) )
    {
        return false;
    }
    return true;
}

// Crafting table filter (same signature as the stock one): no self revive.
function rr_crr_craft_filter( s_item, current_response )
{
    if ( cdt_craft_blocked( s_item ) )
    {
        return false;
    }
    if ( rr_crr_on() && isdefined( s_item ) && isdefined( s_item.itemref ) && getxhashasset( s_item.itemref ) == %"equip_self_revive" )
    {
        return false;
    }
    if ( isdefined( level.rr_crr_orig_filter ) && !( level.rr_crr_orig_filter === &rr_crr_craft_filter ) && !( level.rr_crr_orig_filter === &rr_rocket_craft_filter ) )
    {
        return self [[ level.rr_crr_orig_filter ]]( s_item, current_response );
    }
    return true;
}


// v10.0 debug (level.rr_stone_debug = 1): Dying Wish / Last Chance state,
// written to the revive log when something changes and when a player goes
// down.
function private rr_aug_debug_watch()
{
    level endon( #"game_ended" );
    if ( !istrue( level.rr_stone_debug ) )
    {
        return;
    }
    level callback::add( #"player_laststand", &rr_aug_debug_down );
    while ( true )
    {
        wait 0.25;
        if ( !isdefined( level.players ) )
        {
            continue;
        }
        foreach ( p in level.players )
        {
            if ( !isdefined( p ) )
            {
                continue;
            }
            st = p rr_aug_debug_state();
            if ( !( p.rr_aug_last === st ) )
            {
                p.rr_aug_last = st;
                rr_stone_debug( p.name + " " + st );
            }
        }
    }
}

function private rr_aug_debug_state()
{
    dw = 0;
    lc = 0;
    if ( isdefined( level.zombie_augments ) )
    {
        dw = istrue( self utility::callsharedfunc( #"zombie", #"player_has_augment", #"quick_revive_dying_wish" ) );
        lc = istrue( self utility::callsharedfunc( #"zombie", #"player_has_augment", #"quick_revive_last_chance" ) );
    }
    return "QR " + self rr_stone_has_qr() + " | DW aug " + dw + " used " + ( self.var_6f9595e5de90c2aa ?? -1 ) + " active " + istrue( self.quick_revive_dying_wish ) + " | LC aug " + lc + " used " + ( self.numlastchancerevives ?? -1 ) + " | down " + istrue( self.inlaststand ) + " | self rev " + self laststand::getselfrevivecount() + " | stone " + rr_stone_on() + " crr " + rr_crr_on();
}

function private rr_aug_debug_down( params )
{
    if ( !isplayer( self ) )
    {
        return;
    }
    rr_stone_debug( self.name + " WENT DOWN: " + self rr_aug_debug_state() );
}

// Equivalent Exchange (Last Chance) needs Quick Revive while down, but the
// game takes the newest perk at the down (Quick Revive when it is the only
// one). While down, Quick Revive is marked as held again (only the check,
// no perk effects), so Last Chance can revive you. When Last Chance revives
// you, Quick Revive is given back; any other revive keeps the stock perk loss.
function private rr_crr_down( params )
{
    if ( !isplayer( self ) || !rr_crr_on() )
    {
        return;
    }
    self.rr_crr_qr_mark = 0;
    if ( !self rr_stone_has_qr() )
    {
        return;
    }
    if ( !istrue( self utility::callsharedfunc( #"zombie", #"player_has_augment", #"quick_revive_last_chance" ) ) )
    {
        return;
    }
    if ( ( self.numlastchancerevives ?? 0 ) >= 3 )
    {
        return;
    }
    self thread rr_crr_keep_qr();
}

function private rr_crr_keep_qr()
{
    self endon( #"death_or_disconnect" );
    level endon( #"game_ended" );
    stop_time = gettime() + 2000;
    while ( gettime() < stop_time && istrue( self.inlaststand ) )
    {
        waitframe();
        if ( !istrue( self.inlaststand ) )
        {
            return;
        }
        if ( !self rr_stone_has_qr() && isdefined( self.a_perks ) )
        {
            self.a_perks[ "specialty_quickrevive" ] = 1;
            self.rr_crr_qr_mark = 1;
            rr_stone_debug( self.name + ": down with Equivalent Exchange, Quick Revive kept for it (" + ( self.numlastchancerevives ?? 0 ) + "/3 used)" );
            self thread rr_crr_mark_clear();
            return;
        }
    }
}

// Bled out / match over: the mark goes.
function private rr_crr_mark_clear()
{
    self endon( #"disconnect" );
    self waittill( #"death" );
    if ( istrue( self.rr_crr_qr_mark ) )
    {
        self.rr_crr_qr_mark = 0;
        if ( isdefined( self.a_perks ) )
        {
            self.a_perks[ "specialty_quickrevive" ] = undefined;
        }
    }
}

// After a Last Chance revive the game gives lost perks back; if Quick Revive
// is still missing after that, give it.
function private rr_crr_qr_return()
{
    self endon( #"death_or_disconnect" );
    level endon( #"game_ended" );
    wait 1.5;
    if ( !self rr_stone_has_qr() && !istrue( self.inlaststand ) )
    {
        self utility::callsharedfunc( #"loot_perks", #"give_perk", "specialty_quickrevive", 1 );
    }
    rr_stone_debug( self.name + ": revived by Equivalent Exchange (" + ( self.numlastchancerevives ?? 0 ) + "/3), Quick Revive " + self rr_stone_has_qr() );
}

// ============================================================================
//  VRILL SPHERE REWORK (was the Druid Stone rework, zm_druid_tacticals.gsc)
//
//  Cymbal Monkey / LT53 Kazimir in the Mystery Box: made by Shlogbobble
//  (@azaliak), "Monkey Bomb & Kazimir in loadout & box" (zm_tactical_unlock
//  v20). Only its box part is used here (the loadout part is not), changed
//  for the Vrill Sphere relic. Don't run the original script at the same time.
//
//  Vrill Sphere relic (modifier perk_limit_wrapped), reworked (the perk
//  limit is turned off in rr_vrill_watch, VRILL SPHERE above):
//   - The Mystery Box can give a Cymbal Monkey or an LT53 Kazimir (each with
//     one Wonder Weapon's share of a roll, like Shlogbobble's default).
//     Not while you already hold that one, even if it's not full: holding
//     Monkeys, the box never gives Monkeys (it rolls a normal weapon).
//   - T.E.D.D. task reward chests: Monkeys and Kazimirs show up half as
//     often. The chest fills its slots through common_cache::cache_additem,
//     which asks callback hash_8e2728470d1fa87a (response type 1: false =
//     item left out) for every item; here every other Monkey / Kazimir is
//     left out. Same for the other reward caches that fill this way (vault).
// ============================================================================

function cdt_relic_on()
{
    return cdt_rework_on() && isdefined( level.zm_relic_modifiers ) && isdefined( level.zm_relic_modifiers[ #"perk_limit_wrapped" ] );
}

// the toggle lives in zm_relic_rebalance.gsc (set in its init); on if that
// file isn't there
function cdt_rework_on()
{
    return ( level.rr_vrill_sphere ?? 1 ) >= 1;
}

function cdt_debug( text )
{
    if ( !istrue( level.cdt_box_debug ) )
    {
        return;
    }

    level.cdt_log_n = ( level.cdt_log_n ?? 0 ) + 1;
    n = level.cdt_log_n;
    nengine_store_set( "cursedlog", "d" + ( n < 10 ? "00" : ( n < 100 ? "0" : "" ) ) + n, "" + int( gettime() / 1000 ) + "s " + text );
    nengine_store_save( "cursedlog", "vrill" );
}

function cdt_main()
{
    level endon( #"game_ended" );

    for ( i = 0; i < 1200 && !isdefined( level.mapname ); i++ )
    {
        waitframe();
    }

    if ( !isdefined( level.mapname ) || getsubstr( level.mapname, 0, 7 ) != "zm_sat_" )
    {
        return;
    }

    level thread cdt_announce();
    level callback::add( #"hash_8e2728470d1fa87a", &cdt_cache_item_allowed );
    magicbox::function_1b154b89e87377fa( &cdt_box_roll );
    level thread cdt_item_hook();
    level thread cdt_craft_watch();
}

// ---------- log once the relic is on ----------
function cdt_announce()
{
    level endon( #"game_ended" );
    while ( !cdt_relic_on() )
    {
        wait 1;
    }
    cdt_debug( "Vrill Sphere on: Monkeys / Kazimirs in the box, perk limit off" );
}

// ---------- T.E.D.D. reward chests: half the Monkeys / Kazimirs ----------
function cdt_cache_item_allowed( params )
{
    if ( !cdt_relic_on() || !isdefined( params ) || !isdefined( params.itembundle ) || !isdefined( params.itembundle.ref ) )
    {
        return true;
    }

    r = "" + params.itembundle.ref;

    if ( r != "equip_monkey_bomb" && r != "equip_blackhole_bomb" )
    {
        return true;
    }

    if ( randomint( 100 ) < level.cdt_tedd_cut )
    {
        cdt_debug( "reward chest: " + r + " left out" );
        return false;
    }

    return true;
}

// ---------- box roll ----------
// You hold this tactical with ammo left?
function cdt_holds( player, ref )
{
    if ( !isplayer( player ) )
    {
        return 0;
    }

    cur = player equipment_mp::getcurrentequipment( "secondary" );

    if ( !isdefined( cur ) || ( "" + cur ) != ref )
    {
        return 0;
    }

    have = player equipment_mp::getequipmentslotammo( "secondary" );
    return !isdefined( have ) || have > 0;
}

// the box's roll override (self = the box)
function cdt_box_roll( player, str_override_rarity, var_4b076b5c2a1741db )
{
    if ( !cdt_relic_on() )
    {
        return undefined;
    }

    // another mod / script already took this roll
    if ( isdefined( self.var_63e8ca608d91f693 ) || isdefined( self.forced_magicbox_weapon ) || isdefined( level.forced_magicbox_weapon ) || isdefined( self.var_aef038a20b4915b3 ) || isdefined( level.var_aef038a20b4915b3 ) )
    {
        return undefined;
    }

    r = randomfloat( 100 );
    m = cdt_box_odds( level.cdt_box_monkey );
    k = cdt_box_odds( level.cdt_box_kazimir );
    ref = undefined;

    if ( r < m )
    {
        ref = "equip_monkey_bomb";
    }
    else if ( r < m + k )
    {
        ref = "equip_blackhole_bomb";
    }

    if ( !isdefined( ref ) )
    {
        return undefined;
    }

    // already holding that one (even if not full): a normal roll instead
    if ( cdt_holds( player, ref ) )
    {
        cdt_debug( "box: " + ref + " rolled but " + player.name + " holds it: normal roll" );
        return undefined;
    }

    if ( isdefined( level.cdt_box_live ) )
    {
        cdt_box_remove( level.cdt_box_live );
    }

    level.cdt_box_log = "";
    cdt_debug( "box: " + ref + " for " + ( isplayer( player ) ? player.name : "?" ) );
    self.var_63e8ca608d91f693 = level.cdt_box_item;
    setdvar( @"hash_6965cd369482e004", "0" ); // the box's plain-model way
    level.cdt_box_mode_set = 1;
    self thread cdt_box_show( ref );
    return undefined;
}

function cdt_box_wonder_count()
{
    if ( isdefined( level.cdt_box_wonders ) )
    {
        return level.cdt_box_wonders;
    }

    n = 0;

    if ( isdefined( level.var_8b6bf63f61fe01f9 ) )
    {
        b = getscriptbundle( level.var_8b6bf63f61fe01f9 );

        if ( isdefined( b ) && isarray( b.itementries ) )
        {
            foreach ( e in b.itementries )
            {
                if ( isdefined( e.weight ) && e.weight > 0 )
                {
                    n++;
                }
            }
        }
    }

    if ( n < 1 )
    {
        n = 1;
    }

    level.cdt_box_wonders = n;
    return n;
}

function cdt_box_wonder_pct()
{
    if ( !isdefined( level.s_magicbox_scaling ) )
    {
        return 0;
    }

    // mp/magicbox.gsc reads the round table as magicboxroundscale; the
    // original mod's field name is kept as a fallback.
    rows = level.s_magicbox_scaling.magicboxroundscale;

    if ( !isdefined( rows ) )
    {
        rows = level.s_magicbox_scaling.var_e706c54ff9d8cadc;
    }

    if ( !isdefined( rows ) )
    {
        return 0;
    }

    n_round = 1;

    if ( isdefined( level.round_number ) )
    {
        n_round = level.round_number;
    }

    foreach ( sc in rows )
    {
        if ( isdefined( sc.minround ) && isdefined( sc.maxround ) && n_round >= sc.minround && n_round <= sc.maxround )
        {
            if ( isdefined( sc.ultrachance ) )
            {
                return sc.ultrachance;
            }

            return 0;
        }
    }

    return 0;
}

// % chance for one item; -1 = one wonder weapon's share
function cdt_box_odds( pct )
{
    if ( pct >= 0 )
    {
        return pct;
    }

    return cdt_box_wonder_pct() / ( cdt_box_wonder_count() + 1 );
}

function cdt_box_show( ref )
{
    token = gettime();
    self.cdt_box_token = token;
    holder = undefined;

    for ( i = 0; i < 400; i++ )
    {
        waitframe();

        if ( self.cdt_box_token != token )
        {
            return;
        }

        if ( isdefined( self.mdl_current_weapon ) && isdefined( self.mdl_current_weapon.interact ) && isdefined( self.mdl_current_weapon.var_9ff2f93ccbf71b93 ) )
        {
            holder = self.mdl_current_weapon;
            break;
        }
    }

    self.var_63e8ca608d91f693 = undefined;

    if ( istrue( level.cdt_box_mode_set ) )
    {
        setdvar( @"hash_6965cd369482e004", "1" );
        level.cdt_box_mode_set = undefined;
    }

    if ( !isdefined( holder ) || holder.var_9ff2f93ccbf71b93.ref != "equip_combataxe" )
    {
        return;
    }

    holder.str_weapon_rarity = "epic";
    display = holder cdt_box_display( ref );

    if ( !isdefined( display ) )
    {
        return; // (the box's own Combat Axe stays: nothing lost)
    }

    holder thread cdt_box_hide_prompt();
    holder thread cdt_box_outline();

    if ( isdefined( self.mdl_magicbox ) )
    {
        self.mdl_magicbox setscriptablepartstate( "base", "opened_epic" );
    }

    // until it's taken, the box closes, times out or is rolled again (the
    // box reuses its floating model, so it isn't enough to wait for that)
    level.cdt_box_live = display;

    // the game's own melee handling for the box (magicbox.gsc
    // function_80fa7b4228afb948), in the mode it uses by default, looks for
    // the box's own item, which this plain-model way doesn't have, and the
    // error stops the box from closing. Its other mode only shares the box,
    // so it's used while this item shows; ours does the drop and closing.
    level.cdt_melee_dvar_set = 1;
    setdvar( @"hash_9ad1473010eec536", "0" );
    setdvar( @"hash_6965cd369482e004", "0" ); // its share code reads this too (plain model)
    level thread cdt_box_restore_melee( self, holder );

    for ( i = 0; i < 300; i++ )
    {
        wait 0.1;

        if ( !isdefined( display ) || istrue( display.cdt_taken ) )
        {
            break;
        }

        if ( !isdefined( holder ) || !isdefined( holder.interact ) || self.cdt_box_token != token )
        {
            break;
        }

        if ( !isdefined( self.mdl_current_weapon ) || self.mdl_current_weapon != holder )
        {
            break;
        }

        // meleeing the box drops it on the floor (the box's melee share)
        if ( holder cdt_box_melee_check( self ) )
        {
            cdt_box_say( "melee seen" );
            holder cdt_box_melee_drop( self, display, ref );
            return; // the drop decides what happens to the floating one
        }

        // the melee hit the floating item itself and knocked it down: it
        // becomes the dropped one (on the floor, anyone can take it) and the
        // box closes
        if ( display.origin[ 2 ] < holder.origin[ 2 ] - 24 )
        {
            cdt_box_say( "item knocked down" );
            display.cdt_box_display = undefined;
            display.cdt_kept = 1;
            display.cdt_fullstock = 1;
            self.var_4da360839b7baec4 = 1;
            level thread cdt_box_close( holder );
            display thread common_item::items_scriptable_waitandcleanup( 30 );
            break;
        }
    }

    cdt_box_remove( display );
}

// put the game's melee handling back once this box item is done
function cdt_box_restore_melee( box, holder )
{
    for ( i = 0; i < 400; i++ )
    {
        if ( !isdefined( holder ) || !isdefined( holder.interact ) || !isdefined( box.mdl_current_weapon ) || box.mdl_current_weapon != holder )
        {
            break;
        }

        wait 0.1;
    }

    if ( istrue( level.cdt_melee_dvar_set ) )
    {
        level.cdt_melee_dvar_set = undefined;
        setdvar( @"hash_9ad1473010eec536", "1" );
        setdvar( @"hash_6965cd369482e004", "1" );
    }
}

// self = the box's floating model. The player who rolled the box meleed it,
// close and facing it (magicbox.gsc function_80fa7b4228afb948)?
function cdt_box_melee_check( box )
{
    roller = box.var_37f3a4cd8252c9f0;

    if ( !isplayer( roller ) || istrue( roller.var_432159241a2f9367 ) )
    {
        return 0;
    }

    if ( !( roller ismeleeing() || istrue( roller.var_23c08b8d00196b63 ) ) )
    {
        return 0;
    }

    // ~100 units (the box's own check uses 48, measured from its floating
    // item, which is usually further than that from where you stand)
    if ( distance2dsquared( roller.origin, self.origin ) >= 10000 )
    {
        return 0;
    }

    return utility::within_fov( roller.origin, roller.angles, self.origin, cos( 70 ) );
}

// drop it on the floor in front of the box like the box's own items
// (magicbox.gsc function_d6cb29bad3ee9a9): anyone can take it, it's cleaned
// up after 30 s, and the box closes
function cdt_box_melee_drop( box, display, ref )
{
    // stop the floating one being taken while it drops
    if ( isdefined( display ) )
    {
        display.cdt_dead = 1;
    }

    box.var_4da360839b7baec4 = 1; // shared, like the box's melee share

    // the dropped one, where the box drops its own items (worked out from
    // the floating model before it goes), then the box closes
    level cdt_box_melee_spawn( box, self, display, ref );
    level thread cdt_box_close( self );
}

function cdt_box_melee_spawn( box, holder, display, ref )
{
    dropped = undefined;
    how = "";
    roller = box.var_37f3a4cd8252c9f0;
    boxopts = magicbox::function_535a73eae8edf8b7( roller, holder, box );

    // the spot on the floor in front of the box the game picked
    pos = undefined;
    ang = ( 0, 0, 0 );

    if ( isdefined( boxopts ) && isdefined( boxopts.baseorigin ) )
    {
        pos = boxopts.baseorigin;

        if ( isdefined( boxopts.baseangles ) )
        {
            ang = boxopts.baseangles;
        }
    }
    else if ( isdefined( box.origin ) )
    {
        pos = box.origin + anglestoforward( box.angles + ( 0, 90, 0 ) ) * 60;
    }

    // ONE drop only. (Trying another way when the first "failed" made two:
    // the first one had spawned anyway, so a second landed beside the box.)
    // Spawned the way the box drops its own items (function_d6cb29bad3ee9a9),
    // which hands back the item it made.
    spawnoptions = boxopts;
    how = "box drop spot";

    if ( !isdefined( spawnoptions ) && isdefined( pos ) )
    {
        spawnoptions = common_item::items_initspawnoptions_spawnfromposition( pos, ang );
        how = "in front of the box";
    }

    if ( isdefined( spawnoptions ) )
    {
        spawnoptions.var_90cdc5dbcd319e5d = 1;
        spawnoptions.rarity = level.cdt_box_rarity;
        bundle = common_item::function_cf68ad18114498b2( ref );

        if ( isdefined( bundle ) )
        {
            dropped = common_item::function_61c2c0251e742ffd( bundle, undefined, spawnoptions );
        }
        else
        {
            dropped = common_item::function_325e28c0fb65c36a( ref, 1, spawnoptions );
        }

        if ( isdefined( dropped ) && isarray( dropped ) )
        {
            dropped = dropped[ 0 ];
        }
    }

    if ( !isdefined( dropped ) && isdefined( spawnoptions ) )
    {
        // it may still have spawned without handing it back: don't make a
        // second one; the floating one goes either way
        cdt_box_say( "drop gave nothing back (" + how + ")" );
        cdt_box_remove( display );
        return;
    }

    if ( isdefined( dropped ) )
    {
        cdt_box_say( "dropped (" + how + ")" );
        dropped.cdt_fullstock = 1; // taking it gives a full stock too
        dropped.cdt_ref = ref;
        cdt_box_remove( display ); // the floating one goes
        dropped thread common_item::items_scriptable_waitandcleanup( 30 );
        return;
    }

    // nothing worked: the floating one stays takeable where it is
    cdt_box_say( "drop failed: the floating one stays (still takeable)" );

    if ( isdefined( display ) )
    {
        display.cdt_dead = undefined;
        display.cdt_box_display = undefined;
        display.cdt_kept = 1;
        display.cdt_fullstock = 1;
        display thread common_item::items_scriptable_waitandcleanup( 30 );
    }
}

// Close the box the way its own plain-model
// pick-up does (magicbox.gsc function_f289ba80c654e2e1): delete the floating
// model and its prompt. The box is waiting on that prompt; it being deleted
// ends the wait as "taken" and the box closes and cleans up normally.
function cdt_box_close( holder )
{
    if ( !isdefined( holder ) )
    {
        return;
    }

    box = holder.var_349a0723ed9ac19c;
    cdt_box_say( "close: prompt " + isdefined( holder.interact ) + " open " + cdt_box_open( box ) );

    // the floating item goes with the box (never let it go loose: un-parented
    // it fell beside the box as an extra one)
    live = level.cdt_box_live;

    if ( isdefined( live ) && !istrue( live.cdt_kept ) )
    {
        cdt_box_remove( live );
    }

    prompt = holder.interact;

    if ( isdefined( prompt ) )
    {
        prompt delete();
    }

    if ( isdefined( holder ) )
    {
        holder delete();
    }

    // still there a moment later: remove it again
    wait 0.1;

    if ( isdefined( live ) && !istrue( live.cdt_kept ) && !istrue( live.cdt_taken ) )
    {
        cdt_box_say( "floating one still there: removing" );
        common_item::function_869d7676e359a627( live, 0 );
    }

    for ( i = 0; i < 50; i++ )
    {
        if ( !isdefined( box ) || !istrue( cdt_box_open_flag( box ) ) )
        {
            cdt_box_say( "closed " + ( i * 0.1 ) + "s" );
            return;
        }

        wait 0.1;
    }

    cdt_box_say( "still open 5s: open " + cdt_box_open( box ) );
}

function cdt_box_open_flag( box )
{
    if ( !isdefined( box ) || !isdefined( box.mdl_magicbox ) || !isdefined( box.mdl_magicbox.interact ) )
    {
        return 0;
    }

    return istrue( box.mdl_magicbox.interact.b_opened_magicbox );
}

function cdt_box_open( box )
{
    if ( !isdefined( box ) || !isdefined( box.mdl_magicbox ) || !isdefined( box.mdl_magicbox.interact ) )
    {
        return "?";
    }

    return "" + istrue( box.mdl_magicbox.interact.b_opened_magicbox );
}

// each step goes to the log file (no on-screen text)
function cdt_box_say( text )
{
    cdt_debug( "box: " + text );
}

// a full stock of the item: its own capacity, without Mule Kick's Fully
// Equipped (never lowers what you already have)
function cdt_full_stock( ref )
{
    self endon( #"disconnect" );
    waitframe();
    waitframe();

    if ( !isdefined( ref ) )
    {
        return;
    }

    cur = equipment_mp::getcurrentequipment( "secondary" );

    if ( !isdefined( cur ) || ( "" + cur ) != ref )
    {
        return;
    }

    base = undefined;
    bundle = common_item::function_cf68ad18114498b2( ref );

    if ( isdefined( bundle ) )
    {
        base = common_item::function_5f3f8e423378acd6( bundle );
    }

    if ( !isdefined( base ) || base < 1 )
    {
        base = equipment_mp::getequipmentmaxammo( ref );
    }

    if ( !isdefined( base ) || base < 1 )
    {
        return;
    }

    have = equipment_mp::getequipmentslotammo( "secondary" );

    if ( isdefined( have ) && have >= base )
    {
        return;
    }

    equipment_mp::setequipmentammo( ref, base );
}

// remove a floating box item that wasn't taken (and make sure it can't be)
function cdt_box_remove( display )
{
    if ( !isdefined( display ) || istrue( display.cdt_taken ) )
    {
        return;
    }

    if ( istrue( display.cdt_removed ) || istrue( display.cdt_kept ) )
    {
        return;
    }

    display.cdt_dead = 1;
    display.cdt_removed = 1;
    common_item::function_869d7676e359a627( display, 0 );
}

// self = the box's floating model
function cdt_box_display( ref )
{
    item = undefined;

    for ( attempt = 0; attempt < 2 && !isdefined( item ); attempt++ )
    {
        if ( attempt == 0 )
        {
            spawnoptions = common_item::function_bc5ff2958b71a708( self.origin, self.angles );
        }
        else
        {
            spawnoptions = common_item::items_initspawnoptions_spawnfromposition( self.origin, self.angles );
            spawnoptions.var_9161cf0784b6951d = 1;
            spawnoptions.var_8d4f327170228364 = 1;
            spawnoptions.var_23d3495c57d61bdf = 1;
            spawnoptions.var_90cdc5dbcd319e5d = 1;
        }

        spawnoptions.var_f35b5b18b029c493 = 0;          // not stuck to what's under it
        spawnoptions.var_fd47e835523b473f = 1;          // removed by us when the box closes
        spawnoptions.rarity = level.cdt_box_rarity;
        item = common_item::function_325e28c0fb65c36a( ref, 1, spawnoptions );

        if ( isdefined( item ) && isarray( item ) )
        {
            if ( item.size > 0 )
            {
                item = item[ 0 ];
            }
            else
            {
                item = undefined;
            }
        }
    }

    if ( !isdefined( item ) )
    {
        cdt_debug( "box: " + ref + " item could not spawn" );
        return undefined;
    }

    item.cdt_box_display = 1;
    item.cdt_box_holder = self;
    item.cdt_ref = ref;
    item utility::scriptable_clearparententity();
    item utility::scriptable_setparententity( self );
    return item;
}

// self = the box's floating model: the box turns its grey prompt on for the
// roller (up to ~5 s after the reveal), so keep it off a while
function cdt_box_hide_prompt()
{
    for ( i = 0; i < 40 && isdefined( self ); i++ )
    {
        if ( isdefined( self.interact ) )
        {
            self.interact disableplayeruseforallplayers();
        }

        wait 0.2;
    }
}

function cdt_box_outline()
{
    if ( isdefined( self.n_outline_id ) )
    {
        outline::outlinedisable( self.n_outline_id, self );
        self.n_outline_id = undefined;
    }

    self.n_outline_id = outline::outlineenableforall( self, "outline_depth_purple", "level_script" );
}

// taking the floating item: the game's own tactical pick-up, then the box
// closes; never picked up just by walking near it
function cdt_item_hook()
{
    level endon( #"game_ended" );

    for ( i = 0; i < 120; i++ )
    {
        if ( isdefined( level.commonitem ) && isdefined( level.commonitem.itemcallbacks ) && isdefined( level.commonitem.itemcallbacks[ "tactical" ] ) && isdefined( level.commonitem.itemcallbacks[ "tactical" ].funcs ) && isdefined( level.commonitem.itemcallbacks[ "tactical" ].funcs[ #"use" ] ) )
        {
            f = level.commonitem.itemcallbacks[ "tactical" ].funcs[ #"use" ];

            if ( f != &cdt_tactical_use )
            {
                level.cdt_tactical_use = f;
                level.commonitem.itemcallbacks[ "tactical" ].funcs[ #"use" ] = &cdt_tactical_use;
            }

            g = level.commonitem.itemcallbacks[ "tactical" ].funcs[ #"canautouse" ];

            if ( isdefined( g ) && g != &cdt_tactical_canautouse )
            {
                level.cdt_tactical_canautouse = g;
                level.commonitem.itemcallbacks[ "tactical" ].funcs[ #"canautouse" ] = &cdt_tactical_canautouse;
            }

            return;
        }

        wait 1;
    }
}

function cdt_tactical_canautouse( itembundle, item, autouse, allowswap )
{
    if ( isdefined( item ) && istrue( item.cdt_box_display ) )
    {
        return 0;
    }

    return self [[ level.cdt_tactical_canautouse ]]( itembundle, item, autouse, allowswap );
}

function cdt_tactical_use( itembundle, item, autouse, spawnoptions )
{
    if ( isdefined( item ) && istrue( item.cdt_box_display ) )
    {
        if ( istrue( autouse ) || istrue( item.cdt_taken ) )
        {
            return 1; // left where it is
        }

        holder = item.cdt_box_holder;

        // a leftover from a box that already closed: nothing to take
        if ( istrue( item.cdt_dead ) || !isdefined( holder ) || !isdefined( holder.interact ) )
        {
            level thread cdt_box_remove( item );
            return 1;
        }

        // only the player who rolled the box (unless the box is shared)
        if ( isdefined( holder ) && isdefined( holder.var_349a0723ed9ac19c ) )
        {
            box = holder.var_349a0723ed9ac19c;

            if ( isplayer( box.var_37f3a4cd8252c9f0 ) && !istrue( box.var_4da360839b7baec4 ) && self != box.var_37f3a4cd8252c9f0 )
            {
                return 1;
            }
        }

        // holding the same item already: drop yours, take this one
        if ( self cdt_swap_same( cdt_item_ref( item, itembundle ) ) )
        {
            item.cdt_taken = 1; // returning 0 = nothing left: the game removes it

            if ( isdefined( holder ) && isdefined( holder.interact ) )
            {
                holder.interact notify( #"picked_up_weapon" );
            }

            return 0;
        }

        // the game's normal tactical pick-up first (gives it, drops your old
        // one). It returns how much is left: if you couldn't take it (e.g.
        // already full of Kazimirs) it stays in the box and the box stays open.
        left = 0;

        if ( isdefined( level.cdt_tactical_use ) )
        {
            left = self [[ level.cdt_tactical_use ]]( itembundle, item, autouse, spawnoptions );
        }

        if ( isdefined( left ) && left > 0 )
        {
            return left;
        }

        // taken: a full stock, and the box closes like after any box pick-up
        item.cdt_taken = 1;
        cdt_box_say( "taken from the box: telling the box (interact " + ( isdefined( holder ) && isdefined( holder.interact ) ) + ")" );
        self thread cdt_full_stock( cdt_item_ref( item, itembundle ) );

        if ( isdefined( holder ) && isdefined( holder.interact ) )
        {
            holder.interact notify( #"picked_up_weapon" );
        }

        return 0;
    }

    // the one dropped by meleeing the box: a full stock when taken
    if ( isdefined( item ) && istrue( item.cdt_fullstock ) && !istrue( autouse ) && self cdt_swap_same( cdt_item_ref( item, itembundle ) ) )
    {
        item.cdt_fullstock = undefined;
        return 0; // nothing left: the game removes it
    }

    if ( isdefined( item ) && istrue( item.cdt_fullstock ) && isdefined( level.cdt_tactical_use ) )
    {
        left = self [[ level.cdt_tactical_use ]]( itembundle, item, autouse, spawnoptions );

        if ( !isdefined( left ) || left == 0 )
        {
            self thread cdt_full_stock( cdt_item_ref( item, itembundle ) );
        }

        return left;
    }

    if ( isdefined( level.cdt_tactical_use ) )
    {
        return self [[ level.cdt_tactical_use ]]( itembundle, item, autouse, spawnoptions );
    }

    return 0;
}

// already holding the same item: your one drops on the floor (with what it
// had left) and you take the new one with a full stock. -> 1 if done.
function cdt_swap_same( ref )
{
    if ( !isdefined( ref ) )
    {
        return 0;
    }

    cur = equipment_mp::getcurrentequipment( "secondary" );

    if ( !isdefined( cur ) || ( "" + cur ) != ref )
    {
        return 0;
    }

    have = equipment_mp::getequipmentslotammo( "secondary" );

    if ( !isdefined( have ) || have < 1 )
    {
        have = 1;
    }

    spawnoptions = common_item::items_initspawnoptions_spawnfromentity( self );
    spawnoptions.var_90cdc5dbcd319e5d = 1;
    spawnoptions.originalowner = self;
    common_item::function_325e28c0fb65c36a( ref, have, spawnoptions );

    equipment_mp::takeequipment( "secondary" );
    self enableoffhandweapons();
    equipment_mp::giveequipment( ref, "secondary" );
    self thread cdt_full_stock( ref );
    return 1;
}

// which of the two an item is
function cdt_item_ref( item, itembundle )
{
    if ( isdefined( itembundle ) && isdefined( itembundle.ref ) )
    {
        r = "" + itembundle.ref;

        if ( r == "equip_monkey_bomb" || r == "equip_blackhole_bomb" )
        {
            return r;
        }
    }

    if ( isdefined( item ) && isdefined( item.cdt_ref ) )
    {
        return item.cdt_ref;
    }

    return undefined;
}

// ---------- crafting table: no Monkeys / Kazimirs with the relic ----------
// crafting_table.gsc refuses an item when level.var_71b6079fc23545cd returns
// false. The stock filter (zombie_mode_modifiers::function_a35b515309ed4c69)
// refuses refs in level.zm_mode_modifiers.var_24a8fa99110eda39 (the same
// by-name ban the No Self Revives modifier uses), so both refs go in there
// while the relic is on and come out when it's off. rr_crr_craft_filter
// checks them too, since it may sit in front without the stock filter.
function cdt_craft_refs()
{
    return [ "equip_monkey_bomb", "equip_blackhole_bomb" ];
}

function cdt_craft_blocked( s_item )
{
    if ( !cdt_relic_on() || !isdefined( s_item ) || !isdefined( s_item.itemref ) )
    {
        return false;
    }
    r = "" + s_item.itemref;
    return r == "equip_monkey_bomb" || r == "equip_blackhole_bomb";
}

function cdt_craft_watch()
{
    level endon( #"game_ended" );
    banned = 0;

    while ( true )
    {
        wait 0.5;
        on = cdt_relic_on();

        if ( on && !isdefined( level.var_71b6079fc23545cd ) )
        {
            level.var_71b6079fc23545cd = &zombie_mode_modifiers::function_a35b515309ed4c69;
        }

        if ( on == banned || !isdefined( level.zm_mode_modifiers ) )
        {
            continue;
        }

        foreach ( ref in cdt_craft_refs() )
        {
            if ( on )
            {
                zombie_mode_modifiers::function_1dc994a3a9803834( ref );
            }
            else
            {
                zombie_mode_modifiers::function_2fa87093c5176d7d( ref );
            }
        }

        banned = on;
        cdt_debug( "crafting: Monkeys / Kazimirs " + ( on ? "blocked" : "allowed" ) );
    }
}
