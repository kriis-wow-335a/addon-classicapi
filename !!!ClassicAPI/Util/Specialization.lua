local _, Private = ...

local UnitGUID = UnitGUID
local UnitIsVisible = UnitIsVisible
local HookSecureFunc = hooksecurefunc
local UnitIsConnected = UnitIsConnected
local CheckInteractDistance = CheckInteractDistance

local EventHandler = Private.EventHandler
local EventHandler_Fire = EventHandler.Fire

--[[ EventHandler: INSPECT_READY ]]

local QueuedGUID

local function InspectNotify(Unit)
	local GUID = UnitGUID(Unit)
	if ( GUID and UnitIsVisible(Unit) and UnitIsConnected(Unit) and CheckInteractDistance(Unit, 1) ) then
		QueuedGUID = GUID
	end
end

local function ClearQueuedInspect()
	QueuedGUID = nil
end

local function InspectReady(Event)
	if ( QueuedGUID ) then
		EventHandler_Fire(nil, "INSPECT_READY", QueuedGUID)
		QueuedGUID = nil
	end
end

EventHandler.Define("Event", "INSPECT_READY")
HookSecureFunc("NotifyInspect", InspectNotify)
HookSecureFunc("ClearInspectPlayer", ClearQueuedInspect)
Private.Frame:RegisterEventCallback("INSPECT_TALENT_READY", InspectReady)