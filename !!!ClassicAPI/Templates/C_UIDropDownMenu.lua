--[[
	C_UIDropDownMenu
	Clone of the 3.3.5a UIDropDownMenu with its own frames and state, to avoid taint.
	Public names mirror Blizzard's with a C_ prefix, so the two are interchangeable.

	Functions that only touch the frame passed to them are Blizzard's own, shared by reference.
	Anything that reads or writes menu state or the list frames must stay cloned.

	The list and button templates inherit Blizzard's. Every inherited script that would reach
	Blizzard's menu state MUST be replaced below; the rest only hide, count down or clear tooltips.
]]

local _G = _G
local Type = type
local ToNumber = tonumber
local Select = select
local Wipe = wipe
local Max = math.max
local GSub = gsub
local StrMatch = strmatch
local IsSecure = issecure
local SecureCall = securecall
local CreateFrame = CreateFrame
local GetCursorPosition = GetCursorPosition
local GetScreenWidth = GetScreenWidth
local PlaySound = PlaySound
local GetCVar = GetCVar

local LIST_PREFIX = "C_DropDownList"
local BUTTON_PREFIX = "Button"

C_UIDROPDOWNMENU_MINBUTTONS = 8
C_UIDROPDOWNMENU_MAXBUTTONS = 8
C_UIDROPDOWNMENU_MAXLEVELS = 2
C_UIDROPDOWNMENU_BUTTON_HEIGHT = UIDROPDOWNMENU_BUTTON_HEIGHT
C_UIDROPDOWNMENU_BORDER_HEIGHT = UIDROPDOWNMENU_BORDER_HEIGHT
C_UIDROPDOWNMENU_OPEN_MENU = nil
C_UIDROPDOWNMENU_INIT_MENU = nil
C_UIDROPDOWNMENU_MENU_LEVEL = 1
C_UIDROPDOWNMENU_MENU_VALUE = nil
C_UIDROPDOWNMENU_DEFAULT_TEXT_HEIGHT = nil
C_OPEN_DROPDOWNMENUS = {}

-- Shared with Blizzard (no menu state written)
C_UIDropDownMenu_OnUpdate = UIDropDownMenu_OnUpdate
C_UIDropDownMenu_StartCounting = UIDropDownMenu_StartCounting
C_UIDropDownMenu_StopCounting = UIDropDownMenu_StopCounting
C_UIDropDownMenu_GetSelectedName = UIDropDownMenu_GetSelectedName
C_UIDropDownMenu_GetSelectedValue = UIDropDownMenu_GetSelectedValue
C_UIDropDownMenu_SetWidth = UIDropDownMenu_SetWidth
C_UIDropDownMenu_SetButtonWidth = UIDropDownMenu_SetButtonWidth
C_UIDropDownMenu_SetText = UIDropDownMenu_SetText
C_UIDropDownMenu_GetText = UIDropDownMenu_GetText
C_UIDropDownMenu_JustifyText = UIDropDownMenu_JustifyText
C_UIDropDownMenu_SetAnchor = UIDropDownMenu_SetAnchor
C_UIDropDownMenu_DisableDropDown = UIDropDownMenu_DisableDropDown
C_UIDropDownMenu_EnableDropDown = UIDropDownMenu_EnableDropDown
C_UIDropDownMenu_IsEnabled = UIDropDownMenu_IsEnabled
C_UIDropDownMenuButton_GetChecked = UIDropDownMenuButton_GetChecked
C_UIDropDownMenuButton_GetName = UIDropDownMenuButton_GetName

local Delegate = CreateFrame("Frame")

local function GetButton(Level, ID)
	return _G[LIST_PREFIX..Level..BUTTON_PREFIX..ID]
end

local function GetPart(Frame, Part)
	return _G[Frame:GetName()..Part]
end

-- Button width, not counting any icon
local function Measure(Button, Info)
	local Width = GetPart(Button, "NormalText"):GetWidth() + 40
	if ( Info.hasArrow or Info.hasColorSwatch ) then Width = Width + 10 end
	if ( Info.notCheckable ) then Width = Width - 30 end
	return Width + (Info.padding or 0)
end

-- Same precedence as Blizzard: name, then ID, then value
local function IsSelected(Button, Frame)
	if ( Frame.selectedName ) then
		return Button:GetText() == Frame.selectedName
	elseif ( Frame.selectedID ) then
		return Button:GetID() == Frame.selectedID
	elseif ( Frame.selectedValue ) then
		return Button.value == Frame.selectedValue
	end
