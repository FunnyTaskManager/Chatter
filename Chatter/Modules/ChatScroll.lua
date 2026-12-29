local mod = Chatter:NewModule("Mousewheel Scroll", "AceHook-3.0","AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Mousewheel Scroll"]

local IsShiftKeyDown = _G.IsShiftKeyDown
local IsControlKeyDown = _G.IsControlKeyDown

local scrollFunc = function(self, arg1)
	-- prevent itemtooltips to be kept open when using LinkHover.
	HideUIPanel(GameTooltip)

	if arg1 > 0 then
		if IsShiftKeyDown() then
			self:ScrollToTop()
		elseif IsControlKeyDown() then
			self:PageUp()
		else
			for i = 1, mod.db.profile.scrollLines do
				self:ScrollUp()
			end
		end
	elseif arg1 < 0 then
		if IsShiftKeyDown() then
			self:ScrollToBottom()
		elseif IsControlKeyDown() then
			self:PageDown()
		else
			for i = 1, mod.db.profile.scrollLines do
				self:ScrollDown()
			end
		end
	end
end

local defaults = { profile = { scrollLines = 1 } }
local options = {
	lines = {
		type = "range",
		name = L["Scroll lines"],
		desc = L["How many lines to scroll per mouse wheel click"],
		min = 1,
		max = 20,
		step = 1,
		bigStep = 1,
		get = function() return mod.db.profile.scrollLines end,
		set = function(info, v) mod.db.profile.scrollLines = v end
	}
}

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace(self:GetName(), defaults)
end

function mod:InterfaceOptionsSocialPanelChatMouseScroll_SetScrolling(value)
	self:ChangedVars(nil, "CHAT_MOUSE_WHEEL_SCROLL", value)
end

local previous = {}

local function restore(frame, state)
	mod:Unhook(frame, "OnMouseWheel")
	frame:EnableMouseWheel(not not state.enabled)
	previous[frame] = nil
end

function mod:ChangedVars(event, cvar, value)
	if cvar ~= "CHAT_MOUSE_WHEEL_SCROLL" and cvar ~= "chatMouseScroll" then return end
	if tostring(value) == "1" then
		for frame, state in pairs(previous) do
			restore(frame, state)
			frame:SetScript("OnMouseWheel", FloatingChatFrame_OnMouseScroll)
			frame:EnableMouseWheel(true)
		end
	elseif tostring(value) == "0" and self:IsEnabled() then
		Chatter:ForEachChatFrame(function(frame) self:Decorate(frame, true) end, true)
	end
end

function mod:OnEnable()
	self:RegisterEvent("CVAR_UPDATE", "ChangedVars")
	if InterfaceOptionsSocialPanelChatMouseScroll_SetScrolling then
		self:SecureHook("InterfaceOptionsSocialPanelChatMouseScroll_SetScrolling")
	end
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
end

function mod:Decorate(frame, force)
	if not force and GetCVarBool("chatMouseScroll") then return end
	if self:IsHooked(frame, "OnMouseWheel") then
		if not force then return end
		self:Unhook(frame, "OnMouseWheel")
	end
	previous[frame] = {enabled = not force and frame:IsMouseWheelEnabled()}
	self:RawHookScript(frame, "OnMouseWheel", scrollFunc)
	frame:EnableMouseWheel(true)
end

function mod:OnDisable()
	for frame, state in pairs(previous) do restore(frame, state) end
end

function mod:Info()
	return L["Lets you use the mousewheel to page up and down chat."]
end

function mod:GetOptions()
	return options
end
