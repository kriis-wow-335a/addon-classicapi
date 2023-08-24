print("EventHandler")

--[[  DEV NOTES

Since this is fairly complex, lets just get it to work, then work on cleaning it up.

Hook event methods and then do a compat conversion on the events.
We hook Register Event, when certain events are passed we can then convert them.
Once they are converted we GetScript for an OnEvent, if it exists then pass the new event name.
This will be a bit of overhead, but it will work. We basically need to create our own callback system.

TODO: Implement UnitRegisterEvent here, instead of SharedMethods file.
]]

local TableRemove = table.remove

local EventHandler = CreateFrame("Frame")
local FrameMeta = getmetatable(EventHandler)

local HEALCOMM
local GUID_PLAYER

-- Original Methods
local ___RegisterEvent = EventHandler.RegisterEvent
local ___UnregisterEvent = EventHandler.UnregisterEvent

local EVENT = {}
local COMPAT_REGISTER_EVENT
local COMPAT_CALLED_EVENT

local function EventData(Type, Event)
	local Event = Event
	local EventData = EVENT[Event]

	-- Main Event
	if ( not EventData and Type == "INSERT" ) then
		local Storage = {}
		EVENT[Event] = Storage
		EventData = Storage
	end

	local DataTotal = 0
	if ( EventData ) then
		DataTotal = #EventData
	end

	-- Return the data.
	return EventData, DataTotal, Event
end

function CAPI_EventHandler_Unregister(Function, Event)
	local Event = Event
	local Callback, CallbackTotal
	Callback, CallbackTotal, Event = EventData("REMOVE", Event)

	if ( Callback ) then
		if ( CallbackTotal > 1 ) then
			for i=1,CallbackTotal do
				if ( Callback[i] == Function ) then
					Callback[i] = false
					break
				end
			end
		else
			EVENT[Event] = nil
			EventHandler:___UnregisterEvent(Event)
		end
	end
end

function CAPI_EventHandler_Register(Function, Event)
	local Index
	local Event = Event
	local Callback, CallbackTotal
	Callback, CallbackTotal, Event = EventData("INSERT", Event)

	-- Does the function already exist? If so, then don't add it.
	if ( CallbackTotal > 0 ) then
		for i=1,CallbackTotal do
			local Exists = Callback[i]
			if ( Exists == false ) then
				-- Check if we have an empty slot, if so then re-use that index.
				Index = i
				break
			elseif ( Exists == Function ) then
				-- If the function already exists in the callback system, then halt.
				return
			end
		end
	end

	if ( not Index ) then
		Index = CallbackTotal + 1
	end

	-- Add it!
	Callback[Index] = Function
	EventHandler:___RegisterEvent(Event)
end

local function OnEvent(Self, Event, ...)
	-- Do we have callback data?
	local Callback, CallbackTotal = EventData(nil, Event)
	if ( not Callback ) then
		return
	end

	-- Pass classic event back to callback (OnEvent)
	local CompactCalledEvent = COMPAT_CALLED_EVENT[Event]
	if ( CompactCalledEvent ) then
		Event = CompactCalledEvent
	end

	-- Run through every callback and fire, avoid running the loop if less than one.
	if ( CallbackTotal > 1 ) then
		for i=1,CallbackTotal do
			local Function = Callback[i]
			if ( Function ) then
				Function(Self, Event, ...)
			end
		end
	else
		Callback[1](Self, Event, ...)
	end
end

EventHandler:SetScript("OnEvent", OnEvent)

--[[

	METHOD OVERRIDE

]]
function FrameMeta.__index:RegisterEvent(Event)
	local Self = self
	local CompatRegisterEvent = COMPAT_REGISTER_EVENT[Event]

	if ( CompatRegisterEvent ) then
		-- This is a identified classic event...
		-- Add the frame to our callback storage for the 3.3.5a event, then listen through our OnEvent handler
		-- if fired then loop through all frames cached for that event, then do GetScript("OnEvent") and fire our CLASSIC event.

		local FrameOnEvent = Self:GetScript("OnEvent")
		if ( FrameOnEvent ) then

			-- If we have a special "register" function, mostly used for libraries to emulate events.
			local RegisterFunc = EventHandler["REGISTER_"..CompatRegisterEvent]
			if ( RegisterFunc ) then
				RegisterFunc()
			end

			if ( type(CompatRegisterEvent) == "table" ) then
				for i=1,#CompatRegisterEvent do
					CAPI_EventHandler_Register(FrameOnEvent, CompatRegisterEvent[i])
				end
			else
				CAPI_EventHandler_Register(FrameOnEvent, CompatRegisterEvent)
			end
		end
	else
		-- This is a normal register, non-classic specific event.
		___RegisterEvent(Self, Event)
	end
end

--[[

	Heal Prediction Event Emulation

]]

function EventHandler:REGISTER_UNIT_HEAL_PREDICTION()
	-- TODO: In order to pass unitIDs... we have to search our party for the GUID
	-- FindUnitID(GUID) in Unit.lua OR
	-- When fired we can do a GUID check on all known unitids and then fire on each of those.
	-- I can't remember exactly how this works on classic, but we will try our best.

	HEALCOMM = LibStub:GetLibrary("LibHealComm-4.0", true)

	if ( HEALCOMM ) then
		GUID_PLAYER = UnitGUID("player")

		function self:HealComm_HealStarted(Event, SrcGUID, SpellID, Type, EndTime, ...)
			if ( SrcGUID == GUID_PLAYER and BitBand(Type, HEALCOMM.CASTED_HEALS) > 0 ) then
				OnEvent(self, "UNIT_HEAL_PREDICTION", nil, ...)
			end
		end

		function HealCommFunc:HealComm_ModifierChanged(Event, SrcGUID)
			OnEvent(self, "UNIT_HEAL_PREDICTION", nil, SrcGUID)
		end

		HEALCOMM.RegisterCallback(self, "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(self, "HealComm_HealDelayed", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(self, "HealComm_HealUpdated", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(self, "HealComm_HealStopped", "HealComm_HealStarted")
	end

	CAPI_EventHandler_Unregister(UNIT_HEAL_PREDICTION, "PLAYER_ENTERING_WORLD")
end
CAPI_EventHandler_Register(UNIT_HEAL_PREDICTION, "PLAYER_ENTERING_WORLD") -- We're just going to use our callback system.

-- Cross refrence event names.
COMPAT_REGISTER_EVENT = {
	["GROUP_ROSTER_UPDATE"] = {
		"PARTY_MEMBERS_CHANGED",
		"RAID_MEMBERS_CHANGED",
	},

	["UNIT_HEAL_PREDICTION"] = 1,
	["INSPECT_READY"] = 1,
}

COMPAT_CALLED_EVENT = {
	["PARTY_MEMBERS_CHANGED"] = "GROUP_ROSTER_UPDATE",
	["RAID_MEMBERS_CHANGED"] = "GROUP_ROSTER_UPDATE"
	["INSPECT_TALENT_READY"] = "INSPECT_READY"
}