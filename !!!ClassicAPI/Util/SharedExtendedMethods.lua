local floor = math.floor
local type = type
local format = string.format
local max = math.max
local tonumber = tonumber

local FrameData = {
	CreateFrame("Frame"),
	CreateFrame("Button"),
	CreateFrame("Slider"),
	CreateFrame("Cooldown"),
	CreateFrame("StatusBar"),
	CreateFrame("ScrollFrame"),
	CreateFrame("CheckButton"),
}

local Texture, FontString
local Frame = getmetatable(FrameData[1])
local Button = getmetatable(FrameData[2])
local Slider = getmetatable(FrameData[3])
local Cooldown = getmetatable(FrameData[4])
local StatusBar = getmetatable(FrameData[5])
local ScrollFrame = getmetatable(FrameData[6])
local CheckButton = getmetatable(FrameData[7])
local PlayerModel = getmetatable(CreateFrame("PlayerModel"))

for i, v in pairs(FrameData) do
	-- TODO: Test if we can remove this loop.
	if ( i ~= 4 ) then
		Texture = getmetatable(v:CreateTexture())
		FontString = getmetatable(v:CreateFontString())
	end
end

-- We can also emulate SetReverse so it hides the cooldown frame by
-- creating a hidden sub-cooldown and if onhide hook is set then hide on that.
-- though idk how to tell if from xml...
local ___SetCooldown = FrameData[4].SetCooldown
local function Method_SetCooldown(self, start, duration, modrate)
	-- We're only "hooking" to set below for other methods.
	self.___start = start
	self.___duration = duration

	___SetCooldown(self, start, duration, modrate)
end

local function Method_GetCooldownTimes(self)
	-- This might not work entirely blizz-like, needs testing.
	local start = self.___start or 0
	local duration = self.___duration or 0

	if ( duration > 0 ) then
		if ( ((start + duration) - GetTime()) <= 0 ) then
			start = 0
			duration = 0

			self.start = nil
			self.duration = nil
		end
	end

	return start, duration
end

local function GetCooldownDuration(self, ...)
	local duration = 0

	if ( self.___duration ) then
		duration = self.___duration - (self.___start - GetTime())

		if ( duration <= 0 ) then
			self.start = nil
			self.duration = nil
		end
	end

	return duration
end

local function Method_SetShown(self, ...)
	if ... then
		self:Show()
	else
		self:Hide()
	end
end

local function Method_SetEnabled(self, ...)
	if ... then
		self:Enable()
	else
		self:Disable()
	end
end

local function Method_SetRemainingTime(self, _time, daysformat)
	local time = _time
	local dayInSeconds = 86400
	local days = ""

	self:SetText("")

	if type(time) ~= "number" then
		-- printc("EROR: Method_SetRemainingTime time is not number. Frame "..self:GetName())
		return
	end

	if daysformat then
		if time > 86400 then
			self:SetText(floor(time / dayInSeconds)..format(" |4день:дня:дней;", time % 10))
		else
			self:SetText(date("!%X", time))
		end
	else
		if time > dayInSeconds then
			days = floor(time / dayInSeconds) .. "д "
			time = time % dayInSeconds
		end

		if time and time >= 0 then
			self:SetText(days .. date("!%X", time))
		end
	end
end

local function Method_SetSubTexCoord(self, left, right, top, bottom)
	local ULx, ULy, LLx, LLy, URx, URy, LRx, LRy = self:GetTexCoord()

	local leftedge = ULx
	local rightedge = URx
	local topedge = ULy
	local bottomedge = LLy

	local width  = rightedge - leftedge
	local height = bottomedge - topedge

	leftedge = ULx + width * left
	topedge  = ULy  + height * top
	rightedge = max(rightedge * right, ULx)
	bottomedge = max(bottomedge * bottom, ULy)

	ULx = leftedge
	ULy = topedge
	LLx = leftedge
	LLy = bottomedge
	URx = rightedge
	URy = topedge
	LRx = rightedge
	LRy = bottomedge

	self:SetTexCoord(ULx, ULy, LLx, LLy, URx, URy, LRx, LRy)
end

local function Method_SetPortrait(self, displayID)
	-- We could use the setportait function here?
	local portrait = "Interface\\PORTRAITS\\Portrait_model_"..tonumber(displayID)
	self:SetTexture(portrait)
end

local Panels = { "CollectionsJournal", "EncounterJournal" }
local function Method_FixOpenPanel( self )
	-- Hack, due to the oddities of the positioning system.
	-- Necessary for the correct operation of the system of Professions.
	for i = 1, #Panels do
		local panel = _G[Panels[i]]

		if panel then
			if panel:IsShown() then
				HideUIPanel(panel)
				ShowUIPanel(self)
				return true
			end
		end
	end
end

