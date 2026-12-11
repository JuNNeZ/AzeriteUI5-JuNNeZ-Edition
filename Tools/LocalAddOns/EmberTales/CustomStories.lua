local _, ns = ...
local Custom = { limit = 24000, titleLimit = 48 }
ns.CustomStories = Custom

local signature = "Ember Tales Story 1"
local sections = { { "Story", "main" }, { "Round off", "short" }, { "Tell more", "extended" } }

function Custom.ParseSection(text, label)
	local lines = {}
	for source in (text .. "\n"):gmatch("([^\n]*)\n") do
		local value = source:match("^%s*(.-)%s*$")
		if value ~= "" then
			local command, tail = value:match("^/(%a+)%s+(.+)$")
			local kind = command == "emote" and "EMOTE" or "SAY"
			if value:sub(1, 1) == "/" and command ~= "say" and command ~= "emote" then
				return nil, label .. ": use plain speech, /say, or /emote."
			end
			local clean = ns.Performance.CleanLine(tail or value)
			if not clean then return nil, label .. ": each line needs plain text (up to 240 bytes)." end
			if #lines == 80 then return nil, label .. ": use at most 80 lines." end
			lines[#lines + 1] = { kind, clean }
		end
	end
	if #lines == 0 then return nil, "Add at least one line to " .. label .. "." end
	return lines
end

local function SectionText(lines)
	local parts = {}
	for index, line in ipairs(lines) do
		parts[index] = (line[1] == "EMOTE" and "/emote " or "/say ") .. line[2]
	end
	return table.concat(parts, "\n")
end

function Custom.Compile(fields)
	local title = ns.Performance.CleanLine(fields.title)
	if not title or #title > Custom.titleLimit then return nil, "Enter a title of up to 48 bytes." end
	local draft = { title = title }
	local parts = { signature, title }
	for _, spec in ipairs(sections) do
		local lines, problem = Custom.ParseSection(fields[spec[2]], spec[1])
		if not lines then return nil, problem end
		draft[spec[2]] = lines
		parts[#parts + 1] = "[" .. spec[1] .. "]"
		parts[#parts + 1] = SectionText(lines)
	end
	draft.packet = table.concat(parts, "\n")
	if #draft.packet > Custom.limit then return nil, "The complete story is too long to share." end
	return draft
end

function Custom.Decode(packet)
	if type(packet) ~= "string" or #packet > Custom.limit then return nil, "The shared text is too long." end
	packet = packet:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("%s+$", "")
	local header, title, body = packet:match("^([^\n]+)\n([^\n]+)\n(.+)$")
	if header ~= signature then return nil, "Paste a story beginning with " .. signature .. "." end
	local main, short, extended = body:match("^%[Story%]\n(.-)\n%[Round off%]\n(.-)\n%[Tell more%]\n(.+)$")
	if not main then return nil, "The shared text needs Story, Round off, and Tell more sections." end
	local fields = { title = title, main = main, short = short, extended = extended }
	local draft, problem = Custom.Compile(fields)
	if not draft then return nil, problem end
	return fields
end

function Custom.Fields(story, lines, endings)
	return {
		title = story.title, main = SectionText(lines or story.lines),
		short = SectionText((endings or story.endings).short),
		extended = SectionText((endings or story.endings).extended)
	}
end

function Custom.WriteStory(story, draft, known)
	story.title, story.customKnown = draft.title, known == true
	story.custom, story.voice, story.note = true, "memory", "Player story"
	story.lines, story.variants, story.sources = draft.main, {}, {}
	story.endings = { short = draft.short, extended = draft.extended }
	return story
end
