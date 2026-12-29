Chatter = LibStub("AceAddon-3.0"):NewAddon("Chatter", "AceConsole-3.0", "AceHook-3.0") 	--, "AceHook-3.0", "AceTimer-3.0", "AceConsole-3.0", "AceEvent-3.0", "LibSink-2.0")
local L = LibStub("AceLocale-3.0"):GetLocale("Chatter")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local CreateFrame = _G.CreateFrame
local UIParent = _G.UIParent

local optFrame

local options = {
	type = "group",
	args = {
		defaultArgs = {
			type = "group",
			name = L["Chatter"],
			args = {
				aceConfig = {
					type = "execute",
					name = L["Standalone Config"],
					desc = L["Open a standalone config window. You might consider installing |cffffff00BetterBlizzOptions|r to make the Blizzard UI options panel resizable."],
					func = function() Chatter:OpenConfig("config") end
				}
			}
		},
		config = {
			type = "execute",
			guiHidden = true,
			name = L["Configure"],
			desc = L["Configure"],
			func = function() Chatter:OpenConfig("config") end
		},
		modules = {
			type = "group",
			name = L["Modules"],
			desc = L["Modules"],
			args = {}
		}		
	}
}

local defaults = {
	profile = {
		modules = {
			["Disable Fading"] = false,
			["Chat Autolog"] = false,
			["Automatic Whisper Windows"] = false,
			["Server Positioning"] = false,
		}
	}
}
--[[
	Creating a prototype for a Decorate/UnDecorate function
	Adding these in so after everything is loaded we can post decorate/undecorate the popup frames
--]]
local proto = {
	Decorate = function(self,chatframe) end,
	Popout = function(self,chatframe,srcChatFrame) end,
	TempChatFrames = {},
	AddTempChat = function(self,name) if not tContains(self.TempChatFrames,name) then table.insert(self.TempChatFrames,name) end end,
	AlwaysDecorate = function(self,chatframe) end,
}

Chatter:SetDefaultModulePrototype(proto)
Chatter:SetDefaultModuleState(false)

local optionFrames = {}
local ACD3 = LibStub("AceConfigDialog-3.0")

function Chatter:ChannelName(name)
	if type(name) ~= "string" or name == "" then return end
	return (name:gsub("%s+%-%s+.*$", ""))
end

