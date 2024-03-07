local _, Private = ...
local EventHandler_Fire = Private.EventHandler_Fire

C_Spell = C_Spell or {}

function C_Spell.RequestLoadSpellData(spellID)
	-- Fire SPELL_DATA_LOAD_RESULT when requested.
	-- TODO: Add delay after PLAYER_ENTERING_WORLD
	EventHandler_Fire(nil, "SPELL_DATA_LOAD_RESULT", spellID, true)
end