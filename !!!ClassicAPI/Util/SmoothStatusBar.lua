-- https://github.com/tomrus88/BlizzardInterfaceCode/blob/master/Interface/SharedXML/SmoothStatusBar.lua
if ( not SmoothStatusBarMixin ) then
	local _, Private = ...

	local Next = next
	local Pairs = pairs
	local Abs = math.abs
	local Clamp = Clamp
	local FrameDeltaLerp = FrameDeltaLerp

	local FrameTick = Private.FrameTick
	local FrameTick_Start = FrameTick.Start
	local FrameTick_Stop = FrameTick.Stop

	local Bars = {} -- [Bar] -> target value
	local IsProcessing = false

	local function IsCloseEnough(Bar, NewValue, TargetValue)
		local Min, Max = Bar:GetMinMaxValues()
		local Range = Max - Min
		if ( Range > 0 ) then
			return Abs((NewValue - TargetValue) / Range) < .00001
		end

		return true
	end

	local function ProcessSmoothStatusBars(Elapsed)
		for Bar, TargetValue in Pairs(Bars) do
			local EffectiveTargetValue = Clamp(TargetValue, Bar:GetMinMaxValues())
			local NewValue = FrameDeltaLerp(Bar:GetValue(), EffectiveTargetValue, .25, Elapsed)

			if ( IsCloseEnough(Bar, NewValue, EffectiveTargetValue) ) then
				Bars[Bar] = nil
				Bar:SetValue(EffectiveTargetValue)
			else
				Bar:SetValue(NewValue)
			end
		end

		if ( not Next(Bars) ) then
			IsProcessing = nil
			FrameTick_Stop(ProcessSmoothStatusBars)
		end
	end

	local SmoothStatusBarMixin = {}

	function SmoothStatusBarMixin:ResetSmoothedValue(Value) --If nil, tries to set to the last target Value
		local TargetValue = Bars[self]
		if ( TargetValue ) then
			Bars[self] = nil
			self:SetValue(Value or TargetValue)
		elseif ( Value ) then
			self:SetValue(Value)
		end
	end

	function SmoothStatusBarMixin:SetSmoothedValue(Value)
		Bars[self] = Value

		if ( not IsProcessing ) then
			IsProcessing = true
			FrameTick_Start(ProcessSmoothStatusBars)
		end
	end

	function SmoothStatusBarMixin:SetMinMaxSmoothedValue(Min, Max)
		self:SetMinMaxValues(Min, Max)

		local TargetValue = Bars[self]
		if ( TargetValue ) then
			local Ratio = 1
			if ( Max ~= 0 and self.lastSmoothedMax and self.lastSmoothedMax ~= 0 ) then
				Ratio = Max / self.lastSmoothedMax
			end

			Bars[self] = TargetValue * Ratio
		end

		self.lastSmoothedMin = Min
		self.lastSmoothedMax = Max
	end

	_G.SmoothStatusBarMixin = SmoothStatusBarMixin
end