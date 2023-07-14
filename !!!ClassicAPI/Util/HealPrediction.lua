local UnitGUID = UnitGUID
local bitband = bit.band

local HealComm = LibStub:GetLibrary("LibHealComm-4.0", true)
local HealCommIncoming = 3
local HealCommEndTime

local LibAbsorb
local LibResComm

local UHP = "UNIT_HEAL_PREDICTION"

function C_UNIT_HEAL_PREDICTION(self, func)
	if ( HealComm and func ) then
		local HealCommFunc = {}
		local PlayerGUID = UnitGUID("player")

		HealCommFunc["callback"] = func

		function HealCommFunc:HealComm_HealStarted(Event, SrcGUID, SpellID, Type, EndTime, ...)
			if ( SrcGUID == PlayerGUID and bitband(Type, HealComm.CASTED_HEALS) > 0 ) then
				HealCommFunc:callback(UHP, nil, ...)
			end
		end

		function HealCommFunc:HealComm_ModifierChanged(Event, SrcGUID)
			HealCommFunc:callback(UHP, nil, SrcGUID)
		end

		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealDelayed", "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealUpdated", "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealStopped", "HealComm_HealStarted")
	end
end

function UnitGetIncomingHeals(Unit, Healer, GUID)
	if ( Unit and HealComm ) then
		if ( not GUID ) then
			Unit = UnitGUID(Unit)

			if ( Healer ) then
				Healer = UnitGUID(Healer)
			end
		end

		return HealComm:GetHealAmount(Unit, HealComm.CASTED_HEALS, GetTime() + 5, Healer)
	end
end

function UnitGetTotalAbsorbs(Unit)
	if ( Unit ) then
		if ( LibAbsorb == nil ) then
			LibAbsorb = LibStub:GetLibrary("SpecializedAbsorbs-1.0", true) or false
		end
		return (LibAbsorb) and LibAbsorb.UnitTotal(UnitGUID(Unit)) or 0
	end
end

function UnitGetTotalHealAbsorbs(unit)
	return 0
end

function UnitHasIncomingResurrection(Unit)
	if ( Unit ) then
		if ( LibResComm == nil ) then
			LibResComm = LibStub:GetLibrary("LibResComm-1.0", true) or false
		end
		return (LibResComm) and LibResComm:IsUnitBeingRessed(UnitName(Unit)) or nil
	end
end