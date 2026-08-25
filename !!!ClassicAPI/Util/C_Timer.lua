if ( not C_Timer ) then
	local _G = _G
	local Type = type
	local SetMetaTable = setmetatable

	local C_Timer = TimerFrame or CreateFrame("Frame", "TimerFrame")
	local Registry = SetMetaTable({}, { __mode = "k" }) -- Registry maps the "Public" proxy table to the "Internal" Animation object
	local Pool = {}
	local Ceil = math.ceil

	-- A looping animation group accumulates elapsed time toward its duration and
	-- resets it on each loop. Once elapsed reaches 2048 seconds the single
	-- precision accumulator can no longer resolve the per frame delta, so elapsed
	-- stops advancing, the group never completes, and the client spins inside its
	-- animation update forever. Splitting a long interval into equal chunks keeps
	-- elapsed well below that limit. Non looping timers are unaffected: they never
	-- reach the looping code path, so they stay a single animation of any length.
	local MAX_ANIM_DURATION = 30 * 60

	local function Release(Timer)
		Timer.Proxy = nil
		Timer.Callback = nil
		Timer.Iteration = nil
		Timer.Chunks = nil
		Timer.ChunkCount = nil
		Pool[#Pool + 1] = Timer
	end

	local function Cancel(Proxy)
		local Timer = Registry[Proxy]
		if ( Timer ) then
			Timer:Stop()
			Release(Timer)
			Registry[Proxy] = nil
		end
	end

	local TimerMethods = { -- Methods attached to timer object.
		Cancel = Cancel,
		IsCancelled = function(Proxy) return Registry[Proxy] == nil end
	} TimerMethods.__index = TimerMethods

	local function OnFinished(Timer)
		local ChunkCount = Timer.ChunkCount

		if ( ChunkCount and ChunkCount > 1 ) then -- Interval spread over several animation cycles.
			local Remaining = Timer.Chunks - 1

			if ( Remaining > 0 ) then -- Not the final chunk, so the interval has not elapsed yet.
				Timer.Chunks = Remaining
				return
			end

			Timer.Chunks = ChunkCount
		end

		Timer.Callback(Timer.Proxy)

		if ( Timer.Callback ) then
			local Iteration = Timer.Iteration

			if ( Iteration ) then
				if ( Iteration == 1 ) then
					Cancel(Timer.Proxy)
				else
					Timer.Iteration = Iteration - 1
				end
			elseif ( not Timer.Proxy ) then
				Release(Timer)
			end
		end
	end

	local function New()
		local TimerIndex = #Pool

		if ( TimerIndex > 0 ) then
			local Timer = Pool[TimerIndex]
			Pool[TimerIndex] = nil
			return Timer
		end

		local AG = C_Timer:CreateAnimationGroup()
		local Timer = AG:CreateAnimation("Animation")
		Timer:SetScript("OnFinished", OnFinished)
		return Timer
	end

	local function Create(Duration, Callback, Iteration, Ticker)
		local Timer = New()

		if ( Ticker ) then
			local Proxy = SetMetaTable({}, TimerMethods)
			Registry[Proxy] = Timer
			Timer.Proxy = Proxy
			Timer.Iteration = Iteration
		end

		local Repeats = (Ticker and (not Iteration or Iteration > 1)) and true or false

		if ( not (Duration > 0) ) then
			Duration = .01
		end

		local ChunkCount = (Repeats and Duration > MAX_ANIM_DURATION)
			and Ceil(Duration / MAX_ANIM_DURATION) or 1

		Timer.Callback = Callback
		Timer.ChunkCount = ChunkCount
		Timer.Chunks = ChunkCount
		Timer:GetParent():SetLooping(Repeats and "REPEAT" or "NONE")
		Timer:SetDuration(Duration / ChunkCount)
		Timer:Play()

		return Timer.Proxy
	end

	function C_Timer.After(Duration, Callback, _)
		if ( Type(Duration) ~= "number" ) then
			Duration, Callback = Callback, _
		end

		Create(Duration, Callback)
	end

	function C_Timer.NewTimer(Duration, Callback, _)
		if ( Type(Duration) ~= "number" ) then
			Duration, Callback = Callback, _
		end

		return Create(Duration, Callback, 1, true)
	end

	function C_Timer.NewTicker(Duration, Callback, Iteration, _)
		if ( Type(Duration) ~= "number" ) then
			Duration, Callback, Iteration = Callback, Iteration, _
		end

		return Create(Duration, Callback, Iteration, true)
	end

	-- Global
	_G.C_Timer = C_Timer
	C_Timer._version = 2
end