end

function C_UIDropDownMenuDelegate_OnAttributeChanged(Self, Attribute, Value)
	if ( Attribute == "createframes" and Value == true ) then
		C_UIDropDownMenu_CreateFrames(Self:GetAttribute("createframes-level"), Self:GetAttribute("createframes-index"))
	elseif ( Attribute == "initmenu" ) then
		C_UIDROPDOWNMENU_INIT_MENU = Value
	elseif ( Attribute == "openmenu" ) then
		C_UIDROPDOWNMENU_OPEN_MENU = Value
	end
end

Delegate:SetScript("OnAttributeChanged", C_UIDropDownMenuDelegate_OnAttributeChanged)

local function RequestFrames(Level, Index)
	Delegate:SetAttribute("createframes-level", Level)
	Delegate:SetAttribute("createframes-index", Index)
	Delegate:SetAttribute("createframes", true)
end

function C_UIDropDownMenu_InitializeHelper(Frame)
	if ( Frame ~= C_UIDROPDOWNMENU_OPEN_MENU ) then
		C_UIDROPDOWNMENU_MENU_LEVEL = 1
	end

	Delegate:SetAttribute("initmenu", Frame)

	for i = 1, C_UIDROPDOWNMENU_MAXLEVELS do
		if ( i >= C_UIDROPDOWNMENU_MENU_LEVEL or Frame ~= C_UIDROPDOWNMENU_OPEN_MENU ) then
			local List = _G[LIST_PREFIX..i]
			List.numButtons = 0
			List.maxWidth = 0
			for j = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
				GetButton(i, j):Hide()
			end
			List:Hide()
		end
	end

	Frame:SetHeight(C_UIDROPDOWNMENU_BUTTON_HEIGHT * 2)
end

function C_UIDropDownMenu_Initialize(Frame, InitFunction, DisplayMode, Level, MenuList)
	Frame.menuList = MenuList
	SecureCall("C_UIDropDownMenu_InitializeHelper", Frame)

	if ( InitFunction ) then
		Frame.initialize = InitFunction
		InitFunction(Frame, Level, Frame.menuList)
	end

	if ( DisplayMode == "MENU" ) then
		GetPart(Frame, "Left"):Hide()
		GetPart(Frame, "Middle"):Hide()
		GetPart(Frame, "Right"):Hide()
		GetPart(Frame, "ButtonNormalTexture"):SetTexture("")
		GetPart(Frame, "ButtonDisabledTexture"):SetTexture("")
		GetPart(Frame, "ButtonPushedTexture"):SetTexture("")
		GetPart(Frame, "ButtonHighlightTexture"):SetTexture("")

		local Button = GetPart(Frame, BUTTON_PREFIX)
		local TextName = Frame:GetName().."Text"
		Button:ClearAllPoints()
		Button:SetPoint("LEFT", TextName, "LEFT", -9, 0)
		Button:SetPoint("RIGHT", TextName, "RIGHT", 6, 0)
		Frame.displayMode = "MENU"
	end
end

local ButtonInfo, SecureInfo = {}, {}

function C_UIDropDownMenu_CreateInfo()
	local Info = IsSecure() and SecureInfo or ButtonInfo
	Wipe(Info)
	return Info
end

function C_UIDropDownMenu_CreateFrames(Level, Index)
	while ( Level > C_UIDROPDOWNMENU_MAXLEVELS ) do
		C_UIDROPDOWNMENU_MAXLEVELS = C_UIDROPDOWNMENU_MAXLEVELS + 1
		local ListName = LIST_PREFIX..C_UIDROPDOWNMENU_MAXLEVELS
		local List = CreateFrame("Button", ListName, nil, "C_UIDropDownListTemplate")
		List:SetFrameStrata("FULLSCREEN_DIALOG")
		List:SetToplevel(true)
		List:Hide()
		List:SetID(C_UIDROPDOWNMENU_MAXLEVELS)
		List:SetSize(180, 10)
		for i = C_UIDROPDOWNMENU_MINBUTTONS + 1, C_UIDROPDOWNMENU_MAXBUTTONS do
			CreateFrame("Button", ListName..BUTTON_PREFIX..i, List, "C_UIDropDownMenuButtonTemplate"):SetID(i)
		end
	end

	while ( Index > C_UIDROPDOWNMENU_MAXBUTTONS ) do
		C_UIDROPDOWNMENU_MAXBUTTONS = C_UIDROPDOWNMENU_MAXBUTTONS + 1
		for i = 1, C_UIDROPDOWNMENU_MAXLEVELS do
			local Name = LIST_PREFIX..i..BUTTON_PREFIX..C_UIDROPDOWNMENU_MAXBUTTONS
			CreateFrame("Button", Name, _G[LIST_PREFIX..i], "C_UIDropDownMenuButtonTemplate"):SetID(C_UIDROPDOWNMENU_MAXBUTTONS)
		end
	end
