local _, ns = ...
local Performance = ns.Performance
local Knowledge = ns.Knowledge
local Karaoke = ns.Karaoke
local StoryOffer = ns.StoryOffer
local Custom = ns.CustomStories
local Repertoire = ns.Repertoire
local Nightfall = ns.Nightfall
local Theme = ns.Theme
local Palette = Theme.Palette
local Text, Button = Theme.Text, Theme.Button
local SetButtonSelected = Theme.SetButtonSelected
local stories = { unpack(ns.stories) }
local voices = ns.voices
local performance, db, window
local Advance
local rehearsalRuns, liveRuns = {}, {}
local DARNASSIAN_LANGUAGE_ID = 2
local COMMON_LANGUAGE_ID = 7
local FULL_HEIGHT = 521
local LIBRARY_HEIGHT = 124
local LayoutStage
local NEXT_SPEECH = { script = "darnassian", darnassian = "default", default = "script" }
local NEXT_SPEECH_LABEL = { script = "Script", darnassian = "Darnassian", default = "Default" }
local PACES = {
	{ label = "Natural", rate = 1 },
	{ label = "Brisk", rate = 0.75 },
	{ label = "Leisurely", rate = 1.30 }
}
local farewells = {
	"I should be on my way. Thank you for making room by the fire.",
	"Ishnu-alah, friends. If we meet at another fire, I'd like to hear one of your stories.",
	"I'll leave the warm stone to someone with colder feet. Good night, friends.",
	"Keep a little wood back for the next traveller. Someone did that for me once. Safe roads.",
	"I'd best be off while I can still see the trail. Thank you for the company."
}

local awayFarewells = {
	"I should be on my way. Thank you for keeping me company.",
	"Ishnu-alah, friends. Next time our paths cross, I'd like to hear one of your stories.",
	"Wherever you're headed, I hope someone is glad to see you when you get there.",
	"I'll save the rest for the next time we're kept waiting. Safe travels.",
	"This is where I leave you. I hope the rest of your journey goes gently."
}

local function StorySection(story)
	if story.custom then
		return "Player stories"
	elseif story.warcraft then
		return "Warcraft I–III"
	elseif story.dungeon then
		return "Dungeon memories"
	elseif story.familiar then
		return "Famous figures"
	elseif story.campfire then
		return "Campfire moments"
	elseif story.personal then
		return "Personal memories"
	elseif story.adventure then
		return "Road adventures"
	elseif story.fable then
		return "Fireside fables"
	end
	return "Lore and legends"
end

-- Cell in Media/library-emblems.tga for each Library section (art brief order).
local SECTION_EMBLEMS = {
	["Lore and legends"] = 0, ["Warcraft I–III"] = 1, ["Dungeon memories"] = 2,
	["Famous figures"] = 3, ["Campfire moments"] = 4, ["Personal memories"] = 5,
	["Road adventures"] = 6, ["Fireside fables"] = 7, ["Player stories"] = 8
}

local storySearchText = {}
local function IndexStory(story)
	local gameTag = story.warcraft and (" wc%d"):format(story.warcraft) or ""
	storySearchText[story.id] = (story.title .. " " .. story.note .. " " .. StorySection(story) .. gameTag):lower()
end
for _, story in ipairs(stories) do IndexStory(story) end

local function StoryLock(story, voice)
	if not db.immersive then
		return
	end
	local suggested, evidence = Knowledge.Suggest(story)
	if not evidence then
		if story.custom then return "Confirm this story in Story Builder to tell it in Immersive." end
		return "Find stories linked to this character in the Library."
	end
	if (not story.dungeon and voice == "memory" and suggested ~= "memory")
		or (suggested == "book" and voice ~= "book")
		or (story.dungeon and voice ~= "hearsay" and voice ~= "inference"
			and not Knowledge.PerspectiveEvidence(story, voice)) then
		return "Choose the suggested point of view in the Library."
	end
end

-- The next story on the same road, once this one has been told to its end.
local function ChainStory(results)
	local nextStory = performance.story.nextStory
	if not nextStory or window.storyLock or performance:GetLine() or performance:CanChooseEnding() then
		return false
	end
	for _, story in ipairs(results) do
		if story == nextStory then return nextStory end
	end
	return false
end

