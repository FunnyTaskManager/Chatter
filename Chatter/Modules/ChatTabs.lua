local mod = Chatter:NewModule("ChatTabs", "AceHook-3.0", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Chat Tabs"]

local defaults = {
	profile = {
		height = 29,
		tabFlash = true
	}
}

local function tabHeight(value)
	if type(value) == "number" and value >= 1 and value <= 100 then return value end
	return defaults.profile.height
end

local options = {
	height = {
		order = 101,
		type = "range",
		name = L["Button Height"],
		desc = L["Button's height, and text offset from the frame"],
		min = 1,
		max = 100,
		step = 1,
		bigStep = 1,
		get = function() return tabHeight(mod.db.profile.height) end,
		set = function(info, v)
			v = tabHeight(v)
			mod.db.profile.height = v
			Chatter:ForEachChatFrame(function(frame)
				local tab = _G[frame:GetName().."Tab"]
				if tab then tab:SetHeight(v) end
			end, true)
		end,
		disabled = function() return not mod:IsEnabled() end
	},
	hidetabs = {
		order = 102,
		type = "toggle",
		name = L["Hide Tabs"],
		desc = L["Hides chat frame tabs"],
		get = function() return mod.db.profile.chattabs end,
		set = function(info, v) mod.db.profile.chattabs = v; mod:ToggleTabShow() end,
		disabled = function() return not mod:IsEnabled() end
	},
	hideflash = {
		order = 103,
		type = "toggle",
		name = L["Enable Tab Flashing"],
		desc = L["Enables the Tab to flash when you miss a message"],
		get = function() return mod.db.profile.tabFlash end,
		set = function(info, v) mod.db.profile.tabFlash = v; mod:DecorateTabs() end,
		disabled = function() return not mod:IsEnabled() end
	}
}

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace(self:GetName(), defaults)
end

local tabs, originals = {}, {}
local settings = {
	"CHAT_FRAME_FADE_OUT_TIME", "CHAT_TAB_HIDE_DELAY",
	"CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA", "CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA",
	"CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA", "CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA",
	"CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA", "CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA",
}

local function updateVisibility(tab)
	local state = tabs[tab]
	if not state then return end
	if mod.db.profile.chattabs and tab:IsShown() then
		state.hidden = true
		tab:Hide()
	elseif not mod.db.profile.chattabs and state.hidden then
		state.hidden = nil
		if state.frame.isDocked or state.frame:IsVisible() then tab:Show() end
	end
end

function mod:Decorate(frame)
	local tab = _G[frame:GetName().."Tab"]
	if not tab or tabs[tab] then return end
	local state = {frame = frame, height = tab:GetHeight(), wheel = tab:IsMouseWheelEnabled(), textures = {}}
	tabs[tab] = state
	for _, side in ipairs({"left", "middle", "right"}) do
		local texture = tab[side.."Texture"]
		local selected = tab[side.."SelectedTexture"]
		if texture then
			state.textures[texture] = texture:GetAlpha()
			texture:SetAlpha(0)
		end
		if selected then
			state.textures[selected] = selected:GetAlpha()
			selected:SetAlpha(0)
		end
	end
	tab:SetHeight(tabHeight(self.db.profile.height))
	tab:EnableMouseWheel(true)
	self:HookScript(tab, "OnMouseWheel")
	self:HookScript(tab, "OnShow", updateVisibility)
	updateVisibility(tab)
	FCFTab_UpdateAlpha(frame)
end

function mod:DecorateTabs()
	CHAT_FRAME_FADE_OUT_TIME = 0.5
	CHAT_TAB_HIDE_DELAY = 0
	CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA = 1
	CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 0
	CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA = 1
	if self.db.profile.tabFlash then
		CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1
	else
		CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 0
	end
	CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA = 1
	CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = 0
	for tab, state in pairs(tabs) do FCFTab_UpdateAlpha(state.frame) end
end

function mod:OnEnable()
	for _, key in ipairs(settings) do originals[key] = _G[key] end
	self:DecorateTabs()
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
end

function mod:OnDisable()
	self:UnhookAll()
	for _, key in ipairs(settings) do _G[key] = originals[key] end
	for tab, state in pairs(tabs) do
		tab:SetHeight(state.height)
		tab:EnableMouseWheel(not not state.wheel)
		for texture, alpha in pairs(state.textures) do texture:SetAlpha(alpha) end
		if state.hidden and (state.frame.isDocked or state.frame:IsVisible()) then tab:Show() end
		FCFTab_UpdateAlpha(state.frame)
		tabs[tab] = nil
	end
end

function mod:ToggleTabShow()
	for tab in pairs(tabs) do updateVisibility(tab) end
end

function mod:OnMouseWheel(frame, dir)
	local chat = _G["ChatFrame" .. frame:GetID()]
	if not chat or not chat.isDocked then return end
	
	local t
	for i = 1, #GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES do
		if GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES[i]:IsVisible() then
			t = i
			break
		end
	end
	
	if t == 1 and dir > 0 then
		t = #GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES
	elseif t == #GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES and dir < 0 then
		t = 1
	elseif t then
		t = t + (dir < 0 and 1 or -1)
	end
	if t then
		_G[GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES[t]:GetName() .. "Tab"]:Click()
	end
	--SetFontSizes()
end

function mod:GetOptions()
	return options
end
