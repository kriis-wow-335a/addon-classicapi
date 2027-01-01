local _, Private = ...

local Type = type
local Next = next
local Pairs = pairs
local PCall = pcall
local Remove = table.remove
local CallErrorHandler = CallErrorHandler

local EventHandler = CreateFrame("Frame")
local NativeRegister = EventHandler.RegisterEvent
local NativeUnregister = EventHandler.UnregisterEvent

local ObjectMap = {} -- Event -> {Frame1, Frame2, ...}
local FilterMap = {} -- Event -> Object -> {Filter1, Filter2, ...}
local ParentMap = {} -- Object -> {Object1, Object2, ...}
local EventRegistry = {} -- Event -> { Native = {Names}, OnEvent, OnRegister, OnUnregister }
local NativeEventMap = {} -- Native -> Modern

local Depth = 0 -- Nested dispatches, lists are only compacted at 0.

local function Compact(Objects)
	local Total, WriteIndex = #Objects, 0

	for ReadIndex = 1, Total do
		local Object = Objects[ReadIndex]
		if ( Object ) then
			WriteIndex = WriteIndex + 1
			if ( ReadIndex ~= WriteIndex ) then Objects[WriteIndex] = Object end
		end
	end

	for i = WriteIndex + 1, Total do Objects[i] = nil end
end

local function Dispatcher(_, NativeEvent, ...)
	local Event = NativeEventMap[NativeEvent] or NativeEvent
	local Objects = ObjectMap[Event]

	if ( not Objects ) then return end

	local Registry = EventRegistry[Event]
	if ( Registry and Registry.OnEvent and Registry.OnEvent("OnEvent", NativeEvent, ...) == false ) then return end

	local Arg1 = ...
	local Holes

	Depth = Depth + 1

	for i = 1, #Objects do
		local Object = Objects[i]

		if ( Object ) then
			local Filter = FilterMap[Event]
			Filter = Filter and Filter[Object]

			if ( not Filter or Arg1 == Filter[1] or Arg1 == Filter[2] or Arg1 == Filter[3] or Arg1 == Filter[4] ) then
				if ( Type(Object) == "function" ) then
					local Success, Err = PCall(Object, ...)
					if ( not Success ) then CallErrorHandler(Err) end
				else
					local OnEvent = Object:GetScript("OnEvent")
					if ( OnEvent ) then
						local Success, Err = PCall(OnEvent, Object, Event, ...)
						if ( not Success ) then CallErrorHandler(Err) end
					end
				end
			end
		else
			Holes = true
		end
	end

	Depth = Depth - 1

	if ( Holes and Depth == 0 ) then Compact(Objects) end
end

-- Drop the parent link only once the callback isn't registered to any event.
local function DispatcherUnlinkCallback(Object, Callback)
	local Children = ParentMap[Object]
	if ( not (Children and Children[Callback]) ) then return end

	for _, Objects in Pairs(ObjectMap) do
		for i = 1, #Objects do
			if ( Objects[i] == Callback ) then return end -- Still registered, keep the link.
		end
	end

	Children[Callback] = nil
	if ( not Next(Children) ) then ParentMap[Object] = nil end
end