local CONST_ATLAS_WIDTH			= 1
local CONST_ATLAS_HEIGHT		= 2
local CONST_ATLAS_LEFT			= 3
local CONST_ATLAS_RIGHT			= 4
local CONST_ATLAS_TOP			= 5
local CONST_ATLAS_BOTTOM		= 6
local CONST_ATLAS_TILESHORIZ	= 7
local CONST_ATLAS_TILESVERT		= 8
local CONST_ATLAS_TEXTUREPATH	= 9

local function Method_SetAtlas(self, atlasName, useAtlasSize)
	assert(self, "SetAtlas: not found object");
	assert(atlasName, "SetAtlas: AtlasName must be specified");
	assert(ATLAS_INFO_STORAGE[atlasName], "SetAtlas: Atlas named "..atlasName.." does not exist");

	local atlas = ATLAS_INFO_STORAGE[atlasName];

	self:SetTexture(atlas[CONST_ATLAS_TEXTUREPATH] or "", atlas[CONST_ATLAS_TILESHORIZ], atlas[CONST_ATLAS_TILESVERT]);

	if useAtlasSize then
		self:SetWidth(atlas[CONST_ATLAS_WIDTH])
		self:SetHeight(atlas[CONST_ATLAS_HEIGHT])
	end

	self:SetTexCoord(atlas[CONST_ATLAS_LEFT], atlas[CONST_ATLAS_RIGHT], atlas[CONST_ATLAS_TOP], atlas[CONST_ATLAS_BOTTOM])

	self:SetHorizTile(atlas[CONST_ATLAS_TILESHORIZ])
	self:SetVertTile(atlas[CONST_ATLAS_TILESVERT])

	self.atlasName = atlasName;
end

local function Method_GetAtlas(self)
	return self.atlasName
end

local function Method_SmoothSetValue(self, value)
	-- local smoothFrame = self._SmoothUpdateFrame or CreateFrame("Frame")
	-- self._SmoothUpdateFrame =  smoothFrame
end

local function Method_SetDesaturated(self, toggle, color)
	if toggle then
		self:SetTextColor(GRAY_FONT_COLOR.r, GRAY_FONT_COLOR.g, GRAY_FONT_COLOR.b)
	else
		if color then
			self:SetTextColor(color.r, color.g, color.b)
		else
			self:SetTextColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
		end
	end
end

local function Method_SetParentArray(self, arrayName, element, setInSelf)
	local parent = not setInSelf and self:GetParent() or self

	if not parent[arrayName] then
		parent[arrayName] = {}
	end

	table.insert(parent[arrayName], element or self)
end

local function Method_ClearAndSetPoint(self, ...)
	self:ClearAllPoints()
	self:SetPoint(...)
end

local function Method_RegisterUnitEvent(self, event, unit1, unit2)
	local Register = self.__RegisterUnitEvent

	if ( not Register ) then
		Register = CreateFrame("Frame")
		self.__RegisterUnitEvent = Register

		Register:SetScript("OnEvent", function(unitself, event, ...)
			local eventData = Register[event]
			if ( eventData ) then
				local unit = ...
				if ( eventData.unit1 == unit or eventData.unit2 == unit ) then
					local OnEvent = self:GetScript("OnEvent")
					if ( OnEvent ) then
						OnEvent(self, event, ...)
					end
				end
			end
		end)

		-- Hooking Unregistered to clean our unit registers, might be a better way, but it works for now.
		self.__UnregisterEvent = self.UnregisterEvent
		self.UnregisterEvent = function(...)
			local _, event = ...
			if ( Register[event] ) then
				Register:UnregisterEvent(event)
				Register[event] = nil
			end

			self.__UnregisterEvent(...)
		end
	end

	local Event = Register[event]
	if ( not Event ) then
		Event = {}
		Register[event] = Event
		Register:RegisterEvent(event)
	end

	Event.unit1 = unit1
	if ( unit2 ) then
		Event.unit2 = unit2
	end
end

local function Method_CreateLine(self, ...)
	-- self is a nineslice
	local Line = self:CreateTexture(...)
	Line.IsLine = true
	return Line
end

local function Method_IsRectValid(self, ...)
	return true
end

-- Frame Method
function Frame.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function Frame.__index:FixOpenPanel( ... ) Method_FixOpenPanel( self, ... ) end
function Frame.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function Frame.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end
function Frame.__index:SetIgnoreParentScale( ... ) end -- TODO
function Frame.__index:RegisterUnitEvent( ... ) Method_RegisterUnitEvent(self, ...) end
function Frame.__index:CreateMaskTexture( ... ) end -- TODO
function Frame.__index:SetClipsChildren( ... ) end -- TODO
function Frame.__index:SetPortraitZoom( ... ) end -- TODO
function Frame.__index:IsRectValid( ... ) Method_IsRectValid(self, ...) end
function Frame.__index:SetForbidden( ... )  end -- TODO
function Frame.__index:IsForbidden( ... ) end -- TODO
	-- Line
	function Frame.__index:CreateLine( ... ) return Method_CreateLine(self, ...) end -- TODO

