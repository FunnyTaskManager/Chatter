-- Strip icons like |TInterface\\FriendsFrame\\UI-Toast-ToastIcons.tga:16:16:0:0:128:64:2:29:34:61
local mod = Chatter:NewModule("BNet", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["RealID Polish"]

local defaults = {
	profile = {
		toastx = 0,
		toasty = 0,
		showToast = false
	}
}

local options
function mod:GetOptions()
	options = options or {
		showToastIcons = {
			order=100,
			type = "toggle",
			name = L["Show Toast Icons"],
			desc = L["Show toast icons in the chat frames"],
			get = function()
				return mod.db.profile.showToast
			end,
			set = function(info, v)
				mod.db.profile.showToast = v
			end,
		},
		toastWindowXoffset = {
			order=101,
			type = "range",
			min = -4000,
			max = 4000,
			name = L["Toast X offset"],
			desc = L["Move the Toast X offset to ChatFrame1"],
			step = 1,
			bigStep = 1,
			get = function()
				return mod.db.profile.toastx
			end,
			set = function(info, v)
				mod.db.profile.toastx = v
				mod:UpdateToastOffsets()
			end,
		},
		toastWindowYoffset = {
			order=102,
			type = "range",
			min = -4000,
			max = 4000,
			name = L["Toast Y offset"],
			desc = L["Move the Toast Y offset, relative to ChatFrame1"],
			step = 1,
			bigStep = 1,
			get = function()
				return mod.db.profile.toasty
			end,
			set = function(info, v)
				mod.db.profile.toasty = v
				mod:UpdateToastOffsets()
			end,
		},
		testToast = {
			order=103,
			name = L["Test"],
			type = "execute",
			func = function() if BNToastFrame_AddToast then BNToastFrame_AddToast(BN_TOAST_TYPE_NEW_INVITE or 5) end end,
		}
	}
	return options
end


local offsets
local function updateAnchor()
	local frame = DEFAULT_CHAT_FRAME.buttonFrame
	if frame and frame:GetTop() and BNToastFrame and BNToastFrame_UpdateAnchor then
		BNToastFrame_UpdateAnchor(true)
	end
end

function mod:UpdateToastOffsets()
	if not self:IsEnabled() or not offsets then return end
	BN_TOAST_LEFT_OFFSET = offsets.left + self.db.profile.toastx
	BN_TOAST_RIGHT_OFFSET = offsets.right + self.db.profile.toastx
	BN_TOAST_TOP_OFFSET = offsets.top + self.db.profile.toasty
	BN_TOAST_BOTTOM_OFFSET = offsets.bottom + self.db.profile.toasty
	updateAnchor()
end

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("RealIdPolish", defaults)
end

function mod:OnDisable()
	self:UnhookAll()
	if offsets then
		BN_TOAST_LEFT_OFFSET, BN_TOAST_RIGHT_OFFSET = offsets.left, offsets.right
		BN_TOAST_TOP_OFFSET, BN_TOAST_BOTTOM_OFFSET = offsets.top, offsets.bottom
		offsets = nil
		updateAnchor()
	end
end

function mod:Decorate(frame)
	if not self:IsHooked(frame, "AddMessage") then self:RawHook(frame, "AddMessage", true) end
end

function mod:OnEnable()
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end)
	if BNToastFrame and BNToastFrame_Close then
		offsets = {
			left = BN_TOAST_LEFT_OFFSET or 1, right = BN_TOAST_RIGHT_OFFSET or -1,
			top = BN_TOAST_TOP_OFFSET or 40, bottom = BN_TOAST_BOTTOM_OFFSET or -12,
		}
		self:SecureHook("BNToastFrame_Close")
		self:UpdateToastOffsets()
	end
end

function mod:BNToastFrame_Close()
	self:UpdateToastOffsets()
end

function mod:ParseLinks(text)
	if type(text) ~= "string" or Chatter.loading then return text end
	if mod.db.profile.showToast then return text end
	text = gsub(text, "(|TInterface([^|]-)ToastIcons%.tga([:%d]*)|t)", "")
	return text
end

function mod:AddMessage(frame, text, ...)
	return self.hooks[frame].AddMessage(frame, mod:ParseLinks(text), ...)
end