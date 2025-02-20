local _, Private = ...

local UnitRace = UnitRace
local UnitIsTapped = UnitIsTapped
local UnitIsConnected = UnitIsConnected
local UnitIsTappedByPlayer = UnitIsTappedByPlayer
local GetPlayerMapPosition = GetPlayerMapPosition
local UnitIsTappedByAllThreatList = UnitIsTappedByAllThreatList

function UnitDistanceSquared(Unit)
	if ( UnitIsConnected(Unit) ) then
		local PX, PY = GetPlayerMapPosition("player")
		local UX, UY = GetPlayerMapPosition(Unit)
		return CalculateDistance(PX, PY, UX, UY) * 100000, true
	end
	return 0, false
end

function UnitIsTapDenied(Unit)
	return UnitIsTapped(Unit) and not UnitIsTappedByPlayer(Unit) and not UnitIsTappedByAllThreatList(Unit)
end

function UnitShouldDisplayName(Unit)
	return Unit
end

function UnitNameplateShowsWidgetsOnly(Unit)
	return false
end

function C_UnitCastingInfo(Unit)
	local Name, Rank, Text, Texture, StartTime, EndTime, IsTradeskill, Cast, Interruptable, SpellID = UnitCastingInfo(Unit)
	return Name, Text, Texture, StartTime, EndTime, IsTradeskill, Cast, Interruptable, SpellID
end

function C_UnitChannelInfo(Unit)
	local Name, Rank, Text, Texture, StartTime, EndTime, IsTradeskill, Interruptable, SpellID = UnitChannelInfo(Unit)
	return Name, Text, Texture, StartTime, EndTime, IsTradeskill, Interruptable, SpellID
end

function C_UnitRace(Unit)
	local Name, File = UnitRace(Unit)
	return Name, File, C_CreatureInfo.GetRaceInfo(File, true)
end

function UnitFullName(Unit)
	local Name, Realm = UnitName(Unit)

	if ( Unit == "player" ) then
		Realm = GetNormalizedRealmName()
	end

	return Name, Realm
end

UnitPhaseReason = Private.Void -- return 0 -- Phasing -- If in instance?

--[[
	EventHandler: UNIT_CONNECTION
]]

--[[local UNIT_CONNECTION_STATUS

local function UNIT_CONNECTION_TRIGGER(_, Event, UnitID, Connected)
	if ( not Connected ) then -- HACK: Prevent continuation within Handler, only callback after we add "Connected" to payload.
		local Connected = UnitIsConnected(UnitID) and true or false

		if ( Connected ~= UNIT_CONNECTION_STATUS[UnitID] ) then
			EventHandler_Fire(nil, "UNIT_CONNECTION", UnitID, Connected)
			UNIT_CONNECTION_STATUS[UnitID] = Connected or nil
		end

		return false
	end
end

function EventHandler:UNIT_CONNECTION_REGISTER()
	if ( not UNIT_CONNECTION_STATUS ) then
		UNIT_CONNECTION_STATUS = {}
	end
end

function EventHandler:UNIT_CONNECTION_UNREGISTER()
	UNIT_CONNECTION_STATUS = nil
end

_("UNIT_CONNECTION", "UNIT_FACTION")]]