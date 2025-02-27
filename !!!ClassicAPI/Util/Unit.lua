local _, Private = ...

local UnitName = UnitName
local UnitRace = UnitRace
local UnitIsEnemy = UnitIsEnemy
local UnitInRange = UnitInRange
local UnitIsTapped = UnitIsTapped
local IsSpellInRange = IsSpellInRange
local UnitIsConnected = UnitIsConnected
local UnitIsTappedByPlayer = UnitIsTappedByPlayer
local GetPlayerMapPosition = GetPlayerMapPosition
local UnitIsTappedByAllThreatList = UnitIsTappedByAllThreatList

local C_UnitInRangeSpell

function C_UnitInRange(Unit)
	if ( C_UnitInRangeSpell == nil ) then
		local _, playerClass = UnitClass("player")
		if ( playerClass == "PALADIN" ) then
			C_UnitInRangeSpell = GetSpellInfo(635)
		elseif ( playerClass == "PRIEST" ) then
			C_UnitInRangeSpell = GetSpellInfo(2050)
		elseif ( playerClass == "SHAMAN" ) then
			C_UnitInRangeSpell = GetSpellInfo(331)
		elseif ( playerClass == "DRUID" ) then
			C_UnitInRangeSpell = GetSpellInfo(5185)
		else
			C_UnitInRangeSpell = false
		end
	end

	if ( C_UnitInRangeSpell and not UnitIsEnemy("player", Unit) ) then
		return IsSpellInRange(C_UnitInRangeSpell, Unit) == 1, true
	else
		return UnitInRange(Unit), true
	end
end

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