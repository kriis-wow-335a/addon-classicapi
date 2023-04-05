local GetScreenWidth = GetScreenWidth
local GetScreenHeight = GetScreenHeight

local floor							= math.floor
local mod							= mod
local ceil							= math.ceil

function AnimateTexCoords(Self, Width, Height, FWidth, FHeight, NumFrames, Elapsed, Throt)
	if not Self.frame then
		Self.frame = 1
		Self.Throt = Throt
		Self.numColumns = floor(Width / FWidth)
		Self.numRows = floor(Height / FHeight)
		Self.columnWidth = FWidth / Width
		Self.rowHeight = FHeight / Height
	end
	if not Self.Throt or Self.Throt > Throt then
		local frame = Self.frame
		local framesToAdvance = floor(Self.Throt / Throt)
		while frame + framesToAdvance > NumFrames do
			frame = frame - NumFrames
		end
		frame = frame + framesToAdvance
		Self.Throt = 0
		local left = mod(frame - 1, Self.numColumns) * Self.columnWidth
		local right = left + Self.columnWidth
		local bottom = ceil(frame / Self.numColumns) * Self.rowHeight
		local top = bottom - Self.rowHeight
		Self:SetTexCoord(left, right, top, bottom)
		Self.frame = frame
	else
		Self.Throt = Self.Throt + Elapsed
	end
end

function PassClickToParent(self, ...)
	self:GetParent():Click(...)
end

--- WA TEST
function UnitFullName(unitID)
	return UnitName(unitID)
end

function GetSchoolString(arg)
	-- Return name of spell school?
	return "_UNKNOWN_"
	--print(arg)
	--SchoolStringTable[school]
end

function GetDifficultyInfo(id)
	--return "0 Player (Heroic)", "party", false, false, false, false, nil
end

function GetItemSubClassInfo(classID, subClassID)

end

function HasOverrideActionBar()
	return false
end

function HasVehicleActionBar()
	return false -- just return if in vehicle?
end

function GetAddOnEnableState()
	return 1
end