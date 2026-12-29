local mod = Chatter:NewModule("Channel Colors", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Channel Colors"]
local GetChannelList = _G.GetChannelList
local GetChannelName = _G.GetChannelName
local GetMessageTypeColor = _G.GetMessageTypeColor
local select = _G.select
local tonumber = _G.tonumber
local type = _G.type

function mod:Info()
	return L["Keeps your channel colors by name rather than by number."]
end

local defaults = {
	profile = { colors = {} }
}

local options = {
	splitter = {
		type = "header",
		name = L["Other Channels"],
		order = 49
	}
}

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("ChannelColors", defaults)
end

function mod:OnEnable()
	self:RegisterEvent("UPDATE_CHAT_COLOR")
	self:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
	self:AddChannels(GetChannelList())
	self:AddChannels(
		"SAY", L["Say"],
		"YELL", L["Yell"],
		"GUILD", L["Guild"], 
		"OFFICER", L["Officer"], 
		"PARTY", L["Party"], 
		"PARTY_LEADER", PARTY_LEADER,
		"RAID", L["Raid"], 
		"RAID_LEADER", L["Raid Leader"],
		"RAID_WARNING", L["Raid Warning"],
		"INSTANCE_CHAT", INSTANCE_CHAT,
		"INSTANCE_CHAT_LEADER", INSTANCE_CHAT_LEADER,
		"WHISPER", L["Whisper"],
		"BN_WHISPER", L["RealID Whisper"],
		"BN_CONVERSATION", L["RealID Conversation"]
	)
end

local colorNames = {}

local function SetColor(name, r, g, b)
	if name and r and g and b then
		local colors = mod.db.profile.colors
		colors[name] = colors[name] or {}
		local c = colors[name]
		c.r, c.g, c.b = r, g, b
	end
end

function mod:AddChannels(...)
	for i = 1, select("#", ...), 2 do
		local id, label = select(i, ...)
		local name = Chatter:ChannelName(label)
		local channel = type(id) == "number" and "CHANNEL" .. id or id
		if name and ChatTypeInfo[channel] then
			colorNames[channel] = name
			local c = self.db.profile.colors[name] or self.db.profile.colors[channel]
			if not c or not c.r then
				SetColor(name, GetMessageTypeColor(channel))
			else
				SetColor(name, c.r, c.g, c.b)
			end
			options["color_" .. name:gsub(" ", "_")] = {
				type = "color",
				name = name,
				desc = L["Select a color for this channel"],
				order = type(id) == "number" and (50 + id) or 48,
				get = function()
					local current = self.db.profile.colors[name]
					if current then return current.r, current.g, current.b end
					return GetMessageTypeColor(channel)
				end,
				set = function(info, r, g, b)
					SetColor(name, r, g, b)
					if type(id) == "number" then
						local _, current = GetChannelName(id)
						if Chatter:ChannelName(current) ~= name then return end
					end
					ChangeChatColor(channel, r, g, b)
				end
			}
		end
	end
end

function mod:CHAT_MSG_CHANNEL_NOTICE(evt, notice, _, _, fullname, _, _, channelType, channelNumber, channelName)
	self:AddChannels(GetChannelList())
	if notice ~= "YOU_JOINED" or not channelNumber then return end
	local channel = "CHANNEL" .. channelNumber
	local name = Chatter:ChannelName(channelName) or colorNames[channel]
	local c = self.db.profile.colors[name]
	if c and c.r and c.g and c.b then
		ChangeChatColor(channel, c.r, c.g, c.b)
	end
end

function mod:UPDATE_CHAT_COLOR(evt, chan, r, g, b)
	if type(chan) ~= "string" then return end
	local num = tonumber(chan:match("^CHANNEL(%d+)$"))
	if num then
		local _, name = GetChannelName(num)
		SetColor(Chatter:ChannelName(name), r, g, b)
	else
		SetColor(colorNames[chan] or chan, r, g, b)
	end
end

function mod:GetOptions()
	return options
end
