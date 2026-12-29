local mod = Chatter:NewModule("All Edge resizing","AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["All Edge resizing"]

function mod:Info()
	return L["Allows you to use the edge for resizing, instead of just the lower right corner."]
end

local anchorPoints = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Top", "Right", "Left", "Bottom" }

local resizers, active = {}

local function canResize(frame)
	return not frame.isLocked and not frame.isUninteractable
		and (not frame.isDocked or frame == DEFAULT_CHAT_FRAME)
end

local function ChatFrame_StartResizing(self, button)
	local frame = self:GetParent()
	if button ~= "LeftButton" or not canResize(frame) or frame.resizing then return end
	active = self
	frame.resizing = 1
	frame:StartSizing(self.anchorPoint)
end

local function ChatFrame_StopResizing(self)
	if active ~= self then return end
	local frame = self:GetParent()
	active = nil
	frame:StopMovingOrSizing()
	frame.resizing = nil
	if frame == DEFAULT_CHAT_FRAME then FCF_DockUpdate() end
	if frame:GetLeft() and frame:GetBottom() then FCF_SavePositionAndDimensions(frame) end
end

local function updateResizers(frame)
	local handles = resizers[frame]
	if not handles then return end
	local enabled = canResize(frame)
	for _, edge in ipairs(anchorPoints) do
		local handle = handles["resize" .. edge]
		if not enabled then ChatFrame_StopResizing(handle) end
		handle:EnableMouse(enabled)
		handle:SetShown(enabled)
	end
end

function mod:Decorate(frame)
	local f = resizers[frame]
	if not f then
		f = { background = _G[frame:GetName() .. "Background"] or frame }
		resizers[frame] = f
		for _, v in ipairs(anchorPoints) do
			local handle = CreateFrame("Button", frame:GetName() .. "Resize" .. v, frame)
			f["resize" .. v] = handle
			handle.anchorPoint = v:upper()
			handle:SetSize(16, 16)
			handle:SetScript("OnMouseDown", ChatFrame_StartResizing)
			handle:SetScript("OnMouseUp", ChatFrame_StopResizing)
			handle:SetScript("OnHide", ChatFrame_StopResizing)
			LowerFrameLevel(handle)
		end
		f.resizeTopLeft:SetPoint("TOPLEFT", f.background, -2, 2)
		f.resizeTopRight:SetPoint("TOPRIGHT", f.background, 2, 2)
		f.resizeBottomLeft:SetPoint("BOTTOMLEFT", f.background, -2, -3)
		f.resizeBottomRight:SetPoint("BOTTOMRIGHT", f.background, 2, -3)
		f.resizeTop:SetPoint("LEFT", f.resizeTopLeft, "RIGHT", 0, 0)
		f.resizeTop:SetPoint("RIGHT", f.resizeTopRight, "LEFT", 0, 0)
		f.resizeRight:SetPoint("TOP", f.resizeTopRight, "BOTTOM", 0, 0)
		f.resizeRight:SetPoint("BOTTOM", f.resizeBottomRight, "TOP", 0, 0)
		f.resizeBottom:SetPoint("LEFT", f.resizeBottomLeft, "RIGHT", 0, 0)
		f.resizeBottom:SetPoint("RIGHT", f.resizeBottomRight, "LEFT", 0, 0)
		f.resizeLeft:SetPoint("TOP", f.resizeTopLeft, "BOTTOM", 0, 0)
		f.resizeLeft:SetPoint("BOTTOM", f.resizeBottomLeft, "TOP", 0, 0)
	end
	updateResizers(frame)
	local button = frame.resizeButton or _G[frame:GetName() .. "ResizeButton"]
	if button and not self:IsHooked(button, "OnShow") then
		self:HookScript(button, "OnShow", function(b) b:Hide() end)
		button:Hide()
	end
end

function mod:OnEnable()
	Chatter:ForEachChatFrame(function(frame) self:Decorate(frame) end, true)
	self:SecureHook("FCF_SetLocked", updateResizers)
	self:SecureHook("FCF_SetUninteractable", updateResizers)
	self:SecureHook("FCF_DockFrame", updateResizers)
	self:SecureHook("FCF_UnDockFrame", updateResizers)
end

function mod:OnDisable()
	self:UnhookAll()
	if active then ChatFrame_StopResizing(active) end
	for frame, handles in pairs(resizers) do
		for _, edge in ipairs(anchorPoints) do handles["resize" .. edge]:Hide() end
		local button = frame.resizeButton or _G[frame:GetName() .. "ResizeButton"]
		if button then button:SetShown(not (frame.isLocked or frame.isUninteractable)) end
	end
end
