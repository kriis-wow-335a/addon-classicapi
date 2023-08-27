local IsType = type
local BitBand = bit.band
local UnitGUID = UnitGUID
local TableRemove = table.remove
local TableInsert = table.insert
local GetMetaTable = getmetatable
local HookSecureFunc = hooksecurefunc
local GetNumPartyMembers = GetNumPartyMembers
local GetNumRaidMembers = GetNumRaidMembers

local EventHandler = CreateFrame("Frame")
local ___RegisterEvent = EventHandler.RegisterEvent
local ___UnregisterEvent = EventHandler.UnregisterEvent

local EVENT = {}
local CLASSIC_EVENT
local HANDLER_EVENT

--[[

	CALLBACK SYSTEM

]]

local function EventHandler_Unregister(Self, Function, Event, Event2)
	local EventData = EVENT[Event]

	if ( EventData ) then
		local EventTotal = #EventData
		if ( EventTotal > 1 ) then
			for i=1,EventTotal do
				if ( EventData[i].Func == Function ) then
					TableRemove(EventData, i)
					return
				end
			end
		end

		EVENT[Event] = nil
		___UnregisterEvent(EventHandler, Event2)

		local UnregisterFunc = EventHandler[Event.."_UNREGISTER"]
		if ( UnregisterFunc ) then
			UnregisterFunc(nil, Self)
		end
	end
end

local function EventHandler_Register(Self, Function, Event, Event2)
	local EventData = EVENT[Event]

	if ( not EventData ) then
		local Create = {}
		EVENT[Event] = Create
		EventData = Create
	else
		for i=1,#EventData do
			if ( EventData[i].Func == Function ) then
				return
			end
		end
	end

	TableInsert(EventData, {Func = Function, Self = Self})
	___RegisterEvent(EventHandler, Event2)
end

local function EventHandler_Event(Self, Event, ...)
	Event = HANDLER_EVENT[Event] or Event

	local TriggerFunc = EventHandler[Event.."_TRIGGER"]
	if ( TriggerFunc and TriggerFunc(nil, Self, Event, ...) == false ) then
		return
	end

	local EventData = EVENT[Event]
	for i=1,#EventData do
		local Callback = EventData[i]
		Callback.Func(Callback.Self, Event, ...)
	end
end
EventHandler:SetScript("OnEvent", EventHandler_Event)

--[[

	METHOD REPLACEMENT 

]]
local function Method_RegisterEvent(Self, Event)
	local ClassicEvent = CLASSIC_EVENT[Event]

	if ( ClassicEvent ) then
		local OnEvent = Self:GetScript("OnEvent")

		if ( OnEvent ) then
			local RegisterFunc = EventHandler[Event.."_REGISTER"]
			if ( RegisterFunc and RegisterFunc(nil, Self) == false ) then
				return
			end

			if ( IsType(ClassicEvent) == "table" ) then
				for i=1,#ClassicEvent do
					EventHandler_Register(Self, OnEvent, Event, ClassicEvent[i])
				end
			else
				EventHandler_Register(Self, OnEvent, Event, ClassicEvent)
			end
		end
	end
end

local function Method_UnregisterEvent(Self, Event)
	local ClassicEvent = CLASSIC_EVENT[Event]

	if ( ClassicEvent ) then
		local OnEvent = Self:GetScript("OnEvent")

		if ( OnEvent ) then
			if ( IsType(ClassicEvent) == "table" ) then
				for i=1,#ClassicEvent do
					EventHandler_Unregister(Self, OnEvent, Event, ClassicEvent[i])
				end
			else
				EventHandler_Unregister(Self, OnEvent, Event, ClassicEvent)
			end
		end
	end
end

local function Method_RegisterUnitEvent(Self, Event, Unit1, Unit2)
	-- TODO: Expand units to be unlimited!
	local RegisterUnitEvent = Self.___RegisterUnitEvent

	if ( not RegisterUnitEvent ) then
		RegisterUnitEvent = CreateFrame("Frame")
		Self.___RegisterUnitEvent = RegisterUnitEvent

		RegisterUnitEvent:SetScript("OnEvent", function(_, Event, ...)
			local RegisteredUnit = RegisterUnitEvent[Event]
			if ( EventData ) then
				local Unit = ...
				if ( RegisteredUnit[1] == Unit or RegisteredUnit[2] == Unit ) then
					local OnEvent = Self:GetScript("OnEvent")
					if ( OnEvent ) then
						OnEvent(Self, Event, ...)
					end
				end
			end
		end)

		HookSecureFunc(Self, "UnregisterEvent", function(_, Event)
			if ( RegisterUnitEvent[Event] ) then
				RegisterUnitEvent[Event] = nil
				___UnregisterEvent(RegisterUnitEvent, Event) -- Prevent extra method call.
			end
		end)
	end

	local RegisteredUnit = RegisterUnitEvent[Event]
	if ( not RegisteredUnit ) then
		RegisteredUnit = {}
		RegisterUnitEvent[Event] = RegisteredUnit
		RegisterUnitEvent:RegisterEvent(Event)
	end

	RegisteredUnit[1] = Unit1
	if ( Unit2 ) then
		RegisteredUnit[2] = Unit2
	end
