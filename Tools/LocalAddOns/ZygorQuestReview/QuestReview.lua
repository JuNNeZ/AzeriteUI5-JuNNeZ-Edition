local _, addon = ...

local function readable(value)
	return not issecretvalue or not issecretvalue(value)
end

local function questInfo(index)
	local info = C_QuestLog.GetInfo(index)
	if not info or not readable(info.questID) or type(info.questID) ~= "number"
		or info.questID <= 0 or info.isHeader or info.isHidden or info.isTask or info.isBounty then return end
	return info
end

local function questInfoByID(id)
	local logIndex = C_QuestLog.GetLogIndexForQuestID(id)
	local info = logIndex and logIndex > 0 and questInfo(logIndex)
	if info and info.questID == id then return info end
end

local function protection(provider, info)
	local id = info.questID
	if ZygorQuestReviewDB[id] then return "Kept by you" end
	if info.isStory or (info.frequency and info.frequency > 0) then return "Story or recurring quest" end
	if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(id) then return "Ready to turn in" end
	local tags = Enum and Enum.QuestTag
	local tag = tags and C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(id)
	if tag and tag.tagID and (tag.tagID == tags.Dungeon or tag.tagID == tags.Raid or tag.tagID == tags.Raid10
		or tag.tagID == tags.Raid25) then
		return "Dungeon or raid quest"
	end
	if (provider.Chains and provider.Chains[id]) or (provider.RevChains and provider.RevChains[id])
		or (provider.ChainsBreadcrumbs and provider.ChainsBreadcrumbs[id]) then
		return "Zygor quest chain"
	end
	if not C_QuestLog.CanAbandonQuest or not C_QuestLog.CanAbandonQuest(id) then
		return "WoW does not allow abandonment"
	end
end

local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
frame:SetSize(790, 440)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:EnableMouse(true)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	edgeSize = 14,
})
frame:SetBackdropColor(.055, .065, .078, .98)
frame:SetBackdropBorderColor(.52, .57, .62, 1)
frame:Hide()

local function label(parent, font, x, y, width)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint("TOPLEFT", x, y)
	text:SetWidth(width)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	return text
end

local function button(parent, title, width)
	local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	control:SetSize(width, 23)
	control:SetText(title)
	return control
end

label(frame, "GameFontNormalLarge", 17, -15, 400):SetText("Zygor Quest Review")
local status = label(frame, "GameFontHighlightSmall", 17, -43, 750)
local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -3, -3)

label(frame, "GameFontHighlightSmall", 20, -74, 102):SetText("Quest name or ID")
local searchBox = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
searchBox:SetPoint("TOPLEFT", 123, -68)
searchBox:SetSize(333, 22)

local listHeight = 282
local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 16, -100)
scroll:SetSize(444, listHeight)
local list = CreateFrame("Frame", nil, scroll)
list:SetSize(444, listHeight)
scroll:SetScrollChild(list)
local empty = label(frame, "GameFontHighlightSmall", 20, -112, 415)
local clickHint = label(frame, "GameFontHighlightSmall", 20, -387, 440)
clickHint:Hide()

local details = label(frame, "GameFontHighlight", 490, -83, 280)
local guideScroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
guideScroll:SetPoint("TOPLEFT", 490, -141)
guideScroll:SetSize(260, 240)
local guideList = CreateFrame("Frame", nil, guideScroll)
guideList:SetSize(260, 240)
guideScroll:SetScrollChild(guideList)
local matchesText = label(guideList, "GameFontHighlightSmall", 0, 0, 254)
matchesText:SetSpacing(4)

local filter = button(frame, "Show candidates", 154)
filter:SetPoint("BOTTOMLEFT", 16, 15)
local rescan = button(frame, "Rescan guides", 110)
rescan:SetPoint("LEFT", filter, "RIGHT", 8, 0)
local keep = button(frame, "Keep quest", 110)
keep:SetPoint("BOTTOMLEFT", 489, 15)
local abandon = button(frame, "Abandon...", 96)
abandon:SetPoint("LEFT", keep, "RIGHT", 8, 0)

local provider, index, worker, failure
local observedGuide, observedStep
local rows, records = {}, {}
local selectedID, candidatesOnly
local detailsID
local dirty = true
local scanPaused

local function classify(info, context)
	local matches = addon.FindMatches(index, context, info.questID)
	local reason = protection(provider, info)
	return {
		id = info.questID,
		title = readable(info.title) and info.title or ("Quest " .. info.questID),
		matches = matches,
		reason = reason,
		candidate = not reason and #matches == 0 and index.scanned > 0 and index.incomplete == 0,
	}
end

