local mod = Chatter:NewModule("Automatic Whisper Windows", "AceHook-3.0", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Automatic Whisper Windows"]

local pending, timer = {}, CreateFrame("Frame")

function mod:OnEnable()
	self:RegisterEvent("CHAT_MSG_WHISPER","ProcessWhisper")
	self:RegisterEvent("CHAT_MSG_WHISPER_INFORM","ProcessWhisper")
	self:RegisterEvent("CHAT_MSG_BN_WHISPER_INFORM", "ProcessWhisper")
	self:RegisterEvent("CHAT_MSG_BN_WHISPER","ProcessWhisper")
end

function mod:OnDisable()
	timer:SetScript("OnUpdate", nil)
	wipe(pending)
	self:UnregisterEvent("CHAT_MSG_WHISPER")
	self:UnregisterEvent("CHAT_MSG_WHISPER_INFORM")
	self:UnregisterEvent("CHAT_MSG_BN_WHISPER")
	self:UnregisterEvent("CHAT_MSG_BN_WHISPER_INFORM")
end

local function getSource(accessID)
	local source, count = nil, 0
	for i = 1, NUM_CHAT_WINDOWS do
		local frame = _G["ChatFrame" .. i]
		if frame and not IsCombatLog(frame) then
			local size = frame:GetNumMessages(accessID)
			if size > count then source, count = frame, size end
		end
	end
	return source
end

local function copyHistory(frame, source, accessID)
	for i = 1, source:GetNumMessages(accessID) do
		local text, id, lineID, extraData = source:GetMessageInfo(i, accessID)
		if text and id == accessID then
			local chatType = ChatHistory_GetChatType(extraData)
			local info = ChatTypeInfo[chatType] or ChatTypeInfo[frame.chatType]
			frame:AddMessage(text, info.r, info.g, info.b, lineID, false, id, extraData)
		end
	end
end

function mod:AlwaysDecorate(frame, source)
	if source or self:IsEnabled() then return end
	local chatType, target = frame.chatType, frame.chatTarget
	if chatType ~= "WHISPER" and chatType ~= "BN_WHISPER" then return end
	if not target or target == "" then return end
	local accessID = ChatHistory_GetAccessID(chatType, target)
	if not accessID or frame:GetNumMessages(accessID) > 0 then return end
	local chatFrame = getSource(accessID)
	if chatFrame then Chatter:ReplayHistory(copyHistory, frame, chatFrame, accessID) end
end

local function openWindows()
	timer:SetScript("OnUpdate", nil)
	for accessID, request in pairs(pending) do
		pending[accessID] = nil
		if FCFManager_GetNumDedicatedFrames(request.chatType, request.sender) == 0 then
			local source = getSource(accessID)
			if source then
				Chatter:ReplayHistory(FCF_OpenTemporaryWindow, request.chatType, request.sender, source, true)
			end
		end
	end
end

function mod:ProcessWhisper(event, message, sender)
	if not sender or sender == "" then return end
	local chatType = event:find("BN_WHISPER", 1, true) and "BN_WHISPER" or "WHISPER"
	if FCFManager_GetNumDedicatedFrames(chatType, sender) ~= 0 then return end
	local accessID = ChatHistory_GetAccessID(chatType, sender)
	if accessID then
		pending[accessID] = {chatType = chatType, sender = sender}
		timer:SetScript("OnUpdate", openWindows)
	end
end
