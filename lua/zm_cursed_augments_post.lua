-- Cursed Reimagined - augment names / descriptions (perk changes in
-- zm_cursed_optional.gsc, level.cur_aug_* and level.cursed_opt_perk_changes).
-- Install: Assets/Lua/zm_cursed_augments_post.lua (same pack as
-- relic_rebalance_post.lua).
--
-- This file holds the text only. relic_rebalance_post.lua does the swapping
-- with its cached text hooks (no timer, no menu scanning here); without that
-- file the augments keep their stock text.
--
-- key = the game's text key; stock = the game's English text (from
-- tables/data/loaded_strings/eng/eng_global.csv), used to recognise it;
-- short = the new text.

-- -------------------- SETTINGS --------------------
-- Set a line in AUG_SHOW to false to keep that augment's stock text; keep it
-- the same as the toggle in zm_cursed_optional.gsc.
local AUG_SHOW = {
    medical_marvel   = true,
    adrenaline       = true,
    karmic           = true,
    slow_death       = true,
    partial_recovery = true,
    icu              = true,
    double_dealer    = true,
    persistence      = true,
    picked_clean     = true,
}
local AUG_ALL = {
    { on = "medical_marvel", key = "zm_sat_augment/name_quickrevive_dyingwish", stock = "Dying Wish", short = "Medical Marvel" },
    { on = "medical_marvel", key = "zm_sat_augment/desc_quickrevive_dyingwish", stock = "On lethal damage, become immune to all damage briefly and keep 1 health. Quick Revive is removed on use. This can be done up to 3 times.", short = "Slightly increases revive and health regeneration speeds." },
    { on = "adrenaline", key = "zm_sat_augment/desc_quickrevive_adrenalinerush", stock = "Killing a Special or Elite Enemy will immediately start your health regeneration.", short = "Movement speed is increased while regenerating health." },
    { on = "karmic", key = "zm_sat_augment/desc_quickrevive_karmicreturn", stock = "Reviving an ally heals you to full health.", short = "After reviving or being revived, both players gain increased movement speed and full health." },
    { on = "slow_death", key = "zm_sat_augment/desc_quickrevive_slowdeath", stock = "Increase your time in last stand.", short = "Bleed out slower. After being revived, gain temporary invisibility to enemies." },
    { on = "partial_recovery", key = "zm_sat_augment/name_quickrevive_swiftrecovery", stock = "Swift Recovery", short = "Partial Recovery" },
    { on = "partial_recovery", key = "zm_sat_augment/desc_quickrevive_swiftrecovery", stock = "Reviving an ally increases both of your movement speeds for a short time.", short = "Regain one plate after being revived or reviving a teammate." },
    { on = "icu", key = "zm_sat_augment/name_juggernog_ironcore", stock = "Iron Core", short = "ICU" },
    { on = "icu", key = "zm_sat_augment/desc_juggernog_ironcore", stock = "Your health is increased when all of your Armor Plates are broken.", short = "Health regeneration starts faster at lower health." },
    { on = "double_dealer", key = "zm_sat_augment/desc_doubletap_doubledealer", stock = "Every 4th bullet in your weapon magazine deals double damage.", short = "Every 4th bullet in your weapon magazine deals double damage. Occasionally fire two bullets for the price of one." },
    { on = "picked_clean", key = "zm_sat_augment/name_vultureaid_armormatic", stock = "Armor-matic", short = "Picked Clean" },
    { on = "picked_clean", key = "zm_sat_augment/desc_vultureaid_armormatic", stock = "Armor Plates are automatically applied to your vest.", short = "Ammo, Essence, and Salvage drops are worth more, excluding Wonder Weapons." },
    { on = "persistence", key = "zm_sat_augment/desc_healingaura_persistence", stock = "Revived players keep all perks on their bleed-out circle.", short = "Allies revived by Healing Aura keep all of their perks." },
}

-- -------------------- PUBLISH --------------------
pcall(function()
    local list = {}
    for _, a in ipairs(AUG_ALL) do
        if AUG_SHOW[a.on] then list[#list + 1] = a end
    end
    local old = rawget(_G, "CursedAugmentText")
    local ver = (type(old) == "table" and tonumber(old.version) or 0) + 1
    rawset(_G, "CursedAugmentText", { version = ver, list = list })
end)