end

function C_UIDropDownMenu_AddButton(Info, Level)
	Level = Level or 1
	local List = _G[LIST_PREFIX..Level]
	local Index = List and (List.numButtons + 1) or 1

	RequestFrames(Level, Index)

	List = List or _G[LIST_PREFIX..Level]
	List.numButtons = Index

	local Button = GetButton(Level, Index)
	local NormalText = GetPart(Button, "NormalText")
	local Icon = GetPart(Button, "Icon")
	-- Traps OnEnter/OnLeave while the button is disabled
	local InvisibleButton = GetPart(Button, "InvisibleButton")

	Button:SetDisabledFontObject(GameFontDisableSmallLeft)
	InvisibleButton:Hide()
	Button:Enable()

	if ( Info.notClickable or Info.isTitle ) then
		Info.disabled = 1
		Button:SetDisabledFontObject(Info.isTitle and GameFontNormalSmallLeft or GameFontHighlightSmallLeft)
	end

	if ( Info.disabled ) then
		Button:Disable()
		InvisibleButton:Show()
		Info.colorCode = nil
	end

	if ( Info.text ) then
		Button:SetText(Info.colorCode and (Info.colorCode..Info.text.."|r") or Info.text)
		local Width = Measure(Button, Info)

		if ( Info.icon ) then
			Icon:SetTexture(Info.icon)
			if ( Info.tCoordLeft ) then
				Icon:SetTexCoord(Info.tCoordLeft, Info.tCoordRight, Info.tCoordTop, Info.tCoordBottom)
			else
				Icon:SetTexCoord(0, 1, 0, 1)
			end
			Icon:Show()
			Width = Width + 10
		else
			Icon:Hide()
		end

		if ( Width > List.maxWidth ) then List.maxWidth = Width end

		local Font = Info.fontObject or GameFontHighlightSmallLeft
		Button:SetNormalFontObject(Font)
		Button:SetHighlightFontObject(Font)
	else
		Button:SetText("")
		Icon:Hide()
	end

	Button.func = Info.func
	Button.owner = Info.owner
	Button.hasOpacity = Info.hasOpacity
	Button.opacity = Info.opacity
	Button.opacityFunc = Info.opacityFunc
	Button.cancelFunc = Info.cancelFunc
	Button.swatchFunc = Info.swatchFunc
	Button.keepShownOnClick = Info.keepShownOnClick
	Button.tooltipTitle = Info.tooltipTitle
	Button.tooltipText = Info.tooltipText
	Button.arg1 = Info.arg1
	Button.arg2 = Info.arg2
	Button.hasArrow = Info.hasArrow
	Button.hasColorSwatch = Info.hasColorSwatch
	Button.notCheckable = Info.notCheckable
	Button.menuList = Info.menuList
	Button.tooltipWhileDisabled = Info.tooltipWhileDisabled
	Button.tooltipOnButton = Info.tooltipOnButton
	Button.noClickSound = Info.noClickSound
	Button.padding = Info.padding
	Button.value = Info.value or Info.text

	local Arrow = GetPart(Button, "ExpandArrow")
	if ( Info.hasArrow ) then Arrow:Show() else Arrow:Hide() end

	local X = Info.notCheckable and 15 or 17
	local Y = -((Button:GetID() - 1) * C_UIDROPDOWNMENU_BUTTON_HEIGHT) - C_UIDROPDOWNMENU_BORDER_HEIGHT

	NormalText:ClearAllPoints()
	if ( not Info.notCheckable ) then
		NormalText:SetPoint("LEFT", Button, "LEFT", 20, 0)
	elseif ( Info.justifyH == "CENTER" ) then
		NormalText:SetPoint("CENTER", Button, "CENTER", -7, 0)
	else
		NormalText:SetPoint("LEFT", Button, "LEFT", 0, 0)
	end

	local Frame = C_UIDROPDOWNMENU_OPEN_MENU
	if ( Frame and Frame.displayMode == "MENU" and not Info.notCheckable ) then
		X = X - 6
	end
	Frame = Frame or C_UIDROPDOWNMENU_INIT_MENU

	Button:SetPoint("TOPLEFT", Button:GetParent(), "TOPLEFT", X, Y)

	if ( Frame and IsSelected(Button, Frame) ) then
		Info.checked = 1
	end

	local Checked = Info.checked
	if ( Type(Checked) == "function" ) then Checked = Checked() end

	local Check = GetPart(Button, "Check")
	if ( Checked ) then
		Button:LockHighlight()
		Check:Show()
	else
		Button:UnlockHighlight()
		Check:Hide()
	end
	Button.checked = Info.checked

	-- Modern isRadio support (not in 3.3.5a)
	if ( C_UIDROPDOWNMENU_OPEN_MENU and not Info.notCheckable ) then
		local IsRadio = Info.isRadio
		local Dimmed = Info.disabled or (IsRadio and not Checked)
		Check:SetDesaturated(Dimmed)
		Check:SetAlpha(Dimmed and 0.25 or 1)

		if ( IsRadio ) then
			Check:SetTexture("Interface\\Buttons\\UI-RadioButton")
			Check:Show()
			if ( Checked ) then Check:SetTexCoord(.25, .5, 0, 1) else Check:SetTexCoord(0, .25, 0, 1) end
		else
			Check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
			Check:SetTexCoord(0, 1, 0, 1)
		end
	end

	local Swatch = GetPart(Button, "ColorSwatch")
	if ( Info.hasColorSwatch ) then
		GetPart(Button, "ColorSwatchNormalTexture"):SetVertexColor(Info.r, Info.g, Info.b)
		Button.r, Button.g, Button.b = Info.r, Info.g, Info.b
		Swatch:Show()
	else
		Swatch:Hide()
	end

	List:SetHeight((Index * C_UIDROPDOWNMENU_BUTTON_HEIGHT) + (C_UIDROPDOWNMENU_BORDER_HEIGHT * 2))
	Button:Show()
