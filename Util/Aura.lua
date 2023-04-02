local UnitAura = UnitAura
local UnitBuff = UnitBuff
local UnitDebuff = UnitDebuff

local LibAura = LibStub:GetLibrary("LibCUFAuras-1.0", true)

function UnitHasAura(unit, index, filter)
	local name, rank, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId = UnitAura(unit, index, filter)
	return name, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId
end

function UnitHasBuff(unit, index, filter)
	local name, rank, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId = UnitBuff(unit, index, filter)
	return name, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId
end

function UnitHasDebuff(unit, index, filter)
	local name, rank, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId = UnitDebuff(unit, index, filter)
	return name, icon, count, debuffType, duration, expirationTime, caster, isStealable, shouldConsolidate, spellId
end

function CompactUnitFrame_UtilShouldDisplayDebuff(unit, index, filter)
	local name, icon, count, debuffType, duration, expirationTime, unitCaster, canStealOrPurge, _, spellId, canApplyAura, isBossAura = UnitHasDebuff(unit, index, filter)

	local hasCustom, alwaysShowMine, showForMySpec = SpellGetVisibilityInfo(spellId, UnitAffectingCombat("player") and "RAID_INCOMBAT" or "RAID_OUTOFCOMBAT")
	if ( hasCustom ) then
		return showForMySpec or (alwaysShowMine and (unitCaster == "player" or unitCaster == "pet" or unitCaster == "vehicle") )   --Would only be "mine" in the case of something like forbearance.
	else
		return true
	end
end

function SpellIsPriorityAura(spellId)
	if ( LOSS_OF_CONTROL_STORAGE ) then
		return LOSS_OF_CONTROL_STORAGE[spellId] and true
	end

	return false
end

function SpellIsSelfBuff(spellId)
	local info
	if ( LibAura ) then
		info = LibAura:SpellIsSelfBuff(spellId)

		if ( info ) then
			 return info.appliesOnlyYourself
		end
	end

	return false
end

function SpellGetVisibilityInfo(spellId, visType)
	if ( LibAura ) then
		return LibAura:SpellGetVisibilityInfo(spellId, visType)
	end

	return false
end

function UnitAuraBySlot(unit, slot)
	if ( unit and LibAura ) then
		return LibAura:UnitAuraBySlot(unit, slot)
	end
end

function UnitAuraSlots(unit, filter, maxCount, continuationToken)
	if ( unit and LibAura ) then
		return LibAura:UnitAuraSlots(unit, filter, maxCount, continuationToken)
	end
end