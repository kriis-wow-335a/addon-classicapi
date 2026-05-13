local _G = _G
local SecureCall = securecall
local GameTooltip = GameTooltip
local GetMouseFocus = GetMouseFocus

local IsMouseOver = UIParent.IsMouseOver
local IsOwned = GameTooltip.IsOwned

local CURSOR_OBJECT

local function Update(Self, Elapsed)
	if ( not IsMouseOver(CURSOR_OBJECT) ) then
		Self:EnableMouse(true)
		Self:SetScript("OnUpdate", nil)
		Self:SetScript("OnHide", nil)

		local LeaveHandler = Self:GetScript("OnLeave")
		if ( LeaveHandler ) then
			SecureCall(LeaveHandler, Self)
		end

		local MouseFrame = GetMouseFocus()
		if ( MouseFrame ) then
			local EnterHandler = MouseFrame:GetScript("OnEnter")
			if ( EnterHandler ) then
				SecureCall(EnterHandler, MouseFrame)
			end
		end

		return
	end

	if ( Self == CURSOR_OBJECT and not IsOwned(GameTooltip, CURSOR_OBJECT) ) then
		SecureCall(CURSOR_OBJECT:GetScript("OnEnter"), CURSOR_OBJECT)
	end
end

function PropagateTooltipMouseClick(Self) -- Requires OnEnter handler, placement after tooltip is set.
	CURSOR_OBJECT = Self
	Self:EnableMouse(false)

	-- Hotfix: Clique has issues when object is captured over actual unitframe.
	if ( _G.Clique ) then
		Self:Show()
		return
	end

	Self:SetScript("OnUpdate", Update)
	Self:SetScript("OnHide", Update)
end