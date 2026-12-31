--[[
	C_EasyMenu
	Displays a menu from a table, using C_UIDropDownMenu.

	C_EasyMenu(menuList, menuFrame, anchor, x, y, displayMode, autoHideDelay)
	autoHideDelay is unused, as in 3.3.5a.
]]

function C_EasyMenu(MenuList, MenuFrame, Anchor, X, Y, DisplayMode, AutoHideDelay)
	if ( DisplayMode == "MENU" ) then
		MenuFrame.displayMode = DisplayMode
	end
	C_UIDropDownMenu_Initialize(MenuFrame, C_EasyMenu_Initialize, DisplayMode, nil, MenuList)
	C_ToggleDropDownMenu(1, nil, MenuFrame, Anchor, X, Y, MenuList)
end

function C_EasyMenu_Initialize(Frame, Level, MenuList)
	for Index = 1, #MenuList do
		local Value = MenuList[Index]
		if ( Value.text ) then
			Value.index = Index
			C_UIDropDownMenu_AddButton(Value, Level)
		end
	end
end
