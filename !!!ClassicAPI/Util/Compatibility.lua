local AddonName = ...

local _G = _G
local Select = select
local Sort = table.sort
local Upper = string.upper
local GetAddOnInfo = GetAddOnInfo

local Processor, Cache, AddonList

local MODE_GLOBAL_RESTORE = 1
local MODE_INCOMPATIBLE_ALERT = 2
local MODE_PRELOAD_NULL = 3
local MODE_PRELOAD_NULLED = 4

local function OnEvent(Self, Event, AddOn)
	if ( Event == "ADDON_LOADED" ) then
		local Config = Cache[AddOn]
		if ( Config ) then
			for Name, Value in pairs(Config) do
				_G[Name] = (Value ~= 0) and Value or nil
			end
		end
	else
		Cache = nil
		AddonList = nil
		Self:UnregisterEvent(Event)
		Self:UnregisterEvent("ADDON_LOADED")
		Self:SetScript("OnEvent", nil)
	end
end

local function FindPreviousAddOn(AddOn)
	if ( not AddonList ) then
		local IsAddOnLoadOnDemand = IsAddOnLoadOnDemand
		local Count = 1

		AddonList = {}

		for i=1,GetNumAddOns() do
			local Name, _, _, Enabled = GetAddOnInfo(i)
			if ( Name ~= AddonName and Enabled and not IsAddOnLoadOnDemand(i) ) then
				AddonList[Count] = Name
				Count = Count + 1
			end
		end

		Sort(AddonList, function(a, b) return Upper(a) < Upper(b) end)
	end

	for i=1,#AddonList do
		if ( AddonList[i] == AddOn and i > 1 ) then
			return AddonList[i-1]
		end
	end
end

local function Process(AddOn, Mode, Shared, ...)
	local _, _, _, Enabled = GetAddOnInfo(AddOn)

	if ( Enabled ) then
		if ( Mode == MODE_INCOMPATIBLE_ALERT ) then
			local Meta, Flag = ...

			if ( GetAddOnMetadata(AddOn, Meta) == Flag ) then
				local PopupID = "CAPI_ADDONCOMPAT_"..AddOn
				local URL = "https://gitlab.com/Tsoukie/projects"
				local Width, Height = 540, 250

				StaticPopupDialogs[PopupID] = {
					text = "|cfffc4447ClassicAPI: Incompatible AddOn Found!|r\n\n[ |cffFFA500%s|r ]\n(|cffd3d3d3Author: %s|r)\n\nTo avoid issues please use a compatible version at:",
					button1 = IGNORE,
					timeout = 0,
					whileDead = true,
					showAlert =  true,
					hasEditBox = 1,
					hasWideEditBox = 1,
					OnUpdate = function(S)
						S:SetSize(Width, Height)

						local E = S.wideEditBox
						if ( E:GetText() ~= URL ) then
							E:SetText(URL)
							E:HighlightText(0)
						end
					end,
				}

				StaticPopup_Show(PopupID, AddOn, Flag)
			end
		else
			if ( not Processor ) then
				Cache = {}
				Processor = CreateFrame("Frame")
				Processor:SetScript("OnEvent", OnEvent)
				Processor:RegisterEvent("ADDON_LOADED")
				Processor:RegisterEvent("PLAYER_LOGIN")
			end

			if ( Mode == MODE_PRELOAD_NULL ) then
				Process(FindPreviousAddOn(AddOn), MODE_PRELOAD_NULLED, ...)
			end

			local Config = Cache[AddOn]
			if ( not Config ) then
				if ( Mode and Cache[Shared] ) then
					Cache[AddOn] = Cache[Shared]
					return
				end

				Config = {}
				Cache[AddOn] = Config
			end

			for i=1, Select("#", ...) do
				local Object = Select(i, ...)
				Config[Object] = (Mode == MODE_PRELOAD_NULLED) and 0 or _G[Object]
			end
		end
	end
end

Process("Details", MODE_GLOBAL_RESTORE, nil, "IsInGroup", "IsInRaid", "GetNumGroupMembers")
Process("WeakAuras", MODE_GLOBAL_RESTORE, "Details", "IsInGroup", "IsInRaid", "GetNumGroupMembers")
Process("aux-addon", MODE_GLOBAL_RESTORE, nil, "C_Container", "SOUNDKIT")

Process("TrinketCDs", MODE_PRELOAD_NULL, nil, "AuraUtil")
Process("AI_VoiceOver", MODE_PRELOAD_NULL, nil, "WOW_PROJECT_ID")
Process("Outfitter", MODE_PRELOAD_NULL, nil, "UnitGetIncomingHeals")

Process("CompactRaidFrame", MODE_INCOMPATIBLE_ALERT, nil, "Author", "RomanSpector & Blizzard")