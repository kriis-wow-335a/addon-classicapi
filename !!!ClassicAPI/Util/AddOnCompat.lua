--[[
	Known problematic addons and solutions.
]]

local _G = _G
local Select = select
local Processor, DB

local function Handler(Self, Event, AddOn)
	if ( Event == "ADDON_LOADED" ) then
		local Compat = DB[AddOn]
		if ( Compat ) then
			for Name, Func in pairs(Compat) do
				_G[Name] = Func
			end
		end
	else
		DB = nil
		Self:UnregisterEvent(Event)
		Self:UnregisterEvent("ADDON_LOADED")
		Self:SetScript("OnEvent", nil)
	end
end

local function Process(AddOn, Ref, ...)
	if ( GetAddOnInfo(AddOn) ) then
		if ( not Processor ) then
			DB = {}
			Processor = CreateFrame("Frame")
			Processor:SetScript("OnEvent", Handler)
			Processor:RegisterEvent("ADDON_LOADED")
			Processor:RegisterEvent("PLAYER_LOGIN")
		end

		local Compat = DB[AddOn]
		if ( not Compat ) then
			if ( Ref and DB[Ref] ) then
				DB[AddOn] = DB[Ref]
				return
			end

			Compat = {}
			DB[AddOn] = Compat
		end

		for i=1, Select("#", ...) do
			local Func = Select(i, ...)
			Compat[Func] = _G[Func]
		end
	end
end

-- COMPATIBILITY

Process("WeakAuras", nil, "IsInGroup", "IsInRaid", "GetNumGroupMembers")
Process("Details", "WeakAuras", "IsInGroup", "IsInRaid", "GetNumGroupMembers")