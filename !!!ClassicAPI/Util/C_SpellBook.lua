local _, Private = ...

local _G = _G

local Tooltip = Private.Tooltip

local C_SpellBook = C_SpellBook or {}

function C_SpellBook.GetSpellBookItemName(ID, BookType)
	-- Only exists in 11.0+, but we add it for the rizz... and it's globally useful.
	Tooltip:ClearLines()
	if ( BookType ) then
		Tooltip:SetSpell(ID, BookType)
	else
		Tooltip:SetHyperlink(C_SpellBook.GetSpellLinkFromSpellID(ID))
	end
	return Tooltip:GetSpell()
end

C_SpellBook.HasPetSpells = HasPetSpells
C_SpellBook.GetSpellLinkFromSpellID = GetSpellLink
C_SpellBook.PickupSpellBookItem = PickupSpell

-- Global
_G.C_SpellBook = C_SpellBook
_G.PickupSpellBookItem = C_SpellBook.PickupSpellBookItem
_G.GetSpellBookItemName = C_SpellBook.GetSpellBookItemName