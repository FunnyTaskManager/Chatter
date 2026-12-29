local mod = Chatter:NewModule("Editbox History", "AceHook-3.0" )
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Edit Box History"]

local history, restored
local defaults = { realm = { history = { } } }
local editbox = DEFAULT_CHAT_FRAME.editBox

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("Editbox History", defaults)
	history = self.db.realm.history
end

function mod:OnEnable()
	if not restored then
		for _, line in ipairs(history) do
			if type(line) == "string" then editbox:AddHistoryLine(line) end
		end
		restored = true
	end
	self:SecureHook(editbox, "AddHistoryLine")
end

function mod:AddHistoryLine(object, line)
	local draft = Chatter.rejectedDraft
	if draft and draft.box == object and draft.text == line then return end
	if type(line) ~= "string" or line == "" then return end
	local limit = object.GetHistoryLines and object:GetHistoryLines() or 32
	if limit <= 0 then return end
	tinsert(history, line)
	while #history > limit do tremove(history, 1) end
end

function mod:Info()
	return L["Remembers the history of the editbox across sessions."]
end
