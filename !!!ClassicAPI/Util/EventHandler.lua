--[[  DEV NOTES

	This needs to be optimized.

]]

local TableRemove = table.remove
local TableInsert = table.insert
local BitBand = bit.band
local IsType = type

local EventHandler = CreateFrame("Frame")
local MetaFrame = getmetatable(EventHandler)
local MetaButton = getmetatable(CreateFrame("Button"))

-- Original Methods
local ___RegisterEvent = EventHandler.RegisterEvent
local ___UnregisterEvent = EventHandler.UnregisterEvent

local EVENT = {}
local COMPAT_EVENT_REGISTER
local COMPAT_EVENT_TRIGGER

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

local function CAPI_EventHandler_Unregister(Function, Event)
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
			___UnregisterEvent(EventHandler, Event)
		end
	end
end

local function CAPI_EventHandler_Register(Function, Event)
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
	___RegisterEvent(EventHandler, Event)
end

local function CAPI_EventHandler_OnEvent(Self, Event, ...)
	-- Do we have callback data?
	local Callback, CallbackTotal = EventData(nil, Event)
	if ( not Callback ) then
		return
	end

	-- Pass classic event back to callback (OnEvent)
	-- The only problem with this is if we do want to trigger normal events like PARTY_MEMBERS_CHANGED, but it will convert it to GROUP_ROSTER_CHANGED
	-- Right now there is no way to tell what the original event was
	local CompactTriggerEvent = COMPAT_EVENT_TRIGGER[Event]
	if ( CompactTriggerEvent and IsEventRegistered(CompactTriggerEvent) ) then
		Event = CompactTriggerEvent

		-- Check for special trigger function
		local TriggerFunc = EventHandler[CompactTriggerEvent.."_TRIGGER"]
		if ( TriggerFunc ) then
			TriggerFunc(Self, Event, ...)
		end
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

EventHandler:SetScript("OnEvent", CAPI_EventHandler_OnEvent)

--[[

	METHOD OVERRIDE

]]
local function Method_RegisterEvent(Self, Event)
	local CompatRegisterEvent = COMPAT_EVENT_REGISTER[Event]

	if ( CompatRegisterEvent ) then
		-- This is a identified classic event...
		-- Add the frame to our callback storage for the 3.3.5a event, then listen through our OnEvent handler
		-- if fired then loop through all frames cached for that event, then do GetScript("OnEvent") and fire our CLASSIC event.

		local FrameOnEvent = Self:GetScript("OnEvent")
		if ( FrameOnEvent ) then

			-- If we have a special "register" function, mostly used for libraries to emulate events.
			local RegisterFunc = EventHandler[Event.."_REGISTER"]
			if ( RegisterFunc ) then
				RegisterFunc(nil, Self)
			end

			if ( IsType(CompatRegisterEvent) == "table" ) then
				for i=1,#CompatRegisterEvent do
					-- Register callback
					CAPI_EventHandler_Register(FrameOnEvent, CompatRegisterEvent[i])
				end
			else
				-- Register callback
				CAPI_EventHandler_Register(FrameOnEvent, CompatRegisterEvent)
			end
		end
	else
		-- This is a normal register, non-classic specific event.
		___RegisterEvent(Self, Event)
	end
end

local function Method_UnregisterEvent(Self, Event)
	local CompatUnregisterEvent = COMPAT_EVENT_REGISTER[Event]

	if ( CompatUnregisterEvent ) then
		-- This is a identified classic event...

		-- If we have a special "unregister" function, mostly used for libraries to emulate events.
		local UnregisterFunc = EventHandler[Event.."_UNREGISTER"]
		if ( UnregisterFunc ) then
			UnregisterFunc(nil, Self)
		end

		if ( IsType(CompatUnregisterEvent) == "table" ) then
			for i=1,#CompatUnregisterEvent do
				CAPI_EventHandler_Unregister(FrameOnEvent, CompatUnregisterEvent[i])
			end
		else
			CAPI_EventHandler_Unregister(FrameOnEvent, CompatUnregisterEvent)
		end
	else
		-- This is a normal unregister, non-classic specific event.
		___UnregisterEvent(Self, Event)
	end
end

function MetaFrame.__index:RegisterEvent( ... ) Method_RegisterEvent( self, ... ) end
function MetaButton.__index:RegisterEvent( ... ) Method_RegisterEvent( self, ... ) end
function MetaFrame.__index:UnregisterEvent( ... ) Method_UnregisterEvent( self, ... ) end
function MetaButton.__index:UnregisterEvent( ... ) Method_UnregisterEvent( self, ... ) end

--[[

	RegisterUnitEvent Emulation

]]

