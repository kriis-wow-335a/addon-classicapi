if ( C_NewItems ) then return end
C_NewItems = CreateFrame("Frame")

local CursorHasItem = CursorHasItem
local C_Timer_After = C_Timer.After
local GetContainerItemID = GetContainerItemID
local GetContainerNumSlots = GetContainerNumSlots
local GetContainerItemInfo = GetContainerItemInfo

--[[

	C_NewItems Helper
	-----
	Information:
		An item is considered "new" if it goes to an empty slot, or
		a stack is increased.

	Notes:
		To prevent randomly using resources, you must call one of the
		C_NewItems functions to start monitoring new items.

		If CAPI eventually uses more inventory information, then
		create a shared system. Until then, this works.

	Known Issues:
		When swapping gear using Equipment Manager, items unequipped
		are considered new.

		Changing zones fires BAG_UPDATE a lot. Throttle?

]]

local INVENTORY, ITEM_LOCK
local MIN, MAX = 0, 4

local function SetContainer(ContainerIndex, SlotIndex)
	if ( ContainerIndex >= MIN and ContainerIndex <= MAX ) then
		local Size = GetContainerNumSlots(ContainerIndex)
		local Container = INVENTORY[ContainerIndex]

		if ( Size > 0 ) then
			local Start, End

			if ( not Container ) then
				Container = {}
				INVENTORY[ContainerIndex] = Container
				Start = 1
			elseif ( Size ~= Container.Size ) then
				if ( Size > Container.Size ) then
					Start = Size-Container.Size
				else
					Start = Size
					End = Container.Size
				end
			end

			if ( Start ) then
				for i=Start,(End or Size) do
					Container[i] = (Start == 1 or End) and {} or nil -- 40 bytes down the drain!
				end
			end

			Container.Size = Size
		else
			INVENTORY[ContainerIndex] = false
		end
	end
end

local function UpdateContainer(ContainerIndex, Initial)
	local Container = INVENTORY[ContainerIndex]

	if ( Container ) then
		for SlotIndex=1, Container.Size do
			local Slot, ID, Stack, New, _ = Container[SlotIndex], GetContainerItemID(ContainerIndex, SlotIndex)

			if ( ID ) then
				_, Stack = GetContainerItemInfo(ContainerIndex, SlotIndex)
				New = ( not Initial and ID ~= ITEM_LOCK and (not Slot.Stack or Slot.New == ID or (Slot.Stack ~= Stack and Stack > Slot.Stack)) ) and ID or nil
			end

			Slot.New = New
			Slot.Stack = Stack
		end
	end
end

local function ItemLock(ContainerIndex, SlotIndex)
	if ( ContainerIndex ) then
		local Container = INVENTORY[ContainerIndex]

		if ( Container and not ITEM_LOCK and CursorHasItem() ) then
			ITEM_LOCK = GetContainerItemID(ContainerIndex, SlotIndex) -- Sadly, we lock ID for all.
		end
	else
		ITEM_LOCK = nil
	end
end

local function EventHandler(Self, Event, ...)
	if ( Event == "BAG_UPDATE" ) then
		UpdateContainer(...)
	elseif ( Event == "ITEM_LOCKED" ) then
		ItemLock(...)
	else
		local ContainerIndex, SlotIndex = ...

		if ( ContainerIndex >= 20 ) then
			SetContainer(...)  -- Bag update.
		elseif ( SlotIndex and ITEM_LOCK and ITEM_LOCK == GetContainerItemID(...) ) then
			C_Timer_After(.15, ItemLock) -- Hello, latency?
		end
	end
end

local function Construct()
	INVENTORY = {}

	for i=MIN,MAX do
		SetContainer(i)
		UpdateContainer(i, true)
	end

	C_NewItems:SetScript("OnEvent", EventHandler)
	C_NewItems:RegisterEvent("ITEM_LOCKED")
	C_NewItems:RegisterEvent("ITEM_UNLOCKED")
end

C_NewItems:RegisterEvent("BAG_UPDATE") -- First come, first serve.

--[[

	C_NewItems

]]

function C_NewItems.ClearAll()
	if ( not INVENTORY ) then return Construct() end

	for i=MIN,MAX do
		UpdateContainer(i, true)
	end
end

function C_NewItems.IsNewItem(ContainerIndex, SlotIndex)
	if ( not INVENTORY ) then return Construct() end

	local Container = INVENTORY[ContainerIndex]
	if ( Container ) then
		local Slot = Container[SlotIndex]
		return Slot and Slot.New
	end
end

function C_NewItems.RemoveNewItem(ContainerIndex, SlotIndex)
	if ( not INVENTORY ) then return Construct() end

	local Container = INVENTORY[ContainerIndex]
	if ( Container ) then
		local Slot = Container[SlotIndex]
		if ( Slot ) then
			Slot.New = nil
		end
	end
end