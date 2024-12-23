if ( C_NewItems ) then return end
C_NewItems = CreateFrame("Frame")

local _, Private = ...

local GetContainerNumSlots = GetContainerNumSlots
local GetContainerItemInfo = GetContainerItemInfo
local GetContainerItemID = GetContainerItemID
local After = C_Timer.After
local GetTime = GetTime
local Type = type

local EventHandler = Private.EventHandler
local EventHandler_Fire = EventHandler.Fire

--[[

	C_NewItems Helper
	-----
	Information:
		An item is considered "new" if it goes to an empty slot, or
		a stack is increased.

	Known:
		Extracted bank items are considered new, when they shouldn't.

]]


local CONSTRUCTED, INVENTORY, INVENTORY_BAG, INVENTORY_BUCKET, SPLIT_UI
local MIN, MAX = 0, 4

local function GetSlotInfo(ContainerIndex, SlotIndex)
	if ( INVENTORY ) then
		local Container = INVENTORY[ContainerIndex]
		return (Container and SlotIndex) and Container[SlotIndex]
	end
end

local function BAG_NEW_ITEMS_UPDATED()
	for i=MIN,MAX do
		local Container = INVENTORY[i]

		if ( Container and Container.Push ) then
			EventHandler_Fire(nil, "BAG_UPDATE", i, true)
			Container.Push = nil
		end
	end

	EventHandler_Fire(nil, "BAG_NEW_ITEMS_UPDATED")
	INVENTORY_BUCKET = nil
end

local function Bag(Event, ContainerIndex)
	if ( ContainerIndex >= MIN and ContainerIndex <= MAX ) then
		if ( Event == "BAG_CLOSED" ) then
			INVENTORY[ContainerIndex] = false
		else
			local Size = GetContainerNumSlots(ContainerIndex)
			local Container = INVENTORY[ContainerIndex]
			local Start, End

			if ( not Container ) then
				Container = {}
				INVENTORY[ContainerIndex] = Container
				Start = 1
			elseif ( Size ~= Container.Size or not Container[Size] ) then
				if ( Size > Container.Size ) then
					Start = Container.Size
				else
					Start = Size
					End = Container.Size
				end
			end

			if ( Start ) then
				for i=Start,(End or Size) do
					Container[i] = (Start == 1 or End) and {} or nil
				end
			end

			Container.Size = Size

			return Container
		end
	end
end

local function Query(Event, ContainerIndex)
	local Container = INVENTORY[ContainerIndex]

	if ( Event ) then
		Container = Bag(Event, ContainerIndex)
	end

	if ( Container ) then
		local Time = Event and GetTime()

		for SlotIndex=1, Container.Size do
			local Slot = Container[SlotIndex]

			if ( Slot ) then
				if ( Event ) then
					local _, StackCurrent = GetContainerItemInfo(ContainerIndex, SlotIndex)
					local Stack = Slot[1]

					if ( StackCurrent ~= Stack ) then
						local Buffer = Slot[3]

						if ( Buffer and (Time - Buffer) > .5 ) then
							Buffer = nil
							Slot[3] = nil
						end

						if ( Event == "CONSTRUCT" or Buffer or not StackCurrent or StackCurrent < (Stack or 0) ) then
							if ( not (Buffer and Stack == 9998 and not StackCurrent) ) then
								Slot[1] = StackCurrent
								Slot[2] = nil
							end
						else
							local CurrentID = GetContainerItemID(ContainerIndex, SlotIndex)
							local Changed = Slot[2] ~= CurrentID

							Slot[1] = StackCurrent
							Slot[2] = (Changed) and nil or CurrentID

							if ( Changed ) then -- Bucket Event
								Container.Push = true
								if ( not INVENTORY_BUCKET ) then
									After(0, BAG_NEW_ITEMS_UPDATED)
									INVENTORY_BUCKET = true
								end
							end
						end
					end
				else
					Slot[2] = nil -- .ClearAll()
				end
			end
		end
	end
end

local function EventHandlerLocal(Self, Event, ...)
	if ( Event == "BAG_CLOSED" ) then
		Bag(Event, ...)
	else
		local ContainerIndex, NewItems = ...
		if ( NewItems ~= true ) then
			Query(Event, ContainerIndex)
		end
	end
end

local function PickupContainerItem(ContainerIndex, SlotIndex)
	if ( CONSTRUCTED ) then
		local Slot = GetSlotInfo(ContainerIndex, SlotIndex)

		if ( Slot ) then
			if ( CursorHasItem() ) then
				SPLIT_UI.split = Slot
			else
				local Origin = SPLIT_UI.split

				if ( Origin ) then
					if ( Origin ~= Slot ) then
						local UI = Type(Origin) == "number"
						local Time = GetTime()

						Slot[3] = Time

						if ( UI ) then
							Slot[1] = 9998 -- Wait if empty slot, @Query()#116
						else
							Slot[1] = 9999
							Origin[1] = 9999
							Origin[3] = Time
						end
					end

					SPLIT_UI.split = nil
				end
			end
		end
	end
end

local function Construct()
	local Self = C_NewItems

	if ( not INVENTORY ) then
		SPLIT_UI = StackSplitFrame
		INVENTORY = {}
		INVENTORY_BAG = {
			[0] = 0,
			[20] = 1,
			[21] = 2,
			[22] = 3,
			[23] = 4,
		}

		for i=MIN,MAX do
			Query("CONSTRUCT", i)
		end

		function EventHandler:BAG_UPDATE_UNREGISTER()
			if ( CONSTRUCTED ) then
				Self:UnregisterEvent("BAG_UPDATE")
				Self:UnregisterEvent("BAG_CLOSED")
				Self:SetScript("OnEvent", nil)
				CONSTRUCTED = nil
			end
		end

		hooksecurefunc("PickupContainerItem", PickupContainerItem)
	end

	Self:RegisterEvent("BAG_UPDATE")
	Self:RegisterEvent("BAG_CLOSED")
	Self:SetScript("OnEvent", EventHandlerLocal)
	CONSTRUCTED = true
end

EventHandler.AddEvent("BAG_UPDATE") -- Allow faux events due to inconsistency.
EventHandler.AddEvent("BAG_NEW_ITEMS_UPDATED")

--[[

	C_NewItems

]]

function C_NewItems.ClearAll()
	if ( not CONSTRUCTED ) then return Construct() end

	for i=MIN,MAX do
		Query(nil, i)
	end
end

function C_NewItems.IsNewItem(ContainerIndex, SlotIndex)
	if ( not CONSTRUCTED ) then return Construct() end

	local Slot = GetSlotInfo(ContainerIndex, SlotIndex)
	return Slot and Slot[2]
end

function C_NewItems.RemoveNewItem(ContainerIndex, SlotIndex)
	if ( not CONSTRUCTED ) then return Construct() end

	local Slot = GetSlotInfo(ContainerIndex, SlotIndex)
	if ( Slot ) then
		Slot[2] = nil
	end
end