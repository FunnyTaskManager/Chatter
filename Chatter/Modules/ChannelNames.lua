local mod = Chatter:NewModule("Channel Names", "AceHook-3.0", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Channel Names"]

local gsub = _G.string.gsub
local pairs = _G.pairs
local loadstring = _G.loadstring
local GetChannelList = _G.GetChannelList
local select = _G.select

local empty_tag = L["$$EMPTY$$"];

local defaults = {
	profile = {
		channels = {
			[L["Guild"]] = "[G]",
			[L["Officer"]] = "[O]",
			[L["Party"]] = "[P]",
			[PARTY_LEADER] = "[PL]",
			[L["Dungeon Guide"]] = "[DG]",
			[L["Raid"]] = "[R]",
			[L["Raid Leader"]] = "[RL]",
			[L["Raid Warning"]] = "[RW]",
			[L["LookingForGroup"]] = "[LFG]",
			[INSTANCE_CHAT] = "[I]",
			[INSTANCE_CHAT_LEADER] = "[IL]",
			-- Not localized here intentionally
			["Whisper From"] = "[W:From]",
			["Whisper To"] = "[W:To]",
			["BN Whisper From"] = "[BN:From]",
			["BN Whisper To"] = "[BN:To]",
			["away BN Whisper To"] = "<Away>[BN:To]",
			["busy BN Whisper To"] = "<Busy>[BN:To]"
		},
		addSpace = true
	}	
}

local channels

local options = {
	splitter = {
		type = "header",
		name = L["Custom Channels"]
	},
	addSpace = {
		type = "toggle",
		name = L["Add space after channels"],
		desc = L["Add space after channels"],
		get = function() return mod.db.profile.addSpace end,
		set = function(info, v) mod.db.profile.addSpace = v end
	}
}

local functions = {}

local function SetAlias(key, value)
	if type(value) ~= "string" or not value:match("^function%(") then
		functions[key] = nil
		return true
	end
	local create = loadstring("return " .. value)
	if not create then return false end
	local success, fn = pcall(create)
	if not success or type(fn) ~= "function" then return false end
	functions[key] = fn
	return true
end

local function AddChannel(name, key, order)
	options["channel_" .. key:gsub(" ", "_")] = {
		type = "input",
		name = name,
		desc = L["Replace this channel name with..."],
		order = order,
		get = function()
			local value = mod.db.profile.channels[key]
			return value == "" and " " or value
		end,
		set = function(info, value)
			if SetAlias(key, value) then mod.db.profile.channels[key] = #value > 0 and value or nil end
		end
	}
end

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("ChannelNames", defaults)
end

function mod:AddCustomChannels(...)
	for i = 1, select("#", ...), 2 do
		local id, label = select(i, ...)
		local name = Chatter:ChannelName(label)
		if name and type(id) == "number" then
			local key = channels[name] and name or strlower(name)
			AddChannel(name, key, id <= 4 and 98 or 101)
		end
	end
end

function mod:Decorate(frame)
	if not self:IsHooked(frame,"AddMessage") then
		self:RawHook(frame, "AddMessage", true)
	end
end

function mod:OnEnable()
	channels = self.db.profile.channels
	wipe(functions)
	for key, value in pairs(channels) do
		if type(key) == "string" then
			AddChannel(key, key, strlower(key) == key and 101 or 98)
			SetAlias(key, value)
		end
	end
	self:AddCustomChannels(GetChannelList())
	self:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end)
end

function mod:CHAT_MSG_CHANNEL_NOTICE()
	self:AddCustomChannels(GetChannelList())
end

local function Alias(channel, fallback)
	local key = channels[channel] and channel or strlower(channel)
	if functions[key] then
		local ok, value = pcall(functions[key], channel)
		if ok and type(value) == "string" then return value end
		return fallback
	end
	local value = channels[key]
	if type(value) ~= "string" or value:match("^function%(") then return fallback end
	return value
end

local function replaceChannel(origChannel, msg, num, channel)
	local newChannelName = Alias(channel, msg)
	if newChannelName == empty_tag then return "" end
	return ("|Hchannel:%s|h%s|h%s"):format(origChannel, newChannelName, mod.db.profile.addSpace and " " or "")
end

local function replaceChannelRW(msg, channel)
	local newChannelName = Alias(channel, msg)
	return newChannelName .. (mod.db.profile.addSpace and " " or "")
end

function mod:AddMessage(frame, text, ...)
	if Chatter.loading or type(text) ~= "string" then
		return self.hooks[frame].AddMessage(frame, text, ...)
	end
	-- removed the start of check, since blizz timestamps inject themselves in front of the line
	local first = text:find("|H", 1, true)
	if first and text:sub(first, first + 9) == "|Hchannel:" then
		text = gsub(text, "|Hchannel:(%S-)|h(%[([%d. ]*)([^%]]+)%])|h ", replaceChannel, 1)
	elseif not first or text:find("[" .. L["Raid Warning"] .. "] ", 1, true) then
		local prefix = first and text:sub(1, first - 1) or text
		local suffix = first and text:sub(first) or ""
		text = gsub(prefix, "(%[(" .. L["Raid Warning"] .. ")%]) ", replaceChannelRW, 1) .. suffix
	end
	local function whisper(pattern, key)
		if not channels[key] then return end
		text = gsub(text, L[pattern], function(link)
			local tag = Alias(key, "")
			if tag == empty_tag then return link .. ":" end
			return tag .. (mod.db.profile.addSpace and " " or "") .. link .. ":"
		end, 1)
	end
	whisper("To (|Hplayer.-|h):", "Whisper To")
	whisper("(|Hplayer.-|h) whispers:", "Whisper From")
	whisper("To (|HBNplayer.-|h):", "BN Whisper To")
	whisper("To <Away>(|HBNplayer.-|h):", "away BN Whisper To")
	whisper("To <Busy>(|HBNplayer.-|h):", "busy BN Whisper To")
	whisper("(|HBNplayer.-|h) whispers:", "BN Whisper From")
	return self.hooks[frame].AddMessage(frame, text, ...)
end

function mod:GetOptions()
	return options
end

function mod:Info()
	return L["Enables you to replace channel names with your own names. You can use '%s' to force an empty string."]:format( empty_tag )
end

mod.funcs = functions
