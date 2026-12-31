local _G = _G

if ( _G.ActionButton_ShowOverlayGlow ) then return end

local CreateFrame = CreateFrame
local UIParent = UIParent

local Pool
local NumOverlays = 0

local function ActionButton_GetOverlayGlow()
	if ( Pool ) then
		local Index = #Pool
		local Overlay = Pool[Index]

		if ( Overlay ) then
			Pool[Index] = nil
			return Overlay
		end
	end

	NumOverlays = NumOverlays + 1
	return CreateFrame("Frame", "ActionButtonOverlay"..NumOverlays, UIParent, "ActionBarButtonSpellActivationAlert")
end

local function ActionButton_ShowOverlayGlow(Button)
	local Overlay = Button.overlay

	if ( Overlay ) then
		if ( Overlay.FadingOut ) then
			Overlay.FadingOut = nil
			Overlay.animOut:Stop()
			Overlay.animIn:Play()
		end
		return
	end

	Overlay = ActionButton_GetOverlayGlow()
	Button.overlay = Overlay

	local Width, Height = Button:GetSize()
	local OffsetX, OffsetY = Width * 0.2, Height * 0.2

	Overlay:SetParent(Button)
	Overlay:ClearAllPoints()
	-- Make the height/width available before the next frame.
	Overlay:SetSize(Width * 1.4, Height * 1.4)
	Overlay:SetPoint("TOPLEFT", Button, "TOPLEFT", -OffsetX, OffsetY)
	Overlay:SetPoint("BOTTOMRIGHT", Button, "BOTTOMRIGHT", OffsetX, -OffsetY)
	Overlay.animIn:Play()
end

local function ActionButton_OverlayGlowAnimOutFinished(AnimationGroup)
	local Overlay = AnimationGroup:GetParent()

	-- Cleared before Hide() so OnHide can't release the overlay twice.
	Overlay.FadingOut = nil
	Overlay:GetParent().overlay = nil
	Overlay:Hide()

	Pool = Pool or {}
	Pool[#Pool + 1] = Overlay
end

local function ActionButton_HideOverlayGlow(Button)
	local Overlay = Button.overlay
	if ( not Overlay ) then return end

	if ( Overlay.animIn:IsPlaying() ) then
		Overlay.animIn:Stop()
	end

	if ( Button:IsVisible() ) then
		-- IsPlaying() can't be trusted in OnHide.
		Overlay.FadingOut = true
		Overlay.animOut:Play()
	else
		ActionButton_OverlayGlowAnimOutFinished(Overlay.animOut)
	end
end

local function ActionButton_OverlayGlowOnUpdate(Overlay, Elapsed)
	AnimateTexCoords(Overlay.ants, 256, 256, 48, 48, 22, Elapsed, 0.01)
end

local function ActionButton_OverlayGlowAnimInFinished(AnimationGroup)
	local Overlay = AnimationGroup:GetParent()
	local Width, Height = Overlay:GetSize()

	Overlay.innerGlow:SetSize(Width, Height)
	Overlay.outerGlow:SetSize(Width, Height)
	Overlay.outerGlowOver:SetSize(Width, Height)

	Overlay.spark.animIn:Stop()
	Overlay.innerGlow.animIn:Stop()
	Overlay.innerGlowOver.animIn:Stop()
	Overlay.outerGlow.animIn:Stop()
	Overlay.outerGlowOver.animIn:Stop()
	Overlay.ants.animIn:Stop()
end

-- Global
_G.ActionButton_GetOverlayGlow = ActionButton_GetOverlayGlow
_G.ActionButton_ShowOverlayGlow = ActionButton_ShowOverlayGlow
_G.ActionButton_HideOverlayGlow = ActionButton_HideOverlayGlow
_G.ActionButton_OverlayGlowOnUpdate = ActionButton_OverlayGlowOnUpdate
_G.ActionButton_OverlayGlowAnimInFinished = ActionButton_OverlayGlowAnimInFinished
_G.ActionButton_OverlayGlowAnimOutFinished = ActionButton_OverlayGlowAnimOutFinished