end

function C_UIDropDownMenu_Refresh(Frame, UseValue, Level)
	Level = Level or C_UIDROPDOWNMENU_MENU_LEVEL
	local MaxWidth = 0

	for i = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local Button = GetButton(Level, i)

		if ( IsSelected(Button, Frame) ) then
			-- Not "and/or": a nil value must not fall back to the text
			if ( UseValue ) then
				C_UIDropDownMenu_SetText(Frame, Button.value)
			else
				C_UIDropDownMenu_SetText(Frame, Button:GetText())
			end
			Button:LockHighlight()
			GetPart(Button, "Check"):Show()
		else
			Button:UnlockHighlight()
			GetPart(Button, "Check"):Hide()
		end

		if ( Button:IsShown() ) then
			MaxWidth = Max(MaxWidth, Measure(Button, Button))
		end
	end

	for i = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
		GetButton(Level, i):SetWidth(MaxWidth)
	end
	_G[LIST_PREFIX..Level]:SetWidth(MaxWidth + 25)
end

local function SetSelected(Frame, Name, ID, Value, UseValue)
	Frame.selectedName, Frame.selectedID, Frame.selectedValue = Name, ID, Value
	C_UIDropDownMenu_Refresh(Frame, UseValue)
end

function C_UIDropDownMenu_SetSelectedName(Frame, Name, UseValue)
	SetSelected(Frame, Name, nil, nil, UseValue)
end

function C_UIDropDownMenu_SetSelectedValue(Frame, Value, UseValue)
	SetSelected(Frame, nil, nil, Value, UseValue)
end

function C_UIDropDownMenu_SetSelectedID(Frame, ID, UseValue)
	SetSelected(Frame, nil, ID, nil, UseValue)
end

function C_UIDropDownMenu_GetSelectedID(Frame)
	if ( Frame.selectedID ) then return Frame.selectedID end

	local Name, Value = Frame.selectedName, Frame.selectedValue
	for i = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local Button = GetButton(C_UIDROPDOWNMENU_MENU_LEVEL, i)
		if ( Name ) then
			if ( Button:GetText() == Name ) then return i end
		elseif ( Value and Button.value == Value ) then
			return i
		end
	end
