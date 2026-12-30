local _G = _G
local type = type
local tonumber = tonumber
local select = select
local wipe = wipe
local strsub = strsub
local gsub = gsub
local issecure = issecure
local securecall = securecall
local CreateFrame = CreateFrame
local GetCursorPosition = GetCursorPosition
local GetScreenWidth = GetScreenWidth
local PlaySound = PlaySound
local GetCVar = GetCVar

local C_UIDROPDOWNMENU_BUTTON_HEIGHT = UIDROPDOWNMENU_BUTTON_HEIGHT
local C_UIDROPDOWNMENU_BORDER_HEIGHT = UIDROPDOWNMENU_BORDER_HEIGHT

C_UIDROPDOWNMENU_MAXLEVELS = 2
C_UIDROPDOWNMENU_MINBUTTONS = 8
C_UIDROPDOWNMENU_MAXBUTTONS = 8
C_UIDROPDOWNMENU_OPEN_MENU = nil
C_UIDROPDOWNMENU_INIT_MENU = nil
C_UIDROPDOWNMENU_MENU_LEVEL = 1
C_UIDROPDOWNMENU_MENU_VALUE = nil
C_UIDROPDOWNMENU_DEFAULT_TEXT_HEIGHT = nil
C_OPEN_DROPDOWNMENUS = {}

local C_UIDropDownMenuDelegate = CreateFrame("FRAME")

local listFramePrefix = "C_DropDownList"
local buttonPrefix = "Button"

