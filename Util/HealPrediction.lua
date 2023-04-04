local UnitGUID = UnitGUID
local bitband = bit.band

local HealComm = LibStub:GetLibrary("LibHealComm-4.0", true)

local HealCommIncoming = 3
local HealCommEndTime
function C_UNIT_HEAL_PREDICTION(self, func)
	if ( HealComm and func ) then
		local HealCommFunc = {}
		local PlayerGUID = UnitGUID("player")

		HealCommFunc["callback"] = func

		function HealCommFunc:HealComm_HealStarted(Event, SrcGUID, SpellID, Type, EndTime, ...)
			if ( SrcGUID == PlayerGUID and bitband(Type, HealComm.CASTED_HEALS) > 0 ) then
				HealCommFunc:callback(self, "UNIT_HEAL_PREDICTION", ...)
			end
		end

		function HealCommFunc:HealComm_ModifierChanged(Event, SrcGUID)
			HealCommFunc:callback(self, "UNIT_HEAL_PREDICTION", SrcGUID)
		end

		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealDelayed", "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealUpdated", "HealComm_HealStarted")
		HealComm.RegisterCallback(HealCommFunc, "HealComm_HealStopped", "HealComm_HealStarted")
		--HealComm.RegisterCallback(HealCommFunc, "HealComm_ModifierChanged")
		--HealComm.RegisterCallback(HealCommFunc, "HealComm_GUIDDisappeared", "HealComm_ModifierChanged")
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

		-- OLD
		-- return HealComm:GetCasterHealAmount(healer, HealComm.CASTED_HEALS, GetTime() + 5)
		--return HealComm:GetHealAmount(Unit, HealComm.ALL_HEALS, GetTime() + 5)
	end
end

function UnitGetTotalAbsorbs(unit)
	return 0
end

function UnitGetTotalHealAbsorbs(unit)
	return 0
end

local LibResComm = LibStub:GetLibrary("LibResComm-1.0", true)
function UnitHasIncomingResurrection(unit)
	if ( unit and LibResComm ) then
		return LibResComm:IsUnitBeingRessed(UnitName(unit))
	end
end