end

function C_UIDropDownMenuButton_OnClick(Self)
	local Checked = Self.checked
	if ( Type(Checked) == "function" ) then Checked = Checked() end

	if ( Self.keepShownOnClick ) then
		local Check = GetPart(Self, "Check")
		if ( Checked ) then
			Check:Hide()
			Checked = false
		else
			Check:Show()
			Checked = true
		end
	else
		Self:GetParent():Hide()
	end

	if ( Type(Self.checked) ~= "function" ) then
		Self.checked = Checked
	end

	-- Read first: func may reuse this button
	local Silent = Self.noClickSound
	local Func = Self.func
	if ( not Func ) then return end

	Func(Self, Self.arg1, Self.arg2, Checked)

	if ( not Silent ) then
		PlaySound("UChatScrollButton")
	end
end

function C_HideDropDownMenu(Level)
	_G[LIST_PREFIX..Level]:Hide()
end

function C_ToggleDropDownMenu(Level, Value, DropDownFrame, AnchorName, XOffset, YOffset, MenuList, Button)
	Level = Level or 1
	RequestFrames(Level, 0)

	C_UIDROPDOWNMENU_MENU_LEVEL = Level
	C_UIDROPDOWNMENU_MENU_VALUE = Value

	local ListName = LIST_PREFIX..Level
	local List = _G[ListName]
	local Owner = DropDownFrame or Button:GetParent()

	if ( List:IsShown() and C_UIDROPDOWNMENU_OPEN_MENU == Owner ) then
		List:Hide()
		return
	end

	local Scale = 1
	if ( Owner ~= WorldMapContinentDropDown and Owner ~= WorldMapZoneDropDown ) then
		Scale = UIParent:GetScale()
		if ( GetCVar("useUIScale") == "1" ) then
			local CVarScale = ToNumber(GetCVar("uiscale"))
			if ( CVarScale <= Scale ) then Scale = CVarScale end
		end
	end
	List:SetScale(Scale)
	List:Hide()

	local Point, RelativePoint, RelativeTo, AnchorFrame

	if ( Level == 1 ) then
		Delegate:SetAttribute("openmenu", DropDownFrame)
		List:ClearAllPoints()

		if ( AnchorName == "cursor" ) then
			local CursorX, CursorY = GetCursorPosition()
			XOffset = (CursorX / Scale) + (XOffset or 0)
			YOffset = (CursorY / Scale) + (YOffset or 0)
		else
			XOffset = DropDownFrame.xOffset or XOffset
			YOffset = DropDownFrame.yOffset or YOffset
			Point = DropDownFrame.point
			RelativeTo = DropDownFrame.relativeTo or AnchorName or (C_UIDROPDOWNMENU_OPEN_MENU:GetName().."Left")
			RelativePoint = DropDownFrame.relativePoint
		end

		if ( not XOffset or not YOffset ) then XOffset, YOffset = 8, 22 end
		Point = Point or "TOPLEFT"
		RelativePoint = RelativePoint or "BOTTOMLEFT"
		List:SetPoint(Point, RelativeTo, RelativePoint, XOffset, YOffset)
	else
		DropDownFrame = DropDownFrame or C_UIDROPDOWNMENU_OPEN_MENU
		List:ClearAllPoints()

		-- A list button anchors to itself, an expand arrow to its button
		local Parent = Button:GetParent()
		AnchorFrame = StrMatch(Parent:GetName(), "^C_DropDownList%d+$") and Button or Parent
		Point, RelativePoint = "TOPLEFT", "TOPRIGHT"
		List:SetPoint(Point, AnchorFrame, RelativePoint, 0, 0)
	end

	local IsMenu = DropDownFrame and DropDownFrame.displayMode == "MENU"
	_G[ListName.."Backdrop"]:SetShown(not IsMenu)
	_G[ListName.."MenuBackdrop"]:SetShown(IsMenu)

	DropDownFrame.menuList = MenuList
	C_UIDropDownMenu_Initialize(DropDownFrame, DropDownFrame.initialize, nil, Level, MenuList)

	if ( List.numButtons == 0 ) then return end

	List:Show()
	local X, Y = List:GetCenter()
	if ( not X or not Y ) then
		List:Hide()
		return
	end

	List.onHide = DropDownFrame.onHide
	local OffY = (Y - List:GetHeight() / 2) < 0
	local OffX = List:GetRight() > GetScreenWidth()

	-- Matches Blizzard's flipping rules exactly, including their asymmetries
	if ( Level == 1 ) then
		if ( OffY ) then Point = GSub(Point, "TOP(.*)", "BOTTOM%1") end
		if ( OffX ) then Point = GSub(Point, "(.*)LEFT", "%1RIGHT") end
		if ( OffY and OffX ) then RelativePoint = GSub(RelativePoint, "TOP(.*)", "BOTTOM%1") end
		if ( OffY or OffX ) then RelativePoint = GSub(RelativePoint, "(.*)RIGHT", "%1LEFT") end

		List:ClearAllPoints()
		List:SetPoint(Point, RelativeTo, AnchorName == "cursor" and "BOTTOMLEFT" or RelativePoint, XOffset, YOffset)
	else
		if ( OffY ) then
			Point = GSub(Point, "TOP(.*)", "BOTTOM%1")
			RelativePoint = GSub(RelativePoint, "TOP(.*)", "BOTTOM%1")
		end
		if ( OffX ) then
			Point = GSub(Point, "(.*)LEFT", "%1RIGHT")
			RelativePoint = GSub(RelativePoint, "(.*)RIGHT", "%1LEFT")
		end

		List:ClearAllPoints()
		List.parentLevel = ToNumber(StrMatch(AnchorFrame:GetName(), "C_DropDownList(%d+)"))
		List.parentID = AnchorFrame:GetID()
		List:SetPoint(Point, AnchorFrame, RelativePoint, OffX and -11 or 0, OffY and -14 or 14)
	end