local function UpdatePickButton()
	local results = window.storyResults
	window.chainStory = ChainStory(results)
	window.contextStory = window.chainStory or Knowledge.ContextStory(results, performance.story) or false
	local nightFable = not window.contextStory and Nightfall.Active(db) and Nightfall.HasFable(results)
	window.pickStory:SetText(window.chainStory and "Next on the road"
		or window.contextStory and "Suggested story" or (nightFable and "Night fable" or "Pick for me"))
	if window.contextStory then
		window.pickStory:SetEnabled(true)
		return
	end
	window.pickStory:SetEnabled(#results > 1 or (#results == 1 and results[1] ~= performance.story))
end

local function StoryEntries(results)
	local entries = {}
	local currentSection
	for _, story in ipairs(results) do
		local section = StorySection(story)
		if section ~= currentSection then
			entries[#entries + 1] = { label = section, emblem = SECTION_EMBLEMS[section] }
			currentSection = section
		end
		entries[#entries + 1] = { label = story.title, value = story, seal = ns.HasQuestSeal(story) }
	end
	if #entries == 0 then
		entries[1] = { label = "No matching stories" }
	end
	return entries
end

local function UpdateStoryResults()
	local results = {}
	local query = window.search:GetText():lower()
	for _, story in ipairs(stories) do
		local matches = not window.favouritesOnly or db.favourites[story.id] == true
		if matches and (window.knownOnly or db.immersive) then
			local _, reason = Knowledge.Suggest(story)
			matches = reason ~= nil
		end
		if matches then
			for term in query:gmatch("%S+") do
				if not storySearchText[story.id]:find(term, 1, true) then
					matches = false
					break
				end
			end
		end
		if matches then
			results[#results + 1] = story
		end
	end
	window.storyResults = results
	window.favouritesFilter:SetText(window.favouritesOnly and "Favourites only" or "All stories")
	SetButtonSelected(window.favouritesFilter, window.favouritesOnly)
	window.knownFilter:SetText(db.immersive and "Immersive" or (window.knownOnly and "Known only: On" or "Known only: Off"))
	window.knownFilter:SetEnabled(not db.immersive)
	SetButtonSelected(window.knownFilter, db.immersive == true or window.knownOnly)
	window.storyPicker:Close()
	window.storyPicker:SetEntries(StoryEntries(results))
	UpdatePickButton()
end

local function CanSpeakDarnassian()
	return C_ChatInfo and C_ChatInfo.CanPlayerSpeakLanguage
		and C_ChatInfo.CanPlayerSpeakLanguage(DARNASSIAN_LANGUAGE_ID)
end

local function SetChatLanguage(option, editBox)
	local defaultBox = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox
	local chatBox = editBox or defaultBox
	if not chatBox or not chatBox.SetGameLanguage then
		print("Ember Tales: The chat language selector is unavailable.")
		return
	end
	if option == "" or option == "status" then
		print("Ember Tales: Chat language is " .. (chatBox.language or GetDefaultLanguage()) .. ".")
		return
	end

	local language, languageID
	if option == "default" then
		language, languageID = GetDefaultLanguage()
	elseif option == "darnassian" or option == "common" then
		local requestedID = option == "darnassian" and DARNASSIAN_LANGUAGE_ID or COMMON_LANGUAGE_ID
		for index = 1, GetNumLanguages() do
			local name, id = GetLanguageByIndex(index)
			if id == requestedID then
				language, languageID = name, id
				break
			end
		end
	else
		print("Ember Tales: Use /tale language darnassian, common, default, or status.")
		return
	end
	if not language or not languageID then
		print("Ember Tales: This character can't speak " .. option .. ".")
		return
	end

	chatBox:SetGameLanguage(language, languageID)
	-- Match Blizzard's main chat menu as well when using a different chat tab.
	if defaultBox and defaultBox ~= chatBox and defaultBox.SetGameLanguage then
		defaultBox:SetGameLanguage(language, languageID)
	end
	print("Ember Tales: Chat language set to " .. language .. ".")
end

local function FormatLine(kind, text, darnassian)
	local command = kind == "EMOTE" and "/emote " or "/say "
	return command .. (darnassian and "[Darnassian] " or "") .. text
end

local function UsesDarnassian(kind, scripted)
	if kind ~= "SAY" then
		return false
	end
	if window.nextSpeech == "script" then
		return scripted
	end
	return window.nextSpeech == "darnassian"
end

local function RememberLine(prefix, kind, text, darnassian)
	prefix = prefix .. FormatLine(kind, "", darnassian)
	window.last:SetText(prefix .. text)
	window.caption = kind == "SAY" and Karaoke.New(prefix, text, Performance.Delay(kind, text),
		GetTime(), performance.pace, performance.pausedFor ~= nil) or false
end

local function Deliver(kind, text, darnassian)
	if window.rehearsing then
		RememberLine("Rehearsed  ", kind, text, darnassian)
		return true
	end
	local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
	if not send then
		window.feedback:SetText("Chat is unavailable on this client.")
		return false
	end
	-- On characters without Darnassian, tell the line in their default language.
	local languageID = darnassian and CanSpeakDarnassian() and DARNASSIAN_LANGUAGE_ID or nil
	send(text, kind, languageID)
	RememberLine("To nearby chat  ", kind, text, languageID ~= nil)
	return true
end

local function DeliverStory(kind, text, darnassian)
	if StoryLock(performance.story, performance.voice) then
		return false
	end
	return Deliver(kind, text, darnassian)
end

local function DeliverNext(kind, text, scripted)
	return DeliverStory(kind, text, UsesDarnassian(kind, scripted))
end

local function UpdateKaraoke(now)
	local caption = window.caption
	if not caption then return false end
	local index = Karaoke.WordAt(caption, now, performance.pace, performance.pausedFor ~= nil)
	local active = db.karaoke and not window.storyLock and index or false
	local accent = Theme.Variant
	if active ~= caption.active or accent ~= caption.theme then
		caption.active, caption.theme = active, accent
		window.last:SetText(Karaoke.Format(caption, active,
			Theme.ColorCode(Palette.ember), Theme.ColorCode(Palette.muted)))
	end
	return active ~= false
end

local function SetSuggestion(text, darnassian, author, question)
	window.suggestedText = text or false
	window.suggestedDarnassian = not not darnassian
	window.suggestion:SetShown(text ~= nil)
	window.suggestionPreview:SetText(text and (author .. " asked: " .. question) or "")
	if text then
		window.suggestion.answer = FormatLine("SAY", text, darnassian)
	end
	LayoutStage()
end

local function RefreshChatHints()
	local hints = db.chatHints == true and not window.storyLock
	local voting = window.offer and window.offer.asked
	local listening = window:IsShown() and not window.rehearsing and (hints or voting) or false
	if not hints and window.suggestedText then SetSuggestion(nil) end
	if listening == window.listeningForChat then
		return
	end
	window.listeningForChat = listening
	if listening then
		window:RegisterEvent("CHAT_MSG_SAY")
	else
		window:UnregisterEvent("CHAT_MSG_SAY")
		SetSuggestion(nil)
	end
end

local function PaintOffer()
	local offer = window.offer
	window.offerPanel:SetShown(not not offer)
	if not offer then return end
	local counts = { 0, 0, 0 }
	for _, index in pairs(offer.votes) do counts[index] = counts[index] + 1 end
	local highest = math.max(unpack(counts))
	local leaders = 0
	for _, count in ipairs(counts) do
		if count == highest then leaders = leaders + 1 end
	end
	for index, button in ipairs(window.offerChoices) do
		local choice = offer.choices[index]
		button:SetShown(choice ~= nil)
		if choice then
			local count = offer.asked and not window.rehearsing and ("  (%d)"):format(counts[index]) or ""
			button:SetText(("%d. %s%s"):format(index, choice.story.title, count))
			button:SetEnabled(not StoryLock(choice.story, choice.voice))
			SetButtonSelected(button, leaders == 1 and counts[index] == highest)
		end
	end
	window.askOffer:SetText(window.rehearsing and "Rehearse offer" or (offer.asked and "Waiting for an answer" or "Ask nearby"))
	window.askOffer:SetEnabled(not offer.asked and #offer.choices > 0)
	window.offerPrompt:SetText(#offer.choices == 0 and "No stories available in this mode." or "What story would you like to hear?")
	window.offerPanel:SetHeight(65 + #offer.choices * 26)
end

local function CloseOffer()
	if not window.offer then return end
	-- Only an offer asked in Live chat can collect votes worth keeping.
	if window.offer.live then
		Repertoire.RecordOffer(db.votes, window.offer.choices, window.offer.votes)
	end
	window.offer = false
	PaintOffer()
	RefreshChatHints()
	LayoutStage()
end

local function OnNearbySpeech(_, _, message, author, ...)
	local languageID = select(8, ...)
	local ownName, ownLast = UnitName("player")
	if issecretvalue and (issecretvalue(message) or issecretvalue(author) or issecretvalue(ownName)
		or issecretvalue(ownLast) or issecretvalue(languageID)) then
		return
	end
	if type(message) ~= "string" or type(author) ~= "string" or type(ownName) ~= "string" then
		return
	end
	local speaker = author:match("^[^-]+") or author
	if speaker == ownName or (type(ownLast) == "string" and speaker == ownName .. " " .. ownLast) then return end
	if type(languageID) == "number" and languageID > 0 and C_ChatInfo and C_ChatInfo.CanPlayerSpeakLanguage
		and not C_ChatInfo.CanPlayerSpeakLanguage(languageID) then
		return
	end
	local offer = window.offer
	if offer and offer.asked and not window.rehearsing then
		local index = StoryOffer.Match(offer.choices, message)
		if index then
			local guid = select(10, ...)
			local key = type(guid) == "string" and (not issecretvalue or not issecretvalue(guid)) and guid ~= "" and guid or author
			offer.votes[key] = index
			PaintOffer()
			return
		end
	end
	if db.chatHints ~= true or window.storyLock then return end
	local text, darnassian = ns.SuggestChatReply(performance.voice, performance:GetReplies(), performance.usedReplies,
		message, performance.away)
	if text then
		SetSuggestion(text, darnassian, speaker:gsub("|", ""), message)
	end
end

local function UpdateClock()
	local line = performance:GetLine()
	local now = GetTime()
	local captionActive = UpdateKaraoke(now)
	local exactRemaining = performance:Remaining(now)
	local remaining = math.ceil(exactRemaining)
	local waiting = not window.storyLock and exactRemaining > 0 and performance.waitDuration > 0
	window.reading:SetShown(waiting)
	if waiting then
		window.reading:SetValue(exactRemaining / performance.waitDuration)
	end
	local ready = line ~= nil and not window.storyLock and not performance.pausedFor and remaining == 0
	local status
	if window.storyLock then
		status = "Locked in Immersive"
	elseif performance.pausedFor then
		status = remaining > 0 and "Paused  ·  %ds held" or "Paused"
	elseif remaining > 0 then
		status = "Reading  ·  %ds"
	elseif line then
		status = window.rehearsing and "Ready to rehearse" or "Ready to send"
	elseif performance:CanChooseEnding() then
		status = "Waiting for your choice"
	else
		status = "Story complete"
	end
	if window.clockStatus ~= status or window.clockSeconds ~= remaining then
		window.clockStatus, window.clockSeconds = status, remaining
		window.clock:SetText(status:format(remaining))
		window.clock:SetTextColor(unpack(ready and Palette.ember or Palette.muted))
		window.reading:SetStatusBarColor(unpack(performance.pausedFor and Palette.muted or Palette.ember))
	end
	if window.clockReady ~= ready then
		window.clockReady = ready
		window.next:SetEnabled(ready)

	end
	return remaining, captionActive
end

local function StopClock()
	if window.clockRunning then
		window:SetScript("OnUpdate", nil)
		window.clockRunning = false
	end
end

local function TickClock(_, delta)
	window.clockElapsed = window.clockElapsed + delta
	if window.clockElapsed < 0.15 then
		return
	end
	window.clockElapsed = 0
	local remaining, captionActive = UpdateClock()
	if window.rehearsing and window.autoPlaying and window.clockReady then
		if not window.scriptView:IsShown() and not window.builder:IsShown() and not window.draft:HasFocus() and not window.search:HasFocus()
			and not window.storyPicker:IsOpen() and not window.voicePicker:IsOpen()
			and not window.more:IsShown() then
			Advance()
		end
	elseif remaining == 0 and not captionActive then
		StopClock()
	end
end

local function SyncClock()
	local remaining, captionActive = UpdateClock()
	if window:IsShown() and not performance.pausedFor and (remaining > 0 or window.autoPlaying or captionActive) then
		if not window.clockRunning then
			window.clockRunning, window.clockElapsed = true, 0
			window:SetScript("OnUpdate", TickClock)
		end
	else
		StopClock()
	end
end

local function Refresh()
	local story = performance.story
	window.storyLock = StoryLock(story, performance.voice) or false
	local allowed = not window.storyLock
	if not allowed then
		window.autoPlaying = false
		window.scriptView:Hide()
	end
	window.readScript:SetEnabled(allowed)
	local line = allowed and performance:GetLine()
	local voiceLabel
	local choosingEnding = allowed and not line and performance:CanChooseEnding()
	local replies = allowed and performance:GetReplies()
	local aside = allowed and db.showAsides ~= false and performance:GetAside()
	local question = allowed and performance:GetQuestion()
	window.setting:SetText(performance.away and "Away from the fire" or "By the fire")
	window.farewell:SetText(performance.away and "Say goodbye" or "Leave the fire")
	window.note:SetText(story.note)
	local suggestedVoice, reason = Knowledge.Suggest(story)
	local source = Knowledge.PerspectiveEvidence(story, performance.voice) or reason
	window.experience:SetText(source or (ns.StoryKnowledge[story.id] and "No matching character history yet" or ""))
	for _, item in ipairs(voices) do
		if item.id == performance.voice then
			voiceLabel = item.label
		end
		if item.id == suggestedVoice then
			local entry = window.voiceEntries[2]
			entry.label = "Suggested: " .. item.label
			entry.disabled = db.immersive and not reason
		end
	end
	for index = 3, #window.voiceEntries do
		local entry = window.voiceEntries[index]
		entry.disabled = StoryLock(story, entry.value) ~= nil
	end
	window.pointOfView:SetText(voiceLabel .. (db.immersive and " · Immersive" or ""))
	if window.voicePicker:IsOpen() then
		window.voicePicker:Draw()
	end
	local told = Repertoire.Label(db.told, story.id)
	local voted = Repertoire.VoteLabel(db.votes, story.id)
	local history = told and voted and (told .. "  ·  " .. voted) or told or voted
	window.estimate:SetText("First stop  ·  " .. ns.FormatDuration(performance:ReadingTime(performance.lines))
		.. (history and "\n" .. history or ""))
	window.favourite:SetText(db.favourites[story.id] and "Remove favourite" or "Save favourite")
	SetButtonSelected(window.favourite, db.favourites[story.id] == true)
	UpdatePickButton()
	window.pace:SetText("Pace: " .. PACES[db.pace].label)
	if not allowed then
		window.position:SetText("Character knowledge required")
		window.preview:SetText(window.storyLock)
	elseif choosingEnding then
		window.position:SetText("A good place to stop")
		window.preview:SetText(performance.away and "Round off here, or tell the rest if you have time."
			or "Round off here, or tell the rest if the camp wants to hear it.")
	elseif line then
		local position = performance.position
		local count = #performance.lines
		if position <= count then
			window.position:SetText(("Next line  ·  %d / %d"):format(position, count))
		else
			local title = performance.ending == "short" and "Closing line" or "Extra chapter"
			window.position:SetText(("%s  ·  %d / %d"):format(title, position - count, #performance.endings[performance.ending]))
		end
		local darnassian = UsesDarnassian(line[1], line.darnassian)
		local kind = line[1] == "EMOTE" and "Emote" or "Say"
		if darnassian and (window.rehearsing or CanSpeakDarnassian()) then
			kind = kind .. " · Darnassian"
		end
		window.lineKind:SetText(kind)
		window.preview:SetText(performance:GetText(line))
	else
		window.position:SetText("Last line reached")
		window.preview:SetText("You have reached the end of this story."
			.. (window.chainStory and ("\nNext on the road: " .. window.chainStory.title) or ""))
	end
	window.lineKind:SetShown(not not line)
	window.next:SetShown(not not line)
	window.pause:SetShown(not not line or choosingEnding)
	window.roundOff:SetShown(choosingEnding)
	window.tellMore:SetShown(choosingEnding)
	window.pause:SetText(performance.pausedFor and "Resume" or "Pause")
	window.pause:ClearAllPoints()
	window.pause:SetPoint("TOPLEFT", choosingEnding and 244 or 154, -219)
	window.asideToggle:SetText(db.showAsides == false and "Personal asides: Off" or "Personal asides: On")
	SetButtonSelected(window.asideToggle, db.showAsides ~= false)
	window.chatHints:SetShown(not window.rehearsing)
	window.chatHints:SetText(db.chatHints == true and "Chat hints: On" or "Chat hints: Off")
	SetButtonSelected(window.chatHints, db.chatHints == true)
	local continuing = (db.positions[window.bookmark] or 1) > 1
	window.next:SetText(window.rehearsing and "Rehearse next" or "Send next")
	window.mode:SetText(window.rehearsing and (continuing and "Rehearsal · Resume live" or "Mode: Rehearsal") or "Mode: Live chat")
	window.modeLabel:SetTextColor(unpack(window.rehearsing and Theme.ControlInk(false) or Palette.live))
	SetButtonSelected(window.mode, not window.rehearsing)
	SetButtonSelected(window.pause, performance.pausedFor ~= nil)
	window.auto:SetShown(window.rehearsing)
	window.auto:SetEnabled(allowed)
	window.auto:SetText(window.autoPlaying and "Auto rehearsal: On" or "Auto rehearsal: Off")
	SetButtonSelected(window.auto, window.autoPlaying == true)
	local canUseDarnassian = window.rehearsing or not not CanSpeakDarnassian()
	window.canUseDarnassian = canUseDarnassian
	window.replyKind:SetText(window.draftKind == "EMOTE" and "Emote"
		or window.draftDarnassian and canUseDarnassian and "Darnassian" or "Say")
	window.sendReply:SetText(window.rehearsing and "Rehearse reply" or "Send reply")
	local nextIsSpeech = line and line[1] == "SAY"
	window.nextSpeechButton:SetShown(not not nextIsSpeech)
	window.nextSpeechButton:SetEnabled(canUseDarnassian)
	window.nextSpeechButton:SetText("Next speech: " .. NEXT_SPEECH_LABEL[window.nextSpeech])
	for index, button in ipairs(window.replies) do
		local reply = replies and replies[index]
		button:SetShown(not not reply)
		button:SetEnabled(not not reply and not performance.usedReplies[index])
		if reply then
			button:SetText(reply[1])
		end
	end
	window.aside:SetShown(not not aside)
	window.aside:SetEnabled(not performance.usedAside)
	window.ask:SetShown(not not question)
	window.ask:SetText(performance.away and "Ask the group" or "Ask the camp")
	window.ask:SetEnabled(not performance.usedQuestion)
	RefreshChatHints()
	LayoutStage()
	SyncClock()
end

local function SelectStory(story, voice, restart)
	CloseOffer()
	window.builder:Hide()
	window.scriptView:Hide()
	voice = voice or db.voices[story.id] or Knowledge.Suggest(story)
	if voice ~= story.voice and not story.variants[voice] then
		voice = story.voice
	end
	-- The original voice uses the key saved by earlier versions.
	local key = voice == story.voice and story.id or story.id .. ":" .. voice
	db.story = story.id
	db.voices[story.id] = voice
	window.autoPlaying = false
	window.nextSpeech = "script"
	local runs = window.rehearsing and rehearsalRuns or liveRuns
	if restart then
		runs[key] = nil
		if not window.rehearsing then
			db.positions[key] = nil
			db.endings[key] = nil
		end
	end
	local previous = performance
	local now = GetTime()
	performance = runs[key]
	if not performance then
		local position = not window.rehearsing and db.positions[key]
		local ending = not window.rehearsing and db.endings[key]
		performance = Performance.New(story, position, voice, ending)
		runs[key] = performance
	end
	performance.away = db.awayFromFire == true
	performance.characterVoice = not db.neutralVoice and ns.CharacterVoice.Read() or nil
	performance:SetPace(PACES[db.pace].rate, now)
	window.bookmark = key
	if previous and previous ~= performance and not previous.pausedFor and previous:Remaining(now) > 0 then
		previous:TogglePause(now)
	end
	window.caption = false
	window.last:SetText("")
	window.feedback:SetText("")
	SetSuggestion(nil)
	window.storyPicker:SetSelection(story, story.title)
	window.voiceEntries = { { label = "Point of view" }, { label = "", value = "suggested" } }
	for _, item in ipairs(voices) do
		if item.id == story.voice or story.variants[item.id] then
			window.voiceEntries[#window.voiceEntries + 1] = { label = item.label, value = item.id }
		end
		if item.id == voice then
			window.voicePicker:SetSelection(voice, item.label)
			window.context:SetText(story.title)
			window.pointOfView:SetText(item.label)
		end
	end
	window.voicePicker:SetEntries(window.voiceEntries)
	Refresh()
end

local function SaveCustomStory(story, draft, known)
	local records = db.customStories
	local slot = story and story.customSlot
	if not slot then
		slot = #records + 1
		story = { id = "player_story_" .. slot, customSlot = slot }
		stories[#stories + 1] = story
	elseif records[slot].packet ~= draft.packet then
		liveRuns[story.id], rehearsalRuns[story.id] = nil, nil
		db.positions[story.id], db.endings[story.id] = nil, nil
		db.told[story.id] = nil
	end
	records[slot] = { packet = draft.packet, known = known }
	Custom.WriteStory(story, draft, known)
	IndexStory(story)
	SelectStory(story)
	UpdateStoryResults()
end

local function OpenBuilder()
	CloseOffer()
	window.scriptView:Hide()
	window.more:Hide()
	window.storyPicker:Close()
	window.voicePicker:Close()
	window.search:ClearFocus()
	window.draft:ClearFocus()
	window.autoPlaying = false
	window.builder:Open(performance, stories)
	window:SetHeight(FULL_HEIGHT + Theme.HeaderExtra())
end

Advance = function()
	if StoryLock(performance.story, performance.voice) then
		return
	end
	CloseOffer()
	window.feedback:SetText("")
	if performance:Next(GetTime(), DeliverNext) then
		window.nextSpeech = "script"
		SetSuggestion(nil)
		if not window.rehearsing then
			db.positions[window.bookmark] = performance.position
		end
		if not performance:GetLine() then
			window.autoPlaying = false
			-- A live telling counts once the audience has heard the chosen ending.
			if not window.rehearsing and not performance:CanChooseEnding() then
				Repertoire.Record(db.told, performance.story.id, time and time() or nil)
			end
		end
	end
	Refresh()
end

local function ChooseEnding(ending)
	if not StoryLock(performance.story, performance.voice)
		and performance:ChooseEnding(ending) and not window.rehearsing then
		db.endings[window.bookmark] = performance.ending
	end
	Refresh()
end

local function PickAnotherStory()
	if window.contextStory then
		local story = window.contextStory
		local voice = db.voices[story.id]
		if voice and StoryLock(story, voice) then voice = Knowledge.Suggest(story) end
		SelectStory(story, voice)
		return
	end
	local choices = {}
	for _, story in ipairs(window.storyResults) do
		if story ~= performance.story then
			choices[#choices + 1] = story
		end
	end
	-- In the evening, a fable if the list has one; then the least told.
	if Nightfall.Active(db) then
		choices = Nightfall.PreferFables(choices)
	end
	choices = Repertoire.LeastTold(choices, db.told)
	if #choices > 0 then
		SelectStory(choices[math.random(#choices)])
	end
end

local function OpenOffer()
	if window.offer then
		CloseOffer()
		return
	end
	window.builder:Hide()
	window.scriptView:Hide()
	window.more:Hide()
	window.storyPicker:Close()
	window.voicePicker:Close()
	window.autoPlaying = false
	local eligible, favourites, other, choices = {}, {}, {}, {}
	for _, story in ipairs(stories) do
		local voice = db.voices[story.id]
		if not voice or (voice ~= story.voice and not story.variants[voice]) or StoryLock(story, voice) then
			voice = Knowledge.Suggest(story)
		end
		if not StoryLock(story, voice) then
			local choice = { story = story, voice = voice }
			eligible[#eligible + 1] = story
			local group = db.favourites[story.id] == true and favourites or other
			group[#group + 1] = choice
		end
	end
	local context = Knowledge.ContextStory(eligible, performance.story)
	for _, group in ipairs({ favourites, other }) do
		for index, choice in ipairs(group) do
			if choice.story == context then
				choices[1] = table.remove(group, index)
				break
			end
		end
	end
	local function StoryOf(choice) return choice.story end
	-- In the evening, keep one slot for a fable (a favourite one if possible).
	if Nightfall.Active(db) and not (choices[1] and choices[1].story.fable) then
		for _, group in ipairs({ favourites, other }) do
			local fables = {}
			for _, choice in ipairs(group) do
				if choice.story.fable then fables[#fables + 1] = choice end
			end
			local fable = Repertoire.DrawLeastTold(fables, db.told, StoryOf)
			if fable then
				for index, choice in ipairs(group) do
					if choice == fable then table.remove(group, index) break end
				end
				choices[#choices + 1] = fable
				break
			end
		end
	end
	-- Favourites first, and within each group the stories told the fewest times.
	for _, group in ipairs({ favourites, other }) do
		while #choices < 3 and #group > 0 do
			choices[#choices + 1] = Repertoire.DrawLeastTold(group, db.told, StoryOf)
		end
	end
	window.offer = { choices = choices, votes = {} }
	PaintOffer()
	Refresh()
end

local function AskNearby()
	local offer = window.offer
	if not offer or offer.asked or #offer.choices == 0 then return end
	for _, choice in ipairs(offer.choices) do
		if StoryLock(choice.story, choice.voice) then return end
	end
	local prompt = Performance.CleanLine(StoryOffer.Prompt(offer.choices, performance.away))
	if prompt and Deliver("SAY", prompt) then
		offer.asked = true
		offer.live = not window.rehearsing
		PaintOffer()
		Refresh()
	end
end

local function ApplyCampView()
	local compact = db.campView ~= false
	if compact then
		window.storyPicker:Close()
		window.voicePicker:Close()
		window.search:ClearFocus()
	end
	for _, control in ipairs(window.libraryControls) do
		control:SetShown(not compact)
	end
	window.campViewButton:SetText(compact and "Library" or "Camp view")
	SetButtonSelected(window.campViewButton, not compact)
	local extra = Theme.HeaderExtra()
	window.library:ClearAllPoints()
	window.library:SetPoint("TOPLEFT", window, "TOPLEFT", 0, -extra)
	window.stage:ClearAllPoints()
	window.stage:SetPoint("TOPLEFT", window, "TOPLEFT", 0, compact and -extra or -LIBRARY_HEIGHT - extra)
	window.more:ClearAllPoints()
	window.more:SetPoint("TOPRIGHT", window, "TOPRIGHT", -18, -37 - extra)
	window.scriptView:ClearAllPoints()
	window.scriptView:SetPoint("TOPLEFT", window, "TOPLEFT", 8, -43 - extra)
	window.builder:ClearAllPoints()
	window.builder:SetPoint("TOPLEFT", window, "TOPLEFT", 8, -43 - extra)
	LayoutStage()
end

LayoutStage = function()
	if window.scriptView:IsShown() or window.builder:IsShown() then
		return
	end
	local y = 254
	if window.replies[1]:IsShown() or window.replies[2]:IsShown() then
		y = y + 28
	end
	for _, control in ipairs({ window.ask, window.aside, window.compose }) do
		control:ClearAllPoints()
	end
	window.ask:SetPoint("TOPLEFT", 16, -y)
	window.aside:SetPoint("TOPLEFT", 181, -y)
	window.compose:SetPoint("TOPLEFT", 363, -y)
	window.compose:SetText(window.composing and "Hide draft" or "Add your own reply")
	SetButtonSelected(window.compose, window.composing)
	y = y + 30
	if window.offer then
		window.offerPanel:ClearAllPoints()
		window.offerPanel:SetPoint("TOPLEFT", window.stage, "TOPLEFT", 16, -y)
		y = y + window.offerPanel:GetHeight() + 6
	end
	if window.suggestedText then
		window.suggestionRow:ClearAllPoints()
		window.suggestionRow:SetPoint("TOPLEFT", window.stage, "TOPLEFT", 16, -y)
		y = y + 57
	end
	window.suggestionRow:SetShown(not not window.suggestedText)
	if window.composing then
		window.composer:ClearAllPoints()
		window.composer:SetPoint("TOPLEFT", window.stage, "TOPLEFT", 16, -y)
		y = y + 55
	end
	window.composer:SetShown(window.composing)
	window.last:ClearAllPoints()
	window.last:SetPoint("TOPLEFT", 18, -y)
	local last = window.last:GetText()
	local delivered = last ~= nil and last ~= ""
	window.last:SetShown(delivered)
	if delivered then
		y = y + 44
	end
	window:SetHeight(Theme.HeaderExtra() + y + 8 + (db.campView == false and LIBRARY_HEIGHT or 0))
end

local function RefreshMore()
	local animated = ns.ThemePacks[Theme.Current].period ~= nil
	window.motionButton:SetShown(animated)
	window.motionButton:SetText(db.motion == false and "Motion: Off" or "Motion: On")
	SetButtonSelected(window.motionButton, db.motion ~= false)
	local y = animated and -232 or -204
	window.karaokeButton:ClearAllPoints()
	window.karaokeButton:SetPoint("TOPLEFT", 8, y)
	window.karaokeButton:SetText(db.karaoke and "Karaoke: On" or "Karaoke: Off")
	SetButtonSelected(window.karaokeButton, db.karaoke == true)
	window.knowledgeMode:ClearAllPoints()
	window.knowledgeMode:SetPoint("TOPLEFT", 8, y - 28)
	window.knowledgeMode:SetText(db.immersive and "Stories: Immersive" or "Stories: Know everything")
	SetButtonSelected(window.knowledgeMode, db.immersive == true)
	window.dungeonHistory:ClearAllPoints()
	window.dungeonHistory:SetPoint("TOPLEFT", 8, y - 56)
	window.dungeonHistory:SetText(db.dungeonsThroughDrownedCity and "Drowned City cleared: On" or "Drowned City cleared: Off")
	SetButtonSelected(window.dungeonHistory, db.dungeonsThroughDrownedCity)
	window.scanHistory:ClearAllPoints()
	window.scanHistory:SetPoint("TOPLEFT", 8, y - 84)
	window.characterVoice:ClearAllPoints()
	window.characterVoice:SetPoint("TOPLEFT", 8, y - 112)
	window.characterVoice:SetText(db.neutralVoice and "Story voice: Neutral" or "Story voice: Character")
	SetButtonSelected(window.characterVoice, not db.neutralVoice)
	window.builderButton:ClearAllPoints()
	window.builderButton:SetPoint("TOPLEFT", 8, y - 140)
	window.nightButton:ClearAllPoints()
	window.nightButton:SetPoint("TOPLEFT", 8, y - 168)
	window.nightButton:SetText(db.nightFables == false and "Night fables: Off" or "Night fables: On")
	SetButtonSelected(window.nightButton, db.nightFables ~= false)
	window.more:SetHeight(-y + 198)
end

local function ScanHistory()
	local quests, dungeons = Knowledge.ScanHistory()
	local summary = ("Ember Tales history: %d completed story quests."):format(quests)
	if dungeons then
		summary = summary .. (" Dungeon Journal: %d matching dungeons or wings."):format(dungeons)
	end
	print(summary)
	if window then
		UpdateStoryResults()
		Refresh()
	end
end

local function SetImmersive(enabled)
	CloseOffer()
	db.immersive = enabled
	if not enabled then
		window.knownOnly = false
	end
	UpdateStoryResults()
	RefreshMore()
	Refresh()
end

local function SelectAppearance(id)
	if not ns.ThemePacks[id] then
		return false
	end
	db.theme = id
	Theme.Apply(id)
	RefreshMore()
	window.appearance:SetSelection(id, "Theme: " .. ns.ThemePacks[id].name)
	window.appearance:Close()
	window.more:Hide()
	window.clockStatus = false
	ApplyCampView()
	if window.scriptView:IsShown() then
		window:SetHeight(FULL_HEIGHT + Theme.HeaderExtra())
		window.scriptView:OpenScript(performance, db.showAsides ~= false, true)
	end
	Refresh()
	return true
end

local function BuildWindow()
	window = Theme.Surface(UIParent, "window")
	window.storyResults = stories
	window.favouritesOnly = false
	window.knownOnly = false
	window.storyLock, window.caption = false, false
	window.offer = false
	window.suggestedText = false
	window.clockRunning = false
	window:SetSize(540, FULL_HEIGHT)
	window:SetPoint("TOP", UIParent, "CENTER", 0, 142)
	window:SetFrameStrata("DIALOG")
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:Hide()

	local library = CreateFrame("Frame", nil, window)
	library:SetSize(540, 1)
	window.library = library
	local stage = CreateFrame("Frame", nil, window)
	stage:SetSize(540, 1)
	window.stage = stage
	local previewPlate = Theme.Surface(stage, "inset")
	previewPlate:SetPoint("TOPLEFT", 16, -101)
	previewPlate:SetSize(508, 112)
	Theme.Rule(previewPlate, 10, -32, 488)
	local readingTrack = Theme.Texture(previewPlate, "ARTWORK", Palette.edge)
	readingTrack:SetPoint("BOTTOMLEFT", 10, 6)
	readingTrack:SetSize(488, 2)
	local reading = CreateFrame("StatusBar", nil, previewPlate)
	reading:SetPoint("BOTTOMLEFT", 10, 6)
	reading:SetSize(488, 2)
	reading:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	reading:SetMinMaxValues(0, 1)
	reading:Hide()
	window.reading = reading

	local header = CreateFrame("Frame", nil, window)
	header:SetPoint("TOPLEFT")
	header:SetSize(500, 42)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function() window:StartMoving() end)
	header:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
	local title = Text(header, "GameFontNormalLarge", 18, -13, 180, Palette.ember)
	title:SetText("Ember Tales")
	window.scene = Theme.DecorateHeader(header, Theme.Rule(header, 16, -39, 508))
	window.scene:SetMotion(db.motion ~= false)
	Button(header, "Offer stories", 177, -9, 83, OpenOffer, "quiet")
	window.campViewButton = Button(header, "", 263, -9, 104, function()
		db.campView = db.campView == false
		window.more:Hide()
		if window.scriptView:IsShown() then
			window.scriptView:Hide()
		else
			ApplyCampView()
		end
	end)
	local readScript = Button(header, "Read script", 369, -9, 100, function()
		if StoryLock(performance.story, performance.voice) then return end
		CloseOffer()
		window.builder:Hide()
		if window.scriptView:IsShown() then
			window.scriptView:Hide()
			return
		end
		window.more:Hide()
		window.storyPicker:Close()
		window.voicePicker:Close()
		window.search:ClearFocus()
		window.draft:ClearFocus()
		local now = GetTime()
		if not performance.pausedFor and (window.autoPlaying or performance:Remaining(now) > 0) then
			performance:TogglePause(now)
			Refresh()
		end
		window:SetHeight(FULL_HEIGHT + Theme.HeaderExtra())
		window.scriptView:OpenScript(performance, db.showAsides ~= false)
	end, "quiet")
	window.readScript = readScript
	local moreButton = Button(header, "...", 474, -9, 28, function()
		CloseOffer()
		window.scriptView:Hide()
		window.builder:Hide()
		window.storyPicker:Close()
		window.voicePicker:Close()
		window.more:SetShown(not window.more:IsShown())
	end, "quiet")
	Theme.ButtonIcon(moreButton, "more")
	window.pickStory = Button(library, "Pick for me", 404, -105, 120, PickAnotherStory)
	Theme.Tooltip(window.pickStory, function()
		local story = window.contextStory
		if story then
			local _, reason = Knowledge.Suggest(story)
			return story.title .. "\n" .. reason
		end
	end)

	local close = Button(window, "×", 506, -9, 24, function() window:Hide() end, "quiet")
	Theme.ButtonIcon(close, "close")

	window.storyPicker = ns.CreatePicker(library, 16, -43, 264, function(story)
		SelectStory(story)
	end, function()
		window.voicePicker:Close()
	end)
	window.storyPicker:SetEntries(StoryEntries(window.storyResults))
	window.voicePicker = ns.CreatePicker(library, 288, -43, 236, function(voice)
		if voice == "suggested" then
			voice = Knowledge.Suggest(performance.story)
		end
		if voice ~= performance.voice and not StoryLock(performance.story, voice) then
			SelectStory(performance.story, voice)
		end
	end, function()
		window.storyPicker:Close()
	end)
	local findLabel = Text(library, "GameFontNormalSmall", 18, -84, 30)
	findLabel:SetText("Find")
	window.search = Theme.EditBox(library, 54, -76, 224, 24, 80)
	window.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	window.search:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		local results = window.storyResults or stories
		if #results == 1 then
			SelectStory(results[1])
		else
			window.storyPicker:Open()
		end
	end)
	window.favourite = Button(library, "", 288, -76, 120, function()
		local id = performance.story.id
		db.favourites[id] = not db.favourites[id] or nil
		if window.favouritesOnly then
			UpdateStoryResults()
		end
		Refresh()
	end)
	window.favouritesFilter = Button(library, "All stories", 414, -76, 110, function()
		window.favouritesOnly = not window.favouritesOnly
		UpdateStoryResults()
	end)
	window.search:SetScript("OnTextChanged", UpdateStoryResults)
	window.note = Text(library, "GameFontHighlightSmall", 18, -105, 245, Palette.muted)
	window.note:SetMaxLines(2)
	window.estimate = Text(library, "GameFontNormalSmall", 269, -109, 130, Palette.ember)
	window.experience = Text(library, "GameFontHighlightSmall", 18, -140, 378, Palette.muted)
	window.experience:SetMaxLines(1)
	window.knownFilter = Button(library, "Known only: Off", 404, -132, 120, function()
		window.knownOnly = not window.knownOnly
		UpdateStoryResults()
	end)
	local libraryRule = Theme.Rule(library, 16, -160, 508)
	window.context = Text(stage, "GameFontNormalLarge", 18, -44, 504)
	window.context:SetMaxLines(1)
	window.pointOfView = Text(stage, "GameFontHighlightSmall", 334, -76, 186, Palette.muted)
	window.libraryControls = {
		window.storyPicker, window.voicePicker, findLabel, window.search,
		window.favourite, window.favouritesFilter, window.note, window.estimate, window.pickStory,
		window.experience, window.knownFilter, libraryRule
	}
	window.position = Text(previewPlate, "GameFontNormalSmall", 118, -12, 374, Palette.muted)
	window.position:SetJustifyH("RIGHT")
	window.clock = Text(stage, "GameFontNormalSmall", 314, -226, 209)
	window.clock:SetJustifyH("RIGHT")
	window.lineKind = Text(previewPlate, "GameFontNormalSmall", 12, -12, 165, Palette.ember)
	window.preview = Text(previewPlate, "GameFontHighlight", 12, -41, 484)
	window.preview:SetSpacing(4)
	window.roundOff = Button(stage, "Round off", 16, -219, 108, function() ChooseEnding("short") end)
	window.tellMore = Button(stage, "Tell more", 130, -219, 108, function() ChooseEnding("extended") end)

	window.next = Button(stage, "", 16, -219, 132, Advance, "primary")
	window.pause = Button(stage, "Pause", 244, -219, 68, function()
		performance:TogglePause(GetTime())
		Refresh()
	end)
	local more = Theme.Surface(window, "menu")
	window.more = more
	more:SetPoint("TOPRIGHT", window, "TOPRIGHT", -18, -37)
	more:SetSize(196, 206)
	more:SetFrameLevel(window:GetFrameLevel() + 10)
	more:EnableMouse(true)
	more:Hide()
	more:SetScript("OnShow", function() SetButtonSelected(moreButton, true) end)
	more:SetScript("OnHide", function()
		window.appearance:Close()
		SetButtonSelected(moreButton, false)
	end)
	window.appearance = ns.CreatePicker(more, 8, -176, 180, SelectAppearance)
	local appearances = { { label = "Appearance" } }
	for _, id in ipairs(ns.ThemeOrder) do
		appearances[#appearances + 1] = { label = ns.ThemePacks[id].name, value = id }
	end
	window.appearance:SetEntries(appearances)
	window.appearance:SetSelection(db.theme, "Theme: " .. ns.ThemePacks[db.theme].name)
	window.motionButton = Button(more, "", 8, -204, 180, function()
		db.motion = db.motion == false
		window.scene:SetMotion(db.motion)
		RefreshMore()
	end)

	window.karaokeButton = Button(more, "", 8, -232, 180, function()
		db.karaoke = not db.karaoke
		RefreshMore()
		SyncClock()
	end)
	window.knowledgeMode = Button(more, "", 8, -260, 180, function()
		SetImmersive(not db.immersive)
	end)
	window.dungeonHistory = Button(more, "", 8, -288, 180, function()
		db.dungeonsThroughDrownedCity = not db.dungeonsThroughDrownedCity
		UpdateStoryResults()
		RefreshMore()
		Refresh()
	end)
	Theme.Tooltip(window.dungeonHistory, function()
		return "Confirm that this character completed the dungeons and their quests through The Drowned City. This makes their stories available as memories in Immersive."
	end)
	window.scanHistory = Button(more, "Scan history", 8, -316, 180, ScanHistory)
	Theme.Tooltip(window.scanHistory, function()
		return "Scan this character's completed story quests. If Forever Dungeon Journal is loaded, also read completed dungeons and wings from its run log."
	end)
	window.characterVoice = Button(more, "", 8, -344, 180, function()
		db.neutralVoice = not db.neutralVoice
		performance.characterVoice = not db.neutralVoice and ns.CharacterVoice.Read() or nil
		RefreshMore()
		Refresh()
	end)
	Theme.Tooltip(window.characterVoice, function()
		return "Character adds faction, race and class details to dungeon runs. Neutral uses the shared telling."
	end)
	window.builderButton = Button(more, "Story Builder", 8, -372, 180, OpenBuilder)
	window.nightButton = Button(more, "", 8, -400, 180, function()
		db.nightFables = db.nightFables == false
		RefreshMore()
		UpdatePickButton()
	end)
	Theme.Tooltip(window.nightButton, function()
		return "From 20:00 to 05:00 realm time, Pick for me chooses a fable and Offer stories includes one."
	end)

	window.rehearsing = true
	window.mode = Button(stage, "", 16, -69, 148, function()
		more:Hide()
		window.rehearsing = not window.rehearsing
		SelectStory(performance.story)
	end)
	window.modeLabel = window.mode:GetFontString()
	Button(more, "Start over", 8, -120, 180, function()
		SelectStory(performance.story, performance.voice, true)
	end)
	window.asideToggle = Button(more, "", 8, -36, 180, function()
		db.showAsides = db.showAsides == false
		Refresh()
	end)
	window.pace = Button(more, "", 8, -8, 180, function()
		db.pace = db.pace % #PACES + 1
		performance:SetPace(PACES[db.pace].rate, GetTime())
		Refresh()
	end)
	window.chatHints = Button(more, "", 8, -64, 180, function()
		db.chatHints = db.chatHints ~= true
		Refresh()
	end)
	window.auto = Button(more, "", 8, -64, 180, function()
		window.autoPlaying = not window.autoPlaying and performance:GetLine() ~= nil
		Refresh()
	end)

	window.setting = Button(stage, "By the fire", 170, -69, 156, function()
		db.awayFromFire = not performance.away
		performance.away = db.awayFromFire
		SetSuggestion(nil)
		Refresh()
	end)
	window.ask = Button(stage, "Ask the camp", 16, -254, 159, function()
		window.feedback:SetText("")
		performance:Ask(GetTime(), DeliverStory)
		Refresh()
	end)
	Theme.Tooltip(window.ask, function()
		return performance:GetQuestion()
	end)
	window.replies = {}
	for index = 1, 2 do
		local replyIndex = index
		local replyButton = Button(stage, "", 16 + (index - 1) * 174, -254, 168, function()
			window.feedback:SetText("")
			if performance:Reply(replyIndex, GetTime(), DeliverStory) then
				SetSuggestion(nil)
			end
			Refresh()
		end)
		window.replies[index] = replyButton
		Theme.Tooltip(replyButton, function()
			local replies = performance:GetReplies()
			local reply = replies and replies[replyIndex]
			return reply and FormatLine(reply[2], reply[3], reply.darnassian)
		end)
	end

	window.aside = Button(stage, "Personal aside", 181, -254, 160, function()
		performance:Aside(GetTime(), DeliverStory)
		Refresh()
	end)
	Theme.Tooltip(window.aside, function()
		local aside = performance:GetAside()
		return aside and FormatLine(aside[1], aside[2], aside.darnassian)
	end)

	window.nextSpeechButton = Button(more, "", 8, -92, 180, function()
		window.nextSpeech = NEXT_SPEECH[window.nextSpeech]
		Refresh()
	end)
	Theme.Tooltip(window.nextSpeechButton, function()
		return "Choose the language of the next story line only.\n"
			.. "Script follows the story. Default uses your character's default language."
	end)
	local composer = Theme.Surface(stage, "inset")
	composer:SetSize(508, 50)
	window.composer = composer
	window.composing = false
	window.draftKind, window.draftDarnassian = "SAY", false
	window.compose = Button(stage, "Add your own reply", 363, -254, 161, function()
		window.composing = not window.composing
		LayoutStage()
		if window.composing then
			window.feedback:SetText("")
			window.draft:SetFocus()
		else
			window.draft:ClearFocus()
		end
	end)
	local draft = Theme.EditBox(composer, 7, -6, 265, 24, 240)
	draft:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	draft:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	window.draft = draft
	local function Insert(kind, darnassian)
		local text, errorMessage = Performance.CleanLine(draft:GetText())
		window.feedback:SetText(errorMessage or "")
		if text and performance:Insert(kind, text, GetTime(), Deliver, darnassian) then
			draft:SetText("")
			draft:ClearFocus()
			window.composing = false
			window.draftKind, window.draftDarnassian = "SAY", false
			SetSuggestion(nil)
		end
		Refresh()
	end
	window.replyKind = Button(composer, "", 279, -6, 90, function()
		if window.draftKind == "EMOTE" then
			window.draftKind, window.draftDarnassian = "SAY", false
		elseif window.canUseDarnassian and not window.draftDarnassian then
			window.draftDarnassian = true
		else
			window.draftKind, window.draftDarnassian = "EMOTE", false
		end
		Refresh()
	end)
	window.sendReply = Button(composer, "", 376, -6, 125, function()
		Insert(window.draftKind, window.canUseDarnassian and window.draftDarnassian)
	end, "primary")
	window.sendReply:SetEnabled(false)
	draft:SetScript("OnTextChanged", function(self)
		window.sendReply:SetEnabled(self:GetText():find("%S") ~= nil)
	end)
	window.feedback = Text(composer, "GameFontNormalSmall", 9, -34, 490, Palette.ember)
	window.farewell = Button(more, "Leave the fire", 8, -148, 180, function()
		window.feedback:SetText("")
		local choices = performance.away and awayFarewells or farewells
		local delivered = Deliver("SAY", choices[math.random(#choices)])
		window.caption = false
		if delivered and not window.rehearsing then
			window:Hide()
		end
		more:Hide()
		LayoutStage()
	end)
	local suggestionRow = Theme.Surface(stage, "menu")
	suggestionRow:SetSize(508, 54)
	window.suggestionRow = suggestionRow
	window.suggestion = Button(suggestionRow, "Edit reply", 7, -7, 100, function()
		if not window.suggestedText then
			return
		end
		if draft:GetText():find("%S") then
			window.composing = true
			LayoutStage()
			window.feedback:SetText("Clear your current draft before using a suggestion.")
			draft:SetFocus()
			return
		end
		window.draftKind, window.draftDarnassian = "SAY", window.suggestedDarnassian
		draft:SetText(window.suggestedText)
		window.composing = true
		window.feedback:SetText("")
		SetSuggestion(nil)
		Refresh()
		draft:SetFocus()
	end)
	Theme.Tooltip(window.suggestion, function(self)
		return self.answer
	end)
	window.suggestionPreview = Text(suggestionRow, "GameFontHighlightSmall", 116, -9, 383)
	window.suggestionPreview:SetMaxLines(3)
	window.last = Text(stage, "GameFontHighlightSmall", 18, -284, 504, Palette.muted)
	window.last:SetText("")
	window.last:SetMaxLines(3)
	window.scriptView = ns.CreateScriptPreview(window)
	window.scriptView:SetScript("OnShow", function() SetButtonSelected(readScript, true) end)
	window.scriptView:SetScript("OnHide", function()
		SetButtonSelected(readScript, false)
		ApplyCampView()
	end)
	window.builder = ns.CreateStoryBuilder(window, SaveCustomStory, ApplyCampView)
	ApplyCampView()
	RefreshMore()
	local offerPanel = Theme.Surface(stage, "inset")
	offerPanel:SetSize(508, 143)
	offerPanel:Hide()
	window.offerPanel = offerPanel
	window.offerPrompt = Text(offerPanel, "GameFontNormal", 10, -10, 484, Palette.ember)
	window.offerChoices = {}
	for index = 1, 3 do
		window.offerChoices[index] = Button(offerPanel, "", 10, -29 - (index - 1) * 26, 488, function()
			local choice = window.offer and window.offer.choices[index]
			if choice and not StoryLock(choice.story, choice.voice) then
				SelectStory(choice.story, choice.voice)
			end
		end)
	end
	window.askOffer = Button(offerPanel, "Ask nearby", nil, nil, 124, AskNearby, "primary")
	window.askOffer:SetPoint("BOTTOMLEFT", 10, 8)
	local cancelOffer = Button(offerPanel, "Close offer", nil, nil, 84, CloseOffer, "quiet")
	cancelOffer:SetPoint("BOTTOMRIGHT", -10, 8)
	window:SetScript("OnEvent", OnNearbySpeech)

	window:SetScript("OnHide", function()
		CloseOffer()
		window.scene:SetScript("OnUpdate", nil)
		window.scriptView:Hide()
		window.builder:Hide()
		window.more:Hide()
		window.storyPicker:Close()
		window.voicePicker:Close()
		draft:ClearFocus()
		window.search:ClearFocus()
		window:StopMovingOrSizing()
		window.autoPlaying = false
		StopClock()
		window:UnregisterEvent("CHAT_MSG_SAY")
		window.listeningForChat = false
		SetSuggestion(nil)
		if not performance.pausedFor then
			performance:TogglePause(GetTime())
		end
		UpdateKaraoke(GetTime())
	end)
	window:SetScript("OnShow", function()
		if Theme.Apply(db.theme) then
			window.clockStatus = false
		end
		window.scene:SetMotion(db.motion ~= false)
		Knowledge.RefreshHistory()
		Knowledge.RefreshJournal()
		if window.knownOnly or db.immersive then
			UpdateStoryResults()
		end
		Refresh()
	end)
	Knowledge.OnChange = function()
		if window:IsShown() then
			if window.knownOnly or db.immersive then
				UpdateStoryResults()
			end
			Refresh()
		end
	end
end

BINDING_HEADER_EMBERTALES = "Ember Tales"
BINDING_NAME_EMBERTALES_NEXT = "Tell next Ember Tales line"
function EmberTales_SendNext()
	if window and window:IsShown() and not window.scriptView:IsShown() and not window.builder:IsShown() and not window.draft:HasFocus()
		and not window.search:HasFocus() and not window.more:IsShown() and not window.offer
		and not window.storyPicker:IsOpen() and not window.voicePicker:IsOpen() then
		Advance()
	end
end

SLASH_EMBERTALES1 = "/tale"
SLASH_EMBERTALES2 = "/embertales"
SlashCmdList.EMBERTALES = function(message, editBox)
	local command, option = (message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if command == "language" then
		SetChatLanguage(option, editBox)
		return
	end
	if command == "scan" then
		ScanHistory()
		return
	end
	if not window then
		if type(EmberTalesDB) ~= "table" then
			EmberTalesDB = {}
		end
		db = EmberTalesDB
		db.immersive = db.immersive == true
		db.dungeonsThroughDrownedCity = db.dungeonsThroughDrownedCity == true
		db.karaoke = db.karaoke == true
		if type(db.theme) ~= "string" or not ns.ThemePacks[db.theme] then
			db.theme = "classic"
		end
		Theme.Apply(db.theme)
		if type(db.positions) ~= "table" then
			db.positions = {}
		end
		if type(db.voices) ~= "table" then
			db.voices = {}
		end
		if type(db.endings) ~= "table" then
			db.endings = {}
		end
		if type(db.favourites) ~= "table" then
			db.favourites = {}
		end
		if type(db.pace) ~= "number" or not PACES[db.pace] then
			db.pace = 1
		end
		if type(db.customStories) ~= "table" then db.customStories = {} end
		if type(db.told) ~= "table" then db.told = {} end
		if type(db.votes) ~= "table" then db.votes = {} end
		if db.nightFables ~= false then db.nightFables = true end
		for slot, record in ipairs(db.customStories) do
			local fields = type(record) == "table" and Custom.Decode(record.packet)
			if fields then
				local story = Custom.WriteStory({ id = "player_story_" .. slot, customSlot = slot },
					Custom.Compile(fields), record.known)
				stories[#stories + 1] = story
				IndexStory(story)
			end
		end
		local selected = stories[1]
		for _, story in ipairs(stories) do
			if story.id == db.story then
				selected = story
				break
			end
		end
		Knowledge.RefreshHistory()
		BuildWindow()
		SelectStory(selected)
		if db.immersive then UpdateStoryResults() end
	end
	if command == "told" then
		local count, latest, stamp = Repertoire.Summary(stories, db.told)
		print(("Ember Tales: This character has told %d of %d stories live."):format(count, #stories))
		if latest then
			local when = date and date("%d %b %Y", stamp)
			print("Ember Tales: Most recently " .. latest.title .. (when and " on " .. when or "") .. ".")
		end
		if count < #stories then
			print("Ember Tales: Pick for me chooses untold stories first.")
		end
		local top = Repertoire.TopVoted(stories, db.votes, 3)
		if #top > 0 then
			local parts = {}
			for index, item in ipairs(top) do
				parts[index] = ("%s (%d votes, chosen %d of %d offers)"):format(item.story.title,
					item.entry.votes, item.entry.won, item.entry.offered)
			end
			print("Ember Tales: Audience favourites: " .. table.concat(parts, "; ") .. ".")
		else
			print("Ember Tales: No audience votes yet. Use Offer stories and Ask nearby in Live chat.")
		end
		return
	end
	if command == "night" then
		if option == "on" or option == "off" then
			db.nightFables = option == "on"
			RefreshMore()
			UpdatePickButton()
		end
		print(("Ember Tales: Night fables are %s. It is %s by the realm clock.")
			:format(db.nightFables == false and "off" or "on", Nightfall.IsEvening() and "evening" or "daytime"))
		return
	end
	if command == "builder" then
		window:Show()
		OpenBuilder()
		return
	end
	if command == "mode" then
		if option == "immersive" or option == "all" then
			SetImmersive(option == "immersive")
			window:Show()
		else
			print("Ember Tales: /tale mode immersive or /tale mode all.")
		end
		return
	end
	if command == "theme" then
		if SelectAppearance(option) then
			window:Show()
		else
			print("Ember Tales themes: classic, hearthbound, moonlit, lanternwake, folio. Use /tale theme <name>.")
		end
		return
	end
	window:SetShown(not window:IsShown())
end
