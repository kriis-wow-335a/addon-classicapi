local _, Private = ...

local _G = _G
local C_Spell = C_Spell
local BOOKTYPE_PET = BOOKTYPE_PET
local BOOKTYPE_SPELL = BOOKTYPE_SPELL

local C_SpellBook = C_SpellBook or {}

function C_SpellBook.GetSpellBookItemTexture(SlotIndex, SpellBank)
	local Texture = C_Spell.GetSpellTexture(SlotIndex, (SpellBank == 1 or SpellBank == BOOKTYPE_PET) and BOOKTYPE_PET or BOOKTYPE_SPELL)
	return Texture
end

C_SpellBook.HasPetSpells = HasPetSpells
C_SpellBook.PickupSpellBookItem = PickupSpell
C_SpellBook.GetSpellBookItemName = GetSpellName
C_SpellBook.GetSpellLinkFromSpellID = GetSpellLink

-- Global
_G.C_SpellBook = C_SpellBook
_G.PickupSpellBookItem = C_SpellBook.PickupSpellBookItem
_G.GetSpellBookItemName = C_SpellBook.GetSpellBookItemName