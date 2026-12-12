local _, ns = ...
local Theme = ns.Theme

local ROW_HEIGHT = 22
local MAX_ROWS = 11

local function SmallButton(parent, text, width, action)
	return Theme.Button(parent, text, nil, nil, width, action, "quiet", ROW_HEIGHT)
end

function ns.CreatePicker(parent, x, y, width, onSelect, onOpen)
	local picker = SmallButton(parent, "", width, function(self)
		if self:IsOpen() then
			self:Close()
		else
			self:Open()
		end
	end)
	picker:SetPoint("TOPLEFT", x, y)
	Theme.ButtonIcon(picker, "down", "RIGHT")
	picker.entries, picker.rows = {}, {}
	picker.offset = 0

	-- Keep the rows and their click handlers private to Ember Tales.
	local panel = Theme.Surface(parent, "menu")
	panel:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -2)
	panel:SetFrameLevel(parent:GetFrameLevel() + 8)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true)
	panel:Hide()
	picker.panel = panel
	for index = 1, MAX_ROWS do
		local row = SmallButton(panel, "", width - 12, function(self)
			local entry = self.entry
			if entry and entry.value ~= nil and not entry.disabled then
				picker:Close()
				onSelect(entry.value)
			end
		end)
		row:SetPoint("TOPLEFT", 6, -6 - (index - 1) * ROW_HEIGHT)
		row.marker = Theme.ButtonIcon(row, "tick", "RIGHT")
		row.marker:Hide()
		-- A story linked to a real quest carries a small wax seal at the right.
		row.seal = row:CreateTexture(nil, "OVERLAY")
		row.seal:SetTexture(Theme.Media("quest-seal"))
		row.seal:SetSize(20, 20)
		row.seal:SetPoint("RIGHT", -26, 0)
		row.seal:Hide()
		row.heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		row.heading:SetPoint("LEFT", row, "LEFT", 8, 0)
		Theme.BindText(row.heading, Theme.Palette.ember)
		-- Section emblem: 4x4 atlas of 64px cells (Tools/Build-EmberTalesArt.py).
		row.emblem = panel:CreateTexture(nil, "OVERLAY")
		row.emblem:SetTexture(Theme.Media("library-emblems"))
		row.emblem:SetSize(18, 18)
		row.emblem:SetPoint("LEFT", row, "LEFT", 6, 0)
		row.emblem:Hide()
		picker.rows[index] = row
	end

	local function Scroll(step)
		picker.offset = math.max(0, math.min(#picker.entries - MAX_ROWS, picker.offset + step))
		picker:Draw()
	end
	panel:SetScript("OnMouseWheel", function(_, delta) Scroll(delta > 0 and -1 or 1) end)
	local back = SmallButton(panel, "Up", 68, function() Scroll(-MAX_ROWS) end)
	back:SetPoint("BOTTOMLEFT", 6, 6)
	local forward = SmallButton(panel, "Down", 68, function() Scroll(MAX_ROWS) end)
	forward:SetPoint("BOTTOMRIGHT", -6, 6)
	local range = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	range:SetPoint("BOTTOM", 0, 10)
	Theme.BindText(range, Theme.Palette.muted)

	function picker:Draw()
		local visibleRows = math.min(#self.entries, MAX_ROWS)
		for index, row in ipairs(self.rows) do
			local entry = index <= visibleRows and self.entries[self.offset + index] or nil
			row.entry = entry
			local isChoice = entry and entry.value ~= nil
			row:SetShown(isChoice == true)
			row.heading:SetShown(entry ~= nil and not isChoice)
			if not isChoice then row.seal:Hide() end
			local emblem = entry and not isChoice and entry.emblem
			row.emblem:SetShown(emblem ~= nil and emblem ~= false)
			if emblem then
				local column, line = emblem % 4, math.floor(emblem / 4)
				row.emblem:SetTexCoord((column * 64 + .5) / 256, (column * 64 + 63.5) / 256,
					(line * 64 + .5) / 256, (line * 64 + 63.5) / 256)
			end
			row.heading:SetPoint("LEFT", row, "LEFT", emblem and 28 or 8, 0)
			if isChoice then
				row:SetText(entry.label)
				row.seal:SetShown(entry.seal == true)
				local text = row:GetFontString()
				text:SetPoint("RIGHT", entry.seal and -48 or -25, 0)
				local selected = entry.value == self.selected
				row:SetEnabled(not selected and not entry.disabled)
				Theme.SetButtonSelected(row, selected)
				row.marker:SetShown(selected)
				if not entry.disabled or selected then
					row:GetFontString():SetTextColor(unpack(Theme.ControlInk(selected)))
				end
			elseif entry then
				row.heading:SetText(entry.label)
			end
		end
		local scrollable = #self.entries > MAX_ROWS
		back:SetShown(scrollable)
		forward:SetShown(scrollable)
		range:SetShown(scrollable)
		if scrollable then
			back:SetEnabled(self.offset > 0)
			forward:SetEnabled(self.offset + visibleRows < #self.entries)
			range:SetText(("%d–%d / %d"):format(self.offset + 1, self.offset + visibleRows, #self.entries))
		end
		panel:SetSize(width, 12 + visibleRows * ROW_HEIGHT + (scrollable and 28 or 0))
	end

	function picker:SetEntries(entries)
		self.entries = entries
		self.offset = 0
		if self:IsOpen() then
			self:Draw()
		end
	end

	function picker:SetSelection(value, label)
		self.selected = value
		self:SetText(label)
		if self:IsOpen() then
			self:Draw()
		end
	end

	function picker:IsOpen()
		return panel:IsShown()
	end

	function picker:Close()
		panel:Hide()
		Theme.SetButtonSelected(self, false)
	end

	function picker:Open()
		if onOpen then onOpen() end
		self:Draw()
		panel:Show()
		Theme.SetButtonSelected(self, true)
	end

	return picker
end
