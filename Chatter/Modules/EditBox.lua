local mod = Chatter:NewModule("Edit Box Polish", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
mod.modName = L["Edit Box Polish"]

local Media = LibStub("LibSharedMedia-3.0")
local widgets, original = {}, {}
local CreateFrame = _G.CreateFrame
local max = _G.max

local VALID_ATTACH_POINTS = {
	TOP = L["Top"],
	BOTTOM = L["Bottom"],
	FREE = L["Free-floating"],
	LOCK = L["Free-floating, Locked"]
}

local function updateClamps()
	local buttons = Chatter:GetModule("Disable Buttons", true)
	if buttons and buttons:IsEnabled() then buttons:RefreshClamps() end
end

local function updateEditBox(method, ...)
	for box in pairs(original) do box[method](box, ...) end
end

local options = {
	background = {
		type = "select",
		name = L["Background texture"],
		desc = L["Background texture"],
		values = Media:HashTable("background"),
		dialogControl = "LSM30_Background",
		get = function() return mod.db.profile.background end,
		set = function(info, v)
			mod.db.profile.background = v
			mod:SetBackdrop()
		end
	},
	border = {
		type = "select",
		name = L["Border texture"],
		desc = L["Border texture"],
		dialogControl = "LSM30_Border",
		values = Media:HashTable("border"),
		get = function() return mod.db.profile.border end,
		set = function(info, v)
			mod.db.profile.border = v
			mod:SetBackdrop()
		end
	},
	backgroundColor = {
		type = "color",
		name = L["Background color"],
		desc = L["Background color"],
		hasAlpha = true,
		get = function()
			local c = mod.db.profile.backgroundColor
			return c.r, c.g, c.b, c.a
		end,
		set = function(info, r, g, b, a)
			local c = mod.db.profile.backgroundColor
			c.r, c.g, c.b, c.a = r, g, b, a
			mod:SetBackdrop()
		end
	},
	borderColor = {
		type = "color",
		name = L["Border color"],
		desc = L["Border color"],
		hasAlpha = true,
		get = function()
			local c = mod.db.profile.borderColor
			return c.r, c.g, c.b, c.a
		end,
		set = function(info, r, g, b, a)
			local c = mod.db.profile.borderColor
			c.r, c.g, c.b, c.a = r, g, b, a
			mod:SetBackdrop()
		end
	},
	inset = {
		type = "range",
		name = L["Background Inset"],
		desc = L["Background Inset"],
		min = 1,
		max = 64,
		step = 1,
		bigStep = 1,
		get = function() return mod.db.profile.inset end,
		set = function(info, v)
			mod.db.profile.inset = v
			mod:SetBackdrop()
		end
	},
	tileSize = {
		type = "range",
		name = L["Tile Size"],
		desc = L["Tile Size"],
		min = 1,
		max = 64,
		step = 1,
		bigStep = 1,
		get = function() return mod.db.profile.tileSize end,
		set = function(info, v)
			mod.db.profile.tileSize = v
			mod:SetBackdrop()
		end
	},
	edgeSize = {
		type = "range",
		name = L["Edge Size"],
		desc = L["Edge Size"],
		min = 1,
		max = 64,
		step = 1,
		bigStep = 1,
		get = function() return mod.db.profile.edgeSize end,
		set = function(info, v)
			mod.db.profile.edgeSize = v
			mod:SetBackdrop()
		end
	},
	attach = {
		type = "select",
		name = L["Attach to..."],
		desc = L["Attach edit box to..."],
		get = function() return mod.db.profile.attach end,
		values = VALID_ATTACH_POINTS,
		set = function(info, v)
			mod.db.profile.attach = v
			-- we loop in set attach anyways
			mod:SetAttach()
		end
	},
	colorByChannel = {
		type = "toggle",
		name = L["Color border by channel"],
		desc = L["Sets the frame's border color to the color of your currently active channel"],
		get = function()
			return mod.db.profile.colorByChannel
		end,
		set = function(info, v)
			mod.db.profile.colorByChannel = v
				if v and mod:IsEnabled() then
					if not mod:IsHooked("ChatEdit_UpdateHeader") then mod:SecureHook("ChatEdit_UpdateHeader", "SetBorderByChannel") end
					mod:SetBorderByChannel()
				else
				if mod:IsHooked("ChatEdit_UpdateHeader") then
					mod:Unhook("ChatEdit_UpdateHeader")
					local c = mod.db.profile.borderColor
					for _, frame in ipairs(mod.frames) do
						frame:SetBackdropBorderColor(c.r, c.g, c.b, c.a)
					end
				end
			end
		end
	},
	useAltKey = {
		type = "toggle",
		name = L["Use Alt key for cursor movement"],
		desc = L["Requires the Alt key to be held down to move the cursor in chat"],
		get = function()
			return mod.db.profile.useAlt
		end,
		set = function(info, v)
			mod.db.profile.useAlt = v
			updateEditBox("SetAltArrowKeyMode", v)
		end
	},
	font = {
		type = "select",
		name = L["Font"],
		dialogControl = "LSM30_Font",
		desc = L["Select the font to use for the edit box"],
		values = Media:HashTable("font"),
		get = function() return mod.db.profile.font end,
		set = function(i, v)
			mod.db.profile.font = v
			mod:LibSharedMedia_Registered("font", v)
		end
	},
	height = {
		type = "range",
		name = L["Height"],
		desc = L["Select the height of the edit box"],
		min = 5,
		max = 50,
		step = 1,
		bigStep = 1,
		get = function() return mod.db.profile.height end,
		set = function(i, v)
			mod.db.profile.height = v
			mod:UpdateHeight()
		end
	}
}

local defaults = {
	profile = {
		background = "Blizzard Tooltip",
		border = "Blizzard Tooltip",
		hideDialog = true,
		backgroundColor = {r = 0, g = 0, b = 0, a = 1},
		borderColor = {r = 1, g = 1, b = 1, a = 1},
		inset = 3,
		edgeSize = 12,
		tileSize = 16,
		height = 22,
		attach = "BOTTOM",
		colorByChannel = true,
		useAlt = false,
		font = (function()
			for i = 1, NUM_CHAT_WINDOWS do
				local ff = _G["ChatFrame"..i.."EditBox"]
				local f = ff:GetFont()
				for k,v in pairs(Media:HashTable("font")) do
					if v == f then return k end
				end
			end
		end)()
	}
}

function mod:LibSharedMedia_Registered(mediaType, key)
	if not self:IsEnabled() then return end
	if mediaType == "font" and key == self.db.profile.font then
		local font = Media:Fetch("font", key)
		if font then
			for box in pairs(original) do
				local _, size, flags = box:GetFont()
				box:SetFont(font, size, flags)
			end
		end
	end
	if mediaType == "border" and key == self.db.profile.border then
		self:SetBackdrop()
	end
	if mediaType == "background" and key == self.db.profile.background then
		self:SetBackdrop()
	end
end

function mod:OnInitialize()
	self.db = Chatter.db:RegisterNamespace("EditBox", defaults)
	Media.RegisterCallback(mod, "LibSharedMedia_Registered")
	self.frames = {}	
end

local function makeWidgets(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetFrameStrata("DIALOG")
	frame:SetFrameLevel(max(0, parent:GetFrameLevel() - 1))
	frame:SetAllPoints(parent)
	frame.lDrag = CreateFrame("Frame", nil, parent)
	frame.lDrag:SetWidth(15)
	frame.lDrag:SetPoint("TOPLEFT", parent, "TOPLEFT")
	frame.lDrag:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT")
	frame.rDrag = CreateFrame("Frame", nil, parent)
	frame.rDrag:SetWidth(15)
	frame.rDrag:SetPoint("TOPRIGHT", parent, "TOPRIGHT")
	frame.rDrag:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT")
	frame.lDrag.left = true
	widgets[parent] = frame
	tinsert(mod.frames, frame)
	return frame
end

local function setup(chatFrame)
	local box = chatFrame.editBox
	if not box or original[box] then return end
	local widget = widgets[box] or makeWidgets(box)
	local state = {
		font = {box:GetFont()}, alpha = box:GetAlpha(), height = box:GetHeight(), width = box:GetWidth(),
		movable = box:IsMovable(), resizable = box:IsResizable(), mouse = box:IsMouseEnabled(),
		level = box:GetFrameLevel(), minSize = box.GetMinResize and {box:GetMinResize()}, alt = true,
		points = {}, textures = {},
	}
	if box.GetAltArrowKeyMode then state.alt = box:GetAltArrowKeyMode() end
	original[box] = state
	for i = 1, box:GetNumPoints() do state.points[i] = {box:GetPoint(i)} end
	for _, suffix in ipairs({"Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight"}) do
		local texture = _G[box:GetName() .. suffix]
		if texture then
			state.textures[texture] = texture:GetAlpha()
			texture:SetAlpha(0)
		end
	end
	local font = Media:Fetch("font", mod.db.profile.font)
	if font then box:SetFont(font, state.font[2], state.font[3]) end
	box:SetAltArrowKeyMode(mod.db.profile.useAlt)
	box:SetHeight(mod.db.profile.height)
	if mod.db.profile.hideDialog and box:IsShown() and ChatEdit_GetActiveWindow() ~= box then
		box:SetAlpha(0)
		box:EnableMouse(false)
	end
	widget:Show()
end

function mod:Decorate(chatFrame)
	setup(chatFrame)
	self:SetAttach()
	self:SetBackdrop()
	if self.db.profile.colorByChannel then self:SetBorderByChannel() end
end

function mod:OnEnable()
	Chatter:ForEachChatFrame(setup, true)
	self:SecureHook("ChatEdit_DeactivateChat")
	self:SecureHook("ChatEdit_SetLastActiveWindow")
	self:SecureHook("FCF_Tab_OnClick")
	self:SetAttach()
	self:SetBackdrop()
	if self.db.profile.colorByChannel then
		self:SecureHook("ChatEdit_UpdateHeader", "SetBorderByChannel")
		self:SetBorderByChannel()
	end
end

function mod:FCF_Tab_OnClick(frame, button)
	if button == "LeftButton" and self.db.profile.attach == "TOP" and GetCVar("chatStyle") ~= "classic" then
		local chatFrame = _G["ChatFrame"..frame:GetID()]
		if chatFrame and chatFrame.editBox and ChatEdit_GetActiveWindow() ~= chatFrame.editBox then
			self:ChatEdit_DeactivateChat(chatFrame.editBox)
		end
	end
end

function mod:OnDisable()
	for box, state in pairs(original) do
		local widget = widgets[box]
		widget:Hide()
		for _, handle in ipairs({widget.lDrag, widget.rDrag}) do
			handle:EnableMouse(false)
			handle:SetScript("OnUpdate", nil)
		end
		for texture, alpha in pairs(state.textures) do texture:SetAlpha(alpha) end
		box:SetMovable(not not state.movable)
		box:SetResizable(not not state.resizable)
		if state.minSize and state.minSize[1] then box:SetMinResize(unpack(state.minSize)) end
		box:SetAltArrowKeyMode(not not state.alt)
		box:SetFrameLevel(state.level)
		box:EnableMouse(not not state.mouse)
		box:SetAlpha(ChatEdit_GetActiveWindow() == box and 1 or state.alpha)
		box:SetFont(unpack(state.font))
		box:ClearAllPoints()
		box:SetSize(state.width, state.height)
		for _, point in ipairs(state.points) do box:SetPoint(unpack(point, 1, 5)) end
		original[box] = nil
	end
	updateClamps()
end

function mod:ChatEdit_SetLastActiveWindow(frame)
	if not original[frame] then return end
	if ChatEdit_GetActiveWindow() == frame then
		frame:SetAlpha(1)
		frame:EnableMouse(true)
	else
		self:ChatEdit_DeactivateChat(frame)
	end
end

function mod:ChatEdit_DeactivateChat(frame)
	if original[frame] and self.db.profile.hideDialog and frame:IsShown() then
		frame:SetAlpha(0)
		frame:EnableMouse(false)
	end
end

function mod:GetOptions()
	return options
end

function mod:SetBackdrop()
	for _, frame in ipairs(self.frames) do
		frame:SetBackdrop({
			bgFile = Media:Fetch("background", self.db.profile.background),
			edgeFile = Media:Fetch("border", self.db.profile.border),
			tile = true,
			tileSize = self.db.profile.tileSize,
			edgeSize = self.db.profile.edgeSize,
			insets = {left = self.db.profile.inset, right = self.db.profile.inset, top = self.db.profile.inset, bottom = self.db.profile.inset}
		})
		local c = self.db.profile.backgroundColor
		frame:SetBackdropColor(c.r, c.g, c.b, c.a)
		
		local c = self.db.profile.borderColor
		frame:SetBackdropBorderColor(c.r, c.g, c.b, c.a)
	end
end

function mod:SetBorderByChannel()
	for box in pairs(original) do
		local channel = box:GetAttribute("chatType")
		if channel == "CHANNEL" then
			local id = tonumber(box:GetAttribute("channelTarget"))
			channel = id and id > 0 and ("CHANNEL" .. id) or nil
		end
		local c = self.db.profile.borderColor
		local r, g, b, a = c.r, c.g, c.b, c.a
		if channel and ChatTypeInfo[channel] then
			r, g, b = GetMessageTypeColor(channel)
			a = 1
		end
		widgets[box]:SetBackdropBorderColor(r, g, b, a)
	end
end

do
	local function startMoving(self)
		self:StartMoving()
	end

	local function stopMoving(self)
		self:StopMovingOrSizing()
		mod.db.profile.editX = self:GetLeft()
		mod.db.profile.editY = self:GetTop()
		mod.db.profile.editW = self:GetWidth()
		mod:SetAttach()
	end

	local cfHeight
	local function constrainHeight(self)
		self:GetParent():SetHeight(cfHeight)
	end
	
	local function startDragging(self)
		cfHeight = self:GetParent():GetHeight()
		self:GetParent():StartSizing(not self.left and "TOPRIGHT" or "TOPLEFT")
		self:SetScript("OnUpdate", constrainHeight)
	end
	
	local function stopDragging(self)
		local parent = self:GetParent()
		parent:StopMovingOrSizing()
		self:SetScript("OnUpdate", nil)
		mod.db.profile.editX = parent:GetLeft()
		mod.db.profile.editY = parent:GetTop()
		mod.db.profile.editW = parent:GetWidth()
		mod:SetAttach()
	end

	function mod:SetAttach()
		local profile = self.db.profile
		local val = profile.attach
		local active = val == "FREE"
		local x = profile.editX or ChatFrame1EditBox:GetLeft() or 0
		local y = profile.editY or ChatFrame1EditBox:GetTop() or 0
		local w = max(profile.editW or ChatFrame1EditBox:GetWidth() or 0, 40)
		for frame, state in pairs(original) do
			local widget = widgets[frame]
			frame:ClearAllPoints()
			frame:SetMovable(active or not not state.movable)
			frame:SetResizable(active or not not state.resizable)
			if active and not self:IsHooked(frame, "OnMouseDown") then
				self:RawHookScript(frame, "OnMouseDown", startMoving)
				self:RawHookScript(frame, "OnMouseUp", stopMoving)
			elseif not active and self:IsHooked(frame, "OnMouseDown") then
				self:Unhook(frame, "OnMouseDown")
				self:Unhook(frame, "OnMouseUp")
				if state.minSize and state.minSize[1] then frame:SetMinResize(unpack(state.minSize)) end
			end
			frame:SetFrameLevel(state.level + (active and frame == ChatFrame1EditBox and 1 or 0))
			for _, handle in ipairs({widget.lDrag, widget.rDrag}) do
				handle:EnableMouse(active)
				handle:SetScript("OnMouseDown", active and startDragging or nil)
				handle:SetScript("OnMouseUp", active and stopDragging or nil)
				if not active then handle:SetScript("OnUpdate", nil) end
			end
			if val == "TOP" then
				frame:SetPoint("BOTTOMLEFT", frame.chatFrame, "TOPLEFT", 0, 3)
				frame:SetPoint("BOTTOMRIGHT", frame.chatFrame, "TOPRIGHT", 0, 3)
			elseif val == "FREE" or val == "LOCK" then
				if active then
					frame:EnableMouse(true)
					if state.minSize and state.minSize[1] then frame:SetMinResize(40, 1) end
				end
				frame:SetWidth(w)
				frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
			else
				frame:SetPoint("TOPLEFT", frame.chatFrame, "BOTTOMLEFT", 0, -8)
				frame:SetPoint("TOPRIGHT", frame.chatFrame, "BOTTOMRIGHT", 0, -8)
			end
		end
		updateClamps()
	end
end

function mod:Info()
	return L["Lets you customize the position and look of the edit box"]
end

function mod:UpdateHeight()
	updateEditBox("SetHeight", self.db.profile.height)
	updateClamps()
end