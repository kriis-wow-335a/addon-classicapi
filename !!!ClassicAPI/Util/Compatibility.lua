local _, Private = ...

local _G = _G
local Type = type
local Select = select
local Number = tonumber
local Find = string.find
local Match = string.match
local GetNumAddOns = GetNumAddOns
local GetAddOnInfo = GetAddOnInfo
local GetAddOnMetadata = GetAddOnMetadata
local IsAddOnLoadOnDemand = IsAddOnLoadOnDemand
local GetAddOnDependencies = GetAddOnDependencies

-- All created on demand, released at PLAYER_LOGIN.
local Restore -- [AddOn] -> { Global, ..., [Global] = Value, __Deps = Count }
local Intercept -- [AddOn] -> { Global, ... } to nil once AddOn has loaded
local Preload -- { AddOn, ... } whose intercept must run on the AddOn before it
local Parents -- [Dependant] -> AddOn in Restore

local MODE_RESTORE_GLOBALS = 1
local MODE_ALERT_INCOMPATIBLE = 2
local MODE_INTERCEPT_PRELOAD = 3

local function GetVersionValue(VersionStr)
	if ( not VersionStr ) then return 0 end
	local Major, Minor, Patch = Match(VersionStr, "(%d+)%.?(%d*)%.?(%d*)")
	Major = Number(Major) or 0
	Minor = Number(Minor) or 0
	Patch = Number(Patch) or 0
	return (Major * 10000) + (Minor * 100) + Patch
end

local function ADDON_LOADED(AddOn)
	local Keys = Intercept and Intercept[AddOn]
	if ( Keys ) then
		for i = 1, #Keys do _G[Keys[i]] = nil end
		Intercept[AddOn] = nil
	end

	if ( Restore ) then
		local Name = Parents and Parents[AddOn] or AddOn
		local Saved = Restore[Name]
		if ( Saved ) then
			Saved.__Deps = Saved.__Deps - 1
			if ( Saved.__Deps <= 0 ) then
				for i = 1, #Saved do
					local Key = Saved[i]
					_G[Key] = Saved[Key]
				end
				Restore[Name] = nil
			end
		end
	end
end

local function PLAYER_LOGIN()
	Restore, Intercept, Preload, Parents = nil, nil, nil, nil

	Private.Frame:UnregisterEventCallback("ADDON_LOADED", ADDON_LOADED)
	Private.Frame:UnregisterEventCallback("PLAYER_LOGIN", PLAYER_LOGIN)
end

local function Register(AddOn, Mode, VersionReq, ...)
	local _, _, _, Enabled = GetAddOnInfo(AddOn)

	if ( Enabled ) then
		if ( Type(VersionReq) == "string" ) then
			local Version = GetAddOnMetadata(AddOn, "Version")

			if ( Version ) then
				local Operator, Target = Match(VersionReq, "^([<>=]+)(.-)$")

				if ( Operator and Target ) then
					local CurrentVal = GetVersionValue(Version)
					local TargetVal = GetVersionValue(Target)

					if     ( Operator == "<"   and not (CurrentVal < TargetVal) )  then return
					elseif ( Operator == "<="  and not (CurrentVal <= TargetVal) ) then return
					elseif ( Operator == ">"   and not (CurrentVal > TargetVal) )  then return
					elseif ( Operator == ">="  and not (CurrentVal >= TargetVal) ) then return
					elseif ( Operator == "=="  and not (CurrentVal == TargetVal) ) then return
					end
				elseif ( not Find(Version, VersionReq) ) then
					return
				end
			end
		end

		if ( Mode == MODE_ALERT_INCOMPATIBLE ) then
			local PopupID = "CAPI_ADDONCOMPAT_" .. AddOn
			local URL = "https://gitlab.com/Tsoukie/projects"
			local Width, Height = 540, 250

			StaticPopupDialogs[PopupID] = {
				text = "|cfffc4447ClassicAPI: Incompatible AddOn Found!|r\n\n[ |cffFFA500%s|r ]\n\nTo avoid issues please use a compatible version at:",
				button1 = IGNORE,
				timeout = 0,
				whileDead = true,
				showAlert = true,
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

			StaticPopup_Show(PopupID, AddOn)
		else
			-- One registration per AddOn: a second call replaces the first.
			local Saved = { __Deps = 1, ... }
			for i = 1, #Saved do
				local Key = Saved[i]
				Saved[Key] = _G[Key]
			end

			if ( not Restore ) then Restore = {} end
			Restore[AddOn] = Saved

			if ( Mode == MODE_INTERCEPT_PRELOAD ) then
				if ( IsAddOnLoadOnDemand(AddOn) ) then
					if ( not Intercept ) then Intercept = {} end
					Intercept[AddOn] = Saved
				else
					if ( not Preload ) then Preload = {} end
					Preload[#Preload + 1] = AddOn
				end
			end
		end
	end
end

local function FindParent(...)
	for i = 1, Select("#", ...) do
		local Dependency = Select(i, ...)
		if ( Restore[Dependency] ) then return Dependency end
	end
end

local function Initialize()
	if ( not Restore ) then return end

	Private.Frame:RegisterEventCallback("ADDON_LOADED", ADDON_LOADED)
	Private.Frame:RegisterEventCallback("PLAYER_LOGIN", PLAYER_LOGIN)

	local Previous = Preload and {} -- [Index in Preload] -> AddOn loading before it

	for i = 1, GetNumAddOns() do
		local Name, _, _, Enabled = GetAddOnInfo(i)
		if ( Enabled and not IsAddOnLoadOnDemand(i) ) then
			local Parent = FindParent(GetAddOnDependencies(i))
			if ( Parent ) then
				Restore[Parent].__Deps = Restore[Parent].__Deps + 1
				if ( not Parents ) then Parents = {} end
				Parents[Name] = Parent
			end

			-- Closest name sorting before each preload target (ADDON_LOADED order).
			if ( Preload ) then
				for j = 1, #Preload do
					if ( Name < Preload[j] and (not Previous[j] or Name > Previous[j]) ) then
						Previous[j] = Name
					end
				end
			end
		end
	end

	if ( Preload ) then
		if ( not Intercept ) then Intercept = {} end
		for j = 1, #Preload do
			if ( Previous[j] ) then Intercept[Previous[j]] = Restore[Preload[j]] end
		end
		Preload = nil
	end
end

Register("Details", MODE_RESTORE_GLOBALS, "!", "IsInGroup", "IsInRaid", "GetNumGroupMembers") -- Newer backports are missing Version, only run for older.
Register("WeakAuras", MODE_RESTORE_GLOBALS, "<5.21.3", "IsInGroup", "IsInRaid", "GetNumGroupMembers")
Register("aux-addon", MODE_RESTORE_GLOBALS, nil, "C_Container", "SOUNDKIT")

Register("TrinketCDs", MODE_INTERCEPT_PRELOAD, nil, "AuraUtil")
Register("AI_VoiceOver", MODE_INTERCEPT_PRELOAD, nil, "WOW_PROJECT_ID")
Register("Outfitter", MODE_INTERCEPT_PRELOAD, nil, "UnitGetIncomingHeals")

Register("CompactRaidFrame", MODE_ALERT_INCOMPATIBLE, "1.2.2")

Initialize()