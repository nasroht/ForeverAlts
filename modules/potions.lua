-- ============================================================================
-- ForeverAlts: Retro Alt Tracker
-- File: modules/potions.lua
-- Consumables & Buffs distribution engine (6 categories: Potions, Elixirs,
-- Flasks, Stat Scrolls, Buff Food, and Weapon Imbues) with class-optimized
-- targets, kit size presets, step-down sender reserve, rank-tier routing with
-- Bank Alt liquidation, in-transit tracking, and exact stack-splitting mailbox
-- auto-fill.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- ----------------------------------------------------------------------------
-- Potions Catalog (part of the 6-category Consumables & Buffs router)
-- ----------------------------------------------------------------------------
local POTION_FAMILIES = {
    {
        id = "healing",
        short = "Heal",
        name = "Healing Potions",
        colorHex = "e5484d",
        r = 0.90, g = 0.28, b = 0.30,
        cd = "2 min cooldown",
        bestFor = "All 9 classes (emergency survival)",
        ranks = {
            { itemID = 118,   name = "Minor Healing Potion",    short = "Minor Heal",    req = 1,  outgrown = 12, icon = "Interface\\Icons\\INV_Potion_49", effect = "Restores 70 to 90 health." },
            { itemID = 858,   name = "Lesser Healing Potion",   short = "Lesser Heal",   req = 3,  outgrown = 22, icon = "Interface\\Icons\\INV_Potion_50", effect = "Restores 140 to 180 health." },
            { itemID = 929,   name = "Healing Potion",          short = "Healing Pot",   req = 12, outgrown = 32, icon = "Interface\\Icons\\INV_Potion_51", effect = "Restores 280 to 360 health." },
            { itemID = 1710,  name = "Greater Healing Potion",  short = "Greater Heal",  req = 21, outgrown = 42, icon = "Interface\\Icons\\INV_Potion_52", effect = "Restores 455 to 585 health." },
            { itemID = 3928,  name = "Superior Healing Potion", short = "Superior Heal", req = 35, outgrown = 52, icon = "Interface\\Icons\\INV_Potion_53", effect = "Restores 700 to 900 health." },
            { itemID = 13446, name = "Major Healing Potion",    short = "Major Heal",    req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_54", effect = "Restores 1050 to 1750 health." },
        },
    },
    {
        id = "mana",
        short = "Mana",
        name = "Mana Potions",
        colorHex = "3b82f6",
        r = 0.23, g = 0.51, b = 0.96,
        cd = "2 min cooldown",
        bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 2455,  name = "Minor Mana Potion",    short = "Minor Mana",    req = 5,  outgrown = 18, icon = "Interface\\Icons\\INV_Potion_70", effect = "Restores 140 to 180 mana." },
            { itemID = 3385,  name = "Lesser Mana Potion",   short = "Lesser Mana",   req = 14, outgrown = 28, icon = "Interface\\Icons\\INV_Potion_71", effect = "Restores 280 to 360 mana." },
            { itemID = 3827,  name = "Mana Potion",          short = "Mana Pot",      req = 22, outgrown = 38, icon = "Interface\\Icons\\INV_Potion_72", effect = "Restores 455 to 585 mana." },
            { itemID = 6149,  name = "Greater Mana Potion",  short = "Greater Mana",  req = 31, outgrown = 48, icon = "Interface\\Icons\\INV_Potion_73", effect = "Restores 700 to 900 mana." },
            { itemID = 13443, name = "Superior Mana Potion", short = "Superior Mana", req = 41, outgrown = 55, icon = "Interface\\Icons\\INV_Potion_74", effect = "Restores 900 to 1500 mana." },
            { itemID = 13444, name = "Major Mana Potion",    short = "Major Mana",    req = 49, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_76", effect = "Restores 1350 to 2250 mana." },
        },
    },
    {
        id = "rage",
        short = "Rage",
        name = "Rage Potions",
        colorHex = "f97316",
        r = 0.98, g = 0.45, b = 0.09,
        cd = "2 min cooldown",
        bestFor = "Warrior (DPS / threat opener)",
        ranks = {
            { itemID = 5631,  name = "Rage Potion",        short = "Rage Pot",    req = 4,  outgrown = 30, icon = "Interface\\Icons\\INV_Potion_24", effect = "Increases Rage by 20 to 40." },
            { itemID = 5633,  name = "Great Rage Potion",  short = "Great Rage",  req = 25, outgrown = 50, icon = "Interface\\Icons\\INV_Potion_21", effect = "Increases Rage by 30 to 60." },
            { itemID = 13442, name = "Mighty Rage Potion", short = "Mighty Rage", req = 46, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_41", effect = "Increases Rage by 45 to 75 and Strength by 60 for 20 sec." },
        },
    },
    {
        id = "swift",
        short = "Swift",
        name = "Swiftness Potion",
        colorHex = "06b6d4",
        r = 0.02, g = 0.71, b = 0.83,
        cd = "2 min cooldown",
        bestFor = "Melee, Tanks, dungeon skips",
        ranks = {
            { itemID = 2459, name = "Swiftness Potion", short = "Swiftness", req = 5, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_95", effect = "Increases run speed by 50% for 15 sec." },
        },
    },
    {
        id = "fap",
        short = "FAP",
        name = "Free Action Potion",
        colorHex = "14b8a6",
        r = 0.08, g = 0.72, b = 0.65,
        cd = "2 min cooldown",
        bestFor = "Warrior, Paladin, Rogue, Druid, Shaman",
        ranks = {
            { itemID = 5634, name = "Free Action Potion", short = "Free Action", req = 20, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_04", effect = "Immune to Stun and Movement Impairing effects for 30 sec." },
        },
    },
    {
        id = "lip",
        short = "LIP",
        name = "Limited Invulnerability Potion",
        colorHex = "eab308",
        r = 0.92, g = 0.70, b = 0.03,
        cd = "2 min cooldown",
        bestFor = "Threat drops & physical tank emergencies",
        ranks = {
            { itemID = 3387, name = "Limited Invulnerability Potion", short = "LIP", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_62", effect = "Immune to physical attacks for 6 sec." },
        },
    },
    {
        id = "rest",
        short = "Resto",
        name = "Restorative Potion",
        colorHex = "22c55e",
        r = 0.13, g = 0.77, b = 0.37,
        cd = "2 min cooldown",
        bestFor = "Warrior, Rogue, Warlock, Hunter (self-dispel)",
        ranks = {
            { itemID = 9030, name = "Restorative Potion", short = "Restorative", req = 32, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_01", effect = "Removes 1 magic, curse, poison, or disease effect every 5s (30s)." },
        },
    },
    {
        id = "invis",
        short = "Invis",
        name = "Invisibility Potion",
        colorHex = "a855f7",
        r = 0.66, g = 0.33, b = 0.97,
        cd = "10 min cooldown",
        bestFor = "Non-stealth skips & healers",
        ranks = {
            { itemID = 9172, name = "Invisibility Potion", short = "Invisibility", req = 37, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_25", effect = "Gives the imbiber invisibility for 18 sec." },
        },
    },
}

local ELIXIR_FAMILIES = {
    {
        id = "elix_agi", short = "Agi", name = "Agility Elixirs",
        colorHex = "22c55e", r = 0.13, g = 0.77, b = 0.37,
        cd = "Battle Elixir (1 hr)", bestFor = "Warrior, Rogue, Hunter, Druid, Paladin, Shaman",
        ranks = {
            { itemID = 2457,  name = "Elixir of Minor Agility",   short = "Minor Agi",   req = 2,  outgrown = 20, icon = "Interface\\Icons\\INV_Potion_91", effect = "Increases Agility by 4 for 1 hour." },
            { itemID = 3390,  name = "Elixir of Lesser Agility",  short = "Lesser Agi",  req = 18, outgrown = 30, icon = "Interface\\Icons\\INV_Potion_92", effect = "Increases Agility by 8 for 1 hour." },
            { itemID = 8949,  name = "Elixir of Agility",         short = "Agility",     req = 27, outgrown = 40, icon = "Interface\\Icons\\INV_Potion_93", effect = "Increases Agility by 15 for 1 hour." },
            { itemID = 9187,  name = "Elixir of Greater Agility", short = "Greater Agi", req = 38, outgrown = 50, icon = "Interface\\Icons\\INV_Potion_94", effect = "Increases Agility by 25 for 1 hour." },
            { itemID = 13452, name = "Elixir of the Mongoose",    short = "Mongoose",    req = 46, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_32", effect = "Increases Agility by 25 and crit chance by 2% for 1 hour." },
        },
    },
    {
        id = "elix_str", short = "Str", name = "Strength Elixirs",
        colorHex = "ef4444", r = 0.94, g = 0.27, b = 0.27,
        cd = "Battle Elixir (1 hr)", bestFor = "Warrior, Paladin, Rogue, Druid, Shaman",
        ranks = {
            { itemID = 2454, name = "Elixir of Lion's Strength", short = "Lion's Str", req = 1,  outgrown = 22, icon = "Interface\\Icons\\INV_Potion_56", effect = "Increases Strength by 4 for 1 hour." },
            { itemID = 3391, name = "Elixir of Ogre's Strength", short = "Ogre's Str", req = 20, outgrown = 40, icon = "Interface\\Icons\\INV_Potion_57", effect = "Increases Strength by 8 for 1 hour." },
            { itemID = 9206, name = "Elixir of Giants",          short = "Giants",     req = 38, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_61", effect = "Increases Strength by 25 for 1 hour." },
        },
    },
    {
        id = "elix_fort", short = "Fort", name = "Fortitude Elixirs",
        colorHex = "f59e0b", r = 0.96, g = 0.62, b = 0.04,
        cd = "Guardian Elixir (1 hr)", bestFor = "All 9 classes (health buffer)",
        ranks = {
            { itemID = 2458, name = "Elixir of Minor Fortitude", short = "Minor Fort", req = 2,  outgrown = 28, icon = "Interface\\Icons\\INV_Potion_42", effect = "Increases maximum Health by 27 for 1 hour." },
            { itemID = 3825, name = "Elixir of Fortitude",       short = "Fortitude",  req = 25, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_43", effect = "Increases maximum Health by 120 for 1 hour." },
        },
    },
    {
        id = "elix_def", short = "Armor", name = "Defense Elixirs",
        colorHex = "94a3b8", r = 0.58, g = 0.64, b = 0.72,
        cd = "Guardian Elixir (1 hr)", bestFor = "Warrior, Paladin, Druid, Shaman, Rogue",
        ranks = {
            { itemID = 5997,  name = "Elixir of Minor Defense",    short = "Minor Def",    req = 1,  outgrown = 16, icon = "Interface\\Icons\\INV_Potion_63", effect = "Increases Armor by 50 for 1 hour." },
            { itemID = 3389,  name = "Elixir of Defense",          short = "Defense",      req = 16, outgrown = 30, icon = "Interface\\Icons\\INV_Potion_64", effect = "Increases Armor by 150 for 1 hour." },
            { itemID = 8951,  name = "Elixir of Greater Defense",  short = "Greater Def",  req = 29, outgrown = 45, icon = "Interface\\Icons\\INV_Potion_65", effect = "Increases Armor by 250 for 1 hour." },
            { itemID = 13445, name = "Elixir of Superior Defense", short = "Superior Def", req = 43, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_66", effect = "Increases Armor by 450 for 1 hour." },
        },
    },
    {
        id = "elix_troll", short = "Troll", name = "Troll's Blood",
        colorHex = "10b981", r = 0.06, g = 0.73, b = 0.51,
        cd = "Guardian Elixir (1 hr)", bestFor = "Warrior, Paladin, Rogue, Druid, Hunter, Shaman",
        ranks = {
            { itemID = 3382,  name = "Weak Troll's Blood Potion",   short = "Weak Troll",   req = 1,  outgrown = 18, icon = "Interface\\Icons\\INV_Potion_77", effect = "Restores 2 health every 5 sec for 1 hour." },
            { itemID = 3388,  name = "Strong Troll's Blood Potion", short = "Strong Troll", req = 15, outgrown = 30, icon = "Interface\\Icons\\INV_Potion_78", effect = "Restores 6 health every 5 sec for 1 hour." },
            { itemID = 3826,  name = "Mighty Troll's Blood Potion", short = "Mighty Troll", req = 26, outgrown = 48, icon = "Interface\\Icons\\INV_Potion_79", effect = "Restores 12 health every 5 sec for 1 hour." },
            { itemID = 20004, name = "Major Troll's Blood Potion",  short = "Major Troll",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_80", effect = "Restores 20 health every 5 sec for 1 hour." },
        },
    },
    {
        id = "elix_int", short = "Int", name = "Intellect Elixirs",
        colorHex = "3b82f6", r = 0.23, g = 0.51, b = 0.96,
        cd = "Guardian Elixir (1 hr)", bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 3383,  name = "Elixir of Wisdom",            short = "Wisdom",      req = 10, outgrown = 25, icon = "Interface\\Icons\\INV_Potion_06", effect = "Increases Intellect by 6 for 1 hour." },
            { itemID = 9179,  name = "Elixir of Greater Intellect", short = "Greater Int", req = 37, outgrown = 50, icon = "Interface\\Icons\\INV_Potion_10", effect = "Increases Intellect by 25 for 1 hour." },
            { itemID = 13447, name = "Elixir of the Sages",         short = "Sages",       req = 44, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_29", effect = "Increases Intellect and Spirit by 18 for 1 hour." },
        },
    },
    {
        id = "elix_arcane", short = "Spell", name = "Arcane Elixirs",
        colorHex = "a855f7", r = 0.66, g = 0.33, b = 0.97,
        cd = "Battle Elixir (30 min)", bestFor = "Mage, Warlock, Priest, Druid, Shaman",
        ranks = {
            { itemID = 9155,  name = "Arcane Elixir",         short = "Arcane",         req = 37, outgrown = 50, icon = "Interface\\Icons\\INV_Potion_30", effect = "Increases spell damage by up to 20 for 30 min." },
            { itemID = 13454, name = "Greater Arcane Elixir", short = "Greater Arcane", req = 47, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_25", effect = "Increases spell damage by up to 35 for 1 hour." },
        },
    },
    {
        id = "elix_mp5", short = "MP5", name = "Mageblood Potion",
        colorHex = "06b6d4", r = 0.02, g = 0.71, b = 0.83,
        cd = "Guardian Elixir (1 hr)", bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 20007, name = "Mageblood Potion", short = "Mageblood", req = 40, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_45", effect = "Restores 12 mana every 5 sec for 1 hour." },
        },
    },
}

local FLASK_FAMILIES = {
    {
        id = "flask_titans", short = "Titans", name = "Flask of the Titans",
        colorHex = "ef4444", r = 0.94, g = 0.27, b = 0.27,
        cd = "Flask (2 hr, persists through death)", bestFor = "Warrior, Paladin, Druid, Rogue, Hunter, Shaman",
        ranks = {
            { itemID = 13510, name = "Flask of the Titans", short = "Titans", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_62", effect = "Increases maximum Health by 1200 for 2 hours." },
        },
    },
    {
        id = "flask_power", short = "Power", name = "Flask of Supreme Power",
        colorHex = "a855f7", r = 0.66, g = 0.33, b = 0.97,
        cd = "Flask (2 hr, persists through death)", bestFor = "Mage, Warlock, Priest, Druid, Shaman",
        ranks = {
            { itemID = 13512, name = "Flask of Supreme Power", short = "Supreme Power", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_41", effect = "Increases spell damage by up to 150 for 2 hours." },
        },
    },
    {
        id = "flask_wisdom", short = "Wisdom", name = "Flask of Distilled Wisdom",
        colorHex = "3b82f6", r = 0.23, g = 0.51, b = 0.96,
        cd = "Flask (2 hr, persists through death)", bestFor = "Priest, Paladin, Druid, Shaman, Mage",
        ranks = {
            { itemID = 13511, name = "Flask of Distilled Wisdom", short = "Distilled Wisdom", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_97", effect = "Increases maximum Mana by 2000 for 2 hours." },
        },
    },
    {
        id = "flask_petri", short = "Petri", name = "Flask of Petrification",
        colorHex = "94a3b8", r = 0.58, g = 0.64, b = 0.72,
        cd = "Emergency Wipe Flask (1 min)", bestFor = "All 9 classes (wipe recovery)",
        ranks = {
            { itemID = 13506, name = "Flask of Petrification", short = "Petrification", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_26", effect = "Turns you to stone, immune to all damage and spells for 1 min." },
        },
    },
    {
        id = "flask_chrom", short = "Resist", name = "Flask of Chromatic Resistance",
        colorHex = "f59e0b", r = 0.96, g = 0.62, b = 0.04,
        cd = "Flask (2 hr, persists through death)", bestFor = "Warrior, Paladin, Druid (resistance tanking)",
        ranks = {
            { itemID = 13513, name = "Flask of Chromatic Resistance", short = "Chromatic Res", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_48", effect = "Increases resistance to all schools of magic by 25 for 2 hours." },
        },
    },
}

local SCROLL_FAMILIES = {
    {
        id = "scroll_agi", short = "Agi", name = "Agility Scrolls",
        colorHex = "22c55e", r = 0.13, g = 0.77, b = 0.37,
        cd = "Stat Scroll (30 min)", bestFor = "Rogue, Hunter, Warrior, Druid, Paladin, Shaman",
        ranks = {
            { itemID = 3012,  name = "Scroll of Agility",    short = "Agi I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Agility by 5 for 30 min." },
            { itemID = 1477,  name = "Scroll of Agility II", short = "Agi II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Agility by 9 for 30 min." },
            { itemID = 4425,  name = "Scroll of Agility III", short = "Agi III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Agility by 13 for 30 min." },
            { itemID = 10309, name = "Scroll of Agility IV", short = "Agi IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Agility by 17 for 30 min." },
        },
    },
    {
        id = "scroll_str", short = "Str", name = "Strength Scrolls",
        colorHex = "ef4444", r = 0.94, g = 0.27, b = 0.27,
        cd = "Stat Scroll (30 min)", bestFor = "Warrior, Paladin, Rogue, Druid, Shaman",
        ranks = {
            { itemID = 954,   name = "Scroll of Strength",     short = "Str I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Strength by 5 for 30 min." },
            { itemID = 2289,  name = "Scroll of Strength II",  short = "Str II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Strength by 9 for 30 min." },
            { itemID = 4426,  name = "Scroll of Strength III", short = "Str III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Strength by 13 for 30 min." },
            { itemID = 10310, name = "Scroll of Strength IV",  short = "Str IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_02", effect = "Increases Strength by 17 for 30 min." },
        },
    },
    {
        id = "scroll_stam", short = "Stam", name = "Stamina Scrolls",
        colorHex = "f59e0b", r = 0.96, g = 0.62, b = 0.04,
        cd = "Stat Scroll (30 min)", bestFor = "All 9 classes",
        ranks = {
            { itemID = 1180,  name = "Scroll of Stamina",     short = "Stam I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Stamina by 4 for 30 min." },
            { itemID = 1711,  name = "Scroll of Stamina II",  short = "Stam II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Stamina by 8 for 30 min." },
            { itemID = 4422,  name = "Scroll of Stamina III", short = "Stam III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Stamina by 12 for 30 min." },
            { itemID = 10307, name = "Scroll of Stamina IV",  short = "Stam IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Stamina by 16 for 30 min." },
        },
    },
    {
        id = "scroll_int", short = "Int", name = "Intellect Scrolls",
        colorHex = "3b82f6", r = 0.23, g = 0.51, b = 0.96,
        cd = "Stat Scroll (30 min)", bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 955,   name = "Scroll of Intellect",     short = "Int I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Intellect by 4 for 30 min." },
            { itemID = 2290,  name = "Scroll of Intellect II",  short = "Int II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Intellect by 8 for 30 min." },
            { itemID = 4419,  name = "Scroll of Intellect III", short = "Int III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Intellect by 12 for 30 min." },
            { itemID = 10308, name = "Scroll of Intellect IV",  short = "Int IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Intellect by 16 for 30 min." },
        },
    },
    {
        id = "scroll_spi", short = "Spirit", name = "Spirit Scrolls",
        colorHex = "a855f7", r = 0.66, g = 0.33, b = 0.97,
        cd = "Stat Scroll (30 min)", bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 1181,  name = "Scroll of Spirit",     short = "Spi I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Spirit by 3 for 30 min." },
            { itemID = 1712,  name = "Scroll of Spirit II",  short = "Spi II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Spirit by 7 for 30 min." },
            { itemID = 4424,  name = "Scroll of Spirit III", short = "Spi III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Spirit by 11 for 30 min." },
            { itemID = 10306, name = "Scroll of Spirit IV",  short = "Spi IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_01", effect = "Increases Spirit by 15 for 30 min." },
        },
    },
    {
        id = "scroll_prot", short = "Armor", name = "Protection Scrolls",
        colorHex = "94a3b8", r = 0.58, g = 0.64, b = 0.72,
        cd = "Stat Scroll (30 min)", bestFor = "Warrior, Paladin, Druid, Shaman, Rogue",
        ranks = {
            { itemID = 3013,  name = "Scroll of Protection",     short = "Prot I",   req = 1,  outgrown = 20, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Armor by 60 for 30 min." },
            { itemID = 1478,  name = "Scroll of Protection II",  short = "Prot II",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Armor by 120 for 30 min." },
            { itemID = 4421,  name = "Scroll of Protection III", short = "Prot III", req = 30, outgrown = 50, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Armor by 180 for 30 min." },
            { itemID = 10305, name = "Scroll of Protection IV",  short = "Prot IV",  req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Scroll_07", effect = "Increases Armor by 240 for 30 min." },
        },
    },
}

local FOOD_FAMILIES = {
    {
        id = "food_stam", short = "Stam", name = "Stamina Buff Food",
        colorHex = "f59e0b", r = 0.96, g = 0.62, b = 0.04,
        cd = "Well Fed (15 min)", bestFor = "All 9 classes (buff food only)",
        ranks = {
            { itemID = 6888,  name = "Herb Baked Egg",                  short = "Baked Egg",      req = 1,  outgrown = 15, icon = "Interface\\Icons\\INV_Egg_03",       effect = "Well Fed: +2 Stamina and Spirit for 15 min." },
            { itemID = 2687,  name = "Dry Pork Ribs",                   short = "Pork Ribs",      req = 5,  outgrown = 22, icon = "Interface\\Icons\\INV_Misc_Food_16", effect = "Well Fed: +4 Stamina and Spirit for 15 min." },
            { itemID = 724,   name = "Goretusk Liver Pie",              short = "Liver Pie",      req = 5,  outgrown = 22, icon = "Interface\\Icons\\INV_Misc_Food_10", effect = "Well Fed: +4 Stamina and Spirit for 15 min." },
            { itemID = 1082,  name = "Redridge Goulash",                short = "Goulash",        req = 10, outgrown = 30, icon = "Interface\\Icons\\INV_Misc_Bowl_01", effect = "Well Fed: +6 Stamina and Spirit for 15 min." },
            { itemID = 3726,  name = "Big Bear Steak",                  short = "Bear Steak",     req = 15, outgrown = 32, icon = "Interface\\Icons\\INV_Misc_Food_14", effect = "Well Fed: +6 Stamina and Spirit for 15 min." },
            { itemID = 12209, name = "Lean Wolf Steak",                 short = "Wolf Steak",     req = 25, outgrown = 42, icon = "Interface\\Icons\\INV_Misc_Food_47", effect = "Well Fed: +8 Stamina and Spirit for 15 min." },
            { itemID = 3727,  name = "Hot Lion Chops",                  short = "Lion Chops",     req = 25, outgrown = 42, icon = "Interface\\Icons\\INV_Misc_Food_18", effect = "Well Fed: +8 Stamina and Spirit for 15 min." },
            { itemID = 12210, name = "Roast Raptor",                    short = "Roast Raptor",   req = 30, outgrown = 45, icon = "Interface\\Icons\\INV_Misc_Food_65", effect = "Well Fed: +10 Stamina and Spirit for 15 min." },
            { itemID = 3729,  name = "Soothing Turtle Bisque",          short = "Turtle Bisque",  req = 30, outgrown = 45, icon = "Interface\\Icons\\INV_Misc_Bowl_01", effect = "Well Fed: +10 Stamina and Spirit for 15 min." },
            { itemID = 17222, name = "Spider Sausage",                  short = "Spider Sausage", req = 35, outgrown = 56, icon = "Interface\\Icons\\INV_Misc_Food_53", effect = "Well Fed: +12 Stamina and Spirit for 15 min." },
            { itemID = 12218, name = "Monster Omelet",                  short = "Monster Omelet", req = 40, outgrown = 56, icon = "Interface\\Icons\\INV_Misc_Food_06", effect = "Well Fed: +12 Stamina and Spirit for 15 min." },
            { itemID = 18045, name = "Tender Wolf Steak",               short = "Tender Wolf",    req = 40, outgrown = 56, icon = "Interface\\Icons\\INV_Misc_Food_47", effect = "Well Fed: +12 Stamina and Spirit for 15 min." },
            { itemID = 21023, name = "Dirge's Kickin' Chimaerok Chops", short = "Chimaerok",      req = 55, outgrown = 99, icon = "Interface\\Icons\\INV_Misc_Food_65", effect = "Well Fed: +25 Stamina for 15 min." },
        },
    },
    {
        id = "food_str", short = "Str", name = "Strength Buff Food",
        colorHex = "ef4444", r = 0.94, g = 0.27, b = 0.27,
        cd = "Well Fed (10-15 min)", bestFor = "Warrior, Paladin, Rogue, Druid, Shaman",
        ranks = {
            { itemID = 3220,  name = "Blood Sausage",           short = "Blood Sausage",    req = 5,  outgrown = 45, icon = "Interface\\Icons\\INV_Misc_Food_53", effect = "Well Fed: +3 Strength and +5% kill XP for 15 min." },
            { itemID = 13810, name = "Blessed Sunfruit",        short = "Sunfruit",         req = 45, outgrown = 56, icon = "Interface\\Icons\\INV_Misc_Food_41", effect = "Well Fed: +10 Strength for 10 min." },
            { itemID = 20452, name = "Smoked Desert Dumplings", short = "Desert Dumplings", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Misc_Food_64", effect = "Well Fed: +20 Strength for 15 min." },
        },
    },
    {
        id = "food_agi", short = "Agi", name = "Agility Buff Food",
        colorHex = "22c55e", r = 0.13, g = 0.77, b = 0.37,
        cd = "Well Fed (10-15 min)", bestFor = "Rogue, Hunter, Warrior, Druid, Paladin, Shaman",
        ranks = {
            { itemID = 2680,  name = "Spiced Wolf Meat", short = "Wolf Meat",     req = 1,  outgrown = 35, icon = "Interface\\Icons\\INV_Misc_Food_65", effect = "Well Fed: +1 Agility and +5% kill XP for 15 min." },
            { itemID = 13928, name = "Grilled Squid",    short = "Grilled Squid", req = 35, outgrown = 99, icon = "Interface\\Icons\\INV_Misc_Fish_13", effect = "Well Fed: +10 Agility for 10 min." },
        },
    },
    {
        id = "food_mp5", short = "MP5", name = "Mana Regen Buff Food",
        colorHex = "06b6d4", r = 0.02, g = 0.71, b = 0.83,
        cd = "Well Fed (10-15 min)", bestFor = "Mana classes (0 on Warrior & Rogue)",
        ranks = {
            { itemID = 21072, name = "Smoked Sagefish",  short = "Smoked Sagefish",  req = 10, outgrown = 32, icon = "Interface\\Icons\\INV_Misc_Fish_20", effect = "Well Fed: Restores 3 mana per 5 sec for 15 min." },
            { itemID = 21217, name = "Sagefish Delight", short = "Sagefish Delight", req = 30, outgrown = 45, icon = "Interface\\Icons\\INV_Misc_Fish_21", effect = "Well Fed: Restores 6 mana per 5 sec for 15 min." },
            { itemID = 13931, name = "Nightfin Soup",    short = "Nightfin Soup",    req = 35, outgrown = 99, icon = "Interface\\Icons\\INV_Drink_17",     effect = "Well Fed: Restores 8 mana per 5 sec for 10 min." },
        },
    },
    {
        id = "food_int", short = "Int", name = "Intellect Buff Food",
        colorHex = "3b82f6", r = 0.23, g = 0.51, b = 0.96,
        cd = "Well Fed (10 min)", bestFor = "Mage, Warlock, Priest, Druid, Shaman, Paladin",
        ranks = {
            { itemID = 18254, name = "Runn Tum Tuber Surprise", short = "Runn Tum Tuber", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Misc_Food_63", effect = "Well Fed: +10 Intellect for 10 min." },
        },
    },
    {
        id = "food_spi", short = "Spirit", name = "Spirit Buff Food",
        colorHex = "a855f7", r = 0.66, g = 0.33, b = 0.97,
        cd = "Well Fed (10 min)", bestFor = "Priest, Druid, Mage, Shaman, Paladin",
        ranks = {
            { itemID = 13813, name = "Blessed Sunfruit Juice", short = "Sunfruit Juice", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Drink_16", effect = "Well Fed: +10 Spirit for 10 min." },
        },
    },
}

local IMBUE_FAMILIES = {
    {
        id = "imbue_sharp", short = "Sharp", name = "Sharpening Stones",
        colorHex = "94a3b8", r = 0.58, g = 0.64, b = 0.72,
        cd = "Weapon Imbue (30 min, sharp)", bestFor = "Warrior, Rogue, Paladin, Hunter, Shaman",
        ranks = {
            { itemID = 2862,  name = "Rough Sharpening Stone",     short = "Rough Sharp",     req = 1,  outgrown = 15, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_01", effect = "Increases sharp weapon damage by 2 for 30 min." },
            { itemID = 2863,  name = "Coarse Sharpening Stone",    short = "Coarse Sharp",    req = 5,  outgrown = 25, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_02", effect = "Increases sharp weapon damage by 3 for 30 min." },
            { itemID = 2871,  name = "Heavy Sharpening Stone",     short = "Heavy Sharp",     req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_03", effect = "Increases sharp weapon damage by 4 for 30 min." },
            { itemID = 7964,  name = "Solid Sharpening Stone",     short = "Solid Sharp",     req = 25, outgrown = 45, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_04", effect = "Increases sharp weapon damage by 6 for 30 min." },
            { itemID = 12404, name = "Dense Sharpening Stone",     short = "Dense Sharp",     req = 35, outgrown = 55, icon = "Interface\\Icons\\INV_Stone_SharpeningStone_05", effect = "Increases sharp weapon damage by 8 for 30 min." },
            { itemID = 18262, name = "Elemental Sharpening Stone", short = "Elemental Sharp", req = 50, outgrown = 99, icon = "Interface\\Icons\\INV_Stone_02",                 effect = "Increases critical strike chance by 2% for 30 min." },
        },
    },
    {
        id = "imbue_weight", short = "Weight", name = "Weightstones",
        colorHex = "f97316", r = 0.98, g = 0.45, b = 0.09,
        cd = "Weapon Imbue (30 min, blunt)", bestFor = "Paladin, Warrior, Druid, Shaman, Rogue",
        ranks = {
            { itemID = 3239,  name = "Rough Weightstone",  short = "Rough Weight",  req = 1,  outgrown = 15, icon = "Interface\\Icons\\INV_Stone_WeightStone_01", effect = "Increases blunt weapon damage by 2 for 30 min." },
            { itemID = 3240,  name = "Coarse Weightstone", short = "Coarse Weight", req = 5,  outgrown = 25, icon = "Interface\\Icons\\INV_Stone_WeightStone_02", effect = "Increases blunt weapon damage by 3 for 30 min." },
            { itemID = 3241,  name = "Heavy Weightstone",  short = "Heavy Weight",  req = 15, outgrown = 35, icon = "Interface\\Icons\\INV_Stone_WeightStone_03", effect = "Increases blunt weapon damage by 4 for 30 min." },
            { itemID = 7965,  name = "Solid Weightstone",  short = "Solid Weight",  req = 25, outgrown = 45, icon = "Interface\\Icons\\INV_Stone_WeightStone_04", effect = "Increases blunt weapon damage by 6 for 30 min." },
            { itemID = 12643, name = "Dense Weightstone",  short = "Dense Weight",  req = 35, outgrown = 99, icon = "Interface\\Icons\\INV_Stone_WeightStone_05", effect = "Increases blunt weapon damage by 8 for 30 min." },
        },
    },
    {
        id = "imbue_wizo", short = "WizOil", name = "Wizard Oils",
        colorHex = "a855f7", r = 0.66, g = 0.33, b = 0.97,
        cd = "Weapon Imbue (30 min, spell)", bestFor = "Mage, Warlock, Priest, Druid, Shaman",
        ranks = {
            { itemID = 20744, name = "Minor Wizard Oil",     short = "Minor WizOil",     req = 5,  outgrown = 25, icon = "Interface\\Icons\\INV_Potion_105", effect = "Increases spell damage by up to 8 for 30 min." },
            { itemID = 20746, name = "Lesser Wizard Oil",    short = "Lesser WizOil",    req = 30, outgrown = 45, icon = "Interface\\Icons\\INV_Potion_103", effect = "Increases spell damage by up to 16 for 30 min." },
            { itemID = 20750, name = "Wizard Oil",           short = "Wizard Oil",       req = 40, outgrown = 55, icon = "Interface\\Icons\\INV_Potion_104", effect = "Increases spell damage by up to 24 for 30 min." },
            { itemID = 20749, name = "Brilliant Wizard Oil", short = "Brilliant WizOil", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_105", effect = "Increases spell damage by up to 36 and spell crit by 1% for 30 min." },
        },
    },
    {
        id = "imbue_mano", short = "ManaOil", name = "Mana Oils",
        colorHex = "06b6d4", r = 0.02, g = 0.71, b = 0.83,
        cd = "Weapon Imbue (30 min, MP5)", bestFor = "Priest, Paladin, Druid, Shaman, Mage, Warlock",
        ranks = {
            { itemID = 20745, name = "Minor Mana Oil",     short = "Minor ManaOil",     req = 20, outgrown = 40, icon = "Interface\\Icons\\INV_Potion_98",  effect = "Restores 4 mana every 5 sec for 30 min." },
            { itemID = 20747, name = "Lesser Mana Oil",    short = "Lesser ManaOil",    req = 35, outgrown = 50, icon = "Interface\\Icons\\INV_Potion_99",  effect = "Restores 8 mana every 5 sec for 30 min." },
            { itemID = 20748, name = "Brilliant Mana Oil", short = "Brilliant ManaOil", req = 45, outgrown = 99, icon = "Interface\\Icons\\INV_Potion_100", effect = "Restores 12 mana every 5 sec and +25 healing for 30 min." },
        },
    },
}

local POTION_CLASS_OPTIMAL = {
    PALADIN = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    ROGUE   = { healing = 10, mana = 0,  rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    MAGE    = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    WARLOCK = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    DRUID   = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    WARRIOR = { healing = 10, mana = 0,  rage = 10, swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    HUNTER  = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    PRIEST  = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
    SHAMAN  = { healing = 10, mana = 10, rage = 0,  swift = 10, fap = 10, lip = 10, rest = 10, invis = 10 },
}

local EXTRA_CLASS_OPTIMAL = {
    PALADIN = {
        elix_agi = 5, elix_str = 5, elix_fort = 5, elix_def = 5, elix_troll = 5, elix_int = 5, elix_arcane = 0, elix_mp5 = 5,
        flask_titans = 2, flask_power = 0, flask_wisdom = 2, flask_petri = 2, flask_chrom = 2,
        scroll_agi = 10, scroll_str = 10, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 10,
        food_stam = 10, food_str = 10, food_agi = 10, food_mp5 = 10, food_int = 10, food_spi = 10,
        imbue_sharp = 5, imbue_weight = 5, imbue_wizo = 0, imbue_mano = 5,
    },
    ROGUE = {
        elix_agi = 5, elix_str = 5, elix_fort = 5, elix_def = 5, elix_troll = 5, elix_int = 0, elix_arcane = 0, elix_mp5 = 0,
        flask_titans = 2, flask_power = 0, flask_wisdom = 0, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 10, scroll_str = 10, scroll_stam = 10, scroll_int = 0, scroll_spi = 0, scroll_prot = 10,
        food_stam = 10, food_str = 10, food_agi = 10, food_mp5 = 0, food_int = 0, food_spi = 0,
        imbue_sharp = 5, imbue_weight = 5, imbue_wizo = 0, imbue_mano = 0,
    },
    MAGE = {
        elix_agi = 0, elix_str = 0, elix_fort = 5, elix_def = 0, elix_troll = 0, elix_int = 5, elix_arcane = 5, elix_mp5 = 5,
        flask_titans = 0, flask_power = 2, flask_wisdom = 2, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 0, scroll_str = 0, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 0,
        food_stam = 10, food_str = 0, food_agi = 0, food_mp5 = 10, food_int = 10, food_spi = 10,
        imbue_sharp = 0, imbue_weight = 0, imbue_wizo = 5, imbue_mano = 5,
    },
    WARLOCK = {
        elix_agi = 0, elix_str = 0, elix_fort = 5, elix_def = 0, elix_troll = 0, elix_int = 5, elix_arcane = 5, elix_mp5 = 5,
        flask_titans = 0, flask_power = 2, flask_wisdom = 0, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 0, scroll_str = 0, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 0,
        food_stam = 10, food_str = 0, food_agi = 0, food_mp5 = 10, food_int = 10, food_spi = 0,
        imbue_sharp = 0, imbue_weight = 0, imbue_wizo = 5, imbue_mano = 5,
    },
    DRUID = {
        elix_agi = 5, elix_str = 5, elix_fort = 5, elix_def = 5, elix_troll = 5, elix_int = 5, elix_arcane = 5, elix_mp5 = 5,
        flask_titans = 2, flask_power = 2, flask_wisdom = 2, flask_petri = 2, flask_chrom = 2,
        scroll_agi = 10, scroll_str = 10, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 10,
        food_stam = 10, food_str = 10, food_agi = 10, food_mp5 = 10, food_int = 10, food_spi = 10,
        imbue_sharp = 0, imbue_weight = 5, imbue_wizo = 5, imbue_mano = 5,
    },
    WARRIOR = {
        elix_agi = 5, elix_str = 5, elix_fort = 5, elix_def = 5, elix_troll = 5, elix_int = 0, elix_arcane = 0, elix_mp5 = 0,
        flask_titans = 2, flask_power = 0, flask_wisdom = 0, flask_petri = 2, flask_chrom = 2,
        scroll_agi = 10, scroll_str = 10, scroll_stam = 10, scroll_int = 0, scroll_spi = 0, scroll_prot = 10,
        food_stam = 10, food_str = 10, food_agi = 10, food_mp5 = 0, food_int = 0, food_spi = 0,
        imbue_sharp = 5, imbue_weight = 5, imbue_wizo = 0, imbue_mano = 0,
    },
    HUNTER = {
        elix_agi = 5, elix_str = 0, elix_fort = 5, elix_def = 0, elix_troll = 5, elix_int = 5, elix_arcane = 0, elix_mp5 = 5,
        flask_titans = 2, flask_power = 0, flask_wisdom = 0, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 10, scroll_str = 0, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 0,
        food_stam = 10, food_str = 0, food_agi = 10, food_mp5 = 10, food_int = 0, food_spi = 0,
        imbue_sharp = 5, imbue_weight = 0, imbue_wizo = 0, imbue_mano = 0,
    },
    PRIEST = {
        elix_agi = 0, elix_str = 0, elix_fort = 5, elix_def = 0, elix_troll = 0, elix_int = 5, elix_arcane = 5, elix_mp5 = 5,
        flask_titans = 0, flask_power = 2, flask_wisdom = 2, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 0, scroll_str = 0, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 0,
        food_stam = 10, food_str = 0, food_agi = 0, food_mp5 = 10, food_int = 10, food_spi = 10,
        imbue_sharp = 0, imbue_weight = 0, imbue_wizo = 5, imbue_mano = 5,
    },
    SHAMAN = {
        elix_agi = 5, elix_str = 5, elix_fort = 5, elix_def = 5, elix_troll = 5, elix_int = 5, elix_arcane = 5, elix_mp5 = 5,
        flask_titans = 2, flask_power = 2, flask_wisdom = 2, flask_petri = 2, flask_chrom = 0,
        scroll_agi = 10, scroll_str = 10, scroll_stam = 10, scroll_int = 10, scroll_spi = 10, scroll_prot = 10,
        food_stam = 10, food_str = 10, food_agi = 10, food_mp5 = 10, food_int = 10, food_spi = 10,
        imbue_sharp = 5, imbue_weight = 5, imbue_wizo = 5, imbue_mano = 5,
    },
}

local CONSUMABLE_CATEGORIES = {
    { id = "potions", label = "Potions",       defaultQty = 10, families = POTION_FAMILIES },
    { id = "elixirs", label = "Elixirs",       defaultQty = 5,  families = ELIXIR_FAMILIES },
    { id = "flasks",  label = "Flasks",        defaultQty = 2,  families = FLASK_FAMILIES },
    { id = "scrolls", label = "Scrolls",       defaultQty = 10, families = SCROLL_FAMILIES },
    { id = "food",    label = "Buff Food",     defaultQty = 10, families = FOOD_FAMILIES },
    { id = "imbues",  label = "Weapon Imbues", defaultQty = 5,  families = IMBUE_FAMILIES },
}

local POTION_BY_ITEM_ID = {}
local POTION_FAMILY_BY_ID = {}
local CONSUMABLE_CATEGORY_BY_ID = {}
local CONSUMABLE_BY_ITEM_ID = {}
local CONSUMABLE_FAMILY_BY_ID = {}
local ALL_CONSUMABLE_FAMILIES = {}

for _, fam in ipairs(POTION_FAMILIES) do
    POTION_FAMILY_BY_ID[fam.id] = fam
    for rIdx, rank in ipairs(fam.ranks) do
        POTION_BY_ITEM_ID[rank.itemID] = {
            family = fam,
            rank = rank,
            rankIndex = rIdx,
        }
    end
end

for _, cat in ipairs(CONSUMABLE_CATEGORIES) do
    CONSUMABLE_CATEGORY_BY_ID[cat.id] = cat
    for _, fam in ipairs(cat.families) do
        fam.categoryId = cat.id
        CONSUMABLE_FAMILY_BY_ID[fam.id] = fam
        table.insert(ALL_CONSUMABLE_FAMILIES, fam)
        for rIdx, rank in ipairs(fam.ranks) do
            CONSUMABLE_BY_ITEM_ID[rank.itemID] = {
                category = cat,
                family = fam,
                rank = rank,
                rankIndex = rIdx,
            }
        end
    end
end

ForeverAlts.POTION_FAMILIES = POTION_FAMILIES
ForeverAlts.POTION_CLASS_OPTIMAL = POTION_CLASS_OPTIMAL
ForeverAlts.POTION_BY_ITEM_ID = POTION_BY_ITEM_ID
ForeverAlts.POTION_FAMILY_BY_ID = POTION_FAMILY_BY_ID
ForeverAlts.CONSUMABLE_CATEGORIES = CONSUMABLE_CATEGORIES
ForeverAlts.CONSUMABLE_CATEGORY_BY_ID = CONSUMABLE_CATEGORY_BY_ID
ForeverAlts.CONSUMABLE_BY_ITEM_ID = CONSUMABLE_BY_ITEM_ID
ForeverAlts.CONSUMABLE_FAMILY_BY_ID = CONSUMABLE_FAMILY_BY_ID
ForeverAlts.ALL_CONSUMABLE_FAMILIES = ALL_CONSUMABLE_FAMILIES

local MAX_POTION_TARGET = 60
local MAX_POTION_LOG = 25
local MAIL_EXPIRY_SECS = 30 * 86400
local DEFAULT_RESTOCK_PCT = 0.5
local DEFAULT_RESTOCK_MIN_DEFICIT = 3

local KIT_PRESET_ORDER = { "light", "standard", "heavy" }
local KIT_PRESET_SCALE = { light = 0.5, standard = 1.0, heavy = 1.5 }
local KIT_PRESET_LABELS = { light = "Light", standard = "Standard", heavy = "Heavy" }
ForeverAlts.KIT_PRESET_ORDER = KIT_PRESET_ORDER
ForeverAlts.KIT_PRESET_LABELS = KIT_PRESET_LABELS

local TIER_PRIORITY = { CORE = 1, RESERVE = 2, UNASSIGNED = 3, BANK = 4 }

local function NormName(s)
    return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)") or ""
end

local function GetCharKey(char)
    if not char then return nil end
    return char.key or char.fullName or char.name
end

local function GetActiveRankForAlt(fam, level)
    local lvl = tonumber(level) or 1
    local bestRank, bestIdx = nil, nil
    for idx, rank in ipairs(fam.ranks) do
        if lvl >= rank.req then
            bestRank = rank
            bestIdx = idx
        end
    end
    return bestRank, bestIdx
end

local function IsAltEligibleForRank(level, fam, rank)
    local lvl = tonumber(level) or 1
    if lvl < rank.req then return false end
    if #fam.ranks > 1 and lvl >= rank.outgrown then return false end
    return true
end

local function SumUsableStockInternal(self, char, fam, includeSent, nowTs)
    if not char or not fam then return 0 end
    local total = 0
    for _, rank in ipairs(fam.ranks) do
        if IsAltEligibleForRank(char.level, fam, rank) then
            total = total + self:GetCharPotionBagCount(char, rank.itemID)
            if includeSent then
                total = total + self:GetCharPotionSentCount(char, rank.itemID, nowTs)
            end
        end
    end
    return total
end

function ForeverAlts:GetPotionUsableStock(charOrKey, famOrId, includeSent, nowTs)
    local char = type(charOrKey) == "table" and charOrKey or nil
    if not char and type(charOrKey) == "string" and ForeverAltsDB and ForeverAltsDB.characters then
        char = ForeverAltsDB.characters[charOrKey]
    end
    local fam = type(famOrId) == "table" and famOrId or CONSUMABLE_FAMILY_BY_ID[famOrId]
    if not char or not fam then return 0 end
    return SumUsableStockInternal(self, char, fam, includeSent == true, nowTs)
end

function ForeverAlts:IsTrackedPotion(itemID)
    local id = tonumber(itemID)
    if not id then return false end
    return POTION_BY_ITEM_ID[id] ~= nil
end

function ForeverAlts:IsTrackedConsumable(itemID)
    local id = tonumber(itemID)
    if not id then return false end
    return CONSUMABLE_BY_ITEM_ID[id] ~= nil
end

function ForeverAlts:GetPotionIcon(itemID, fallbackIcon)
    local id = tonumber(itemID)
    if id then
        if C_Item and C_Item.GetItemIconByID then
            local ok, tex = pcall(C_Item.GetItemIconByID, id)
            if ok and tex and tex ~= "" then return tex end
        end
        if C_Item and C_Item.GetItemInfoInstant then
            local ok, _, _, _, _, icon = pcall(C_Item.GetItemInfoInstant, id)
            if ok and icon and icon ~= "" then return icon end
        end
        local legacyFn = rawget(_G, "GetItemIcon")
        if legacyFn then
            local ok, tex = pcall(legacyFn, id)
            if ok and tex and tex ~= "" then return tex end
        end
    end
    if fallbackIcon and fallbackIcon ~= "" then return fallbackIcon end
    local entry = id and CONSUMABLE_BY_ITEM_ID[id]
    if entry and entry.rank and entry.rank.icon then return entry.rank.icon end
    return "Interface\\Icons\\INV_Potion_54"
end

-- ----------------------------------------------------------------------------
-- Database & Settings Helpers (ForeverAltsDB.potions)
-- ----------------------------------------------------------------------------
function ForeverAlts:EnsurePotionsDB()
    if not ForeverAltsDB then return nil end
    if type(ForeverAltsDB.potions) ~= "table" then
        ForeverAltsDB.potions = {}
    end
    local pdb = ForeverAltsDB.potions
    if pdb.enabled == nil then pdb.enabled = true end
    if type(pdb.targets) ~= "table" then pdb.targets = {} end
    if type(pdb.log) ~= "table" then pdb.log = {} end
    if type(pdb.charCatDisabled) ~= "table" then pdb.charCatDisabled = {} end
    if not KIT_PRESET_SCALE[pdb.kitPreset] then pdb.kitPreset = "standard" end
    if type(pdb.restockPct) ~= "number" or pdb.restockPct < 0 or pdb.restockPct > 1 then
        pdb.restockPct = DEFAULT_RESTOCK_PCT
    end
    if type(pdb.restockMinDeficit) ~= "number" or pdb.restockMinDeficit < 1 then
        pdb.restockMinDeficit = DEFAULT_RESTOCK_MIN_DEFICIT
    end
    return pdb
end

function ForeverAlts:GetKitPreset()
    local pdb = self:EnsurePotionsDB()
    local p = pdb and pdb.kitPreset or "standard"
    if not KIT_PRESET_SCALE[p] then p = "standard" end
    return p, KIT_PRESET_SCALE[p], KIT_PRESET_LABELS[p] or "Standard"
end

function ForeverAlts:SetKitPreset(preset)
    local pdb = self:EnsurePotionsDB()
    if not pdb then return false end
    local key = tostring(preset or ""):lower()
    if not KIT_PRESET_SCALE[key] then return false end
    pdb.kitPreset = key
    self:AddPotionLog("Kit size preset set to " .. (KIT_PRESET_LABELS[key] or key) .. ".")
    if self.RequestRender then self:RequestRender() end
    return true, key
end

function ForeverAlts:CycleKitPreset()
    local cur = self:GetKitPreset()
    local idx = 2
    for i, k in ipairs(KIT_PRESET_ORDER) do
        if k == cur then idx = i; break end
    end
    local nextKey = KIT_PRESET_ORDER[(idx % #KIT_PRESET_ORDER) + 1]
    self:SetKitPreset(nextKey)
    return nextKey, KIT_PRESET_LABELS[nextKey]
end

local function ResolveCharRecord(self, charOrKey)
    if type(charOrKey) == "table" then
        return charOrKey, GetCharKey(charOrKey)
    end
    if type(charOrKey) == "string" and ForeverAltsDB and ForeverAltsDB.characters then
        local exact = ForeverAltsDB.characters[charOrKey]
        if exact then return exact, charOrKey end
        if self.FindCharacter then
            local found = self:FindCharacter(charOrKey)
            if found then return found, GetCharKey(found) end
        end
        local want = NormName(charOrKey)
        for k, c in pairs(ForeverAltsDB.characters) do
            if NormName(k) == want or NormName(c.name) == want or NormName(c.fullName) == want then
                return c, k
            end
        end
    end
    return nil, type(charOrKey) == "string" and charOrKey or nil
end

function ForeverAlts:IsCharCategoryEnabled(charOrKey, catId)
    if not catId or not CONSUMABLE_CATEGORY_BY_ID[catId] then return true end
    local pdb = self:EnsurePotionsDB()
    local _, key = ResolveCharRecord(self, charOrKey)
    if not pdb or not key or type(pdb.charCatDisabled[key]) ~= "table" then return true end
    return pdb.charCatDisabled[key][catId] ~= true
end

function ForeverAlts:SetCharCategoryEnabled(charOrKey, catId, enabled)
    if not catId or not CONSUMABLE_CATEGORY_BY_ID[catId] then return false end
    local pdb = self:EnsurePotionsDB()
    local _, key = ResolveCharRecord(self, charOrKey)
    if not pdb or not key then return false end
    if enabled then
        if type(pdb.charCatDisabled[key]) == "table" then
            pdb.charCatDisabled[key][catId] = nil
            if not next(pdb.charCatDisabled[key]) then
                pdb.charCatDisabled[key] = nil
            end
        end
    else
        pdb.charCatDisabled[key] = pdb.charCatDisabled[key] or {}
        pdb.charCatDisabled[key][catId] = true
    end
    if self.RequestRender then self:RequestRender() end
    return true, (enabled == true)
end

function ForeverAlts:GetRestockTrigger()
    local pdb = self:EnsurePotionsDB()
    local pct = (pdb and type(pdb.restockPct) == "number") and pdb.restockPct or DEFAULT_RESTOCK_PCT
    local minDef = (pdb and type(pdb.restockMinDeficit) == "number") and pdb.restockMinDeficit or DEFAULT_RESTOCK_MIN_DEFICIT
    return pct, minDef
end

function ForeverAlts:SetRestockTrigger(pct, minDeficit)
    local pdb = self:EnsurePotionsDB()
    if not pdb then return false end
    if pct ~= nil then
        local p = tonumber(pct)
        if p then
            if p < 0 then p = 0 elseif p > 1 then p = 1 end
            pdb.restockPct = p
        end
    end
    if minDeficit ~= nil then
        local m = math.floor(tonumber(minDeficit) or DEFAULT_RESTOCK_MIN_DEFICIT)
        if m < 1 then m = 1 elseif m > MAX_POTION_TARGET then m = MAX_POTION_TARGET end
        pdb.restockMinDeficit = m
    end
    if self.RequestRender then self:RequestRender() end
    return true, pdb.restockPct, pdb.restockMinDeficit
end

local function ShouldTriggerRestock(currentStock, target, pct, minDeficit)
    if target <= 0 then return false end
    local deficit = target - currentStock
    if deficit <= 0 then return false end
    if deficit >= minDeficit then return true end
    if (currentStock / target) <= pct then return true end
    return false
end

function ForeverAlts:AddPotionLog(msg)
    local pdb = self:EnsurePotionsDB()
    if not pdb or not msg or msg == "" then return end
    local nowTs = time()
    local timeStr = (date and date("%H:%M", nowTs)) or "00:00"
    table.insert(pdb.log, 1, {
        ts = nowTs,
        timeStr = timeStr,
        text = tostring(msg),
    })
    while #pdb.log > MAX_POTION_LOG do
        table.remove(pdb.log)
    end
end

function ForeverAlts:GetPotionDefaultTarget(char, famId)
    if not char or not famId then return 0 end
    local pdb = self:EnsurePotionsDB()
    local key = GetCharKey(char)
    if char.tier == "BANK" or (pdb and pdb.bankAltKey and key == pdb.bankAltKey) then
        return 0
    end
    local fam = CONSUMABLE_FAMILY_BY_ID[famId]
    if fam and fam.categoryId and not self:IsCharCategoryEnabled(char, fam.categoryId) then
        return 0
    end
    local classToken = tostring(char.classFile or char.class or ""):upper():gsub("%s+", "")
    local base = 0
    local preset = POTION_CLASS_OPTIMAL[classToken]
    if preset and preset[famId] ~= nil then
        base = preset[famId]
    else
        local extra = EXTRA_CLASS_OPTIMAL[classToken]
        if extra and extra[famId] ~= nil then
            base = extra[famId]
        end
    end
    if base <= 0 then return 0 end
    local _, scale = self:GetKitPreset()
    local scaled = math.floor((base * (scale or 1.0)) + 0.5)
    if scaled < 1 then scaled = 1 end
    if scaled > MAX_POTION_TARGET then scaled = MAX_POTION_TARGET end
    return scaled
end

function ForeverAlts:GetPotionTarget(charOrKey, famId)
    if not famId or not CONSUMABLE_FAMILY_BY_ID[famId] then return 0 end
    local char, key = ResolveCharRecord(self, charOrKey)
    local pdb = self:EnsurePotionsDB()
    if pdb and key and type(pdb.targets[key]) == "table" and pdb.targets[key][famId] ~= nil then
        local v = tonumber(pdb.targets[key][famId]) or 0
        if v < 0 then return 0 end
        if v > MAX_POTION_TARGET then return MAX_POTION_TARGET end
        return math.floor(v)
    end
    return self:GetPotionDefaultTarget(char, famId)
end

function ForeverAlts:SetPotionTarget(charOrKey, famId, qty)
    if not famId or not CONSUMABLE_FAMILY_BY_ID[famId] then return false end
    local pdb = self:EnsurePotionsDB()
    local _, key = ResolveCharRecord(self, charOrKey)
    if not pdb or not key then return false end
    local n = math.floor(tonumber(qty) or 0)
    if n < 0 then n = 0 end
    if n > MAX_POTION_TARGET then n = MAX_POTION_TARGET end
    if type(pdb.targets[key]) ~= "table" then
        pdb.targets[key] = {}
    end
    pdb.targets[key][famId] = n
    return true, n
end

function ForeverAlts:OptimizePotionsByClass(chars, categoryId)
    local pdb = self:EnsurePotionsDB()
    if not pdb then return false end
    local cat = categoryId and CONSUMABLE_CATEGORY_BY_ID[categoryId] or nil
    if cat then
        for key, tbl in pairs(pdb.targets) do
            if type(tbl) == "table" then
                for _, fam in ipairs(cat.families) do
                    tbl[fam.id] = nil
                end
                if not next(tbl) then
                    pdb.targets[key] = nil
                end
            end
        end
        self:AddPotionLog("Reset " .. cat.label .. " targets to class defaults.")
    elseif type(chars) == "table" then
        for _, c in ipairs(chars) do
            local key = GetCharKey(c)
            if key then pdb.targets[key] = nil end
        end
        self:AddPotionLog("Reset all consumable targets to class defaults.")
    else
        wipe(pdb.targets)
        self:AddPotionLog("Reset all consumable targets to class defaults.")
    end
    if self.RequestRender then self:RequestRender() end
    return true
end

function ForeverAlts:TogglePotionAutoSend(enable)
    local pdb = self:EnsurePotionsDB()
    if not pdb then return false end
    if enable == nil then
        pdb.enabled = (pdb.enabled == false)
    else
        pdb.enabled = (enable == true)
    end
    local stateStr = pdb.enabled and "|cff00ff66ENABLED|r" or "|cffffb033PAUSED|r"
    self:Print(string.format("|cff57d6e8[Potions]|r Auto-send routing is now %s.", stateStr))
    self:AddPotionLog("Auto-send " .. (pdb.enabled and "enabled." or "paused."))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return pdb.enabled
end

local function IsSameRosterPool(self, a, b)
    if not a or not b then return false end
    local facA = a.faction
    local facB = b.faction
    if facA and facB and facA ~= "" and facB ~= "" and facA ~= facB then
        return false
    end
    if self.GetCharacterRuleset then
        local rsA, sfA = self:GetCharacterRuleset(a)
        local rsB, sfB = self:GetCharacterRuleset(b)
        if sfA or sfB then return false end
        if rsA and rsB and rsA ~= rsB then return false end
    end
    return true
end

local function IsSameCharacter(self, a, b)
    if not a or not b then return false end
    if a == b then return true end
    local ka, kb = GetCharKey(a), GetCharKey(b)
    if ka and kb and ka == kb then return true end
    if NormName(ka) ~= "" and NormName(ka) == NormName(kb) then return true end
    return false
end

function ForeverAlts:GetPotionBankAlt(senderChar)
    local pdb = self:EnsurePotionsDB()
    if not ForeverAltsDB or not ForeverAltsDB.characters then return nil end
    local sender = senderChar or (self.GetCurrentPlayer and self:GetCurrentPlayer()) or nil

    if pdb and pdb.bankAltKey then
        local chosen = ForeverAltsDB.characters[pdb.bankAltKey]
        if chosen and not chosen.ignored and not IsSameCharacter(self, chosen, sender) then
            if not sender or IsSameRosterPool(self, sender, chosen) then
                return chosen
            end
        end
    end

    if self.FindBankMule then
        local mule = self:FindBankMule()
        if mule and not IsSameCharacter(self, mule, sender) then
            if not sender or IsSameRosterPool(self, sender, mule) then
                return mule
            end
        end
    end

    return nil
end

function ForeverAlts:SetPotionBankAlt(charKeyOrNil)
    local pdb = self:EnsurePotionsDB()
    if not pdb then return false end
    if not charKeyOrNil or charKeyOrNil == "" then
        pdb.bankAltKey = nil
        self:AddPotionLog("Bank Alt set to automatic detection.")
        return true, nil
    end
    local char, key = ResolveCharRecord(self, charKeyOrNil)
    if not char or not key then return false end
    pdb.bankAltKey = key
    self:AddPotionLog("Bank Alt for outgrown potion sales set to " .. (char.name or key) .. ".")
    return true, char
end

function ForeverAlts:CyclePotionBankAlt()
    if not ForeverAltsDB or not ForeverAltsDB.characters then return nil end
    local sender = self.GetCurrentPlayer and self:GetCurrentPlayer() or nil
    local candidates = {}
    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" and not c.ignored and not IsSameCharacter(self, c, sender) then
            if not sender or IsSameRosterPool(self, sender, c) then
                table.insert(candidates, { key = k, char = c })
            end
        end
    end
    table.sort(candidates, function(a, b)
        local aBank = (a.char.tier == "BANK") and 0 or 1
        local bBank = (b.char.tier == "BANK") and 0 or 1
        if aBank ~= bBank then return aBank < bBank end
        return tostring(a.char.name or a.key) < tostring(b.char.name or b.key)
    end)
    if #candidates == 0 then return nil end

    local pdb = self:EnsurePotionsDB()
    local curKey = pdb and pdb.bankAltKey or nil
    local curIdx = nil
    for i, entry in ipairs(candidates) do
        if entry.key == curKey then
            curIdx = i
            break
        end
    end
    local nextEntry = candidates[((curIdx or 0) % #candidates) + 1]
    self:SetPotionBankAlt(nextEntry.key)
    return nextEntry.char
end

-- ----------------------------------------------------------------------------
-- Inventory & In-Transit Tracking Helpers
-- ----------------------------------------------------------------------------
function ForeverAlts:GetCharPotionBagCount(char, itemID)
    if not char or type(char.inventory) ~= "table" then return 0 end
    local entry = char.inventory[itemID]
    if type(entry) ~= "table" then return 0 end
    return tonumber(entry.bag) or 0
end

function ForeverAlts:GetCharPotionBankCount(char, itemID)
    if not char or type(char.inventory) ~= "table" then return 0 end
    local entry = char.inventory[itemID]
    if type(entry) ~= "table" then return 0 end
    return tonumber(entry.bank) or 0
end

function ForeverAlts:GetCharPotionSentCount(char, itemID, nowTs)
    if not char or type(char.pendingPotionsInTransit) ~= "table" then return 0 end
    local entry = char.pendingPotionsInTransit[itemID]
    if type(entry) == "number" then
        return (entry > 0) and entry or 0
    end
    if type(entry) ~= "table" then return 0 end
    local count = tonumber(entry.count) or 0
    if count <= 0 then return 0 end
    local sentAt = tonumber(entry.sentAt) or 0
    local now = nowTs or time()
    if sentAt > 0 and (now - sentAt) > MAIL_EXPIRY_SECS then
        return 0
    end
    return count
end

function ForeverAlts:RecordSentPotions(recipientCharOrName, sentItems)
    if not recipientCharOrName or type(sentItems) ~= "table" then return false end
    local char = ResolveCharRecord(self, recipientCharOrName)
    if not char then return false end
    local nowTs = time()
    local totalCount = 0
    local summaryParts = {}

    if type(char.pendingPotionsInTransit) ~= "table" then
        char.pendingPotionsInTransit = {}
    end

    for itemID, qty in pairs(sentItems) do
        local id = tonumber(itemID)
        local n = tonumber(qty) or 0
        if id and n > 0 and CONSUMABLE_BY_ITEM_ID[id] then
            local prev = self:GetCharPotionSentCount(char, id, nowTs)
            char.pendingPotionsInTransit[id] = {
                count = prev + n,
                sentAt = nowTs,
            }
            totalCount = totalCount + n
            table.insert(summaryParts, string.format("%dx %s", n, CONSUMABLE_BY_ITEM_ID[id].rank.short))
        end
    end

    if totalCount > 0 then
        local senderChar = self.GetCurrentPlayer and self:GetCurrentPlayer() or nil
        local senderName = (senderChar and senderChar.name) or "Sender"
        local destName = char.name or tostring(recipientCharOrName)
        self:AddPotionLog(string.format("%s -> %s: %s (in mail).", senderName, destName, table.concat(summaryParts, ", ")))
        return true, totalCount
    end
    return false, 0
end

function ForeverAlts:ReconcilePotionsFromInbox(char, liveMailCount)
    if not char then return end
    local n = tonumber(liveMailCount) or 0
    if n <= 0 then
        char.pendingPotionsInTransit = nil
        return
    end
    local getInboxItem = rawget(_G, "GetInboxItem")
    local getInboxItemLink = rawget(_G, "GetInboxItemLink")
    if not getInboxItem or not getInboxItemLink then
        return
    end
    local maxAttach = rawget(_G, "ATTACHMENTS_MAX_RECEIVE") or 12
    local found = {}
    local anyFound = false
    local nowTs = time()
    for mailIdx = 1, n do
        for attachIdx = 1, maxAttach do
            local ok, _, itemID, _, count = pcall(getInboxItem, mailIdx, attachIdx)
            if ok then
                local id = (type(itemID) == "number" and itemID > 0) and itemID or nil
                if not id then
                    local okL, link = pcall(getInboxItemLink, mailIdx, attachIdx)
                    if okL and type(link) == "string" then
                        id = tonumber(link:match("item:(%d+)"))
                    end
                end
                if id and CONSUMABLE_BY_ITEM_ID[id] then
                    local qty = tonumber(count) or 1
                    if qty > 0 then
                        found[id] = (found[id] or 0) + qty
                        anyFound = true
                    end
                end
            end
        end
    end

    if anyFound then
        local reconciled = {}
        for id, qty in pairs(found) do
            reconciled[id] = { count = qty, sentAt = nowTs }
        end
        char.pendingPotionsInTransit = reconciled
    else
        char.pendingPotionsInTransit = nil
    end
end

function ForeverAlts:CaptureOutgoingPotionMailDraft(recipient)
    if not recipient or recipient == "" then return false, nil end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local items = {}
    local anyPotion = false

    for i = 1, maxAttach do
        local id = nil
        local count = 1
        if GetSendMailItem then
            local _, itemID, _, c4 = GetSendMailItem(i)
            if type(itemID) == "number" and itemID > 0 then
                id = itemID
            end
            if type(c4) == "number" and c4 > 0 then
                count = c4
            end
        end
        if not id and GetSendMailItemLink then
            local link = GetSendMailItemLink(i)
            if type(link) == "string" then
                id = tonumber(link:match("item:(%d+)"))
            end
        end
        if id and CONSUMABLE_BY_ITEM_ID[id] then
            items[id] = (items[id] or 0) + count
            anyPotion = true
        end
    end

    if anyPotion then
        local destChar, destKey = ResolveCharRecord(self, recipient)
        self.pendingSendPotionDraft = {
            destKey = destKey,
            destName = (destChar and destChar.name) or recipient,
            items = items,
        }
        return true, self.pendingSendPotionDraft
    end
    return false, nil
end

local function TargetMatchesDraft(target, draft)
    if not draft then return false end
    if not target or target == "" then return true end
    local sBase = NormName(target)
    if sBase == "" then return true end
    return (NormName(draft.destName) == sBase) or (NormName(draft.destKey) == sBase)
end

function ForeverAlts:ConfirmSentPotionMail(sentTarget)
    local draft = nil
    if TargetMatchesDraft(sentTarget, self.pendingSendPotionDraft) then
        draft = self.pendingSendPotionDraft
    elseif TargetMatchesDraft(sentTarget, self.activePotionMailDraft) then
        draft = self.activePotionMailDraft
    end
    self.pendingSendPotionDraft = nil
    self.activePotionMailDraft = nil
    self.activePotionAutoFillRecipient = nil

    if not draft or type(draft.items) ~= "table" or not next(draft.items) then
        return false, nil
    end

    local ok = self:RecordSentPotions(draft.destKey or draft.destName, draft.items)
    if ok then
        local curKey = self.curPlayerKey or (self.GetCharacterKey and self:GetCharacterKey())
        local senderChar = (curKey and ForeverAltsDB and ForeverAltsDB.characters and ForeverAltsDB.characters[curKey])
            or (self.GetCurrentPlayer and self:GetCurrentPlayer()) or nil
        if senderChar and type(senderChar.inventory) == "table" then
            for itemID, qty in pairs(draft.items) do
                local id = tonumber(itemID)
                local sentN = tonumber(qty) or 0
                if id and sentN > 0 and type(senderChar.inventory[id]) == "table" then
                    local curBag = tonumber(senderChar.inventory[id].bag) or 0
                    local newBag = math.max(0, curBag - sentN)
                    senderChar.inventory[id].bag = (newBag > 0) and newBag or nil
                    if not senderChar.inventory[id].bag and (tonumber(senderChar.inventory[id].bank) or 0) <= 0 then
                        senderChar.inventory[id] = nil
                    end
                end
            end
            if type(senderChar.inventoryContainers) == "table" then
                senderChar.inventoryContainers.bags = nil
            end
        end
        if self.RequestRender then
            self:RequestRender()
        end
    end
    return ok, draft
end

-- ----------------------------------------------------------------------------
-- Core Distribution Engine
--   1. Unified UsableStock(char, fam): req <= level (and < outgrown for tiered)
--      used identically for BOTH senders and recipients.
--   2. Sender-independent priority order: tier (CORE -> RESERVE -> other -> BANK)
--      -> next-to-play (GetNextAltsPriority) -> lowest stock/target ratio -> name.
--   3. Allocate per recipient: fill each triggered deficit with the BEST usable
--      rank available from sender surplus.
--   4. Bank Alt sale decided strictly AFTER all recipient allocation finishes,
--      and never while an eligible alt still has a deficit for that rank.
-- ----------------------------------------------------------------------------
local function GetTierRank(char)
    local t = char and char.tier
    if not t or t == "" then return TIER_PRIORITY.UNASSIGNED end
    return TIER_PRIORITY[t] or TIER_PRIORITY.UNASSIGNED
end

function ForeverAlts:ComputePotionDistribution(opts)
    local options = opts or {}
    local pdb = self:EnsurePotionsDB()
    local enabled = (options.forceEnabled == true) or (pdb and pdb.enabled ~= false)
    local nowTs = options.now or time()
    local restockPct, restockMinDeficit = self:GetRestockTrigger()
    if options.restockPct ~= nil then restockPct = options.restockPct end
    if options.restockMinDeficit ~= nil then restockMinDeficit = options.restockMinDeficit end
    local ignoreRestockTrigger = (options.ignoreRestockTrigger == true)

    local result = {
        enabled = enabled,
        sender = nil,
        senderKey = nil,
        bankAlt = nil,
        bankAltKey = nil,
        rankedAlts = {},
        priorityOf = {},
        allocationOrder = {},
        senderTopRank = {},
        senderTopStats = {},
        queueByAlt = {},
        bankSaleItems = {},
        packages = {},
        lowRankPlan = {},
        cellPlan = {},
        familySummary = {},
        restockPct = restockPct,
        restockMinDeficit = restockMinDeficit,
        totalAltQueued = 0,
        totalBankQueued = 0,
        totalLockedCells = 0,
        totalPackages = 0,
        byCategory = {},
    }
    for _, cat in ipairs(CONSUMABLE_CATEGORIES) do
        result.byCategory[cat.id] = { totalAltQueued = 0, totalBankQueued = 0, totalLockedCells = 0 }
    end

    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return result
    end

    -- Resolve sender character
    local sender, senderKey = nil, nil
    if options.senderKey then
        sender, senderKey = ResolveCharRecord(self, options.senderKey)
    end
    if not sender then
        local curKey = self.curPlayerKey or (self.GetCharacterKey and self:GetCharacterKey())
        if curKey and ForeverAltsDB.characters[curKey] then
            sender = ForeverAltsDB.characters[curKey]
            senderKey = curKey
        elseif self.GetCurrentPlayer then
            sender = self:GetCurrentPlayer()
            senderKey = GetCharKey(sender)
        end
    end
    if not sender then return result end

    result.sender = sender
    result.senderKey = senderKey

    local senderSF = false
    if self.GetCharacterRuleset then
        local _, sf = self:GetCharacterRuleset(sender)
        senderSF = (sf == true)
    end
    if senderSF then
        enabled = false
        result.enabled = false
    end

    local bankAlt = self:GetPotionBankAlt(sender)
    local bankAltKey = bankAlt and GetCharKey(bankAlt) or nil
    result.bankAlt = bankAlt
    result.bankAltKey = bankAltKey

    -- Collect roster alts in same faction + ruleset + non-Self-Found pool
    local rankedAlts = {}
    local seenKeys = {}
    local charListForNext = {}
    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" and not c.ignored then
            local cKey = GetCharKey(c) or k
            if not seenKeys[cKey] then
                local include = IsSameCharacter(self, c, sender) or IsSameRosterPool(self, sender, c)
                if include then
                    seenKeys[cKey] = true
                    table.insert(rankedAlts, { key = cKey, char = c })
                    table.insert(charListForNext, c)
                end
            end
        end
    end

    -- Optional next-to-play ranking (sender-independent)
    local nextPlayRank = {}
    if self.GetNextAltsPriority then
        local okN, nextList = pcall(self.GetNextAltsPriority, self, nowTs, charListForNext)
        if okN and type(nextList) == "table" then
            for idx, item in ipairs(nextList) do
                local nc = item and item.char
                local nk = nc and GetCharKey(nc)
                if nk and not nextPlayRank[nk] then
                    nextPlayRank[nk] = idx
                end
            end
        end
    end

    -- Sender-independent roster priority order:
    -- tier (CORE -> RESERVE -> UNASSIGNED -> BANK) -> next-to-play -> level desc -> name asc
    table.sort(rankedAlts, function(a, b)
        local ta = GetTierRank(a.char)
        local tb = GetTierRank(b.char)
        if ta ~= tb then return ta < tb end
        local na = nextPlayRank[a.key] or 999999
        local nb = nextPlayRank[b.key] or 999999
        if na ~= nb then return na < nb end
        local la = tonumber(a.char.level) or 1
        local lb = tonumber(b.char.level) or 1
        if la ~= lb then return la > lb end
        return tostring(a.char.name or a.key) < tostring(b.char.name or b.key)
    end)

    for idx, entry in ipairs(rankedAlts) do
        result.rankedAlts[idx] = entry.char
        result.priorityOf[entry.key] = idx
    end

    local function SumAllBags(char, fam)
        local total = 0
        for _, rank in ipairs(fam.ranks) do
            total = total + self:GetCharPotionBagCount(char, rank.itemID)
        end
        return total
    end

    local function SumAllSent(char, fam)
        local total = 0
        for _, rank in ipairs(fam.ranks) do
            total = total + self:GetCharPotionSentCount(char, rank.itemID, nowTs)
        end
        return total
    end

    -- Track live effective stock per alt per family during allocation
    local effStock = {}
    local queuedByAltFam = {}
    local queuedBreakdown = {}

    local targetFamilies = ALL_CONSUMABLE_FAMILIES
    if options.categoryId and CONSUMABLE_CATEGORY_BY_ID[options.categoryId] then
        targetFamilies = CONSUMABLE_CATEGORY_BY_ID[options.categoryId].families
    end

    for _, entry in ipairs(rankedAlts) do
        effStock[entry.key] = {}
        queuedByAltFam[entry.key] = {}
        queuedBreakdown[entry.key] = {}
        for _, fam in ipairs(targetFamilies) do
            effStock[entry.key][fam.id] = SumUsableStockInternal(self, entry.char, fam, true, nowTs)
            queuedByAltFam[entry.key][fam.id] = 0
            queuedBreakdown[entry.key][fam.id] = {}
        end
    end

    for _, fam in ipairs(targetFamilies) do
        local catStats = fam.categoryId and result.byCategory[fam.categoryId] or nil
        local isTiered = (#fam.ranks > 1)
        local sTop, sTopIdx = GetActiveRankForAlt(fam, sender.level)
        if not sTop then
            sTop = fam.ranks[1]
            sTopIdx = 1
        end
        result.senderTopRank[fam.id] = sTop

        -- Unified Sender Reserve (Two-Pass Step-Down):
        -- Pass 1 protects in-range USABLE ranks first (highest -> lowest).
        -- Pass 2 falls back to highest drinkable outgrown ranks ONLY if still short of reserve.
        -- Too-high-level ranks (level < req) NEVER count toward reserve and become surplus.
        local sReserve = self:GetPotionTarget(sender, fam.id)
        local reserveLeft = sReserve
        local reservedByRank = {}
        local surplusByRank = {}
        local sUsableBagsTotal = 0
        local sFallbackKeptTotal = 0
        local sTotalSurplus = 0

        for rIdx = #fam.ranks, 1, -1 do
            local rank = fam.ranks[rIdx]
            local have = self:GetCharPotionBagCount(sender, rank.itemID)
            if IsAltEligibleForRank(sender.level, fam, rank) then
                sUsableBagsTotal = sUsableBagsTotal + have
                local keep = math.min(have, reserveLeft)
                reservedByRank[rIdx] = keep
                surplusByRank[rIdx] = have - keep
                reserveLeft = reserveLeft - keep
            else
                reservedByRank[rIdx] = 0
                surplusByRank[rIdx] = have
            end
        end

        if reserveLeft > 0 then
            local sLvl = tonumber(sender.level) or 1
            for rIdx = #fam.ranks, 1, -1 do
                if reserveLeft <= 0 then break end
                local rank = fam.ranks[rIdx]
                local have = surplusByRank[rIdx] or 0
                if have > 0 and not IsAltEligibleForRank(sLvl, fam, rank) and sLvl >= (tonumber(rank.req) or 1) then
                    local keep = math.min(have, reserveLeft)
                    reservedByRank[rIdx] = (reservedByRank[rIdx] or 0) + keep
                    surplusByRank[rIdx] = have - keep
                    reserveLeft = reserveLeft - keep
                    sFallbackKeptTotal = sFallbackKeptTotal + keep
                end
            end
        end

        for rIdx = 1, #fam.ranks do
            sTotalSurplus = sTotalSurplus + (surplusByRank[rIdx] or 0)
        end

        local sTopBags = self:GetCharPotionBagCount(sender, sTop.itemID)
        local sTopSurplus = surplusByRank[sTopIdx] or 0
        local sLocked = ((sUsableBagsTotal + sFallbackKeptTotal) <= sReserve)
        result.senderTopStats[fam.id] = {
            rank = sTop,
            rankIndex = sTopIdx,
            bags = sUsableBagsTotal,
            topRankBags = sTopBags,
            reserve = sReserve,
            surplus = sTotalSurplus,
            topRankSurplus = sTopSurplus,
            locked = sLocked,
            reservedByRank = reservedByRank,
            surplusByRank = surplusByRank,
        }

        -- Account-wide summary for this family (surplus & shortfall across roster)
        local famUsableTotal, famTargetTotal, famShortfallTotal, famSpareTotal = 0, 0, 0, 0
        for _, entry in ipairs(rankedAlts) do
            local c = entry.char
            local t = self:GetPotionTarget(c, fam.id)
            local uBags = SumUsableStockInternal(self, c, fam, false, nowTs)
            local uEff = SumUsableStockInternal(self, c, fam, true, nowTs)
            local allBags = SumAllBags(c, fam)
            local nonUsable = math.max(0, allBags - uBags)
            famSpareTotal = famSpareTotal + nonUsable + math.max(0, uBags - t)
            if t > 0 then
                famUsableTotal = famUsableTotal + uEff
                famTargetTotal = famTargetTotal + t
                famShortfallTotal = famShortfallTotal + math.max(0, t - uEff)
            end
        end
        result.familySummary[fam.id] = {
            usableStock = famUsableTotal,
            target = famTargetTotal,
            shortfall = famShortfallTotal,
            spare = famSpareTotal,
        }

        -- Single sender-independent allocation order for this family:
        -- tier (CORE -> RESERVE -> UNASSIGNED -> BANK) -> next-to-play -> lowest stock/target ratio -> level desc -> name asc
        local familyOrder = {}
        local preStockByKey = {}
        local targetByKey = {}
        for _, entry in ipairs(rankedAlts) do
            local t = self:GetPotionTarget(entry.char, fam.id)
            targetByKey[entry.key] = t
            preStockByKey[entry.key] = effStock[entry.key][fam.id]
            table.insert(familyOrder, entry)
        end
        table.sort(familyOrder, function(a, b)
            local ta = GetTierRank(a.char)
            local tb = GetTierRank(b.char)
            if ta ~= tb then return ta < tb end
            local na = nextPlayRank[a.key] or 999999
            local nb = nextPlayRank[b.key] or 999999
            if na ~= nb then return na < nb end
            local tA = targetByKey[a.key] or 0
            local tB = targetByKey[b.key] or 0
            local rA = (tA > 0) and (preStockByKey[a.key] / tA) or 999
            local rB = (tB > 0) and (preStockByKey[b.key] / tB) or 999
            if rA ~= rB then return rA < rB end
            local la = tonumber(a.char.level) or 1
            local lb = tonumber(b.char.level) or 1
            if la ~= lb then return la > lb end
            return tostring(a.char.name or a.key) < tostring(b.char.name or b.key)
        end)

        local orderKeys = {}
        for i, e in ipairs(familyOrder) do
            orderKeys[i] = e.key
        end
        result.allocationOrder[fam.id] = orderKeys

        -- Working pool of sender surplus per rank
        local availByRank = {}
        local sentToAltsByRank = {}
        local sentToBankByRank = {}
        for rIdx = 1, #fam.ranks do
            availByRank[rIdx] = surplusByRank[rIdx] or 0
            sentToAltsByRank[rIdx] = 0
            sentToBankByRank[rIdx] = 0
        end

        local blockedByTrigger = {}
        local blockedNoUsableRank = {}

        -- Allocate PER RECIPIENT, picking the BEST usable rank available first
        if enabled and sTotalSurplus > 0 then
            for _, entry in ipairs(familyOrder) do
                local isSelf = IsSameCharacter(self, entry.char, sender)
                local tQty = targetByKey[entry.key] or 0
                if not isSelf and tQty > 0 then
                    local curStock = effStock[entry.key][fam.id]
                    local deficit = math.max(0, tQty - curStock)
                    if deficit > 0 then
                        local triggered = ignoreRestockTrigger or ShouldTriggerRestock(curStock, tQty, restockPct, restockMinDeficit)
                        if not triggered then
                            blockedByTrigger[entry.key] = true
                        else
                            local anySentForAlt = false
                            for rIdx = #fam.ranks, 1, -1 do
                                if deficit <= 0 then break end
                                local rank = fam.ranks[rIdx]
                                local avail = availByRank[rIdx] or 0
                                if avail > 0 and IsAltEligibleForRank(entry.char.level, fam, rank) then
                                    local qty = math.min(deficit, avail)
                                    availByRank[rIdx] = avail - qty
                                    sentToAltsByRank[rIdx] = sentToAltsByRank[rIdx] + qty
                                    deficit = deficit - qty
                                    effStock[entry.key][fam.id] = effStock[entry.key][fam.id] + qty
                                    queuedByAltFam[entry.key][fam.id] = queuedByAltFam[entry.key][fam.id] + qty
                                    table.insert(queuedBreakdown[entry.key][fam.id], { rank = rank, qty = qty })
                                    result.totalAltQueued = result.totalAltQueued + qty
                                    if catStats then catStats.totalAltQueued = catStats.totalAltQueued + qty end
                                    result.queueByAlt[entry.key] = result.queueByAlt[entry.key] or {}
                                    local reasonStr = (rIdx > sTopIdx) and "Rank upgrade" or "Priority restock"
                                    table.insert(result.queueByAlt[entry.key], {
                                        fam = fam,
                                        rank = rank,
                                        itemID = rank.itemID,
                                        qty = qty,
                                        reason = reasonStr,
                                    })
                                    anySentForAlt = true
                                end
                            end
                            if not anySentForAlt then
                                -- Check if sender still has ANY surplus rank remaining, just none usable by this alt
                                local anyAvailOther = false
                                for rIdx = 1, #fam.ranks do
                                    if (availByRank[rIdx] or 0) > 0 then
                                        anyAvailOther = true
                                        break
                                    end
                                end
                                if anyAvailOther then
                                    blockedNoUsableRank[entry.key] = true
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Bank Alt sale decided strictly AFTER all recipient allocation finishes:
        -- Never sell a rank while any eligible non-sender alt still has a deficit for it.
        if enabled and bankAlt and not IsSameCharacter(self, bankAlt, sender) and isTiered then
            for rIdx, rank in ipairs(fam.ranks) do
                local rem = availByRank[rIdx] or 0
                if rem > 0 and (rank.outgrown or 99) < 99 then
                    local anyEligibleWithDeficit = false
                    local anyEligibleAtAll = false
                    for _, entry in ipairs(rankedAlts) do
                        local isSelf = IsSameCharacter(self, entry.char, sender)
                        local tQty = targetByKey[entry.key] or 0
                        if not isSelf and tQty > 0 and IsAltEligibleForRank(entry.char.level, fam, rank) then
                            anyEligibleAtAll = true
                            local remDef = math.max(0, tQty - effStock[entry.key][fam.id])
                            if remDef > 0 then
                                anyEligibleWithDeficit = true
                                break
                            end
                        end
                    end
                    if not anyEligibleWithDeficit then
                        availByRank[rIdx] = 0
                        sentToBankByRank[rIdx] = rem
                        result.totalBankQueued = result.totalBankQueued + rem
                        if catStats then catStats.totalBankQueued = catStats.totalBankQueued + rem end
                        table.insert(result.bankSaleItems, {
                            fam = fam,
                            rank = rank,
                            itemID = rank.itemID,
                            qty = rem,
                            reason = anyEligibleAtAll and "Surplus after alts stocked" or "Outgrown by all alts",
                        })
                    end
                end
            end
        end

        -- Record lowRankPlan for diagnostic/compatibility display
        for rIdx, rank in ipairs(fam.ranks) do
            if rIdx ~= sTopIdx then
                local startCount = surplusByRank[rIdx] or 0
                if startCount > 0 then
                    table.insert(result.lowRankPlan, {
                        fam = fam,
                        rank = rank,
                        total = startCount,
                        toAlts = sentToAltsByRank[rIdx] or 0,
                        toBank = sentToBankByRank[rIdx] or 0,
                        isLowerRank = (rIdx < sTopIdx),
                    })
                end
            end
        end

        -- Build cell summaries for UI & testing
        for _, entry in ipairs(rankedAlts) do
            local char = entry.char
            local altKey = entry.key
            local isSender = IsSameCharacter(self, char, sender)
            local isBank = (bankAltKey ~= nil and altKey == bankAltKey) or (char.tier == "BANK")
            local bagsAll = SumAllBags(char, fam)
            local bagsUsable = SumUsableStockInternal(self, char, fam, false, nowTs)
            local sentAll = SumAllSent(char, fam)
            local sentUsable = SumUsableStockInternal(self, char, fam, true, nowTs) - bagsUsable
            local displayBags = bagsUsable
            local target = targetByKey[altKey] or 0
            local queued = queuedByAltFam[altKey][fam.id]
            local breakdown = queuedBreakdown[altKey][fam.id]
            local activeRank = GetActiveRankForAlt(fam, char.level)
            local preDeficit = math.max(0, target - (displayBags + sentUsable))
            local remainingDeficit = math.max(0, target - (displayBags + sentUsable + queued))

            local status, reason

            if target == 0 then
                status = isBank and "bank" or "na"
                reason = isBank and "Bank Alt (receives outgrown sales)" or "Not assigned for this class"
            elseif isSender then
                if sUsableBagsTotal < target then
                    status = "sender-low"
                    reason = string.format("Sender below reserve (%d/%d usable) - auto-send locked", sUsableBagsTotal, target)
                elseif sUsableBagsTotal == target then
                    status = "sender-exact"
                    reason = string.format("At exact reserve (%d/%d usable) - 0 surplus", sUsableBagsTotal, target)
                else
                    status = "sender-surplus"
                    reason = string.format("%d surplus above reserve (%d)", sTotalSurplus, target)
                end
            elseif queued > 0 and remainingDeficit == 0 then
                status = "queued"
                local parts = {}
                for _, b in ipairs(breakdown) do
                    table.insert(parts, string.format("%dx %s", b.qty, b.rank.short))
                end
                reason = "Queued: " .. table.concat(parts, ", ")
            elseif queued > 0 and remainingDeficit > 0 then
                status = "partial"
                local parts = {}
                for _, b in ipairs(breakdown) do
                    table.insert(parts, string.format("%dx %s", b.qty, b.rank.short))
                end
                reason = string.format("Partial send (%d/%d): %s", queued, preDeficit, table.concat(parts, ", "))
            elseif preDeficit == 0 then
                status = sentUsable > 0 and "transit" or "ok"
                reason = sentUsable > 0 and string.format("Covered with %d in mail", sentUsable) or "Target met in bags"
            elseif not enabled then
                status = "paused"
                reason = senderSF and "Self-Found character (no mail)" or "Auto-send is paused"
            elseif not activeRank then
                status = "na"
                reason = string.format("Requires Lv %d", fam.ranks[1].req)
            elseif isTiered and (tonumber(char.level) or 1) >= activeRank.outgrown then
                status = "na"
                reason = "Outgrown"
            elseif blockedByTrigger[altKey] then
                status = "ok"
                reason = string.format("Above restock trigger (%d/%d, deficit %d < %d)", displayBags + sentUsable, target, preDeficit, restockMinDeficit)
            elseif blockedNoUsableRank[altKey] then
                status = "locked"
                result.totalLockedCells = result.totalLockedCells + 1
                if catStats then catStats.totalLockedCells = catStats.totalLockedCells + 1 end
                local altLvl = tonumber(char.level) or 1
                local nextReq = nil
                for rIdx = 1, #fam.ranks do
                    if (surplusByRank[rIdx] or 0) > 0 and fam.ranks[rIdx].req > altLvl then
                        nextReq = fam.ranks[rIdx].req
                        break
                    end
                end
                if nextReq then
                    reason = string.format("Held: %s only has higher ranks (need Lv %d)", sender.name or "Sender", nextReq)
                else
                    reason = string.format("Held: %s has no usable rank for Lv %d", sender.name or "Sender", altLvl)
                end
            elseif sLocked and sTotalSurplus == 0 then
                status = "locked"
                result.totalLockedCells = result.totalLockedCells + 1
                if catStats then catStats.totalLockedCells = catStats.totalLockedCells + 1 end
                reason = string.format("Held: %s has %d/%d usable", sender.name or "Sender", sUsableBagsTotal, sReserve)
            else
                status = "empty-surplus"
                result.totalLockedCells = result.totalLockedCells + 1
                if catStats then catStats.totalLockedCells = catStats.totalLockedCells + 1 end
                reason = string.format("Held: surplus went to higher-priority alts (#1-#%d)", math.max(1, (result.priorityOf[altKey] or 2) - 1))
            end

            result.cellPlan[altKey .. ":" .. fam.id] = {
                bagsTotal = bagsAll,
                bagsUsable = bagsUsable,
                bagsTop = displayBags,
                sentTotal = sentAll,
                sentUsable = sentUsable,
                target = target,
                activeRank = activeRank or sTop,
                preDeficit = preDeficit,
                remainingDeficit = remainingDeficit,
                queued = queued,
                breakdown = breakdown,
                status = status,
                reason = reason,
                isSender = isSender,
                isBank = isBank,
            }
        end
    end

    -- Build ordered outbound packages (priority order, then Bank Alt sale package)
    for _, entry in ipairs(rankedAlts) do
        local items = result.queueByAlt[entry.key]
        if items and #items > 0 then
            local totalQty = 0
            for _, it in ipairs(items) do totalQty = totalQty + it.qty end
            table.insert(result.packages, {
                destKey = entry.key,
                destChar = entry.char,
                destName = entry.char.name or entry.key,
                classFile = entry.char.classFile or entry.char.class or "WARRIOR",
                priority = result.priorityOf[entry.key] or 99,
                isBankSale = false,
                totalQty = totalQty,
                items = items,
            })
        end
    end

    if #result.bankSaleItems > 0 and bankAlt and bankAltKey then
        local totalBank = 0
        for _, it in ipairs(result.bankSaleItems) do totalBank = totalBank + it.qty end
        table.insert(result.packages, {
            destKey = bankAltKey,
            destChar = bankAlt,
            destName = bankAlt.name or bankAltKey,
            classFile = bankAlt.classFile or bankAlt.class or "WARRIOR",
            priority = 999,
            isBankSale = true,
            totalQty = totalBank,
            items = result.bankSaleItems,
        })
    end

    result.totalPackages = #result.packages
    return result
end

function ForeverAlts:GetNextConsumableSenderHint(excludeSenderKey, categoryId)
    if not ForeverAltsDB or not ForeverAltsDB.characters then return nil end
    local best = nil
    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" and not c.ignored then
            local cKey = GetCharKey(c) or k
            if not excludeSenderKey or cKey ~= excludeSenderKey then
                local dist = self:ComputePotionDistribution({ senderKey = cKey, categoryId = categoryId })
                if dist and dist.enabled and (dist.totalPackages or 0) > 0 then
                    local totalQty = (dist.totalAltQueued or 0) + (dist.totalBankQueued or 0)
                    if not best or totalQty > best.totalQty then
                        best = {
                            sender = c,
                            senderKey = cKey,
                            packages = dist.totalPackages,
                            totalQty = totalQty,
                        }
                    end
                end
            end
        end
    end
    return best
end

-- ----------------------------------------------------------------------------
-- Mailbox Auto-Fill with Exact Stack Splitting (Never Dips Below Reserve)
-- ----------------------------------------------------------------------------
local function IsBagSlotLocked(bagID, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bagID, slot)
        return info and (info.isLocked == true) or false
    elseif GetContainerItemInfo then
        local raw = { GetContainerItemInfo(bagID, slot) }
        return (raw[3] == true)
    end
    return false
end

local function FindEmptyNormalBagSlot(self, reservedSlots)
    local freeFn = (C_Container and C_Container.GetContainerNumFreeSlots) or rawget(_G, "GetContainerNumFreeSlots")
    local maxNormalBag = (NUM_BAG_SLOTS or 4)
    local used = reservedSlots or {}
    for bagID = 0, maxNormalBag do
        local skipBag = false
        if freeFn then
            local okF, freeCnt, bagType = pcall(freeFn, bagID)
            if okF then
                if (freeCnt or 0) <= 0 or (bagID > 0 and bagType and bagType ~= 0) then
                    skipBag = true
                end
            end
        end
        if not skipBag then
            local numSlots = self:GetNumContainerSlots(bagID)
            for slot = 1, numSlots do
                local key = bagID .. ":" .. slot
                if not used[key] and not IsBagSlotLocked(bagID, slot) then
                    local itemID = self:GetContainerItemData(bagID, slot)
                    if itemID == nil then
                        used[key] = true
                        return bagID, slot
                    end
                end
            end
        end
    end
    return nil, nil
end

function ForeverAlts:FillSendMailPotions(targetRecipient, isSimulated, allowCycle, splitRetryDepth)
    local retryDepth = tonumber(splitRetryDepth) or 0
    if InCombatLockdown and InCombatLockdown() then
        self:Print("|cffff4444[Potions]|r Cannot auto-fill potion mail while in combat.")
        return false, "In combat"
    end

    if not isSimulated and retryDepth == 0 and self._potionSplitPending then
        self:Print("|cff57d6e8[Potions]|r Splitting stacks in bags... please wait a moment.")
        return false, "Split in progress"
    end

    local isVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isVisible then
        local mft2 = rawget(_G, "MailFrameTab2")
        local mf = rawget(_G, "MailFrame")
        if mf and ((mf.IsVisible and mf:IsVisible()) or (mf.IsShown and mf:IsShown())) and mft2 then
            if mft2.Click then
                mft2:Click()
            elseif mft2.GetScript and mft2:GetScript("OnClick") then
                mft2:GetScript("OnClick")(mft2)
            end
        end
    end

    isVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isVisible then
        self:Print("|cffff4444[Potions]|r Mailbox Send Mail window is not open.")
        return false, "SendMailFrame not visible"
    end

    local hasAttach = self.HasAnySendMailAttachment and self:HasAnySendMailAttachment() or false
    local curTo = (SendMailNameEditBox and SendMailNameEditBox.GetText and SendMailNameEditBox:GetText()) or ""
    local matchesPrev = (self.activePotionAutoFillRecipient ~= nil and curTo ~= ""
        and NormName(curTo) == NormName(self.activePotionAutoFillRecipient))
    local matchesOtherAutoFill = (self.activeMailAutoFillRecipient ~= nil and curTo ~= ""
        and NormName(curTo) == NormName(self.activeMailAutoFillRecipient))
    local wantsCycle = (allowCycle == true) and (not targetRecipient or targetRecipient == "")
        and matchesPrev and (hasAttach or isSimulated == true)
    local wantsSwitchFromMail = (allowCycle == true) and matchesOtherAutoFill and hasAttach

    if not isSimulated and hasAttach and not wantsCycle and not wantsSwitchFromMail then
        self:Print(string.format("|cffffb547[Potions]|r Mail already has attachments loaded%s. Click |cff00ff66Send Mail|r first.", curTo ~= "" and (" for " .. curTo) or ""))
        return false, "Mail already populated"
    end

    local dist = self:ComputePotionDistribution()
    if not dist or dist.totalPackages == 0 then
        self:Print("|cff57d6e8[Potions]|r No potion packages queued to send (all alts stocked or sender at reserve).")
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        return false, "No potion packages"
    end

    local chosenPkg = nil
    local chosenIdx = 1
    local totalPkgs = #dist.packages

    if targetRecipient and targetRecipient ~= "" then
        for i, pkg in ipairs(dist.packages) do
            if NormName(pkg.destName) == NormName(targetRecipient) or NormName(pkg.destKey) == NormName(targetRecipient) then
                chosenPkg = pkg
                chosenIdx = i
                break
            end
        end
    elseif wantsCycle then
        if totalPkgs <= 1 and NormName(dist.packages[1].destName) == NormName(curTo) then
            self:Print(string.format("|cff57d6e8[Potions]|r Only %s has a potion package queued.", dist.packages[1].destName))
            return false, "Only one recipient ready"
        end
        local curIdx = nil
        for i, pkg in ipairs(dist.packages) do
            if NormName(pkg.destName) == NormName(curTo) then
                curIdx = i
                break
            end
        end
        chosenIdx = ((curIdx or 0) % totalPkgs) + 1
        chosenPkg = dist.packages[chosenIdx]
    else
        chosenPkg = dist.packages[1]
        chosenIdx = 1
    end

    if not chosenPkg or not chosenPkg.items or #chosenPkg.items == 0 then
        self:Print("|cff57d6e8[Potions]|r No matching potion package found.")
        return false, "Package not found"
    end

    if self.IsCurrentPlayer and (self:IsCurrentPlayer(chosenPkg.destName) or self:IsCurrentPlayer(chosenPkg.destChar)) then
        self:Print("|cffff4444[Potions]|r Cannot mail potions to the currently logged-in character.")
        return false, "Cannot mail to self"
    end

    if (wantsCycle or wantsSwitchFromMail) and not isSimulated and hasAttach and self.ClearSendMailAttachments then
        if not self:ClearSendMailAttachments() then
            self:Print("|cffffb547[Potions]|r Could not clear current attachments to switch.")
            return false, "Could not clear attachments"
        end
        self.activePotionMailDraft = nil
        self.pendingSendPotionDraft = nil
    end

    -- Clear competing drafts
    self.activeTopUpDraft = nil
    self.activeBagMailDraft = nil
    self.pendingSendBagDraft = nil
    self.activeMailAutoFillRecipient = nil

    if not isSimulated and MoneyInputFrame_SetCopper and SendMailMoney then
        pcall(MoneyInputFrame_SetCopper, SendMailMoney, 0)
    end

    -- Aggregate required quantities by itemID
    local neededByID = {}
    for _, it in ipairs(chosenPkg.items) do
        neededByID[it.itemID] = (neededByID[it.itemID] or 0) + it.qty
    end

    -- Index carried bag slots for tracked itemIDs (smallest stack first)
    -- and track live unlocked consumable counts to enforce a hard reserve failsafe.
    local slotsByID = {}
    local liveBagCounts = {}
    local firstBag, lastBag = self:GetCarriedBagBounds()
    for bagID = firstBag, lastBag do
        local numSlots = self:GetNumContainerSlots(bagID)
        for slot = 1, numSlots do
            if not IsBagSlotLocked(bagID, slot) or wantsCycle then
                local itemID, count = self:GetContainerItemData(bagID, slot)
                if itemID and (count or 0) > 0 then
                    if CONSUMABLE_BY_ITEM_ID[itemID] then
                        liveBagCounts[itemID] = (liveBagCounts[itemID] or 0) + count
                    end
                    if neededByID[itemID] then
                        slotsByID[itemID] = slotsByID[itemID] or {}
                        table.insert(slotsByID[itemID], { bag = bagID, slot = slot, count = count })
                    end
                end
            end
        end
    end
    -- Sort largest-stack-first so whole stacks minimize mail attachment slots
    -- (30c postage each) and prevent splitting leftovers into single-item fragments.
    for _, list in pairs(slotsByID) do
        table.sort(list, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            if a.bag ~= b.bag then return a.bag < b.bag end
            return a.slot < b.slot
        end)
    end

    -- Hard Live-Bag Step-Down Reserve Failsafe: never dip below sender's reserve
    -- even if cached sender.inventory is stale right after a previous send.
    if not isSimulated and dist.sender then
        local liveSurplusByID = {}
        local checkedFams = {}
        for itemID in pairs(neededByID) do
            local entry = CONSUMABLE_BY_ITEM_ID[itemID]
            local fam = entry and entry.family
            if fam and not checkedFams[fam.id] then
                checkedFams[fam.id] = true
                local reserveLeft = self:GetPotionTarget(dist.sender, fam.id)
                local sLvl = tonumber(dist.sender.level) or 1
                -- Pass 1: protect in-range usable ranks first
                for rIdx = #fam.ranks, 1, -1 do
                    local rk = fam.ranks[rIdx]
                    local have = liveBagCounts[rk.itemID] or 0
                    if IsAltEligibleForRank(sLvl, fam, rk) then
                        local keep = math.min(have, reserveLeft)
                        liveSurplusByID[rk.itemID] = have - keep
                        reserveLeft = reserveLeft - keep
                    else
                        liveSurplusByID[rk.itemID] = have
                    end
                end
                -- Pass 2: if still short of reserve, protect highest drinkable outgrown ranks
                if reserveLeft > 0 then
                    for rIdx = #fam.ranks, 1, -1 do
                        if reserveLeft <= 0 then break end
                        local rk = fam.ranks[rIdx]
                        local have = liveSurplusByID[rk.itemID] or 0
                        if have > 0 and not IsAltEligibleForRank(sLvl, fam, rk) and sLvl >= (tonumber(rk.req) or 1) then
                            local keep = math.min(have, reserveLeft)
                            liveSurplusByID[rk.itemID] = have - keep
                            reserveLeft = reserveLeft - keep
                        end
                    end
                end
            end
        end

        local anyNeededLeft = false
        for itemID, reqQty in pairs(neededByID) do
            local capped = math.min(reqQty, liveSurplusByID[itemID] or 0)
            neededByID[itemID] = capped
            if capped > 0 then
                anyNeededLeft = true
            end
        end
        if not anyNeededLeft then
            self:Print("|cff57d6e8[Potions]|r All remaining consumables in your bags are protected by your reserve.")
            if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
            return false, "Protected by reserve"
        end
    end

    -- Determine free attachment slots
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local freeAttachSlots = {}
    for i = 1, maxAttach do
        local occupied = false
        if not (wantsCycle and not isSimulated) and GetSendMailItem then
            occupied = (GetSendMailItem(i) ~= nil)
        end
        if not occupied then
            table.insert(freeAttachSlots, i)
        end
    end
    if #freeAttachSlots == 0 then
        self:Print("|cffffb547[Potions]|r All mail attachment slots are full.")
        return false, "Attachment slots full"
    end

    -- Attach exact quantities using TRUE WoW two-step bag splits:
    -- WoW's mail API always attaches an entire (bag, slot), ignoring direct
    -- cursor splits from SplitContainerItem -> ClickSendMailItemButton.
    local pickupFn = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
    local splitFn = (C_Container and C_Container.SplitContainerItem) or rawget(_G, "SplitContainerItem")
    local orderedIDs = {}
    for id in pairs(neededByID) do table.insert(orderedIDs, id) end
    table.sort(orderedIDs)

    local blockedSplitInfo = nil
    if not isSimulated then
        local firstSplit = nil
        for _, itemID in ipairs(orderedIDs) do
            local fullNeed = neededByID[itemID]
            if fullNeed > 0 then
                local slotList = slotsByID[itemID] or {}
                local rem = fullNeed
                local smallestCoveringFull = nil
                local smallestOversized = nil
                for _, sInfo in ipairs(slotList) do
                    if sInfo.count >= fullNeed then
                        smallestCoveringFull = sInfo
                    end
                    if rem > 0 then
                        if sInfo.count <= rem then
                            rem = rem - sInfo.count
                        else
                            smallestOversized = sInfo
                        end
                    end
                end
                if rem > 0 then
                    local srcSlot = nil
                    local splitAmt = rem
                    if smallestCoveringFull and smallestCoveringFull.count > fullNeed then
                        srcSlot = smallestCoveringFull
                        splitAmt = fullNeed
                    elseif smallestOversized then
                        srcSlot = smallestOversized
                        splitAmt = rem
                    end
                    if srcSlot then
                        firstSplit = {
                            itemID = itemID,
                            srcBag = srcSlot.bag,
                            srcSlot = srcSlot.slot,
                            srcCount = srcSlot.count,
                            splitAmt = splitAmt,
                        }
                        break
                    end
                end
            end
        end

        if firstSplit then
            local eBag, eSlot = FindEmptyNormalBagSlot(self, {})
            if eBag and eSlot and splitFn and pickupFn and retryDepth < 12 then
                if ClearCursor then pcall(ClearCursor) end
                local okSplit = pcall(splitFn, firstSplit.srcBag, firstSplit.srcSlot, firstSplit.splitAmt)
                if okSplit then
                    pcall(pickupFn, eBag, eSlot)
                end
                if CursorHasItem and CursorHasItem() and ClearCursor then
                    pcall(ClearCursor)
                end

                local meta = CONSUMABLE_BY_ITEM_ID[firstSplit.itemID]
                local itemLabel = (meta and meta.rank and meta.rank.short) or ("item:" .. tostring(firstSplit.itemID))
                if retryDepth == 0 then
                    self:Print(string.format("|cff57d6e8[Potions]|r Splitting %dx %s into a free bag slot before attaching...",
                        firstSplit.splitAmt, itemLabel))
                end

                self._potionSplitPending = true
                local destNameForRetry = chosenPkg.destName
                local safeAfter = self.SafeAfter or (C_Timer and C_Timer.After)
                local lockPolls = 0
                local syncRes = nil
                local syncFired = false

                local function RetryAfterSplit()
                    local stillLocked = IsBagSlotLocked(firstSplit.srcBag, firstSplit.srcSlot) or IsBagSlotLocked(eBag, eSlot)
                    if stillLocked and lockPolls < 3 and safeAfter then
                        lockPolls = lockPolls + 1
                        safeAfter(0.35, RetryAfterSplit)
                        return
                    end
                    self._potionSplitPending = nil
                    local openNow = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
                    if openNow and not (InCombatLockdown and InCombatLockdown()) then
                        syncFired = true
                        syncRes = { self:FillSendMailPotions(destNameForRetry, false, false, retryDepth + 1) }
                    end
                end

                if safeAfter then
                    safeAfter(0.35, RetryAfterSplit)
                else
                    self._potionSplitPending = nil
                end

                if syncFired and syncRes then
                    return unpack(syncRes)
                end
                return true, chosenPkg.destName, 0, 0, "splitting"
            elseif not (eBag and eSlot) then
                blockedSplitInfo = firstSplit
            end
        end
    end

    local draftItems = {}
    local attachedStacks = 0
    local attachedQty = 0

    for _, itemID in ipairs(orderedIDs) do
        local remaining = neededByID[itemID]
        local slotList = slotsByID[itemID] or {}
        for _, sInfo in ipairs(slotList) do
            if remaining <= 0 or #freeAttachSlots == 0 then break end
            local targetSlot = freeAttachSlots[1]
            local okAttach = false
            local takeQty = sInfo.count

            if isSimulated then
                takeQty = math.min(remaining, sInfo.count)
                okAttach = true
            elseif sInfo.count <= remaining then
                -- Only attach whole stacks <= remaining need (never attach an oversized slot!)
                if pickupFn and ClickSendMailItemButton then
                    if ClearCursor then pcall(ClearCursor) end
                    local okPick = pcall(pickupFn, sInfo.bag, sInfo.slot)
                    if okPick then
                        pcall(ClickSendMailItemButton, targetSlot)
                        if CursorHasItem and CursorHasItem() then
                            if ClearCursor then pcall(ClearCursor) end
                        elseif GetSendMailItem then
                            local slotItem, _, _, actualCount = GetSendMailItem(targetSlot)
                            if slotItem ~= nil then
                                if type(actualCount) == "number" and actualCount > remaining then
                                    -- Safety rollback: never leave an oversized stack attached
                                    pcall(ClickSendMailItemButton, targetSlot, true)
                                    if ClearCursor then pcall(ClearCursor) end
                                else
                                    okAttach = true
                                end
                            end
                        else
                            okAttach = true
                        end
                    end
                end
            end

            if okAttach then
                table.remove(freeAttachSlots, 1)
                remaining = remaining - takeQty
                attachedStacks = attachedStacks + 1
                attachedQty = attachedQty + takeQty
                draftItems[itemID] = (draftItems[itemID] or 0) + takeQty
            end
        end
    end

    if attachedQty <= 0 then
        if blockedSplitInfo then
            local meta = CONSUMABLE_BY_ITEM_ID[blockedSplitInfo.itemID]
            local itemLabel = (meta and meta.rank and meta.rank.short) or ("item:" .. tostring(blockedSplitInfo.itemID))
            self:Print(string.format("|cffffb547[Potions]|r Need 1 free normal bag slot to split %dx %s (skipped oversized stack of %d to protect your reserve).",
                blockedSplitInfo.splitAmt, itemLabel, blockedSplitInfo.srcCount))
            return false, "No empty bag slot for split"
        end
        self:Print(string.format("|cffffb547[Potions]|r Could not attach potions for %s (check unlocked bag stacks or free bag space for splitting).", chosenPkg.destName))
        return false, "Could not attach potions"
    end

    -- Fill recipient & subject
    if SendMailNameEditBox then
        SendMailNameEditBox:SetText(chosenPkg.destName)
        if SendMailNameEditBox.HighlightText then SendMailNameEditBox:HighlightText(0, 0) end
        if SendMailNameEditBox.ClearFocus then SendMailNameEditBox:ClearFocus() end
    end
    if SendMailSubjectEditBox then
        SendMailSubjectEditBox:SetText(chosenPkg.isBankSale and "ForeverAlts: Consumables (Bank Sale)" or "ForeverAlts: Consumables")
    end

    self.activePotionAutoFillRecipient = chosenPkg.destName
    self.activePotionMailDraft = {
        destKey = chosenPkg.destKey,
        destName = chosenPkg.destName,
        items = draftItems,
        isBankSale = chosenPkg.isBankSale,
    }

    local coloredName = self.ColorizePlayerName and self:ColorizePlayerName(chosenPkg.destName, chosenPkg.classFile) or chosenPkg.destName
    local tag = chosenPkg.isBankSale and " [Bank Sale]" or ""
    if totalPkgs > 1 then
        self:Print(string.format("|cff57d6e8[Potions]|r Loaded %d potion(s) (%d stack%s) for %s%s [%d/%d]. Review and click |cff00ff66Send Mail|r.",
            attachedQty, attachedStacks, attachedStacks == 1 and "" or "s", coloredName, tag, chosenIdx, totalPkgs))
    else
        self:Print(string.format("|cff57d6e8[Potions]|r Loaded %d potion(s) (%d stack%s) for %s%s. Review and click |cff00ff66Send Mail|r.",
            attachedQty, attachedStacks, attachedStacks == 1 and "" or "s", coloredName, tag))
    end
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
        pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
    end
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    local pPanel = rawget(_G, "ForeverAltsPotionsPanel")
    if self.RenderPotionsPanel and pPanel and pPanel.IsShown and pPanel:IsShown() then
        self:RenderPotionsPanel()
    end

    return true, chosenPkg.destName, attachedQty, attachedStacks
end
