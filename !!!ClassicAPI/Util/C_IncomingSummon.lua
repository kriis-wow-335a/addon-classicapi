local _, Private = ...

local C_IncomingSummon = C_IncomingSummon or {}

function C_IncomingSummon.IncomingSummonStatus(unit)
	return 0
end

C_IncomingSummon.HasIncomingSummon = Private.False

-- Global
_G.C_IncomingSummon = C_IncomingSummon