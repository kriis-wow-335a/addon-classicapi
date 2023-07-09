local PickupSpell = PickupSpell
local GetSpellName  = GetSpellName
local GetSpellInfo = GetSpellInfo

function PickupSpellBookItem(id, bookType)
	return PickupSpell(id, bookType)
end

function GetSpellBookItemName(id, bookType)
	return GetSpellName(id, bookType)
end

function GetSpellDescription(spellID)
	--[[

	local scanTip = CreateFrame("GameTooltip", "CBMTSpellLoggerSpellScanTooltip", UIParent, "GameTooltipTemplate")
	local scanLine
	local function GetSpellTooltipText(spellID)
		scanTip:SetOwner(UIParent, "ANCHOR_NONE")
		scanTip:SetSpellByID(spellID)
		scanLine = CBMTSpellLoggerSpellScanTooltipTextLeft3
		local t = scanLine:GetText()
		if (not t) then return end
		if (t == SPELL_CAST_TIME_INSTANT_NO_MANA) or (t:find(SPELL_CAST_TIME_SEC:gsub("%%%.3g", "%d+"))) then
			scanLine = CBMTSpellLoggerSpellScanTooltipTextLeft4
		end
		local r=scanLine:GetText():match("[ ]*(.+)")
		scanTip:Hide()
		return r
	end

	]]
end

function C_GetSpellTexture(spell, bookType)
	local _, icon
	if ( bookType ) then
		icon = GetSpellTexture(spell, bookType)
	else
		_, _, icon = GetSpellInfo(spell)
	end
	return icon
end

function C_GetSpellInfo(spell)
	local name, rank, icon, cost, isFunnel, powerType, castTime, minRange, maxRange
	if ( spell ) then
		name, rank, icon, cost, isFunnel, powerType, castTime, minRange, maxRange = GetSpellInfo(spell)
	end
	return name, rank, icon, castTime, minRange, maxRange
end