local function renderDetails()
	local inCombat = InCombatLockdown()
	clickHint:SetText(inCombat and "Click to review here · Quest log opens outside combat"
		or "Left-click to open the quest log · Right-click to review here")
	local record = records[selectedID]
	for _, row in ipairs(rows) do
		if row:IsShown() and row.questID == selectedID then
			row.title:SetTextColor(.98, .78, .42)
		else
			row.title:SetTextColor(1, 1, 1)
		end
	end
	keep:SetEnabled(record ~= nil)
	local blocked
	if record and record.candidate then
		if inCombat then
			blocked = "Leave combat to abandon this quest."
		elseif type(QuestMapQuestOptions_AbandonQuest) ~= "function" then
			blocked = "WoW's quest confirmation is unavailable."
		end
	end
	abandon:SetEnabled(record ~= nil and record.candidate and not blocked)
	if not record then
		keep:SetText("Keep quest")
		details:SetText("")
		matchesText:SetText("")
	else
		keep:SetText(ZygorQuestReviewDB[record.id] and "Unkeep quest" or "Keep quest")
		local state = record.reason or (record.candidate and "Orphan candidate")
			or (record.matches[1] and record.matches[1].label) or "Coverage incomplete"
		details:SetText(("%s\nQuest %d · %s"):format(record.title, record.id, state))
		local lines = {}
		for _, match in ipairs(record.matches) do
			lines[#lines + 1] = match.label .. (match.step and (" · Step " .. match.step) or "") .. "\n" .. match.title
		end
		if #lines == 0 then
			lines[1] = "No match found in the installed guides."
			if index.incomplete > 0 then lines[2] = "Some installed guide data could not be read." end
		end
		if blocked then table.insert(lines, 1, blocked) end
		matchesText:SetText(table.concat(lines, "\n\n"))
	end
	guideList:SetHeight(math.max(240, matchesText:GetStringHeight() + 4))
	local position = detailsID == selectedID and guideScroll:GetVerticalScroll() or 0
	guideScroll:SetVerticalScroll(math.min(position, guideList:GetHeight() - 240))
	detailsID = selectedID
end

local function render()
	dirty = false
	wipe(records)
	local ordered = {}
	local count, candidates = 0, 0
	local query = searchBox:GetText():match("^%s*(.-)%s*$"):lower()
	local questID = tonumber(query:match("^%d+$"))
	if index then
		local context = addon.GuideContext(index, provider)
		for logIndex = 1, C_QuestLog.GetNumQuestLogEntries() do
			local info = questInfo(logIndex)
			if info and not records[info.questID] then
				local record = classify(info, context)
				records[record.id] = record
				count = count + 1
				if record.candidate then candidates = candidates + 1 end
				if not candidatesOnly or record.candidate then
					if query == "" or (questID and record.id == questID)
						or (not questID and record.title:lower():find(query, 1, true)) then
						ordered[#ordered + 1] = record
					end
				end
			end
		end
		table.sort(ordered, function(a, b)
			if a.candidate ~= b.candidate then return a.candidate end
			if a.title ~= b.title then return a.title < b.title end
			return a.id < b.id
		end)
		local coverage = ("%d guides scanned"):format(index.scanned)
		if index.missing > 0 then coverage = coverage .. (" · %d unavailable guides excluded"):format(index.missing) end
		if index.incomplete > 0 or index.scanned == 0 then
			coverage = coverage .. " · incomplete coverage, abandonment disabled"
		end
		status:SetText(("%d quests · %d candidates · %s"):format(count, candidates, coverage))
	end
	filter:SetText(candidatesOnly and "Show all quests" or (index and ("Show candidates (%d)"):format(candidates)
		or "Show candidates"))
	empty:SetText("")
	if index and #ordered == 0 then
		if count == 0 then
			empty:SetText("No quests to review in your quest log.")
		elseif candidatesOnly and (index.incomplete > 0 or index.scanned == 0) then
			empty:SetText("Candidates are unavailable until the guide scan has complete coverage.")
		elseif query ~= "" then
			empty:SetText(candidatesOnly and "No cleanup candidates match this search."
				or "No quests match this search.")
		else
			empty:SetText("No cleanup candidates. Show all quests to review matches and protections.")
		end
	end

	local selectedVisible
	for i, record in ipairs(ordered) do
		local row = rows[i]
		if not row then
			row = CreateFrame("Button", nil, list)
			row:SetSize(444, 23)
			row:SetPoint("TOPLEFT", 0, -(i - 1) * 23)
			row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			row.title = label(row, "GameFontHighlightSmall", 4, -5, 284)
			row.title:SetWordWrap(false)
			row.state = label(row, "GameFontNormalSmall", 291, -5, 153)
			row.state:SetWordWrap(false)
			row:SetScript("OnClick", function(self, mouseButton)
				local id = self.questID
				if not questInfoByID(id) then
					dirty = true
					return
				end
				selectedID = id
				renderDetails()
				if mouseButton == "LeftButton" and not InCombatLockdown()
					and type(QuestMapFrame_OpenToQuestDetails) == "function" then
					QuestMapFrame_OpenToQuestDetails(id)
					if QuestMapFrame and QuestMapFrame:IsVisible() then
						frame:Hide()
					end
				end
			end)
			rows[i] = row
		end
		row.questID = record.id
		row.title:SetText(record.title)
		row.state:SetText(record.candidate and "Orphan candidate"
			or (record.matches[1] and record.matches[1].label or record.reason or "Coverage incomplete"))
		row:Show()
		if record.id == selectedID then selectedVisible = true end
	end
	for i = #ordered + 1, #rows do rows[i]:Hide() end
	if #ordered > 0 then clickHint:Show() else clickHint:Hide() end
	local height = math.max(listHeight, #ordered * 23)
	list:SetHeight(height)
	scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), height - listHeight))
	if not selectedVisible then selectedID = nil end
	renderDetails()
