local mod = Chatter:NewModule("Group Say (/gr)", "AceHook-3.0", "AceConsole-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Group Say (/gr)"]

local SendChatMessage = _G.SendChatMessage

function mod:Decorate(frame)
	local box = frame.editBox or _G[frame:GetName().."EditBox"]
	if box and not self:IsHooked(box, "OnTextChanged") then
		self:SecureHookScript(box, "OnTextChanged")
	end
end

function mod:OnEnable()
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
	if not self.slashCommandRegistered then
		self:RegisterChatCommand("gr", "SendChatMessage", false)
		self.slashCommandRegistered = true
	end
end

function mod:OnTextChanged(obj)
	local text = obj:GetText()
	if text:sub(1, 4):lower() ~= "/gr " or text:sub(5, 5) == "/" then return end
	local channel = self:GetGroupDistribution()
	if not channel then return end
	obj:SetAttribute("chatType", channel)
	obj:SetText(text:sub(5))
	ChatEdit_UpdateHeader(obj)
end

function mod:SendChatMessage(input, box)
	local channel = self:GetGroupDistribution()
	if not channel then
		Chatter:RejectChatCommand(box, "/gr", ERR_NOT_IN_GROUP)
	elseif input and input:find("%S") then
		SendChatMessage(input, channel)
	end
end

function mod:GetGroupDistribution()
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
	if IsInRaid(LE_PARTY_CATEGORY_HOME) then return "RAID" end
	if IsInGroup(LE_PARTY_CATEGORY_HOME) then return "PARTY" end
end

function mod:Info()
	return L["Provides a /gr slash command to let you speak in your group (raid, party, or battleground) automatically."]
end
