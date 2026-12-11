local _, ns = ...
local Theme = ns.Theme

local WIDTH, HEIGHT = 524, 468
local VIEW_HEIGHT = 348
local RESET = "|r"

local ColorCode = Theme.ColorCode

local function Speech(line, kindIndex, text)
	local kind = line[kindIndex]
	local command = kind == "EMOTE" and "/emote" or "/say"
	return command .. (line.darnassian and " [Darnassian] " or " ") .. (text or line[kindIndex + 1])
end

local function AppendLines(text, lines, nextLine, showAsides, performance, accent, muted)
	for index, line in ipairs(lines) do
		local marker = index == nextLine and accent .. "Next  " .. RESET or ""
		text[#text + 1] = ("%s%02d  %s"):format(marker, index, Speech(line, 1, performance:GetText(line)))
		if showAsides and line.aside then
			text[#text + 1] = muted .. "    Aside  " .. Speech(line.aside, 1) .. RESET
		end
		for _, reply in ipairs(line.replies or {}) do
			text[#text + 1] = muted .. "    " .. reply[1] .. "  " .. Speech(reply, 2) .. RESET
		end
		if line.question then
			local label = performance.away and "Ask the group" or "Ask the camp"
			text[#text + 1] = muted .. "    " .. label .. "  /say " .. line.question .. RESET
		end
		text[#text + 1] = ""
	end
end

function ns.FormatDuration(seconds)
	seconds = math.floor(seconds + 0.5)
	return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

function ns.BuildScriptPreview(performance, showAsides)
	local story = performance.story
	local position = performance.position
	local mainLength = #performance.lines
	local ending = performance.endings
	local text = {}
	local accent = ColorCode(Theme.Palette.ember)
	local muted = ColorCode(Theme.Palette.muted)
	if story.perspectives then
		text[#text + 1] = accent .. "How he knows" .. RESET
		text[#text + 1] = story.perspectives[performance.voice]
		text[#text + 1] = ""
	end
	text[#text + 1] = accent .. "Main story" .. RESET
	text[#text + 1] = ""
	AppendLines(text, performance.lines, position, showAsides, performance, accent, muted)
	text[#text + 1] = accent .. "Round off" .. RESET
	text[#text + 1] = ""
	AppendLines(text, ending.short, performance.ending == "short" and position - mainLength, showAsides, performance, accent, muted)
	text[#text + 1] = accent .. "Tell more" .. RESET
	text[#text + 1] = ""
	AppendLines(text, ending.extended, performance.ending == "extended" and position - mainLength, showAsides, performance, accent, muted)
	if #story.sources > 0 then
		text[#text + 1] = accent .. "Sources" .. RESET
		for _, source in ipairs(story.sources) do
			text[#text + 1] = source
		end
	end

	local mainPause = performance:ReadingTime(performance.lines)
	local shortPause = mainPause + performance:ReadingTime(ending.short, #ending.short - 1)
	local extendedPause = mainPause + performance:ReadingTime(ending.extended, #ending.extended - 1)
	return table.concat(text, "\n"),
		("Reading pauses  ·  Round off %s  ·  Tell more %s"):format(
			ns.FormatDuration(shortPause), ns.FormatDuration(extendedPause))
end

local function Button(parent, label, action)
	return Theme.Button(parent, label, nil, nil, 85, action)
end

function ns.CreateScriptPreview(parent)
	local panel = Theme.Surface(parent, "menu")
	panel:SetPoint("TOPLEFT", 8, -43)
	panel:SetSize(WIDTH, HEIGHT)
	panel:SetFrameLevel(parent:GetFrameLevel() + 12)
	panel:EnableMouse(true)
	panel:Hide()

	local title = Theme.Text(panel, "GameFontNormalLarge", 16, -13, 399, Theme.Palette.ember)
	title:SetMaxLines(1)
	local summary = Theme.Text(panel, "GameFontHighlightSmall", 16, -37, 470, Theme.Palette.muted)
	Theme.Rule(panel, 15, -55, WIDTH - 30)
	local close = Button(panel, "Back", function() panel:Hide() end)
	close:SetPoint("TOPRIGHT", -11, -9)

	local readingWell = Theme.Surface(panel, "inset")
	readingWell:SetPoint("TOPLEFT", 12, -62)
	readingWell:SetSize(WIDTH - 24, VIEW_HEIGHT + 16)
	local scroll = CreateFrame("ScrollFrame", nil, readingWell)
	scroll:SetPoint("TOPLEFT", 10, -8)
	scroll:SetSize(WIDTH - 44, VIEW_HEIGHT)
	scroll:EnableMouseWheel(true)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(WIDTH - 44, 1)
	scroll:SetScrollChild(content)
	local script = Theme.Text(content, "GameFontHighlight", 0, 0, WIDTH - 46)
	script:SetSpacing(4)

	local offset, maximum = 0, 0
	local pageUp, pageDown
	local function ScrollTo(position)
		offset = math.max(0, math.min(maximum, position))
		scroll:SetVerticalScroll(offset)
		pageUp:SetEnabled(offset > 0)
		pageDown:SetEnabled(offset < maximum)
	end
	pageUp = Button(panel, "Page up", function() ScrollTo(offset - VIEW_HEIGHT + 35) end)
	pageUp:SetPoint("BOTTOMLEFT", 15, 12)
	pageDown = Button(panel, "Page down", function() ScrollTo(offset + VIEW_HEIGHT - 35) end)
	pageDown:SetPoint("BOTTOMRIGHT", -15, 12)
	scroll:SetScript("OnMouseWheel", function(_, delta) ScrollTo(offset - delta * 52) end)

	function panel:OpenScript(performance, showAsides, keepScroll)
		local fullText, estimate = ns.BuildScriptPreview(performance, showAsides)
		title:SetText(performance.story.title)
		summary:SetText(estimate)
		script:SetText(fullText)
		self:Show()
		local height = math.max(VIEW_HEIGHT, math.ceil(script:GetStringHeight()) + 4)
		content:SetHeight(height)
		maximum = height - VIEW_HEIGHT
		ScrollTo(keepScroll and offset or 0)
	end

	return panel
end