local function DispatcherRegister(Object, Event)
	local Objects = ObjectMap[Event]

	if ( not Objects ) then
		local Registry = EventRegistry[Event]

		if ( Registry and Registry.OnRegister and Registry.OnRegister("OnRegister", Event) == false ) then return end

		Objects = {}
		ObjectMap[Event] = Objects

		-- Register native event(s) tied to the modern event, otherwise just register normally.
		local Native = (Registry and Registry.Native) or Event
		if ( Type(Native) == "table" ) then
			for i = 1, #Native do NativeRegister(EventHandler, Native[i]) end
		else
			NativeRegister(EventHandler, Native)
		end
	else
		-- Prevent duplicate registrations
		for i = 1, #Objects do
			if ( Objects[i] == Object ) then return end
		end
	end

	Objects[#Objects + 1] = Object
end

local function DispatcherUnregister(Object, Event)
	-- Children first, so the live total below is accurate.
	local Children = ParentMap[Object]
	if ( Children ) then
		for Child in Pairs(Children) do
			DispatcherUnregister(Child, Event)
			DispatcherUnlinkCallback(Object, Child)
		end
	end

	local Objects = ObjectMap[Event]
	if ( not Objects ) then return end

	local ObjectsTotal = 0
	local ObjectIndex

	for i = 1, #Objects do
		local Registered = Objects[i]
		if ( Registered ) then
			if ( Registered == Object ) then ObjectIndex = i end
			ObjectsTotal = ObjectsTotal + 1
		end
	end

	if ( not ObjectIndex ) then return end

	if ( ObjectsTotal == 1 ) then
		local Registry = EventRegistry[Event]

		if ( Registry and Registry.OnUnregister and Registry.OnUnregister("OnUnregister", Event) == false ) then return end

		-- Unregister native event(s) tied to the modern event, otherwise just unregister normally.
		local Native = (Registry and Registry.Native) or Event
		if ( Type(Native) == "table" ) then
			for i = 1, #Native do NativeUnregister(EventHandler, Native[i]) end
		else
			NativeUnregister(EventHandler, Native)
		end

		ObjectMap[Event] = nil
	end

	-- Always mark, a running dispatch may still hold this list.
	Objects[ObjectIndex] = false
	if ( Depth == 0 ) then Compact(Objects) end -- Otherwise the dispatcher does it.

	local Filters = FilterMap[Event]
	if ( Filters ) then
		Filters[Object] = nil
		if ( not Next(Filters) ) then FilterMap[Event] = nil end
	end
end

local function Define(Action, Event, Value)
	EventRegistry[Event] = EventRegistry[Event] or {}

	if ( Action == "Event" ) then
		EventRegistry[Event].Native = Value

		if ( Value ) then
			if ( Type(Value) == "table" ) then
				for i = 1, #Value do NativeEventMap[Value[i]] = Event end
			else
				NativeEventMap[Value] = Event
			end
		end
	else
		EventRegistry[Event][Action] = Value
	end
end

-- Wrappers

local function RegisterEvent(Object, Event)
	if ( EventRegistry[Event] ) then
		DispatcherRegister(Object, Event)
	end
end

local function RegisterEventCallback(Object, Event, Callback)
	if ( Type(Callback) == "function" ) then
		-- Link the callback to the parent object
		ParentMap[Object] = ParentMap[Object] or {}
		ParentMap[Object][Callback] = true

		DispatcherRegister(Callback, Event)
	end
end

local function RegisterUnitEvent(Object, Event, ...)
	if ( ... ) then
		FilterMap[Event] = FilterMap[Event] or {}
		FilterMap[Event][Object] = {...}
	end

	DispatcherRegister(Object, Event)
end

local function RegisterUnitEventCallback(Object, Event, Callback, ...)
	if ( Type(Callback) == "function" ) then
		-- Link the callback to the parent object
		ParentMap[Object] = ParentMap[Object] or {}
		ParentMap[Object][Callback] = true

		RegisterUnitEvent(Callback, Event, ...)
	end
end

local function UnregisterEventCallback(Object, Event, Callback)
	if ( Type(Callback) == "function" ) then
		DispatcherUnregister(Callback, Event)
		DispatcherUnlinkCallback(Object, Callback)
	end
end

local function UnregisterUnitEventCallback(Object, Event, Callback, Unit)
	if ( Type(Callback) == "function" ) then
		if ( Unit ) then
			local Filters = FilterMap[Event]
			local EventFilter = Filters and Filters[Callback]

			if ( EventFilter ) then
				local Removed
				local Total = #EventFilter

				for i = Total, 1, -1 do
					if ( EventFilter[i] == Unit ) then
						Removed = Remove(EventFilter, i)
						Total = Total - 1
					end
				end

				if ( not Removed or Total > 0 ) then return end
			else
				return
			end
		end

		DispatcherUnregister(Callback, Event)
		DispatcherUnlinkCallback(Object, Callback)
	end
end

local function UnregisterAllEvents(Object)
	for Event in Pairs(ObjectMap) do DispatcherUnregister(Object, Event) end
end

local function RegisterAllEvents(Object)
	for Event in Pairs(EventRegistry) do RegisterEvent(Object, Event) end
end

-- Dispatcher
EventHandler:SetScript("OnEvent", Dispatcher)

-- Module
EventHandler.Define = Define
EventHandler.Fire = Dispatcher
EventHandler.RegisterEvent = RegisterEvent
EventHandler.RegisterUnitEvent = RegisterUnitEvent
EventHandler.RegisterAllEvents = RegisterAllEvents
EventHandler.UnregisterEvent = DispatcherUnregister
EventHandler.UnregisterAllEvents = UnregisterAllEvents
EventHandler.RegisterEventCallback = RegisterEventCallback
EventHandler.UnregisterEventCallback = UnregisterEventCallback
EventHandler.RegisterUnitEventCallback = RegisterUnitEventCallback
EventHandler.UnregisterUnitEventCallback = UnregisterUnitEventCallback

-- Private Namespace
Private.EventHandler = EventHandler