end

function C_CloseDropDownMenus(Level)
	for i = Level or 1, C_UIDROPDOWNMENU_MAXLEVELS do
		_G[LIST_PREFIX..i]:Hide()
	end
end

function C_UIDropDownMenu_OnHide(Self)
	local ID = Self:GetID()
	if ( Self.onHide ) then
		Self.onHide(ID + 1)
		Self.onHide = nil
	end
	C_CloseDropDownMenus(ID + 1)
	C_OPEN_DROPDOWNMENUS[ID] = nil
end

function C_UIDropDownMenu_ClearAll(Frame)
	Frame.selectedName, Frame.selectedID, Frame.selectedValue = nil, nil, nil
	C_UIDropDownMenu_SetText(Frame, "")
	for i = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local Button = GetButton(C_UIDROPDOWNMENU_MENU_LEVEL, i)
		Button:UnlockHighlight()
		GetPart(Button, "Check"):Hide()
	end
end

function C_UIDropDownMenu_GetCurrentDropDown()
	return C_UIDROPDOWNMENU_OPEN_MENU or C_UIDROPDOWNMENU_INIT_MENU
end

-- Cloned: writes menu state
function C_UIDropDownMenuButton_OpenColorPicker(Self, Button)
	CloseMenus()
	Button = Button or Self
	C_UIDROPDOWNMENU_MENU_VALUE = Button.value
	OpenColorPicker(Button)
end

function C_UIDropDownMenu_DisableButton(Level, ID)
	GetButton(Level, ID):Disable()
end

function C_UIDropDownMenu_EnableButton(Level, ID)
	GetButton(Level, ID):Enable()
end

function C_UIDropDownMenu_SetButtonText(Level, ID, Text, ColorCode)
	GetButton(Level, ID):SetText(ColorCode and (ColorCode..Text.."|r") or Text)
end

-- Only valid right after the dropdown has been initialized
function C_UIDropDownMenu_GetValue(ID)
	local Button = GetButton(1, ID)
	return Button and Button.value
end

-- Handlers shared by the XML scripts
function C_UIDropDownMenu_OpenSubMenu(Owner, Anchor)
	local Level = Owner:GetParent():GetID() + 1
	local List = _G[LIST_PREFIX..Level]
	if ( not List or not List:IsShown() or Select(2, List:GetPoint()) ~= Anchor ) then
		C_ToggleDropDownMenu(Level, Owner.value, nil, nil, nil, nil, Owner.menuList, Anchor)
	end
end

function C_UIDropDownMenu_ShowTooltip(Button)
	if ( Button.tooltipOnButton ) then
		GameTooltip:SetOwner(Button, "ANCHOR_RIGHT")
		GameTooltip:AddLine(Button.tooltipTitle, 1, 1, 1)
		GameTooltip:AddLine(Button.tooltipText)
		GameTooltip:Show()
	else
		GameTooltip_AddNewbieTip(Button, Button.tooltipTitle, 1, 1, 1, Button.tooltipText, 1)
	end