local function Method_RegisterUnitEvent(Self, Event, Unit1, Unit2)
	-- TODO: Expand units to be unlimited
	local RegisterUnitEvent = Self.___RegisterUnitEvent

	if ( not RegisterUnitEvent ) then
		-- Create a child frame to attach our unit-only onevent.
		RegisterUnitEvent = CreateFrame("Frame")
		Self.___RegisterUnitEvent = RegisterUnitEvent

		-- Create unit-only onevent.
		-- This will relay all valid info back to original onevent.
		RegisterUnitEvent:SetScript("OnEvent", function(_, Event, ...)
			local EventData = RegisterUnitEvent[Event]
			if ( EventData ) then
				local Unit = ...
				if ( EventData.Unit1 == Unit or EventData.Unit2 == Unit ) then
					local OnEvent = Self:GetScript("OnEvent")
					if ( OnEvent ) then
						OnEvent(Self, Event, ...)
					end
				end
			end
		end)

		-- Replace THIS frames unregister event, so if called we can remove our unit event if needed.
		Self.___UnregisterEvent = Self.UnregisterEvent
		Self.UnregisterEvent = function(...)
			local _, Event = ...
			if ( RegisterUnitEvent[Event] ) then
				RegisterUnitEvent:UnregisterEvent(Event)
				RegisterUnitEvent[Event] = nil
			end

			Self:___UnregisterEvent(Self, Event)
		end
	end

	local UnitEvent = RegisterUnitEvent[Event]
	if ( not UnitEvent ) then
		UnitEvent = {}
		RegisterUnitEvent[Event] = UnitEvent
		RegisterUnitEvent:RegisterEvent(Event)
	end

	UnitEvent.Unit1 = Unit1
	if ( Unit2 ) then
		UnitEvent.Unit2 = Unit2
	end
end

function MetaFrame.__index:RegisterUnitEvent( ... ) Method_RegisterUnitEvent( self, ... ) end
function MetaButton.__index:RegisterUnitEvent( ... ) Method_RegisterUnitEvent( self, ... ) end

--[[

	Heal Prediction Event Emulation

]]

local HEALCOMM
local GUID_PLAYER
local UHP = "UNIT_HEAL_PREDICTION"
local UHP_UNITS = {"player", "target", "focus", "pet", "party1", "party2", "party3", "party4"}

local function UNIT_HEAL_PREDICTION(Self, Event, GUID, ...)
	local IsGrouped = IsInGroup()
	local IsRaid = (IsGrouped) and IsInRaid()

	for i=1,#UHP_UNITS do
		if ( (not IsGrouped and i > 4) or (not IsRaid and i > 8) ) then
			return
		end

		local UnitID = UHP_UNITS[i]

		if ( UnitGUID(UnitID) == GUID ) then
			CAPI_EventHandler_OnEvent(Self, Event, UnitID)
		end
	end
end

local function HealComm_HealStarted(Self, Event, SrcGUID, SpellID, Type, EndTime, ...)
	if ( SrcGUID == GUID_PLAYER and BitBand(Type, HEALCOMM.CASTED_HEALS) > 0 ) then
		UNIT_HEAL_PREDICTION(Self, UHP, ...)
	end
end

local function HealComm_ModifierChanged(Self, Event, SrcGUID)
	UNIT_HEAL_PREDICTION(Self, UHP, SrcGUID)
end

function EventHandler:UNIT_HEAL_PREDICTION_REGISTER(Self)
	if ( HEALCOMM == nil ) then
		HEALCOMM = LibStub:GetLibrary("LibHealComm-4.0", true) or false

		for i=1,40 do
			TableInsert(UHP_UNITS, "raid"..i)
		end
	end

	if ( HEALCOMM ) then
		GUID_PLAYER = UnitGUID("player")

		Self.HealComm_HealStarted = HealComm_HealStarted
		Self.HealComm_ModifierChanged = HealComm_ModifierChanged

		HEALCOMM.RegisterCallback(Self, "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(Self, "HealComm_HealDelayed", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(Self, "HealComm_HealUpdated", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(Self, "HealComm_HealStopped", "HealComm_HealStarted")
	end
end

function EventHandler:UNIT_HEAL_PREDICTION_UNREGISTER(Self)
	if ( HEALCOMM ) then
		HEALCOMM.UnregisterCallback(Self, "HealComm_HealStarted")
		HEALCOMM.UnregisterCallback(Self, "HealComm_HealDelayed", "HealComm_HealStarted")
		HEALCOMM.UnregisterCallback(Self, "HealComm_HealUpdated", "HealComm_HealStarted")
		HEALCOMM.UnregisterCallback(Self, "HealComm_HealStopped", "HealComm_HealStarted")

		Self.HealComm_HealStarted = nil
		Self.HealComm_ModifierChanged = nil
	end
end

-- Cross refrence event names.
COMPAT_EVENT_REGISTER = {
	["GROUP_ROSTER_UPDATE"] = {
		"PARTY_MEMBERS_CHANGED",
		"RAID_MEMBERS_CHANGED",
	},

	["UNIT_HEAL_PREDICTION"] = 1,
	["INSPECT_READY"] = 1,
}

COMPAT_EVENT_TRIGGER = {
	["PARTY_MEMBERS_CHANGED"] = "GROUP_ROSTER_UPDATE",
	["RAID_MEMBERS_CHANGED"] = "GROUP_ROSTER_UPDATE",
	["INSPECT_TALENT_READY"] = "INSPECT_READY",
}