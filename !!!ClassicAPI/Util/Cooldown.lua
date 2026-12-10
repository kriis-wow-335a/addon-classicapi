local _, Private = ...

local Cos = cos
local Sin = sin
local Abs = math.abs
local Sqrt = math.sqrt
local GetTime = GetTime
local Floor = math.floor
local CreateFrame = CreateFrame

function CooldownFrame_Set(Self, Start, Duration, Enable, ForceShowDrawEdge, ModRate)
	if ( Enable and Enable ~= 0 and Start > 0 and Duration > 0 ) then
		--self:Show()
		Self:SetDrawEdge(ForceShowDrawEdge)
		Self:SetCooldown(Start, Duration, ModRate)
	else
		Self:Hide()
	end
end

function CooldownFrame_Clear(Self)
	Self:Hide()
end

function CooldownFrame_SetDisplayAsPercentage(Self, Percentage)
	local Seconds = 100
	--Self:Pause()
	Self:SetCooldown(GetTime() - Seconds * Percentage, Seconds)
end

--------------------------------------------------
-- COOLDOWN CAPTURE HELPER
--------------------------------------------------

-- The swipe skips a redraw until the sweep has moved at least this many UI units at the
-- frame's corner (its furthest point). Raise it to save more CPU, set it to 0 to redraw
-- every frame.
local MIN_STEP_UNITS = 0.4
local STEP_CONSTANT = MIN_STEP_UNITS * 360 / math.pi -- degrees = STEP_CONSTANT / diagonal

local SetCooldownAlpha

local function CooldownCaptureSetAlpha(Self, Value)
	SetCooldownAlpha(Self._Swipe, Value)
end

local function CooldownCaptureEdge(Swipe, Width, Height, Diagonal)
	local Edge = Swipe[6]

	if ( not Swipe.DrawEdge ) then
		if ( Edge ) then Edge:Hide() end
		return
	end

	local Parent = Swipe.Parent

	if ( not Edge ) then
		-- Edge (Swipe[6])
		Edge = CreateFrame("ScrollFrame", nil, Swipe)
		Edge:SetAllPoints(Swipe)
		Edge:SetFrameLevel(Swipe:GetFrameLevel())

			local Anchor = CreateFrame("Frame", nil, Edge)
			Edge:SetScrollChild(Anchor)

				local Texture = Anchor:CreateTexture(nil, "ARTWORK")
				Texture:SetPoint("CENTER", Edge)
				Texture:SetTexture(Parent._SetEdgeTexture or "Interface\\Cooldown\\edge")

				if ( Parent._SetEdgeColorR ) then
					Texture:SetVertexColor(Parent._SetEdgeColorR, Parent._SetEdgeColorG, Parent._SetEdgeColorB, Parent._SetEdgeColorA or 1)
				end

				local Anim = Texture:CreateAnimationGroup()
				Anim:SetLooping("REPEAT")

					local Rotation = Anim:CreateAnimation("Rotation")
					Rotation:SetOrigin("CENTER", 0, 0)
					Rotation:SetDuration(0)
					Rotation:SetEndDelay(15)
					Anim:Play()

		Edge.Texture, Edge.Rotation = Texture, Rotation
		Swipe[6] = Edge
	end

	-- Edge Scaling: a strip centered on the frame. The rotation origin is the center, so the
	-- strip is as long as the diagonal (rectangular) or the height (circular) to cover the frame.
	local Scale = Parent._SetEdgeScale or 1
	local EffectiveScale = Swipe:GetEffectiveScale() or 1
	local Circular = Parent._SetUseCircularEdge

	if ( Edge.W ~= Width or Edge.H ~= Height or Edge.Circular ~= Circular
	  or Edge.Scale ~= Scale or Edge.EffectiveScale ~= EffectiveScale ) then
		Edge.W, Edge.H, Edge.Circular, Edge.Scale, Edge.EffectiveScale = Width, Height, Circular, Scale, EffectiveScale

		Edge.Texture:SetSize((55 * Scale) / EffectiveScale, Circular and Height or Diagonal)
	end

	Edge:Show()
end

