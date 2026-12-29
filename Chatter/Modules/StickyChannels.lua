local mod = Chatter:NewModule("Sticky Channels")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Sticky Channels"]

local pairs = _G.pairs

local channels = {
	SAY = L["Say"],
	PARTY = L["Party"],
	RAID = L["Raid"],
	GUILD = L["Guild"],
	INSTANCE_CHAT = INSTANCE_CHAT,
	EMOTE = L["Emote"],
	YELL = L["Yell"],
	OFFICER = L["Officer"],
	RAID_WARNING = L["Raid Warning"],
	WHISPER = L["Whisper"],
	BN_WHISPER = L["RealID Whisper"],
	CHANNEL = L["Custom channels"]
}
local options = {}
local original = {}
local defaults = {profile = {}}

function mod:OnInitialize()
	for key in pairs(channels) do
		if ChatTypeInfo[key] then defaults.profile[key] = true else channels[key] = nil end
	end
	self.db = Chatter.db:RegisterNamespace("StickyChannels", defaults)
	for k, v in pairs(channels) do
		options[k] = {
			type = "toggle",
			name = v,
			desc = (L["Make %s sticky"]):format(v),
			get = function() return mod.db.profile[k] end,
			set = function(info, v)
				mod.db.profile[k] = v
				if mod:IsEnabled() then ChatTypeInfo[k].sticky = v and 1 or 0 end
			end
		}
	end
end

function mod:OnEnable()
	for k, v in pairs(channels) do
		original[k] = ChatTypeInfo[k].sticky
		ChatTypeInfo[k].sticky = self.db.profile[k] and 1 or 0
	end
end

function mod:OnDisable()
	for k, v in pairs(original) do
		ChatTypeInfo[k].sticky = v
	end
end

function mod:GetOptions()
	return options
end

function mod:Info()
	return L["Makes channels you select sticky."]
end
