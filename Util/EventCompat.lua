-- Hook event methods and then do a compat conversion on the events.

local Compat_Register_Events = {
	["UNIT_HEALTH_FREQUENT"] = "UNIT_HEALTH",
}

local Compat_OnEvent_Events = {
	["UNIT_HEALTH"] = "UNIT_HEALTH_FREQUENT"
}

function Compat_Register_Event(Event)
	local CompatEvent = Compat_Register_Events[Event]

	return (CompatEvent or Event)
end

function Compat_OnEvent_Event(Event)
	local CompatEvent = Compat_OnEvent_Events[Event]

	return (CompatEvent or Event)
end