local _G = _G
local Type = type

local C_Timer = TimerFrame or CreateFrame("Frame", "TimerFrame")

local Queue = {}
local Method = {}
local Meta = { __index = Method, __metatable = true }

local function OnUpdate(Self, Elapsed)
	local QueueNum, Shuffle = #Queue, 1

	for Index=1,QueueNum do
		local Timer = Queue[Index]

		if ( Timer ) then
			-- / Start
			if ( Timer._cancelled ) then
				Queue[Index] = false
			elseif ( Timer._delay > Elapsed ) then
				Timer._delay = Timer._delay - Elapsed
			else
				Timer._callback(Timer)

				if ( Timer._remainingIterations == -1 ) then
					Timer._delay = Timer._duration
				elseif ( Timer._remainingIterations > 1 ) then
					Timer._remainingIterations = Timer._remainingIterations - 1
					Timer._delay = Timer._duration
				elseif ( Timer._remainingIterations == 1 ) then
					Queue[Index] = false
				end
			end
			-- / End

			if ( Index ~= Shuffle ) then
				Queue[Shuffle] = Timer
				Queue[Index] = nil
			end

			Shuffle = Shuffle + 1
		else
			Queue[Index] = nil
		end
	end

	if ( QueueNum == 0 ) then
		C_Timer:Hide()
	end
end

local function Add(Timer, Previous)
	if ( Previous and Type(Previous) == "table" ) then
		Timer = Previous
	end

	local Count = #Queue
	Queue[Count + 1] = Timer
	if ( Count == 0 ) then
		C_Timer:Show()
	end
end

local function CreateTicker(Duration, Callback, Iteration)
	local Timer = setmetatable({
		_remainingIterations = (Iteration or -1),
		_duration = Duration,
		_delay = Duration,
		_callback = Callback
	}, Meta)

	Add(Timer)

	return Timer
end

--[[
	METHOD
]]

function C_Timer.After(Duration, Callback, _)
	if ( _ ) then
		Duration = Callback
		Callback = _
	end

	Add({
		_remainingIterations = 1,
		_delay = Duration,
		_callback = Callback
	})
end

function C_Timer.NewTimer(Duration, Callback, _)
	if ( _ ) then
		Duration = Callback
		Callback = _
	end

	return CreateTicker(Duration, Callback, 1)
end

function C_Timer.NewTicker(Duration, Callback, Iteration, _)
	if ( _ ) then
		Duration = Callback
		Callback = Iteration
		Iteration = _
	end

	return CreateTicker(Duration, Callback, Iteration)
end

--[[
	META METHOD
]]
function Method:Cancel()
	self._cancelled = true
end

function Method:IsCancelled()
	return self._cancelled
end

-- Global
_G.C_Timer = C_Timer
_G.AddDelayedCall = Add

C_Timer._version = 2 -- Required: So others don't override.
C_Timer:SetScript("OnUpdate", OnUpdate)
C_Timer:Hide()