end

local function update()
	local viewer = _G.ZygorGuidesViewer
	if viewer ~= provider then
		provider, index, worker, failure = viewer, nil, nil, nil
		dirty = true
	end
	if not index and not worker and not failure then
		if not provider then
			status:SetText("Enable Zygor Guide Viewer to compare guides.")
		elseif not provider.initialized then
			status:SetText("Waiting for Zygor to finish loading.")
		elseif type(provider.registeredguides) ~= "table" or #provider.registeredguides == 0
			or type(provider.Quest_Cache) ~= "table" or type(provider.Quest_Cache_Accept) ~= "table"
			or type(provider.GetGuideByTitle) ~= "function" then
			failure = "The installed Zygor guide data is unavailable."
		else
			worker = coroutine.create(addon.BuildIndex)
			scanPaused = false
			status:SetText("Scanning installed Zygor guides...")
		end
	end
	if worker and not InCombatLockdown() then
		if scanPaused then
			scanPaused = false
			status:SetText("Scanning installed Zygor guides...")
		end
		local started = debugprofilestop()
		repeat
			local ok, result = coroutine.resume(worker, provider)
			if not ok then
				failure = "Guide scan failed. Rescan after checking Zygor is up to date."
				geterrorhandler()(result)
				worker = nil
			elseif coroutine.status(worker) == "dead" then
				index, worker = result, nil
				dirty = true
			end
		until not worker or debugprofilestop() - started >= 2
	elseif worker and not scanPaused then
		scanPaused = true
		status:SetText("Guide scan paused during combat.")
	end
	if failure then status:SetText(failure) end
	if index and (provider.CurrentGuide ~= observedGuide or provider.CurrentStepNum ~= observedStep) then
		observedGuide, observedStep = provider.CurrentGuide, provider.CurrentStepNum
		dirty = true
	end
	if dirty then render() end
end

close:SetScript("OnClick", function() frame:Hide() end)
searchBox:HookScript("OnTextChanged", function()
	scroll:SetVerticalScroll(0)
	render()
end)
local function setCandidateFilter(enabled)
	candidatesOnly = enabled
	scroll:SetVerticalScroll(0)
	dirty = true
end
filter:SetScript("OnClick", function()
	setCandidateFilter(not candidatesOnly)
	render()
end)
rescan:SetScript("OnClick", function()
	index, worker, failure = nil, nil, nil
	dirty = true
	update()
end)
keep:SetScript("OnClick", function()
	if not records[selectedID] then return end
	ZygorQuestReviewDB[selectedID] = not ZygorQuestReviewDB[selectedID] or nil
	render()
end)
abandon:SetScript("OnClick", function()
	if InCombatLockdown() or not index or not selectedID or _G.ZygorGuidesViewer ~= provider
		or type(QuestMapQuestOptions_AbandonQuest) ~= "function" then return end

	local info = questInfoByID(selectedID)
	if info and classify(info, addon.GuideContext(index, provider)).candidate then
		QuestMapQuestOptions_AbandonQuest(selectedID)
	end
	dirty = true
end)

frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:SetScript("OnEvent", function() dirty = true end)
frame:SetScript("OnShow", function()
	dirty = true
	update()
end)
local elapsed = 0
frame:SetScript("OnUpdate", function(_, delta)
	elapsed = elapsed + delta
	if worker or elapsed >= .2 then
		elapsed = 0
		update()
	end
end)

SLASH_ZYGORQUESTREVIEW1 = "/zqr"
SlashCmdList.ZYGORQUESTREVIEW = function(message)
	local showCandidates = (message or ""):match("^%s*(.-)%s*$"):lower() == "candidates"
	if frame:IsShown() and not showCandidates then
		frame:Hide()
		return
	end
	if type(ZygorQuestReviewDB) ~= "table" then ZygorQuestReviewDB = {} end
	if showCandidates then setCandidateFilter(true) end
	if frame:IsShown() then
		update()
	else
		frame:Show()
	end
end
