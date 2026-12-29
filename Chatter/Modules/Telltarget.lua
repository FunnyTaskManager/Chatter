local mod = Chatter:NewModule("Tell Target (/tt)", "AceHook-3.0", "AceEvent-3.0", "AceConsole-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Tell Target (/tt)"]

local UnitIsPlayer = _G.UnitIsPlayer
local UnitCanAssist = _G.UnitCanAssist
local UnitIsCharmed = _G.UnitIsCharmed
local SendChatMessage = _G.SendChatMessage
local UnitIsSameServer = _G.UnitIsSameServer
local UnitName = _G.UnitName

local function TargetName()
	if not UnitIsPlayer("target") then return end
	if not UnitCanAssist("player", "target") and not (UnitIsCharmed("target") and UnitIsFriend("player", "target")) then return end
	local name, realm = UnitName("target")
	if not name or name == "" or name:find("%s") or name == UNKNOWN or name == UKNOWNBEING then return end
	if not UnitIsSameServer("target") then
		if not realm or not realm:find("%S") or realm == UNKNOWN then return end
		name = name .. "-" .. realm:gsub(" ", "")
	end
	return name
end

function mod:Decorate(frame)
	local box = frame.editBox or _G[frame:GetName().."EditBox"]
	if box and not self:IsHooked(box, "OnTextChanged") then
		self:SecureHookScript(box, "OnTextChanged")
	end
end

function mod:OnEnable()
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
	if not self.slashCommandRegistered then
		self:RegisterChatCommand("tt", "SendChatMessage", false)
		self.slashCommandRegistered = true
	end
end

function mod:OnTextChanged(obj)
	local text = obj:GetText()
	if text:sub(1, 4):lower() ~= "/tt " or text:sub(5, 5) == "/" then return end
	local name = TargetName()
	if not name then return end
	obj:SetAttribute("tellTarget", name)
	obj:SetAttribute("chatType", "WHISPER")
	obj:SetText(text:sub(5))
	ChatEdit_UpdateHeader(obj)
end

function mod:Info()
	return L["Enables the /tt command to send a tell to your target."]
end

function mod:SendChatMessage(input, box)
	local name = TargetName()
	if not name then
		Chatter:RejectChatCommand(box, "/tt", UnitExists("target") and SPELL_FAILED_BAD_TARGETS or ERR_GENERIC_NO_TARGET)
	elseif input and input:find("%S") then
		SendChatMessage(input, "WHISPER", nil, name)
	end
end
