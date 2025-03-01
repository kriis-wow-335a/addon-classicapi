local _, Private = ...

local _G = _G
local UnitName = UnitName
local UnitRace = UnitRace
local UnitClass = UnitClass
local UnitIsEnemy = UnitIsEnemy
local UnitInRange = UnitInRange
local UnitIsTapped = UnitIsTapped
local IsItemInRange = IsItemInRange
local UnitIsConnected = UnitIsConnected
local UnitIsTappedByPlayer = UnitIsTappedByPlayer
local GetPlayerMapPosition = GetPlayerMapPosition
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local UnitIsTappedByAllThreatList = UnitIsTappedByAllThreatList

local EventHandler = Private.EventHandler
local EventHandler_Fire = EventHandler.Fire

local GTCOMM

function C_UnitInRange(Unit)
	return IsItemInRange((UnitIsEnemy(Unit, "player") and 28767 or 34471), Unit) == 1, true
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

function C_UnitGroupRolesAssigned(Unit)
	-- For 3.3.5 roles are assigned only for LFG, so the API UnitGroupRolesAssigned works only for LFG
	-- For LFG, do not need to use third-party methods to define a role that is not always defined correctly.
	if ( GTCOMM == nil and LibStub ) then
		GTCOMM = LibStub:GetLibrary("LibGroupTalents-1.0", true) or false
	end

	local Role, Tank, Healer, Damage
	local _, Class = UnitClass(Unit)

	if ( Class ~= "HUNTER" and Class ~= "ROGUE" and Class ~= "MAGE" and Class ~= "WARLOCK" ) then
		Tank, Healer, Damage = UnitGroupRolesAssigned(Unit)
		if ( not (Tank or Healer or Damage) ) then
			Role = (GTCOMM) and GTCOMM:GetUnitRole(Unit)
		end
	end

	if ( Role == "tank" or Tank ) then
		return "TANK"
	elseif ( Role == "healer" or Healer ) then
		return "HEALER"
	elseif ( Role == "damage" or Damage ) then
		return "DAMAGER"
	else
		return "NONE"
	end
end

_G.UnitShouldDisplayName = Private.True
_G.UnitPhaseReason = Private.Void
_G.UnitInPhase = Private.True

--[[ EventHandler: PLAYER_ROLES_ASSIGNED ]]

local function LibGroupTalents_RoleChange(_, _, _, Unit)
	EventHandler_Fire(nil, "PLAYER_ROLES_ASSIGNED", Unit) -- This shouldn't have a payload, but what will it hurt?
end

function EventHandler:PLAYER_ROLES_ASSIGNED_REGISTER()
	if ( GTCOMM == nil and LibStub ) then
		GTCOMM = LibStub:GetLibrary("LibGroupTalents-1.0", true) or false
	end

	if ( GTCOMM and not EventHandler.LibGroupTalents_RoleChange ) then
		EventHandler.LibGroupTalents_RoleChange = LibGroupTalents_RoleChange

		GTCOMM.RegisterCallback(EventHandler, "LibGroupTalents_RoleChange")
	end
end

function EventHandler:PLAYER_ROLES_ASSIGNED_UNREGISTER()
	if ( GTCOMM and EventHandler.LibGroupTalents_RoleChange ) then
		GTCOMM.UnregisterCallback(EventHandler, "HealComm_HealStarted")

		EventHandler.LibGroupTalents_RoleChange = nil
	end
end

EventHandler.AddEvent("PLAYER_ROLES_ASSIGNED")

--[[ EventHandler: UNIT_CONNECTION ]]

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

EventHandler_AddEvent("UNIT_CONNECTION", "UNIT_FACTION")]]