-- Button Method
function Button.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function Button.__index:SetEnabled( ... ) Method_SetEnabled( self, ... ) end
function Button.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function Button.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end
function Button.__index:SetNormalAtlas( atlasName, useAtlasSize, filterMode ) Method_SetAtlas( self:GetNormalTexture(), atlasName, useAtlasSize, filterMode )  end
function Button.__index:SetPushedAtlas( atlasName, useAtlasSize, filterMode ) Method_SetAtlas( self:GetPushedTexture(), atlasName, useAtlasSize, filterMode )  end
function Button.__index:SetDisabledAtlas( atlasName, useAtlasSize, filterMode ) Method_SetAtlas( self:GetDisabledTexture(), atlasName, useAtlasSize, filterMode )  end
function Button.__index:SetHighlightAtlas( atlasName, useAtlasSize, filterMode ) Method_SetAtlas( self:GetHighlightTexture(), atlasName, useAtlasSize, filterMode )  end
function Button.__index:SetForbidden( ... )  end -- TODO
function Button.__index:IsForbidden( ... ) end -- TODO
function Button.__index:RegisterUnitEvent( ... ) Method_RegisterUnitEvent( self, ... ) end

-- Slider Method
function Slider.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function Slider.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function Slider.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end

-- Texture Method
function Texture.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function Texture.__index:SetSubTexCoord( left, right, top, bottom ) Method_SetSubTexCoord( self, left, right, top, bottom ) end
function Texture.__index:SetPortrait( displayID ) Method_SetPortrait( self, displayID ) end
function Texture.__index:SetAtlas( atlasName, useAtlasSize, filterMode ) Method_SetAtlas( self, atlasName, useAtlasSize, filterMode ) end
function Texture.__index:GetAtlas() return Method_GetAtlas( self ) end
function Texture.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function Texture.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end
function Texture.__index:SetMask() end -- TODO
function Texture.__index:GetNumMaskTextures() return 0 end -- TODO
function Texture.__index:SetSnapToPixelGrid() end -- TODO
function Texture.__index:SetTexelSnappingBias() end -- TODO
function Texture.__index:SetColorTexture( ... ) self:SetVertexColor( ... ) end
	-- Line
		function Texture.__index:SetThickness( ... ) end -- TODO
		function Texture.__index:SetStartPoint( ... ) end -- TODO
		function Texture.__index:SetEndPoint( ... ) end -- TODO
		function Texture.__index:SetIgnoreParentAlpha( ... ) end -- TODO

-- StatusBar Method
function StatusBar.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function StatusBar.__index:SmoothSetValue( value ) Method_SmoothSetValue( self, value ) end
function StatusBar.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function StatusBar.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end

-- FontString Method
function FontString.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function FontString.__index:SetRemainingTime( time, daysformat ) Method_SetRemainingTime( self, time, daysformat ) end
function FontString.__index:SetDesaturated( toggle, color ) Method_SetDesaturated( self, toggle, color ) end
function FontString.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function FontString.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end

-- ScrollFrame Method
function ScrollFrame.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function ScrollFrame.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function ScrollFrame.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end

-- CheckButton Method
function CheckButton.__index:SetShown( ... ) Method_SetShown( self, ... ) end
function CheckButton.__index:SetEnabled( ... ) Method_SetEnabled( self, ... ) end
function CheckButton.__index:SetParentArray( arrayName, element, setInSelf ) Method_SetParentArray( self, arrayName, element, setInSelf ) end
function CheckButton.__index:ClearAndSetPoint( ... ) Method_ClearAndSetPoint( self, ... ) end

-- Cooldown Method
function Cooldown.__index:Clear( ... ) self:SetCooldown(0, 0) end
function Cooldown.__index:SetHideCountdownNumbers( ... ) end -- TODO
function Cooldown.__index:SetDrawBling( ... ) end -- TODO
function Cooldown.__index:SetDrawSwipe( ... ) end -- TODO
function Cooldown.__index:IsPaused( ... ) end -- TODO
function Cooldown.__index:Pause( ... ) end -- TODO
function Cooldown.__index:Resume( ... ) end -- TODO
function Cooldown.__index:SetSwipeTexture( ... ) end -- TODO
function Cooldown.__index:SetSwipeColor( ... ) end -- TODO
function Cooldown.__index:SetCooldown( ... ) Method_SetCooldown( self, ... ) end
function Cooldown.__index:GetCooldownTimes( ... ) return Method_GetCooldownTimes( self ) end
function Cooldown.__index:GetCooldownDuration( ... ) return Method_GetCooldownDuration( self ) end

-- PlayerModel Method
function PlayerModel.__index:ClearTransform( ... ) end -- TODO
function PlayerModel.__index:SetPortraitZoom( ... ) end -- TODO: just make it zoom into parent (snip: WA to calc)