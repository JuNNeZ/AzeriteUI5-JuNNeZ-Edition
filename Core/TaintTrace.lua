-- Opt-in observation of Forever's native action bar taint. All writes go to
-- addon-owned state, including the SavedVariables backing the capture.
local _, ns = ...
if (not ns.IsForever) then return end

local API = ns.API
local Trace = {}
ns.TaintTrace = Trace

local HISTORY_LIMIT = 64
local FAILURE_CONTEXT = 12
local actionBars = {
	"MainActionBar", "StanceBar", "PetActionBar", "PossessActionBar",
	"MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
	"MultiBar5", "MultiBar6", "MultiBar7"
}
local snapFrames = {
	"MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
	"MicroMenuContainer", "MultiCastActionBarFrame", "MainMenuBarVehicleLeaveButton"
}
local fields, trackedFrames = {}, {}
local function Track(frame, key)
	fields[#fields + 1] = { frame = frame, key = key, label = frame .. "." .. key }
	trackedFrames[frame] = true
end
for _, frame in ipairs(actionBars) do
	Track(frame, "snappedToFrame")
	Track(frame, "showAllButtons")
	Track(frame, "isShownExternal")
	Track(frame, "visibility")
end
for _, frame in ipairs(snapFrames) do Track(frame, "snappedToFrame") end
Track("EditModeManagerFrame", "layoutApplyInProgress")
Track("ActionButton1", "action")
Track("MultiBarRightButton1", "action")

local combatContextEvents = { "PLAYER_LEVEL_UP", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED" }
local gameEvents = {
	"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_MOUNT_DISPLAY_CHANGED",
	"PLAYER_REGEN_ENABLED", "UPDATE_SHAPESHIFT_COOLDOWN",
	"UPDATE_OVERRIDE_ACTIONBAR", "SETTINGS_LOADED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN"
}
for _, event in ipairs(combatContextEvents) do gameEvents[#gameEvents + 1] = event end
local registryEvents = {
	"EditMode.Enter", "EditMode.Exit", "WorldMapOnShow", "WorldMapOnHide", "WorldMapMaximized",
	"PlayerSpellsFrame.OpenFrame", "PlayerSpellsFrame.CloseFrame", "SettingsPanel.OnHide"
}

local function GetCapture()
	return ns.db.global.taintTrace
end

local function ShortText(value)
	if (not API.IsSafeString(value)) then return "?" end
	return (value:sub(1, 120):gsub("[%c|]", "?"))
end

local function Stamp(message)
	return date("%Y-%m-%d %H:%M:%S") .. "  " .. message
end

local function Append(capture, line)
	local history = capture.history
	if (#history >= HISTORY_LIMIT) then table.remove(history, 1) end
	history[#history + 1] = line
end

local function FieldState(field)
	local frame = rawget(_G, field.frame)
	if (type(frame) ~= "table" or API.IsSecret(frame)) then return "unavailable" end
	local ok, secure, owner = API.TryCall(issecurevariable, frame, field.key)
	if (not ok or not API.IsSafeBool(secure)) then return "unavailable" end
	if (secure) then return "clean" end
	return "tainted: " .. ShortText(owner), true
end

function Trace:Sample(label, recordCheckpoint, snapshot)
	local capture, states = GetCapture(), self.states
	if (recordCheckpoint) then Append(capture, Stamp(label)) end
	local clean, unavailable = 0, 0
	for i, field in ipairs(fields) do
		local state, tainted = FieldState(field)
		local previous = states[i]
		if (tainted and snapshot) then snapshot[#snapshot + 1] = field.label .. " = " .. state end
		if (state == "clean") then clean = clean + 1 end
		if (state == "unavailable") then unavailable = unavailable + 1 end
		if (previous ~= state) then
			states[i] = state
			if (previous or tainted) then
				local line = Stamp(label .. " | " .. field.label .. " | " .. (previous or "baseline") .. " -> " .. state)
				Append(capture, line)
				if (tainted) then
					capture.first[field.label] = capture.first[field.label] or line
					if (previous == "clean") then
						capture.firstTransition[field.label] = capture.firstTransition[field.label] or line
					end
				end
			end
		end
	end
	if (snapshot) then
		snapshot[#snapshot + 1] = string.format("Fields read: %d clean, %d tainted, %d unavailable", clean, #snapshot, unavailable)
	elseif (label == "baseline") then
		Append(capture, Stamp(string.format("Baseline: %d clean, %d tainted, %d unavailable", clean, #fields - clean - unavailable, unavailable)))
	end
end

function Trace:Checkpoint(event, writeEvent)
	local states = self.states
	if (not states) then return end
	-- Sample after the game's handlers have had a chance to update their fields.
	C_Timer.After(0, function()
		if (self.states == states) then self:Sample(event, writeEvent) end
	end)
end

function Trace:UICheckpoint(event)
	local states = self.states
	if (not states) then return end
	-- Record the state at each callback. Several panels can open and close before
	-- a zero-delay timer runs, so a later sample cannot be assigned to one panel.
	self:Sample(event .. " (callback)", true)
	if (self.pendingUISample == states) then return end
	self.pendingUISample = states
	C_Timer.After(0, function()
		if (self.pendingUISample == states) then
			self.pendingUISample = nil
			self:Sample("after UI callbacks", false)
		end
	end)
end

function Trace:Mark(label)
	if (self.states) then self:Sample(label, true) end
end

function Trace:Blocked(event, owner, action)
	if (not API.IsSafeString(action)) then return end
	local frame, method = action:match("^([%w_]+):([%w_]+)")
	if (not frame or not (trackedFrames[frame] or frame:match("^ActionButton%d+%w*$")
		or frame:match("^MultiBar%w+Button%d+%w*$") or frame:match("^StanceButton%d+$")
		or frame:match("^PetActionButton%d+$"))) then return end
	local capture = GetCapture()
	capture.blocks = capture.blocks + 1
	local now = GetTime()
	local firstMainAnchor = not capture.mainAnchorBlock and frame == "MainActionBar" and method == "SetPointBase"
	if (not firstMainAnchor and self.lastBlock and now - self.lastBlock < 2) then return end
	self.lastBlock = now
	local record = {
		line = Stamp(event .. " | " .. ShortText(owner) .. " | " .. ShortText(action)),
		session = capture.session, context = {}, snapshot = {}, combatContext = {}
	}
	for _, checkpoint in ipairs(combatContextEvents) do
		local time = self.combatContext[checkpoint]
		if (time) then
			record.combatContext[#record.combatContext + 1] = string.format("%s (%.1fs before block)", checkpoint, now - time)
		end
	end
	local history = capture.history
	for i = math.max(1, #history - FAILURE_CONTEXT + 1), #history do
		record.context[#record.context + 1] = history[i]
	end
	self:Sample(event, false, record.snapshot)
	Append(capture, record.line)
	capture.firstBlock = capture.firstBlock or record
	if (firstMainAnchor) then capture.mainAnchorBlock = record end
	capture.lastBlock = record
end

function Trace:OnEvent(event, ...)
	if (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN") then
		self:Blocked(event, ...)
	elseif (event == "PLAYER_LEVEL_UP" or event == "SPELLS_CHANGED" or event == "PLAYER_REGEN_DISABLED") then
		-- A block can fire while combat-entry events are still being dispatched.
		self.combatContext[event] = GetTime()
		self:Sample(event .. " (event)", true)
	elseif (event == "PLAYER_LOGOUT") then
		self:Sample(event, true)
	elseif (event == "UPDATE_SHAPESHIFT_COOLDOWN") then
		local now = GetTime()
		if (not self.lastCooldown or now - self.lastCooldown >= 1) then
			self.lastCooldown = now
			self:Checkpoint(event, false)
		end
	else
		self:Checkpoint(event, true)
	end
end

function Trace:Start(reason)
	if (self.states) then return end
	self.states = {}
	self.combatContext = {}
	self.lastBlock, self.lastCooldown = nil, nil
	local mode = ns.NativeController and ns.NativeController.IsActive() and "controller" or "keyboard"
	local capture = GetCapture()
	capture.session = Stamp(string.format("%s | Forever %s | AzeriteUI %s | %s", reason,
		tostring(ns.ClientBuild or "?"), ns.Version or "?", mode))
	Append(capture, capture.session)
	self:Sample("baseline")
	if (not self.frame) then
		self.frame = CreateFrame("Frame")
		self.frame:SetScript("OnEvent", function(_, event, ...) self:OnEvent(event, ...) end)
	end
	for _, event in ipairs(gameEvents) do
		if (API.IsEventAvailable(event)) then self.frame:RegisterEvent(event) end
	end
	if (EventRegistry) then
		for _, event in ipairs(registryEvents) do
			EventRegistry:RegisterCallback(event, function() self:UICheckpoint(event) end, self)
		end
	end
	local states = self.states
	self.ticker = C_Timer.NewTicker(2, function()
		if (self.states == states) then self:Sample("periodic") end
	end)
end

function Trace:Stop()
	if (not self.states) then return end
	Append(GetCapture(), Stamp("Recording stopped"))
	self.states = nil
	self.pendingUISample = nil
	self.ticker:Cancel()
	self.ticker = nil
	self.frame:UnregisterAllEvents()
	if (EventRegistry) then
		for _, event in ipairs(registryEvents) do EventRegistry:UnregisterCallback(event, self) end
	end
end

function Trace:Resume()
	local capture = GetCapture()
	if (capture and capture.enabled and type(issecurevariable) == "function") then
		self:Start("Recording resumed")
	end
end

local function FormatCapture(capture)
	local lines = { "AzeriteUI Forever action bar taint trace", "Matching blocked/forbidden calls: " .. capture.blocks }
	if (capture.session) then lines[#lines + 1] = capture.session end
	for _, section in ipairs({ { "First observations", capture.first }, { "First clean-to-tainted transitions", capture.firstTransition } }) do
		lines[#lines + 1] = "\n" .. section[1]
		for _, field in ipairs(fields) do
			local line = section[2][field.label]
			if (line) then lines[#lines + 1] = line end
		end
	end
	local function AddBlock(title, block)
		lines[#lines + 1] = "\n" .. title .. " | " .. block.line
		if (block.session) then lines[#lines + 1] = block.session end
		if (block.combatContext and #block.combatContext > 0) then
			lines[#lines + 1] = "Most recent level, spell and combat events observed before the block:"
			for _, line in ipairs(block.combatContext) do lines[#lines + 1] = line end
		end
		lines[#lines + 1] = "Before the block:"
		for _, line in ipairs(block.context) do lines[#lines + 1] = line end
		lines[#lines + 1] = "Fields at the block:"
		for _, line in ipairs(block.snapshot) do lines[#lines + 1] = line end
	end
	if (capture.firstBlock) then AddBlock("First matching block", capture.firstBlock) end
	if (capture.mainAnchorBlock and capture.mainAnchorBlock.line ~= capture.firstBlock.line) then
		AddBlock("First MainActionBar:SetPointBase block", capture.mainAnchorBlock)
	end
	if (capture.lastBlock and capture.lastBlock.line ~= capture.firstBlock.line
		and (not capture.mainAnchorBlock or capture.lastBlock.line ~= capture.mainAnchorBlock.line)) then
		AddBlock("Most recent sampled block", capture.lastBlock)
	end
	lines[#lines + 1] = "\nRecent checkpoints and changes"
	for _, line in ipairs(capture.history) do lines[#lines + 1] = line end
	return table.concat(lines, "\n")
end

function Trace:Command(input)
	local command = (input or ""):lower():match("^%s*(%S+)") or "status"
	local capture = GetCapture()
	if (command == "on") then
		if (type(issecurevariable) ~= "function") then
			print("AzeriteUI taint trace: field inspection is unavailable.")
			return
		end
		capture = capture or { history = {}, first = {}, firstTransition = {}, blocks = 0 }
		capture.enabled = true
		ns.db.global.taintTrace = capture
		self:Start("Recording enabled")
		print("AzeriteUI taint trace is on and will resume after reload or login.")
	elseif (command == "off") then
		if (capture) then capture.enabled = nil end
		self:Stop()
		print("AzeriteUI taint trace is off. Use /aztaint export to copy the saved capture.")
	elseif (command == "clear") then
		-- Starts a fresh capture (first observations, blocks, history) and keeps on/off.
		local wasRunning = self.states and true
		self:Stop()
		ns.db.global.taintTrace = { history = {}, first = {}, firstTransition = {}, blocks = 0,
			enabled = capture and capture.enabled or nil }
		if (wasRunning) then self:Start("Recording cleared") end
		print("AzeriteUI taint trace cleared.")
	elseif (command == "export") then
		if (not capture) then
			print("AzeriteUI taint trace: no capture. Use /aztaint on to start.")
			return
		end
		local copy = ns:GetModule("BugSackClipboard", true)
		if (copy and copy.ShowCopyText) then
			copy:ShowCopyText("AzeriteUI Taint Trace", FormatCapture(capture), "AzeriteUI taint trace copied.")
		else
			print("AzeriteUI taint trace: copy window unavailable. The capture is retained in SavedVariables.")
		end
	else
		print("AzeriteUI taint trace: " .. (self.states and "on" or "off") .. ". Matching blocks: " .. (capture and capture.blocks or 0))
		print("/aztaint on | off | status | export | clear")
	end
end