end

-- Replacements for inherited scripts. One function each, shared by every button.
local function Button_OnClick(Self)
	C_UIDropDownMenuButton_OnClick(Self)
end

local function Button_OnEnter(Self)
	if ( Self.hasArrow ) then
		C_UIDropDownMenu_OpenSubMenu(Self, Self)
	else
		C_CloseDropDownMenus(Self:GetParent():GetID() + 1)
	end
	GetPart(Self, "Highlight"):Show()
	C_UIDropDownMenu_StopCounting(Self:GetParent())
	if ( Self.tooltipTitle ) then
		C_UIDropDownMenu_ShowTooltip(Self)
	end
end

local function Swatch_OnClick(Self)
	CloseMenus()
	C_UIDropDownMenuButton_OpenColorPicker(Self:GetParent())
end

local function Swatch_OnEnter(Self)
	local List = Self:GetParent():GetParent()
	C_CloseDropDownMenus(List:GetID() + 1)
	GetPart(Self, "SwatchBg"):SetVertexColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
	C_UIDropDownMenu_StopCounting(List)
end

local function Arrow_OnClick(Self)
	local Button = Self:GetParent()
	C_ToggleDropDownMenu(Button:GetParent():GetID() + 1, Button.value, nil, nil, nil, nil, Button.menuList, Self)
end

local function Arrow_OnEnter(Self)
	local Button = Self:GetParent()
	C_UIDropDownMenu_OpenSubMenu(Button, Self)
	C_UIDropDownMenu_StopCounting(Button:GetParent())
end

local function Invisible_OnEnter(Self)
	local Button = Self:GetParent()
	local List = Button:GetParent()
	C_UIDropDownMenu_StopCounting(List)
	C_CloseDropDownMenus(List:GetID() + 1)
	if ( Button.tooltipTitle and Button.tooltipWhileDisabled ) then
		C_UIDropDownMenu_ShowTooltip(Button)
	end
end

function C_UIDropDownMenuButton_OnLoad(Self)
	Self:SetFrameLevel(2)
	Self:SetScript("OnClick", Button_OnClick)
	Self:SetScript("OnEnter", Button_OnEnter)

	local Swatch = GetPart(Self, "ColorSwatch")
	Swatch:SetScript("OnClick", Swatch_OnClick)
	Swatch:SetScript("OnEnter", Swatch_OnEnter)

	local Arrow = GetPart(Self, "ExpandArrow")
	Arrow:SetScript("OnClick", Arrow_OnClick)
	Arrow:SetScript("OnEnter", Arrow_OnEnter)

	GetPart(Self, "InvisibleButton"):SetScript("OnEnter", Invisible_OnEnter)
end

-- The inherited list template builds its buttons from Blizzard's button template
function C_UIDropDownList_OnLoad(Self)
	for i = 1, C_UIDROPDOWNMENU_MINBUTTONS do
		C_UIDropDownMenuButton_OnLoad(GetPart(Self, BUTTON_PREFIX..i))
	end
end

function C_UIDropDownList_OnShow(Self)
	if ( not Self.noResize ) then
		for i = 1, C_UIDROPDOWNMENU_MAXBUTTONS do
			GetPart(Self, BUTTON_PREFIX..i):SetWidth(Self.maxWidth)
		end
		Self:SetWidth(Self.maxWidth + 25)
	end
	Self.showTime = nil
	if ( Self:GetID() > 1 ) then
		Self.parent = _G[LIST_PREFIX..(Self:GetID() - 1)]
	end
end

for i = 1, C_UIDROPDOWNMENU_MAXLEVELS do
	local ListName = LIST_PREFIX..i
	local List = CreateFrame("Button", ListName, nil, "C_UIDropDownListTemplate")
	List:SetID(i)
	List:SetSize(180, 10)
	List:SetToplevel(true)
	List:SetFrameStrata("FULLSCREEN_DIALOG")
	List:Hide()
	UIMenus[#UIMenus + 1] = ListName
end

C_UIDROPDOWNMENU_DEFAULT_TEXT_HEIGHT = Select(2, _G[LIST_PREFIX.."1Button1NormalText"]:GetFont())
