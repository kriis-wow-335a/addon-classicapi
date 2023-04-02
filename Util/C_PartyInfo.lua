local IsInRaid = IsInRaid
local SendChatMessage = SendChatMessage
local strformat = string.format
local NewTicker = C_Timer.NewTicker
local PromoteToAssistant = PromoteToAssistant
local DemoteAssistant = DemoteAssistant

C_PartyInfo = C_PartyInfo or {}

local countdownTicker
C_PartyInfo.DoCountdown = function(count)
	if ( countdownTicker ) then
		return
	end

	local channel = IsInRaid() and "RAID_WARNING" or "PARTY"
	local countdown = count

	local func = function()
		local timer = strformat(COMPACT_UNIT_FRAME_COUNTDOWN_START, countdown)
		local now = COMPACT_UNIT_FRAME_COUNTDOWN_NOW
		if ( countdown == 0 ) then
			countdownTicker = nil
		end
		SendChatMessage(countdown > 0 and timer or now, channel)
		countdown = countdown - 1
	end

	countdownTicker = NewTicker(1, func, count + 1)
end

local isAllAssistant = false
function IsEveryoneAssistant()
	return isAllAssistant
end

local assistantTicker
function SetEveryoneIsAssistant(enable)
	if ( assistantTicker ) then
		assistantTicker:Cancel()
		assistantTicker = nil
	end

	local index = 1
	local numMembers = GetRealNumRaidMembers()

	local func = function()
		local unit = "raid"..index
		if ( IsEveryoneAssistant() ) then
			PromoteToAssistant(unit)
		else
			DemoteAssistant(unit)
		end
		index = index + 1
	end

	isAllAssistant = enable
	assistantTicker = NewTicker(0.15, func, numMembers)
end