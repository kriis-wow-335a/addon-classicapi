-- Hook event methods and then do a compat conversion on the events.

-- How can we make the code below work? THINK!
-- We hook Register Event, when certain events are passed we can then convert them.
-- Once they are converted we GetScript for an OnEvent, if it exists then pass the new event name.
-- This will be a lot of overhead, but it will work.
-- Note: look in to TUI:QuickLoad module, it has a lot of the code we want to do already.

--Frame:RegisterEvent("UNIT_HEAL_PREDICTION") -> C_UNIT_HEAL_PREDICTION(self, "UNIT_HEAL_PREDICTION")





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