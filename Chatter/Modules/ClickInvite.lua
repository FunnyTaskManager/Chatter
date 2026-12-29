local mod = Chatter:NewModule("Invite Links", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Invite Links"]

local gsub = _G.string.gsub
local fmt = _G.string.format
local InviteUnit = _G.InviteUnit
local next = _G.next
local type = _G.type
local IsAltKeyDown = _G.IsAltKeyDown
local match = _G.string.match

local options = {
	addWord = {
		type = "input",
		name = L["Add Word"],
		desc = L["Add word to your invite trigger list"],
		get = function() end,
		set = function(info, v)
			mod.db.profile.words[strlower(v)] = v
		end
	},
	removeWord = {
		type = "select",
		name = L["Remove Word"],
		desc = L["Remove a word from your invite trigger list"],
		get = function() end,
		set = function(info, v)
			mod.db.profile.words[strlower(v)] = nil
		end,
		values = function() return mod.db.profile.words end,
		confirm = function(info, v) return (L["Remove this word from your trigger list?"]) end
	},
	altClick = {
		type = "toggle",
		name = L["Alt-click name to invite"],
		width = "double",
		desc = L["Lets you alt-click player names to invite them to your party."],
		get = function() return mod.db.profile.altClickToInvite end,
		set = function(i, v) mod.db.profile.altClickToInvite = v end
	}
}

local defaults = {
	profile = {
		words = {},
		altClickToInvite = true
	}
}

local words

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace(self:GetName(), defaults)
end

local style = "|cffffffff|Hplayer::invite:%s|h[%s]|h|r"
local events = {"CHAT_MSG_SAY", "CHAT_MSG_CHANNEL", "CHAT_MSG_WHISPER", "CHAT_MSG_OFFICER", "CHAT_MSG_GUILD"}

local function InviteFilter(frame, event, message, sender, ...)
	if type(message) == "string" and type(sender) == "string" and sender ~= "" and not sender:find("[|:]") then
		local function LinkWord(word)
			if words[strlower(word)] then return fmt(style, sender, word) end
			return word
		end
		local function LinkToken(token)
			if token:find("://", 1, true) or token:find("@", 1, true) or token:find("[%w_\128-\255]%.[%w_\128-\255]") then
				return token
			end
			return (gsub(token, "[%w_\128-\255]+", LinkWord))
		end
		message = Chatter:MapText(message, function(text)
			return (gsub(text, "%S+", LinkToken))
		end)
	end
	return false, message, sender, ...
end

function mod:Decorate(frame)
	if not self:IsHooked(frame, "OnHyperlinkClick") then self:SecureHookScript(frame, "OnHyperlinkClick") end
end

function mod:OnEnable()
	words = self.db.profile.words
	if not next(words) then
		words[strlower(L["invite"])] = L["invite"]
		words[strlower(L["inv"])] = L["inv"]
	end
	for _, event in ipairs(events) do ChatFrame_AddMessageEventFilter(event, InviteFilter) end
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end)
end

function mod:OnDisable()
	for _, event in ipairs(events) do ChatFrame_RemoveMessageEventFilter(event, InviteFilter) end
end

function mod:OnHyperlinkClick(frame, link)
	if type(link) ~= "string" then return end
	local target = match(link, "^player::invite:([^:|]+)$")
	if target then
		InviteUnit(target)
	elseif IsAltKeyDown() and self.db.profile.altClickToInvite then
		local name = match(link, "^player:([^:]+)")
		if name then
			InviteUnit(name)
		end
	end
end

function mod:Info()
	return L["Gives you more flexibility in how you invite people to your group."]
end

function mod:GetOptions()
	return options
end
