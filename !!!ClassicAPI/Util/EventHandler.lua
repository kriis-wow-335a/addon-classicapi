print("EventHandler")

--[[  DEV NOTES

Hook event methods and then do a compat conversion on the events.
We hook Register Event, when certain events are passed we can then convert them.
Once they are converted we GetScript for an OnEvent, if it exists then pass the new event name.
This will be a lot of overhead, but it will work.

We basically need to create our own callback system.

Note: TUI:QuickLoad for references

TODO: Implement UnitRegisterEvent here, instead of SharedMethods file.

]]

local EventHandler = CreateFrame("Frame")
local Frame = getmetatable(EventHandler)

-- Original Methods
local _RegisterEvent = EventHandler.RegisterEvent
local _UnregisterEvent = EventHandler.UnregisterEvent

local CLASSIC_EVENT = {
	["GROUP_ROSTER_UPDATE"] = "PARTY_MEMBERS_CHANGED"
}

-- Modified Methods
function Frame.__index:RegisterEvent(Event)
	local Self = self

	if ( CLASSIC_EVENT[Event] ) then
		-- Add the frame to our callback storage for the 3.3.5a event, then listen through our OnEvent handler, if fired then loop through all frames cached for that event, then do GetScript("OnEvent") and fire our CLASSIC event.
	else
		_RegisterEvent(Self, Event)
	end
end

-- OnEvent
EventHandler:RegisterAllEvents()
EventHandler:SetScript("OnEvent", function(Self, ...)
	print("Event!",...)
end)













--[[function Compat_Register_Event(Event)
	local CompatEvent = Compat_Register_Events[Event]

	return (CompatEvent or Event)
end

function Compat_OnEvent_Event(Event)
	local CompatEvent = Compat_OnEvent_Events[Event]

	return (CompatEvent or Event)
end]]