function Chatter:MapText(text, transform)
	local parts, pos = {}, 1
	while true do
		local first, last, tag = text:find("|([HKTActr|])", pos)
		if not first then break end
		if first > pos then parts[#parts + 1] = transform(text:sub(pos, first - 1)) end
		if tag == "H" then
			local middle = text:find("|h", last + 1, true)
			last = middle and select(2, text:find("|h", middle + 2, true))
		elseif tag == "T" or tag == "A" or tag == "K" then
			last = select(2, text:find("|" .. tag:lower(), last + 1, true))
		elseif tag == "c" and text:sub(last + 1, last + 8):match("^%x%x%x%x%x%x%x%x$") then
			last = last + 8
		end
		if not last then last = #text end
		parts[#parts + 1] = text:sub(first, last)
		pos = last + 1
	end
	if pos <= #text then parts[#parts + 1] = transform(text:sub(pos)) end
	return table.concat(parts)
end

function Chatter:RejectChatCommand(box, command, reason)
	if box and box.chatFrame and box == ChatEdit_GetActiveWindow() then
		local text = box:GetText()
		if (text:match("^/%S+") or ""):lower() == command then
			local draft = { box = box, text = text, cursor = box:GetCursorPosition() }
			self.rejectedDraft = draft
			C_Timer.After(0, function()
				if self.rejectedDraft == draft then self:RestoreChatDraft(box) end
			end)
		end
	end
	self:Print(command, reason)
end

function Chatter:RestoreChatDraft(box)
	local draft = self.rejectedDraft
	self.rejectedDraft = nil
	if not draft or draft.box ~= box or ChatEdit_GetActiveWindow() or box:GetText() ~= "" then return end
	ChatEdit_ActivateChat(box)
	box:SetText(draft.text)
	box:SetCursorPosition(draft.cursor)
end

function Chatter:ReplayHistory(callback, ...)
	local previous = self.loading
	self.loading = true
	local ok, err = pcall(callback, ...)
	self.loading = previous
	if not ok then error(err, 0) end
end

function Chatter:ForEachChatFrame(callback, combatLog)
	for _, name in ipairs(CHAT_FRAMES) do
		local frame = _G[name]
		if frame and (combatLog or (frame ~= COMBATLOG and not IsCombatLog(frame))) then
			callback(frame)
		end
	end
end

function Chatter:OnInitialize()
	self.db = LibStub("AceDB-3.0"):New("ChatterDB", defaults, "Default")

	LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("Chatter", options)
	LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("ChatterModules", options.args.modules)
	optFrame = ACD3:AddToBlizOptions("Chatter", nil, nil, "defaultArgs")
	
	for k, v in self:IterateModules() do
		options.args.modules.args[k:gsub(" ", "_")] = {
			type = "group",
			name = (v.modName or k),
			args = nil
		}
		local t
		if v.GetOptions then
			t = v:GetOptions()
			t.settingsHeader = {
				type = "header",
				name = L["Settings"],
				order = 12
			}		
		end
		t = t or {}
		t.toggle = {
			type = "toggle", 
			name = v.toggleLabel or (L["Enable "] .. (v.modName or k)), 
			width = "double",
			desc = v.Info and v:Info() or (L["Enable "] .. (v.modName or k)), 
			order = 11,
			get = function()
				return Chatter.db.profile.modules[k] ~= false or false
			end,
			set = function(info, v)
				Chatter.db.profile.modules[k] = v
				if v then
					Chatter:EnableModule(k)
					-- L["Module"]
					Chatter:Print(L["Enabled"], k, L["Module"])
				else
					Chatter:DisableModule(k)
					Chatter:Print(L["Disabled"], k, L["Module"])
				end
			end
		}
		t.header = {
			type = "header",
			name = v.modName or k,
			order = 9
		}
		if v.Info then
			t.description = {
				type = "description",
				name = v:Info() .. "\n\n",
				order = 10
			}
		end
		options.args.modules.args[k:gsub(" ", "_")].args = t
	end	
	
	local moduleList = {}
	local moduleNames = {}
	for k, v in pairs(options.args.modules.args) do
		moduleList[v.name] = k
		tinsert(moduleNames, v.name)
	end
	table.sort(moduleNames)
	for _, name in ipairs(moduleNames) do
		ACD3:AddToBlizOptions("ChatterModules", name, "Chatter", moduleList[name])
	end
	
	self:RegisterChatCommand("chatter", "OpenConfig")
	
	self.db.RegisterCallback(self, "OnProfileChanged", "SetUpdateConfig")
	self.db.RegisterCallback(self, "OnProfileCopied", "SetUpdateConfig")
	self.db.RegisterCallback(self, "OnProfileReset", "SetUpdateConfig")
	
	self:AddMenuHook(self, {
		text = L["Chatter Settings"],
		func = function() Chatter:OpenConfig() end,
		notCheckable = 1
	})
	self:SecureHook("FCF_Tab_OnClick")
	self:SecureHook("FCF_OpenTemporaryWindow")
end

do
	local info = {}
	local menuHooks = {}
	function Chatter:AddMenuHook(module, hook)
		menuHooks[module] = hook
	end
	
	function Chatter:RemoveMenuHook(module)
		menuHooks[module] = nil
	end
	
	function Chatter:FCF_Tab_OnClick(tab, button, ...)
		if button ~= "RightButton" or not DropDownList1:IsShown() then return end
		for module, v in pairs(menuHooks) do
			local menu
			if type(v) == "table" then
				menu = v
			else
				menu = module[v](module, tab, button, ...)
			end
			if menu then UIDropDownMenu_AddButton(menu, 1) end
		end
	end
end

function Chatter:FCF_OpenTemporaryWindow(chatType, chatTarget, sourceChatFrame, selectWindow)
	local frame
	for _, name in ipairs(CHAT_FRAMES) do
		local cf = _G[name]
		if cf and cf.isTemporary and cf.inUse and cf.chatType == chatType and cf.chatTarget == chatTarget then
			frame = cf
			break
		end
	end
	if frame then
		for k, v in self:IterateModules() do
			if not frame.chatterDecorated then
				v:AddTempChat(frame:GetName())
			end
			if v:IsEnabled() and not frame.chatterDecorated then
				v:Decorate(frame)
			end
			if v:IsEnabled() then
				v:Popout(frame,sourceChatFrame or DEFAULT_CHAT_FRAME)
			end
			v:AlwaysDecorate(frame, sourceChatFrame)
		end
		frame.chatterDecorated = true
	end
	if frame then FCFDock_ForceReanchoring(GENERAL_CHAT_DOCK) end
end

function Chatter:OpenConfig(input)
	local panel = SettingsPanel or InterfaceOptionsFrame
	if input == "config" or not panel or not InterfaceOptionsFrame_OpenToCategory or InCombatLockdown()
		or (not SettingsPanel and not panel:IsResizable()) then
		options.args.defaultArgs.guiHidden = true
		if panel and panel:IsShown() and not InCombatLockdown() then HideUIPanel(panel) end
		AceConfigDialog:SetDefaultSize("Chatter", 500, 550)
		AceConfigDialog:Open("Chatter")
	else
		options.args.defaultArgs.guiHidden = false
		if not SettingsPanel and self.lastConfig then InterfaceOptionsFrame_OpenToCategory(self.lastConfig) end
		InterfaceOptionsFrame_OpenToCategory(optFrame)
	end
end

do
	local timer, t = nil, 0
	local function update(self, elapsed)
		t = t + elapsed
		if t > 0.5 then
			timer:SetScript("OnUpdate", nil)
			Chatter:UpdateConfig()
		end
	end
	function Chatter:SetUpdateConfig()
		t = 0
		timer = timer or CreateFrame("Frame", nil, UIParent)
		timer:SetScript("OnUpdate", update)
	end
end

function Chatter:UpdateConfig()
	if not self:IsEnabled() then return end
	for k, v in self:IterateModules() do
		if v:IsEnabled() then
			v:Disable()
		end
		if self.db.profile.modules[k] ~= false then
			v:Enable()
		end
	end
end

function Chatter:OnEnable()
	self:SecureHook("ChatEdit_OnEnterPressed", "RestoreChatDraft")
	if not self.db.profile.welcomeMessaged then
		self:Print(L["Welcome to Chatter! Type /chatter to configure."])
		self.db.profile.welcomeMessaged = true
	end
	for k, v in self:IterateModules() do
		if self.db.profile.modules[k] ~= false then
			v:Enable()
		end
	end
	
	if not options.args.Profiles then
 		options.args.Profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(self.db)
		self.lastConfig = ACD3:AddToBlizOptions("Chatter", L["Profiles"], "Chatter", "Profiles")
	end
end

function Chatter:OnDisable()
	self.rejectedDraft = nil
end
