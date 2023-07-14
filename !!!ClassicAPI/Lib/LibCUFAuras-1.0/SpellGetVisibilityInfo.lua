local lib, version = LibStub("LibCUFAuras-1.0");
if ( not lib ) then error("not found LibCUFAuras-1.0") end
if ( version > 2 ) then return end

local PLAYER_CLASS = select(2, UnitClass("player"));

local function SetRaidCombatInfo(hasCustom, alwaysShowMine, showForMySpec)
    return {
        hasCustom = hasCustom, -- whether the spell visibility should be customized, if false it means always display
        alwaysShowMine = alwaysShowMine,-- whether to show the spell if cast by the player/player's pet/vehicle (e.g. the Paladin Forbearance debuff)
        showForMySpec = showForMySpec, -- whether to show the spell for the current specialization of the player
    };
end

local CLASS_AURAS = {
    --== PRIEST ==--
    -- Weakened Soul
    [GetSpellInfo(6788)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, PLAYER_CLASS == "PRIEST"),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, false, PLAYER_CLASS == "PRIEST"),
    },
    -- Divine Spirit
    [GetSpellInfo(48073)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },
    -- Prayer of Spirit
    [GetSpellInfo(48074)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },
    -- Shadow Protection
    [GetSpellInfo(48169)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },
    -- Prayer of Shadow Protection
    [GetSpellInfo(48170)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },
    -- Prayer of Fortitude
    [GetSpellInfo(48162)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },
    -- Power Word: Fortitude
    [GetSpellInfo(48161)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PRIEST", false),
    },

    --== HUNTER ==--
    -- Trueshot Aura
    [GetSpellInfo(19506)] = {
        ["RAID_INCOMBAT"]   = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "HUNTER", false),
    },

    --== DEATHKNIGHT ==--
    -- Path of Frost
    [GetSpellInfo(3714)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "DEATHKNIGHT", false),
    },

    --== PALADIN ==--
    -- Blessing of Kings
    [GetSpellInfo(20217)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Greater Blessing of Kings
    [GetSpellInfo(25898)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Blessing of Wisdom
    [GetSpellInfo(48936)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Greater Blessing of Wisdom
    [GetSpellInfo(48938)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Blessing of Might
    [GetSpellInfo(48932)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Greater Blessing of Might
    [GetSpellInfo(48934)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Blessing of Sanctuary
    [GetSpellInfo(20911)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },
    -- Greater Blessing of Sanctuary
    [GetSpellInfo(25899)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "PALADIN", false),
    },

    --== DRUID ==--
    -- Mark of the Wild
    [GetSpellInfo(48469)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "DRUID", false),
    },
    -- Gift of the Wild
    [GetSpellInfo(48470)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "DRUID", false),
    },
    -- Thorns
    [GetSpellInfo(53307)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "DRUID", false),
    },

    --== MAGE ==--
    -- Arcane Intellect
    [GetSpellInfo(42995)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },
    -- Dalaran Intellect
    [GetSpellInfo(61024)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },
    -- Dalaran Brilliance
    [GetSpellInfo(61316)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },
    -- Arcane Brilliance
    [GetSpellInfo(43002)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },
    -- Dampen Magic
    [GetSpellInfo(43015)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },
    -- Focus Magic
    [GetSpellInfo(54646)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, PLAYER_CLASS == "MAGE", false),
    },

    --== ANY DEBUFF SPELLS ==--
    -- Chill of the Throne
    [GetSpellInfo(69127)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, false, true),
    },
    -- Deserter
    [GetSpellInfo(26013)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, false, true),
    },
    -- Strange Feeling
    [GetSpellInfo(31694)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, false, false),
    },
    -- Quel'Delar's Compulsion
    [GetSpellInfo(70013)] = {
        ["RAID_INCOMBAT"]    = SetRaidCombatInfo(true, false, false),
        ["RAID_OUTOFCOMBAT"] = SetRaidCombatInfo(true, false, false),
    },
};
lib.CLASS_AURAS = CLASS_AURAS;