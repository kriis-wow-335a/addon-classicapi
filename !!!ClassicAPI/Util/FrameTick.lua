local _, Private = ...

local Type = type
local PCall = pcall
local CallErrorHandler = CallErrorHandler

local FrameTick = CreateFrame("Frame")
FrameTick:Hide()

-- Parallel arrays. A removed entry is marked false and compacted by Dispatch,
-- so indices never shift underneath a running pass.
local Callbacks, Delays, Elapsed = {}, {}, {}
local IndexByKey = {} -- [callback] -> slot
local Count = 0

-- Two reusable next-frame buffers, swapped each pass.
local NextCallbacks, SpareCallbacks = {}, {}
local NextCount = 0

local function Stop(Callback)
	if ( Type(Callback) ~= "function" ) then return end

	local Index = IndexByKey[Callback]
	if ( Index ) then
		Callbacks[Index] = false
		IndexByKey[Callback] = nil
	end
end

local function Start(Callback, Delay)
	if ( Type(Callback) ~= "function" ) then return end
	Delay = Delay or 0

	Stop(Callback)

	Count = Count + 1
	Callbacks[Count] = Callback
	Delays[Count] = Delay
	Elapsed[Count] = 0
	IndexByKey[Callback] = Count

	FrameTick:Show()
end

local function Next(Callback)
	if ( Type(Callback) ~= "function" ) then return end

	NextCount = NextCount + 1
	NextCallbacks[NextCount] = Callback

	FrameTick:Show()
end

local function Dispatch(_, Delta)
	local Limit = Count

	if ( NextCount > 0 ) then
		local Queue, Total = NextCallbacks, NextCount
		NextCallbacks, SpareCallbacks = SpareCallbacks, Queue
		NextCount = 0

		for i = 1, Total do
			local Callback = Queue[i]
			Queue[i] = nil

			local Success, Err = PCall(Callback, Delta)
			if ( not Success ) then
				CallErrorHandler(Err)
			end
		end
	end

	local Read, Write = 1, 0
	while ( Read <= Count ) do
		local Callback = Callbacks[Read]
		if ( Callback ) then
			local Delay, Accum = Delays[Read], Elapsed[Read]
			local Due = false

			if ( Read <= Limit ) then
				Accum = Accum + Delta
				Due = Accum >= Delay
			end

			Write = Write + 1
			Callbacks[Write] = Callback
			Delays[Write] = Delay
			Elapsed[Write] = (not Due and Accum) or 0
			IndexByKey[Callback] = Write

			if ( Due ) then
				local Success, Err = PCall(Callback, Accum)
				if ( not Success ) then
					CallErrorHandler(Err)
				end
			end
		end
		Read = Read + 1
	end

	for i = Write + 1, Count do
		Callbacks[i], Delays[i], Elapsed[i] = nil, nil, nil
	end
	Count = Write

	if ( Count == 0 and NextCount == 0 ) then
		FrameTick:Hide()
	end
end

FrameTick:SetScript("OnUpdate", Dispatch)

FrameTick.Start = Start
FrameTick.Stop = Stop
FrameTick.Next = Next

Private.FrameTick = FrameTick