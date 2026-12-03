local GetQuestsCompleted = GetQuestsCompleted
local QueryQuestsCompleted = QueryQuestsCompleted

local C_QuestLog = C_QuestLog or {}

function C_QuestLog.IsQuestFlaggedCompleted(QuestID)
	-- Primarily implemented so Wowhead quest links can check completion status.
	-- Note: Not ideal for frequent calls — QueryQuestsCompleted() is async
	-- (results lag until QUEST_QUERY_COMPLETE) and GetQuestsCompleted() allocates
	-- a new table per call. A cached event-driven rewrite is ready if needed,
	-- though its persistent and large memory overhead may not be worth it for this use case.
	QueryQuestsCompleted()
	return GetQuestsCompleted()[QuestID] == true
end

-- Global
_G.C_QuestLog = C_QuestLog