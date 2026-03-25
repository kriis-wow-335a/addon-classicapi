local SecureCall = securecall
local GameTooltip = GameTooltip
local GetMouseFocus = GetMouseFocus

local CURSOR_OBJ

local function Update(Self, Elapsed)
	if ( Elapsed and CURSOR_OBJ:IsMouseOver() ) then
		if ( Self == CURSOR_OBJ and not GameTooltip:IsOwned(CURSOR_OBJ) ) then
			SecureCall(CURSOR_OBJ:GetScript("OnEnter"), CURSOR_OBJ)
		end
	else
		Self:EnableMouse(true)

		local LeaveHandler = Self:GetScript("OnLeave")
		if ( LeaveHandler ) then
			SecureCall(LeaveHandler, Self)
		end

		if ( CURSOR_OBJ == Self ) then
			local MouseFrame = GetMouseFocus()
			if ( MouseFrame ) then
				local EnterHandler = MouseFrame:GetScript("OnEnter")
				if ( EnterHandler ) then
					SecureCall(EnterHandler, MouseFrame)
				end
			end
		end

		Self:SetScript("OnUpdate", nil)
		Self:SetScript("OnHide", nil)
	end
end

function PropagateTooltipMouseClick(Self) -- Requires OnEnter handler, placement after tooltip is set.
	CURSOR_OBJ = Self
	Self:EnableMouse(false)
	Self:SetScript("OnUpdate", Update)
	Self:SetScript("OnHide", Update)
end