local function CooldownCaptureQuadrant(Point, Swipe, Point2, Coord1, Coord2, Coord3, Coord4)
	local Quadrant = CreateFrame("ScrollFrame", nil, Swipe)
	Quadrant:SetPoint(Point2, Swipe, "CENTER")
	Quadrant:SetPoint(Point)
	Quadrant:SetFrameLevel(0)

		local Anchor = CreateFrame("Frame", nil, Quadrant)
		Quadrant:SetScrollChild(Anchor)

			local Texture = Anchor:CreateTexture(nil, "ARTWORK")
			Texture:SetPoint("TOPLEFT", Quadrant, -0.5, 0.5)
			Texture:SetPoint("BOTTOMRIGHT", Quadrant, 0.5, -0.5)
			Texture:SetTexCoord(Coord1, Coord2, Coord3, Coord4)

	Quadrant.Anchor, Quadrant.Texture = Anchor, Texture

	return Quadrant
end

-- Everything that depends on the swipe's size. Runs on show and resize, never per frame.
-- Safe to call any number of times (Show and OnSizeChanged can land in any order): the
-- size-dependent work only runs when the size changed, and the edge caches its own inputs.
local function CooldownCaptureLayout(Swipe, Width, Height)
	if ( Swipe.W ~= Width or Swipe.H ~= Height ) then
		local Diagonal = Sqrt(Width * Width + Height * Height)
		local Aspect = Width / Height

		Swipe.W, Swipe.H, Swipe.Diagonal = Width, Height, Diagonal
		Swipe.Aspect = Aspect
		Swipe.Dy = (-0.5 / Aspect) - 0.5 -- Upper Left Y offset, normalized by the aspect ratio
		Swipe.Step = STEP_CONSTANT / Diagonal
		Swipe.Last = nil -- Force the next tick to redraw
		Swipe[5].Texture:SetSize(Width, Height) -- Wedge
	end

	CooldownCaptureEdge(Swipe, Width, Height, Swipe.Diagonal)
end

local function CooldownCaptureSized(Swipe, Width, Height)
	local Parent = Swipe.Parent

	if ( Parent and Width > 0 and Height > 0 and Parent:IsShown() ) then
		CooldownCaptureLayout(Swipe, Width, Height)
	end
end

local function CooldownCaptureTimer(Swipe)
	local Parent = Swipe.Parent
	local Duration = Parent._Duration

	if ( Duration and Duration > 0 ) then
		if ( Duration > 100000 ) then return end

		local Progress = ((Parent._Start + Duration + 0.2) - GetTime()) / (Duration + 0.2)
		if ( Progress > 0 ) then
			local Reverse = Swipe.Reverse -- "Inverted"
			if ( Reverse ) then Progress = 1 - Progress end

			local Degree = 360 * Progress
			local Last = Swipe.Last

			if ( Last and Abs(Degree - Last) < Swipe.Step ) then return end -- Skip redraws that can't be seen
			Swipe.Last = Degree

			local ActiveIndex = (Reverse) and (Floor(Degree / 90) + 1) or (4 - Floor(Degree / 90))
			local Wedge = Swipe[5]

			if ( ActiveIndex ~= Swipe.Index ) then
				for i = 1, 4 do
					local Quadrant = Swipe[i]

					if ( (Reverse and i < ActiveIndex) or (not Reverse and i > ActiveIndex) ) then
						Quadrant.Texture:Show()
					else
						if ( i == ActiveIndex ) then
							Wedge:SetParent(Quadrant.Anchor)
						end
						Quadrant.Texture:Hide()
					end
				end

				Swipe.Index = ActiveIndex
			end

			local Angle = (Reverse) and Degree or (90 - Degree)
			Wedge.Rotation:SetDegrees(-Angle)

			-- Wedge texture transform: the anchor vertex (Upper Left) plus step vectors
			-- 1 unit right (C, S*Aspect) and 1 unit down (-S, C*Aspect) in rotated space.
			local Aspect, Dy = Swipe.Aspect, Swipe.Dy
			local C, S = Cos(Angle), Sin(Angle)
			local CA, SA = C * Aspect, S * Aspect
			local ULx = 0.5 - C - Dy * S
			local ULy = 0.5 + Dy * CA - SA

			Wedge.Texture:SetTexCoord(
				ULx,			ULy,			-- Upper Left
				ULx - S,		ULy + CA,		-- Lower Left
				ULx + C,		ULy + SA,		-- Upper Right
				ULx + C - S,	ULy + CA + SA	-- Lower Right
			)

			local Edge = Swipe.DrawEdge and Swipe[6]
			if ( Edge ) then
				Edge.Rotation:SetDegrees(Reverse and -Degree or Degree)
			end

			return
		end
	end

	-- Bling
	if ( Swipe.Reverse ) then
		Parent:Hide()
	else
		SetCooldownAlpha(Parent, 1)
		Swipe:Hide()
	end