for i = 1, 2 do
	local listName = listFramePrefix .. i
	local f = CreateFrame("Button", listName, nil, "C_UIDropDownListTemplate")
	f:SetID(i)
	f:SetSize(180, 10)
	f:SetToplevel(true)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:Hide()

	if i == 1 then
		local fontName, fontHeight, fontFlags = _G[listName.."Button1NormalText"]:GetFont()
		C_UIDROPDOWNMENU_DEFAULT_TEXT_HEIGHT = fontHeight
	end
	UIMenus[#UIMenus+1] = listName
end

C_UIDropDownMenu_OnUpdate = UIDropDownMenu_OnUpdate
C_UIDropDownMenu_StartCounting = UIDropDownMenu_StartCounting
C_UIDropDownMenu_StopCounting = UIDropDownMenu_StopCounting

local function getButton(level, id)
	return _G[listFramePrefix..level..buttonPrefix..id]
end

local function getPart(frame, part)
	return _G[frame:GetName()..part]
end

-- button width, not counting any icon
local function measure(button, info)
	local width = getPart(button, "NormalText"):GetWidth() + 40
	if ( info.hasArrow or info.hasColorSwatch ) then width = width + 10 end
	if ( info.notCheckable ) then width = width - 30 end
	return width + (info.padding or 0)
end

function C_UIDropDownMenuDelegate_OnAttributeChanged (self, attribute, value)
	if ( attribute == "createframes" and value == true ) then
		C_UIDropDownMenu_CreateFrames(self:GetAttribute("createframes-level"), self:GetAttribute("createframes-index"))
	elseif ( attribute == "initmenu" ) then
		C_UIDROPDOWNMENU_INIT_MENU = value
	elseif ( attribute == "openmenu" ) then
		C_UIDROPDOWNMENU_OPEN_MENU = value
	end
end

C_UIDropDownMenuDelegate:SetScript("OnAttributeChanged", C_UIDropDownMenuDelegate_OnAttributeChanged)

function C_UIDropDownMenu_InitializeHelper (frame)
	if ( frame ~= C_UIDROPDOWNMENU_OPEN_MENU ) then
		C_UIDROPDOWNMENU_MENU_LEVEL = 1
	end

	C_UIDropDownMenuDelegate:SetAttribute("initmenu", frame)

	local button, dropDownList
	for i = 1, C_UIDROPDOWNMENU_MAXLEVELS, 1 do
		dropDownList = _G[listFramePrefix..i]
		if ( i >= C_UIDROPDOWNMENU_MENU_LEVEL or frame ~= C_UIDROPDOWNMENU_OPEN_MENU ) then
			dropDownList.numButtons = 0
			dropDownList.maxWidth = 0
			for j=1, C_UIDROPDOWNMENU_MAXBUTTONS, 1 do
				_G[listFramePrefix..i..buttonPrefix..j]:Hide()
			end
			dropDownList:Hide()
		end
	end
	frame:SetHeight(C_UIDROPDOWNMENU_BUTTON_HEIGHT * 2)
end

function C_UIDropDownMenu_Initialize(frame, initFunction, displayMode, level, menuList)
	frame.menuList = menuList
	securecall("C_UIDropDownMenu_InitializeHelper", frame)

	if ( initFunction ) then
		frame.initialize = initFunction
		initFunction(frame, level, frame.menuList)
	end

	if ( displayMode == "MENU" ) then
		local name = frame:GetName()
		_G[name.."Left"]:Hide()
		_G[name.."Middle"]:Hide()
		_G[name.."Right"]:Hide()
		local btn = _G[name..buttonPrefix]
		_G[name.."ButtonNormalTexture"]:SetTexture("")
		_G[name.."ButtonDisabledTexture"]:SetTexture("")
		_G[name.."ButtonPushedTexture"]:SetTexture("")
		_G[name.."ButtonHighlightTexture"]:SetTexture("")
		btn:ClearAllPoints()
		btn:SetPoint("LEFT", name.."Text", "LEFT", -9, 0)
		btn:SetPoint("RIGHT", name.."Text", "RIGHT", 6, 0)
		frame.displayMode = "MENU"
	end
end

local UIDropDownMenu_ButtonInfo = {}
local UIDropDownMenu_SecureInfo = {}

function C_UIDropDownMenu_CreateInfo()
	local info = issecure() and UIDropDownMenu_SecureInfo or UIDropDownMenu_ButtonInfo
	wipe(info)
	return info
end

function C_UIDropDownMenu_CreateFrames(level, index)
	while ( level > C_UIDROPDOWNMENU_MAXLEVELS ) do
		C_UIDROPDOWNMENU_MAXLEVELS = C_UIDROPDOWNMENU_MAXLEVELS + 1;
		local newList = CreateFrame("Button", listFramePrefix..C_UIDROPDOWNMENU_MAXLEVELS, nil, "C_UIDropDownListTemplate");
		newList:SetFrameStrata("FULLSCREEN_DIALOG");
		newList:SetToplevel(1);
		newList:Hide();
		newList:SetID(C_UIDROPDOWNMENU_MAXLEVELS);
		newList:SetWidth(180)
		newList:SetHeight(10)
		for i=C_UIDROPDOWNMENU_MINBUTTONS+1, C_UIDROPDOWNMENU_MAXBUTTONS do
			local newButton = CreateFrame("Button", listFramePrefix..C_UIDROPDOWNMENU_MAXLEVELS..buttonPrefix..i, newList, "C_UIDropDownMenuButtonTemplate");
			newButton:SetID(i);
		end
	end

	while ( index > C_UIDROPDOWNMENU_MAXBUTTONS ) do
		C_UIDROPDOWNMENU_MAXBUTTONS = C_UIDROPDOWNMENU_MAXBUTTONS + 1;
		for i=1, C_UIDROPDOWNMENU_MAXLEVELS do
			local newButton = CreateFrame("Button", listFramePrefix..i..buttonPrefix..C_UIDROPDOWNMENU_MAXBUTTONS, _G[listFramePrefix..i], "C_UIDropDownMenuButtonTemplate");
			newButton:SetID(C_UIDROPDOWNMENU_MAXBUTTONS);
		end
	end
end

function C_UIDropDownMenu_AddButton(info, level)
	level = level or 1
	local listFrame = _G[listFramePrefix..level]
	local index = listFrame and (listFrame.numButtons + 1) or 1
	local width

	C_UIDropDownMenuDelegate:SetAttribute("createframes-level", level)
	C_UIDropDownMenuDelegate:SetAttribute("createframes-index", index)
	C_UIDropDownMenuDelegate:SetAttribute("createframes", true)

	listFrame = listFrame or _G[listFramePrefix..level]
	local listFrameName = listFrame:GetName()
	listFrame.numButtons = index

	local buttonName = listFrameName..buttonPrefix..index
	local button = _G[buttonName]
	local normalText = _G[buttonName.."NormalText"]
	local icon = _G[buttonName.."Icon"]
	local invisibleButton = _G[buttonName.."InvisibleButton"]

	button:SetDisabledFontObject(GameFontDisableSmallLeft)
	invisibleButton:Hide()
	button:Enable()

	if ( info.notClickable or info.isTitle ) then
		info.disabled = 1
		button:SetDisabledFontObject(info.isTitle and GameFontNormalSmallLeft or GameFontHighlightSmallLeft)
	end

	if ( info.disabled ) then
		button:Disable()
		invisibleButton:Show()
		info.colorCode = nil
	end

	if ( info.text ) then
		button:SetText(info.colorCode and (info.colorCode..info.text.."|r") or info.text)
		width = measure(button, info)

		if ( info.icon ) then
			icon:SetTexture(info.icon)
			if ( info.tCoordLeft ) then
				icon:SetTexCoord(info.tCoordLeft, info.tCoordRight, info.tCoordTop, info.tCoordBottom)
			else
				icon:SetTexCoord(0, 1, 0, 1)
			end
			icon:Show()
			width = width + 10
		else
			icon:Hide()
		end

		if ( width > listFrame.maxWidth ) then listFrame.maxWidth = width end

		local fontObj = info.fontObject or GameFontHighlightSmallLeft
		button:SetNormalFontObject(fontObj)
		button:SetHighlightFontObject(fontObj)
	else
		button:SetText("")
		icon:Hide()
	end

	-- Bulk attribute assignment
	button.func = info.func
	button.owner = info.owner
	button.hasOpacity = info.hasOpacity
	button.opacity = info.opacity
	button.opacityFunc = info.opacityFunc
	button.cancelFunc = info.cancelFunc
	button.swatchFunc = info.swatchFunc
	button.keepShownOnClick = info.keepShownOnClick
	button.tooltipTitle = info.tooltipTitle
	button.tooltipText = info.tooltipText
	button.arg1 = info.arg1
	button.arg2 = info.arg2
	button.hasArrow = info.hasArrow
	button.hasColorSwatch = info.hasColorSwatch
	button.notCheckable = info.notCheckable
	button.menuList = info.menuList
	button.tooltipWhileDisabled = info.tooltipWhileDisabled
	button.tooltipOnButton = info.tooltipOnButton
	button.noClickSound = info.noClickSound
	button.padding = info.padding
	button.value = info.value or info.text

	local expandArrow = _G[buttonName.."ExpandArrow"]
	if ( info.hasArrow ) then expandArrow:Show() else expandArrow:Hide() end

	local xPos = info.notCheckable and 15 or 17
	local yPos = -((button:GetID() - 1) * C_UIDROPDOWNMENU_BUTTON_HEIGHT) - C_UIDROPDOWNMENU_BORDER_HEIGHT

	normalText:ClearAllPoints()
	if ( info.notCheckable ) then
		if ( info.justifyH == "CENTER" ) then
			normalText:SetPoint("CENTER", button, "CENTER", -7, 0)
		else
			normalText:SetPoint("LEFT", button, "LEFT", 0, 0)
		end
	else
		normalText:SetPoint("LEFT", button, "LEFT", 20, 0)
	end

	local openMenu = C_UIDROPDOWNMENU_OPEN_MENU or C_UIDROPDOWNMENU_INIT_MENU
	if ( openMenu and openMenu.displayMode == "MENU" and not info.notCheckable ) then
		xPos = xPos - 6
	end

	button:SetPoint("TOPLEFT", button:GetParent(), "TOPLEFT", xPos, yPos)

	-- Logic for checking if the button is the selected one
	if ( openMenu ) then
		if ( button:GetText() == openMenu.selectedName or button:GetID() == openMenu.selectedID or button.value == openMenu.selectedValue ) then
			info.checked = 1
		end
	end

	local checked = type(info.checked) == "function" and info.checked() or info.checked
	local check = _G[buttonName.."Check"]

	if ( checked ) then
		button:LockHighlight()
		check:Show()
	else
		button:UnlockHighlight()
		check:Hide()
	end
	button.checked = info.checked

	if ( C_UIDROPDOWNMENU_OPEN_MENU and not info.notCheckable ) then
		local isRadio = info.isRadio
		check:SetDesaturated(info.disabled or (isRadio and not checked))
		check:SetAlpha((info.disabled or (isRadio and not checked)) and 0.25 or 1)

		if ( isRadio ) then
			check:SetTexture("Interface\\Buttons\\UI-RadioButton")
			check:Show()
			if ( checked ) then check:SetTexCoord(.25, .5, 0, 1) else check:SetTexCoord(0, .25, 0, 1) end
		else
			check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
			check:SetTexCoord(0, 1, 0, 1)
		end
	end

	if ( info.hasColorSwatch ) then
		_G[buttonName.."ColorSwatchNormalTexture"]:SetVertexColor(info.r, info.g, info.b)
		button.r, button.g, button.b = info.r, info.g, info.b
		_G[buttonName.."ColorSwatch"]:Show()
	else
		_G[buttonName.."ColorSwatch"]:Hide()
	end

	listFrame:SetHeight((index * C_UIDROPDOWNMENU_BUTTON_HEIGHT) + (C_UIDROPDOWNMENU_BORDER_HEIGHT * 2))
	button:Show()
end

function C_UIDropDownMenu_Refresh(frame, useValue, dropdownLevel)
	dropdownLevel = dropdownLevel or C_UIDROPDOWNMENU_MENU_LEVEL
	local maxWidth = 0
	local selName, selID, selValue = frame.selectedName, frame.selectedID, frame.selectedValue

	for i=1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local button = _G[listFramePrefix..dropdownLevel..buttonPrefix..i]
		if not button then break end

		local checked = (selName and button:GetText() == selName) or (selID and button:GetID() == selID) or (selValue and button.value == selValue)
		local checkImage = _G[button:GetName().."Check"]

		if ( checked ) then
			C_UIDropDownMenu_SetText(frame, useValue and button.value or button:GetText())
			button:LockHighlight()
			checkImage:Show()
		else
			button:UnlockHighlight()
			checkImage:Hide()
		end

		if ( button:IsShown() ) then
			maxWidth = math.max(maxWidth, measure(button, button))
		end
	end

	local listFrame = _G[listFramePrefix..dropdownLevel]
	for i=1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local btn = _G[listFramePrefix..dropdownLevel..buttonPrefix..i]
		if btn then btn:SetWidth(maxWidth) else break end
	end
	listFrame:SetWidth(maxWidth + 25)
end

function C_ToggleDropDownMenu(level, value, dropDownFrame, anchorName, xOffset, yOffset, menuList, button)
	level = level or 1
	C_UIDropDownMenuDelegate:SetAttribute("createframes-level", level)
	C_UIDropDownMenuDelegate:SetAttribute("createframes-index", 0)
	C_UIDropDownMenuDelegate:SetAttribute("createframes", true)

	C_UIDROPDOWNMENU_MENU_LEVEL = level
	C_UIDROPDOWNMENU_MENU_VALUE = value

	local listFrame = _G[listFramePrefix..level]
	local tempFrame = dropDownFrame or button:GetParent()

	if ( listFrame:IsShown() and (C_UIDROPDOWNMENU_OPEN_MENU == tempFrame) ) then
		listFrame:Hide()
	else
		local uiScale = 1
		local uiParentScale = UIParent:GetScale()
		if ( tempFrame ~= WorldMapContinentDropDown and tempFrame ~= WorldMapZoneDropDown ) then
			if ( GetCVar("useUIScale") == "1" ) then
				uiScale = tonumber(GetCVar("uiscale"))
				if ( uiParentScale < uiScale ) then uiScale = uiParentScale end
			else
				uiScale = uiParentScale
			end
		end
		listFrame:SetScale(uiScale)
		listFrame:Hide()

		local point, relativePoint, relativeTo, anchorFrame = "TOPLEFT", "BOTTOMLEFT"

		if ( level == 1 ) then
			C_UIDropDownMenuDelegate:SetAttribute("openmenu", dropDownFrame)
			listFrame:ClearAllPoints()
			if ( not anchorName ) then
				xOffset = dropDownFrame.xOffset or 8
				yOffset = dropDownFrame.yOffset or 22
				point = dropDownFrame.point or "TOPLEFT"
				relativeTo = dropDownFrame.relativeTo or (C_UIDROPDOWNMENU_OPEN_MENU:GetName().."Left")
				relativePoint = dropDownFrame.relativePoint or "BOTTOMLEFT"
			elseif ( anchorName == "cursor" ) then
				local cursorX, cursorY = GetCursorPosition()
				xOffset = (cursorX / uiScale) + (xOffset or 0)
				yOffset = (cursorY / uiScale) + (yOffset or 0)
			else
				xOffset, yOffset = dropDownFrame.xOffset or xOffset or 8, dropDownFrame.yOffset or yOffset or 22
				point = dropDownFrame.point or "TOPLEFT"
				relativeTo = dropDownFrame.relativeTo or anchorName
				relativePoint = dropDownFrame.relativePoint or "BOTTOMLEFT"
			end
			listFrame:SetPoint(point, relativeTo, relativePoint, xOffset, yOffset)
		else
			if ( not dropDownFrame ) then dropDownFrame = C_UIDROPDOWNMENU_OPEN_MENU end
			listFrame:ClearAllPoints()
			anchorFrame = (strsub(button:GetParent():GetName(), 1, 12) == listFramePrefix) and button or button:GetParent()
			listFrame:SetPoint("TOPLEFT", anchorFrame, "TOPRIGHT", 0, 0)
		end

		local listFrameName = listFrame:GetName()
		local isMenu = dropDownFrame and dropDownFrame.displayMode == "MENU"
		_G[listFrameName.."Backdrop"]:SetShown(not isMenu)
		_G[listFrameName.."MenuBackdrop"]:SetShown(isMenu)

		dropDownFrame.menuList = menuList
		C_UIDropDownMenu_Initialize(dropDownFrame, dropDownFrame.initialize, nil, level, menuList)

		if ( listFrame.numButtons == 0 ) then return end

		listFrame:Show()
		local x, y = listFrame:GetCenter()
		if ( not x or not y ) then listFrame:Hide(); return end

		listFrame.onHide = dropDownFrame.onHide
		local offY = (y - listFrame:GetHeight()/2) < 0
		local offX = listFrame:GetRight() > GetScreenWidth()

		-- Simplified screen bounds correction
		if ( offY or offX ) then
			if ( level == 1 ) then
				if ( offY ) then point = gsub(point, "TOP", "BOTTOM"); relativePoint = gsub(relativePoint, "TOP", "BOTTOM") end
				if ( offX ) then point = gsub(point, "LEFT", "RIGHT"); relativePoint = gsub(relativePoint, "LEFT", "RIGHT") end
				listFrame:ClearAllPoints()
				listFrame:SetPoint(point, relativeTo, (anchorName == "cursor" and "BOTTOMLEFT" or relativePoint), xOffset, yOffset)
			else
				-- Sub-menu adjustment
				listFrame:ClearAllPoints()
				listFrame:SetPoint(offY and "BOTTOMRIGHT" or "TOPRIGHT", anchorFrame, offY and "BOTTOMLEFT" or "TOPLEFT", offX and -11 or 0, offY and -14 or 14)
			end
		end
	end
end

local function setSelected(frame, name, id, value, useValue)
	frame.selectedName, frame.selectedID, frame.selectedValue = name, id, value
	C_UIDropDownMenu_Refresh(frame, useValue)
end

function C_UIDropDownMenu_SetSelectedName(frame, name, useValue)
	setSelected(frame, name, nil, nil, useValue)
end

function C_UIDropDownMenu_SetSelectedValue(frame, value, useValue)
	setSelected(frame, nil, nil, value, useValue)
end

function C_UIDropDownMenu_SetSelectedID(frame, id, useValue)
	setSelected(frame, nil, id, nil, useValue)
end

function C_UIDropDownMenu_GetSelectedName(frame)
	return frame.selectedName
end

function C_UIDropDownMenu_GetSelectedID(frame)
	if ( frame.selectedID ) then return frame.selectedID end
	local name, value = frame.selectedName, frame.selectedValue
	for i=1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local button = getButton(C_UIDROPDOWNMENU_MENU_LEVEL, i)
		if ( name ) then
			if ( button:GetText() == name ) then return i end
		elseif ( value and button.value == value ) then
			return i
		end
	end
end

function C_UIDropDownMenu_GetSelectedValue(frame)
	return frame.selectedValue
end

function C_UIDropDownMenuButton_OnClick(self)
	local checked = self.checked
	if ( type(checked) == "function" ) then
		checked = checked()
	end

	if ( self.keepShownOnClick ) then
		if ( checked ) then
			_G[self:GetName().."Check"]:Hide()
			checked = false
		else
			_G[self:GetName().."Check"]:Show()
			checked = true
		end
	else
		self:GetParent():Hide()
	end

	if ( type(self.checked) ~= "function" ) then
		self.checked = checked
	end

	-- saving this here because func might use a dropdown, changing this self's attributes
	local playSound = true
	if ( self.noClickSound ) then
		playSound = false
	end

	local func = self.func
	if ( func ) then
		func(self, self.arg1, self.arg2, checked)
	else
		return
	end

	if ( playSound ) then
		PlaySound("UChatScrollButton")
	end
end

function C_HideDropDownMenu(level)
	_G[listFramePrefix..level]:Hide()
end

function C_CloseDropDownMenus(level)
	for i=level or 1, C_UIDROPDOWNMENU_MAXLEVELS do
		_G[listFramePrefix..i]:Hide()
	end
end

function C_UIDropDownMenu_OnHide(self)
	local id = self:GetID()
	if ( self.onHide ) then
		self.onHide(id+1)
		self.onHide = nil
	end
	C_CloseDropDownMenus(id+1)
	C_OPEN_DROPDOWNMENUS[id] = nil
end

function C_UIDropDownMenu_SetWidth(frame, width, padding)
	getPart(frame, "Middle"):SetWidth(width)
	frame:SetWidth(width + (padding or 50))
	getPart(frame, "Text"):SetWidth(padding and width or width - 25)
	frame.noResize = 1
end

function C_UIDropDownMenu_SetButtonWidth(frame, width)
	if ( width == "TEXT" ) then
		width = _G[frame:GetName().."Text"]:GetWidth()
	end

	_G[frame:GetName()..buttonPrefix]:SetWidth(width)
	frame.noResize = 1
end

function C_UIDropDownMenu_SetText(frame, text)
	getPart(frame, "Text"):SetText(text)
end

function C_UIDropDownMenu_GetText(frame)
	return getPart(frame, "Text"):GetText()
end

function C_UIDropDownMenu_ClearAll(frame)
	frame.selectedName, frame.selectedID, frame.selectedValue = nil, nil, nil
	C_UIDropDownMenu_SetText(frame, "")
	for i=1, C_UIDROPDOWNMENU_MAXBUTTONS do
		local button = getButton(C_UIDROPDOWNMENU_MENU_LEVEL, i)
		button:UnlockHighlight()
		getPart(button, "Check"):Hide()
	end
end

function C_UIDropDownMenu_JustifyText(frame, justification)
	local text = _G[frame:GetName().."Text"]
	text:ClearAllPoints()
	if ( justification == "LEFT" ) then
		text:SetPoint("LEFT", frame:GetName().."Left", "LEFT", 27, 2)
		text:SetJustifyH("LEFT")
	elseif ( justification == "RIGHT" ) then
		text:SetPoint("RIGHT", frame:GetName().."Right", "RIGHT", -43, 2)
		text:SetJustifyH("RIGHT")
	elseif ( justification == "CENTER" ) then
		text:SetPoint("CENTER", frame:GetName().."Middle", "CENTER", -5, 2)
		text:SetJustifyH("CENTER")
	end
end

function C_UIDropDownMenu_SetAnchor(dropdown, xOffset, yOffset, point, relativeTo, relativePoint)
	dropdown.xOffset = xOffset
	dropdown.yOffset = yOffset
	dropdown.point = point
	dropdown.relativeTo = relativeTo
	dropdown.relativePoint = relativePoint
end

function C_UIDropDownMenu_GetCurrentDropDown()
	return C_UIDROPDOWNMENU_OPEN_MENU or C_UIDROPDOWNMENU_INIT_MENU
end

function C_UIDropDownMenuButton_GetChecked(self)
	return _G[self:GetName().."Check"]:IsShown()
end

function C_UIDropDownMenuButton_GetName(self)
	return _G[self:GetName().."NormalText"]:GetText()
end

function C_UIDropDownMenuButton_OpenColorPicker(self, button)
	CloseMenus()
	button = button or self
	C_UIDROPDOWNMENU_MENU_VALUE = button.value
	OpenColorPicker(button)
end

function C_UIDropDownMenu_DisableButton(level, id)
	getButton(level, id):Disable()
end

function C_UIDropDownMenu_EnableButton(level, id)
	getButton(level, id):Enable()
end

function C_UIDropDownMenu_SetButtonText(level, id, text, colorCode)
	getButton(level, id):SetText(colorCode and (colorCode..text.."|r") or text)
end

local function setEnabled(dropDown, enabled)
	local label = getPart(dropDown, "Label")
	local c = enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR
	if ( label ) then label:SetVertexColor(c.r, c.g, c.b) end
	c = enabled and HIGHLIGHT_FONT_COLOR or GRAY_FONT_COLOR
	getPart(dropDown, "Text"):SetVertexColor(c.r, c.g, c.b)
	local button = getPart(dropDown, buttonPrefix)
	if ( enabled ) then button:Enable() else button:Disable() end
	dropDown.isDisabled = not enabled and 1 or nil
end

function C_UIDropDownMenu_DisableDropDown(dropDown)
	setEnabled(dropDown, false)
end

function C_UIDropDownMenu_EnableDropDown(dropDown)
	setEnabled(dropDown, true)
end

function C_UIDropDownMenu_IsEnabled(dropDown)
	return not dropDown.isDisabled
end

-- only valid right after the dropdown has been initialized
function C_UIDropDownMenu_GetValue(id)
	local button = getButton(1, id)
	return button and button.value
end

function C_UIDropDownMenu_OpenSubMenu(owner, anchor)
	local level = owner:GetParent():GetID() + 1
	local listFrame = _G[listFramePrefix..level]
	if ( not listFrame or not listFrame:IsShown() or select(2, listFrame:GetPoint()) ~= anchor ) then
		C_ToggleDropDownMenu(level, owner.value, nil, nil, nil, nil, owner.menuList, anchor)
	end
end

function C_UIDropDownMenu_ShowTooltip(button)
	if ( button.tooltipOnButton ) then
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:AddLine(button.tooltipTitle, 1, 1, 1)
		GameTooltip:AddLine(button.tooltipText)
		GameTooltip:Show()
	else
		GameTooltip_AddNewbieTip(button, button.tooltipTitle, 1, 1, 1, button.tooltipText, 1)
	end
end
