local mod = Chatter:NewModule("Disable Buttons", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")

mod.modName = L["Disable Buttons"]

local buttons, insets = {}, {}
local function hide(button)
	if not button.override then button:Hide() end
	button.override = nil
end

local function hideButton(button)
	if not button or buttons[button] then return end
	buttons[button] = {shown = button:IsShown()}
	mod:HookScript(button, "OnShow", hide)
	button:Hide()
end

local defaults = { profile = {} }
function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("Buttons", defaults)
end


local function clamp(f)
	local bottom = insets[f] and insets[f][4] or -50
	local edit = Chatter:GetModule("Edit Box Polish", true)
	if edit and edit.db and edit:IsEnabled() then
		local box = _G[f:GetName() .. "EditBox"] or ChatFrame1EditBox
		bottom = edit.db.profile.attach == "BOTTOM" and -(8 + box:GetHeight()) or 0
	end
	f:SetClampRectInsets(0, 0, 0, bottom)
	if f:IsClampedToScreen() then
		f:SetClampedToScreen(false)
		f:SetClampedToScreen(true)
	end
end

function mod:RefreshClamps()
	for frame in pairs(insets) do clamp(frame) end
end

function mod:FCF_RestorePositionAndDimensions(chatFrame)
	if insets[chatFrame] then clamp(chatFrame) end
end

function mod:Decorate(frame)
	insets[frame] = insets[frame] or {frame:GetClampRectInsets()}
	clamp(frame)
	hideButton(frame.buttonFrame or _G[frame:GetName() .. "ButtonFrame"])
end

function mod:OnEnable()
	self:SecureHook("FCF_RestorePositionAndDimensions")
	hideButton(ChatFrameMenuButton)
	hideButton(FriendsMicroButton)
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
	Chatter:AddMenuHook(self, {
		text = L["Chat Commands"],
		func = mod.ToggleMenu,
		notCheckable = 1
	})
end

function mod:OnDisable()
	self:UnhookAll()
	for button, state in pairs(buttons) do
		button:SetShown(state.shown)
		buttons[button] = nil
	end
	for frame, original in pairs(insets) do
		frame:SetClampRectInsets(unpack(original))
		insets[frame] = nil
		if frame:IsMovable() and not frame.isTemporary then
			FCF_RestorePositionAndDimensions(frame)
		end
	end
	Chatter:RemoveMenuHook(self)
end

function mod:ToggleMenu()
	ChatFrameMenuButton:Click()
end

function mod:Info()
	return L["Hides the buttons attached to the chat frame"]
end