end

-- To secure peace is to prepare for war.
local FrameMeta = GetMetaTable(EventHandler).__index
local ButtonMeta = GetMetaTable(CreateFrame("Button")).__index
FrameMeta.RegisterUnitEvent = Method_RegisterUnitEvent
ButtonMeta.RegisterUnitEvent = Method_RegisterUnitEvent
HookSecureFunc(FrameMeta, "RegisterEvent", Method_RegisterEvent)
HookSecureFunc(FrameMeta, "UnregisterEvent", Method_UnregisterEvent)
HookSecureFunc(ButtonMeta, "RegisterEvent", Method_RegisterEvent)
HookSecureFunc(ButtonMeta, "UnregisterEvent", Method_UnregisterEvent)

--[[

	UNIT_HEAL_PREDICTION EMULATION

]]

local HEALCOMM
local HEALCOMM_GUID_PLAYER
local UHP = "UNIT_HEAL_PREDICTION"
local UHP_UNITS = {"player", "target", "focus", "pet", "party1", "party2", "party3", "party4"}

local function UNIT_HEAL_PREDICTION(Self, Event, GUID, ...)
	local IsParty = (GetNumPartyMembers() > 0)
	local IsRaid = (GetNumRaidMembers() > 0)

	for i=1,#UHP_UNITS do
		if ( (not IsParty and i > 4) or (not IsRaid and i > 8) ) then
			return
		end

		local UnitID = UHP_UNITS[i]

		if ( UnitGUID(UnitID) == GUID ) then
			EventHandler_Event(Self, Event, UnitID)
		end
	end
end

local function HealComm_HealStarted(Self, Event, SrcGUID, SpellID, Type, EndTime, ...)
	if ( SrcGUID == HEALCOMM_GUID_PLAYER and BitBand(Type, HEALCOMM.CASTED_HEALS) > 0 ) then
		UNIT_HEAL_PREDICTION(Self, UHP, ...)
	end
end

local function HealComm_ModifierChanged(Self, Event, SrcGUID)
	UNIT_HEAL_PREDICTION(Self, UHP, SrcGUID)
end

function EventHandler:UNIT_HEAL_PREDICTION_REGISTER(Self)
	if ( HEALCOMM == nil ) then
		HEALCOMM = LibStub:GetLibrary("LibHealComm-4.0", true) or false

		if ( HEALCOMM ) then
			HEALCOMM_GUID_PLAYER = UnitGUID("player")

			for i=1,40 do
				TableInsert(UHP_UNITS, "raid"..i)
			end
		end
	end

	local EH = EventHandler
	if ( HEALCOMM and not EH.HealComm_HealStarted) then
		EH.HealComm_HealStarted = HealComm_HealStarted
		EH.HealComm_ModifierChanged = HealComm_ModifierChanged

		HEALCOMM.RegisterCallback(EH, "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(EH, "HealComm_HealDelayed", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(EH, "HealComm_HealUpdated", "HealComm_HealStarted")
		HEALCOMM.RegisterCallback(EH, "HealComm_HealStopped", "HealComm_HealStarted")
	end
end

function EventHandler:UNIT_HEAL_PREDICTION_UNREGISTER(Self)
	local EH = EventHandler
	if ( HEALCOMM and EH.HealComm_HealStarted ) then
		HEALCOMM.UnregisterCallback(EH, "HealComm_HealStarted")
		HEALCOMM.UnregisterCallback(EH, "HealComm_HealDelayed")
		HEALCOMM.UnregisterCallback(EH, "HealComm_HealUpdated")
		HEALCOMM.UnregisterCallback(EH, "HealComm_HealStopped")

		EH.HealComm_HealStarted = nil
		EH.HealComm_ModifierChanged = nil
	end
end

function EventHandler:GROUP_ROSTER_UPDATE_TRIGGER(Self, Event, ...)
	if ( Event == "PARTY_MEMBERS_CHANGED" and GetNumRaidMembers() > 0 ) then
		-- Fire "GROUP_ROSTER_UPDATE" for "RAID_ROSTER_UPDATE" if in raid.
		return false
	end
end

--[[

	EVENT SUPPORT

]]

CLASSIC_EVENT = {
	["GROUP_ROSTER_UPDATE"] = {"PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE"},
	["INSPECT_READY"] = "INSPECT_TALENT_READY",
	[UHP] = UHP,
}

HANDLER_EVENT = {
	["PARTY_MEMBERS_CHANGED"] = "GROUP_ROSTER_UPDATE",
	["RAID_ROSTER_UPDATE"] = "GROUP_ROSTER_UPDATE",
	["INSPECT_TALENT_READY"] = "INSPECT_READY",
}