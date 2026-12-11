local _, ns = ...
local Theme, Custom = ns.Theme, ns.CustomStories

local tabs = { { "Story", "main" }, { "Round off", "short" }, { "Tell more", "extended" }, { "Share", "shared" } }

function ns.CreateStoryBuilder(parent, save, onClose)
	local panel = Theme.Surface(parent, "menu")
	panel:SetSize(524, 468)
	panel:SetFrameLevel(parent:GetFrameLevel() + 13)
	panel:EnableMouse(true)
	panel:Hide()

	local fields, active, current, editing, known
	local tabButtons = {}
	local heading = Theme.Text(panel, "GameFontNormalLarge", 16, -13, 310, Theme.Palette.ember)
	heading:SetText("Story Builder")
	Theme.Button(panel, "Back", 420, -9, 88, function() panel:Hide() end, "quiet")
	local titleLabel = Theme.Text(panel, "GameFontHighlightSmall", 16, -48, 60)
	titleLabel:SetText("Title")
	local title = Theme.EditBox(panel, 70, -41, 438, 24, Custom.titleLimit + 1)
	title:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	local help = Theme.Text(panel, "GameFontHighlightSmall", 16, -108, 492, Theme.Palette.muted)
	local status = Theme.Text(panel, "GameFontHighlightSmall", 16, -418, 492, Theme.Palette.ember)
	local field = Theme.Surface(panel, "inset")
	field:SetPoint("TOPLEFT", 16, -132)
	field:SetSize(492, 237)
	local scroll = CreateFrame("ScrollFrame", nil, field)
	scroll:SetPoint("TOPLEFT", 7, -5)
	scroll:SetSize(478, 227)
	scroll:SetClipsChildren(true)
	scroll:EnableMouseWheel(true)
	local editor = CreateFrame("EditBox", nil, scroll)
	editor:SetSize(478, 1)
	editor:SetMultiLine(true)
	editor:SetAutoFocus(false)
	editor:SetMaxBytes(Custom.limit + 1)
	editor:SetFontObject(ChatFontNormal)
	Theme.BindText(editor, Theme.Palette.ink)
	scroll:SetScrollChild(editor)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 35)))
	end)
	editor:SetScript("OnCursorChanged", function(_, _, y, _, height)
		local top = scroll:GetVerticalScroll()
		local caret = -y
		if caret < top then
			scroll:SetVerticalScroll(caret)
		elseif caret + height > top + 227 then
			scroll:SetVerticalScroll(caret + height - 227)
		end
	end)
	editor:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	field:EnableMouse(true)
	field:SetScript("OnMouseDown", function() editor:SetFocus() end)

	local newButton, knownButton, shareButton, saveButton, importButton, copyButton
	local function Read()
		if active then fields[active] = editor:GetText() end
		fields.title = title:GetText()
	end

	local function ShowTab(key)
		active = key
		editor:ClearFocus()
		editor:SetText(fields[key] or "")
		editor:SetCursorPosition(0)
		scroll:SetVerticalScroll(0)
		local sharing = key == "shared"
		help:SetText(sharing and "Paste shared text here, or select exported text and press Ctrl+C."
			or "One line per turn. Start a line with /emote for an action.")
		for _, spec in ipairs(tabs) do Theme.SetButtonSelected(tabButtons[spec[2]], spec[2] == key) end
		knownButton:SetText(known and "Known: Yes" or "Known: No")
		Theme.SetButtonSelected(knownButton, known)
		newButton:SetShown(not sharing)
		knownButton:SetShown(not sharing)
		shareButton:SetShown(not sharing)
		saveButton:SetShown(not sharing)
		importButton:SetShown(sharing)
		copyButton:SetShown(sharing)
	end

	local savedPicker = ns.CreatePicker(panel, 232, -9, 180, function(story)
		fields, editing, known = Custom.Fields(story), story, story.customKnown
		title:SetText(fields.title)
		status:SetText("")
		ShowTab("main")
	end)
	savedPicker:SetText("Edit saved story")

	for index, spec in ipairs(tabs) do
		local key = spec[2]
		tabButtons[key] = Theme.Button(panel, spec[1], 16 + (index - 1) * 124, -74, 118, function()
			Read()
			status:SetText("")
			ShowTab(key)
		end)
	end

	local function Share(packet)
		fields.shared = packet
		ShowTab("shared")
		editor:SetFocus()
		editor:HighlightText()
		status:SetText("Ready to copy.")
	end

	newButton = Theme.Button(panel, "New draft", 16, -383, 104, function()
		fields, editing, known = {}, nil, true
		title:SetText("")
		ShowTab("main")
		status:SetText("")
	end, "quiet")
	knownButton = Theme.Button(panel, "Known: Yes", 124, -383, 108, function()
		known = not known
		knownButton:SetText(known and "Known: Yes" or "Known: No")
		Theme.SetButtonSelected(knownButton, known)
	end, "quiet")
	Theme.Tooltip(knownButton, function() return "Confirm your character knows this story so it can be told in Immersive." end)
	shareButton = Theme.Button(panel, "Share draft", 260, -383, 112, function()
		Read()
		local draft, problem = Custom.Compile(fields)
		if draft then Share(draft.packet) else status:SetText(problem) end
	end)
	saveButton = Theme.Button(panel, "Save story", 384, -383, 124, function()
		Read()
		local draft, problem = Custom.Compile(fields)
		if not draft then status:SetText(problem); return end
		save(editing, draft, known)
	end, "primary")
	importButton = Theme.Button(panel, "Load pasted story", 16, -383, 154, function()
		local imported, problem = Custom.Decode(editor:GetText())
		if not imported then status:SetText(problem); return end
		fields, editing, known = imported, nil, false
		title:SetText(fields.title)
		ShowTab("main")
		status:SetText("Review the story, then save it. Set Known to Yes if your character knows it.")
	end, "primary")
	copyButton = Theme.Button(panel, "Export current story", 342, -383, 166, function()
		Read()
		local draft, problem = Custom.Compile(Custom.Fields(current.story, current.lines, current.endings))
		if draft then Share(draft.packet) else status:SetText(problem) end
	end)

	function panel:Open(performance, stories)
		local entries = {}
		for _, story in ipairs(stories) do
			if story.custom then entries[#entries + 1] = { label = story.title, value = story } end
		end
		savedPicker:SetEntries(entries)
		savedPicker:SetEnabled(#entries > 0)
		if fields and current and current.story == performance.story then
			current = performance
			self:Show()
			ShowTab(active)
			return
		end
		current = performance
		editing = current.story.custom and current.story or nil
		fields = editing and Custom.Fields(editing) or {}
		known = not editing or editing.customKnown
		title:SetText(fields.title or "")
		status:SetText("")
		self:Show()
		ShowTab("main")
	end

	panel:SetScript("OnHide", function()
		if fields then Read() end
		savedPicker:Close()
		title:ClearFocus()
		editor:ClearFocus()
		onClose()
	end)
	return panel
end