end

local function CooldownCaptureHide(Self)
	local Swipe = Self._Swipe

	if ( Swipe and Swipe.Parent ) then
		Swipe:Hide()
	end
end

local function CooldownCaptureShow(Self)
	local Swipe = Self._Swipe

	if ( Swipe and Swipe.Parent ) then
		Swipe.Reverse = Self:GetReverse() or nil
		Swipe.DrawEdge = Self:GetDrawEdge() or nil
		Swipe.Last = nil -- Redraw on the next tick

		local Width, Height = Swipe:GetSize()
		if ( Width > 0 and Height > 0 ) then
			CooldownCaptureLayout(Swipe, Width, Height)
		end

		SetCooldownAlpha(Self, 0)
		Swipe:Show()
	end
end

local function CooldownCapture(Self, Enabled)
	local Swipe = Self._Swipe

	if ( Enabled ) then
		if ( not Swipe ) then
			if ( not SetCooldownAlpha ) then SetCooldownAlpha = Self.SetAlpha end

			Swipe = CreateFrame("Frame")
			Swipe.Aspect, Swipe.Dy, Swipe.Step = 1, -1, 0 -- Until the first layout

			-- Quadrants
			Swipe[1] = CooldownCaptureQuadrant("TOPRIGHT", Swipe, "BOTTOMLEFT", 0.5, 1, 0, 0.5)
			Swipe[2] = CooldownCaptureQuadrant("BOTTOMRIGHT", Swipe, "TOPLEFT", 0.5, 1, 0.5, 1)
			Swipe[3] = CooldownCaptureQuadrant("BOTTOMLEFT", Swipe, "TOPRIGHT", 0, 0.5, 0.5, 1)
			Swipe[4] = CooldownCaptureQuadrant("TOPLEFT", Swipe, "BOTTOMRIGHT", 0, 0.5, 0, 0.5)

			-- Wedge (Swipe[5])
			local Wedge = CreateFrame("Frame", nil, Swipe[1].Anchor)

				local Texture = Wedge:CreateTexture(nil, "ARTWORK")
				Texture:SetPoint("BOTTOMRIGHT", Swipe, "CENTER", -0.3, 0.5)

					local Anim = Texture:CreateAnimationGroup()
					Anim:SetLooping("REPEAT")

						local Rotation = Anim:CreateAnimation("Rotation")
						Rotation:SetOrigin("BOTTOMRIGHT", 0, 0)
						Rotation:SetDuration(0)
						Rotation:SetEndDelay(15)
						Anim:Play()

			Wedge.Texture, Wedge.Rotation = Texture, Rotation
			Swipe[5] = Wedge

			-- Ownership
			local Attach = Self:GetParent() or Self
			Swipe:SetParent(Attach)
			Swipe:SetAllPoints(Attach)
			Swipe:SetFrameLevel(Attach:GetFrameLevel())
			Swipe:SetScript("OnSizeChanged", CooldownCaptureSized)

			-- Hooks
			Self:HookScript("OnShow", CooldownCaptureShow)
			Self:HookScript("OnHide", CooldownCaptureHide)

			Self._Swipe = Swipe
		end

		if ( Swipe.Parent ~= Self ) then
			Swipe.Parent = Self

			SetCooldownAlpha(Swipe, Self:GetAlpha())
			Self.SetAlpha = CooldownCaptureSetAlpha

			Swipe:SetScript("OnUpdate", CooldownCaptureTimer)

			if ( Self:IsShown() ) then
				CooldownCaptureShow(Self)
			end
		end

		return Swipe
	elseif ( Swipe and Swipe.Parent == Self ) then
		Swipe:SetScript("OnUpdate", nil)
		Swipe.Parent = nil
		Swipe:Hide()
		Self.SetAlpha = nil
		SetCooldownAlpha(Self, Swipe:GetAlpha())
	end
end

Private.CooldownCapture = CooldownCapture