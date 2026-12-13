local _, addon = ...

local questActions = { accept = true, turnin = true, complete = true, abandon = true }
local questConditions = {
	completedq = true, completedallq = true, countcompletedq = true,
	readyq = true, readyallq = true, haveq = true, haveallq = true,
	counthaveq = true, questpossible = true,
}

local function addReference(index, id, title)
	id = tonumber(id)
	if not id or id <= 0 then return end
	local guides = index.references[id]
	if not guides then
		guides = {}
		index.references[id] = guides
	end
	guides[title] = true
end

local function scanText(index, provider, title, raw, depth)
	for line in raw:gmatch("[^\r\n]+") do
		line = line:match("^(.-)%s*//") or line
		local include = line:match("^%s*#include%s+(.+)")
		if include then
			local name = (include:match("^%s*\"([^\"]+)\"") or include:match("^%s*([^,]+)") or ""):gsub("%s+$", "")
			local entry = provider.registered_includes and provider.registered_includes[name]
			if depth < 19 and type(entry) == "table" and type(entry.text) == "string" then
				local params = {}
				for key, value in include:gmatch(',%s*(%w+)%s*=%s*"([^"]*)"') do
					params[key] = value
				end
				scanText(index, provider, title, (entry.text:gsub("%%(%w+)%%", params)), depth + 1)
			else
				index.incomplete = index.incomplete + 1
			end
		end
		local action, args = line:match("^%s*(%a+)%s+([^|]+)")
		if questActions[action] then
			for id in args:gmatch("##(%d+)") do addReference(index, id, title) end
			addReference(index, args:match("^%s*(%d+)%s*$"), title)
		end
		for id in line:gmatch("|q%s+(%d+)") do addReference(index, id, title) end
		for condition, ids in line:gmatch("([%a_]+)%s*%(([%d,%s]+)%)") do
			if questConditions[condition] then
				for id in ids:gmatch("%d+") do addReference(index, id, title) end
			end
		end
		index.lines = index.lines + 1
		if index.lines % 180 == 0 then coroutine.yield() end
	end
end

local function scanCache(index, cache)
	for title, groups in pairs(cache) do
		if index.guides[title] and type(groups) == "table" then
			for _, group in pairs(groups) do
				if type(group) == "table" then
					if type(group.ids) == "table" then
						for id, used in pairs(group.ids) do
							if used then addReference(index, id, title) end
						end
					elseif type(group.ids) == "string" then
						for id in group.ids:gmatch("%d+") do addReference(index, id, title) end
					end
				end
			end
		end
		coroutine.yield()
	end
end

function addon.BuildIndex(provider)
	local index = { references = {}, guides = {}, scanned = 0, missing = 0, incomplete = 0, lines = 0 }
	for _, guide in ipairs(provider.registeredguides) do
		if type(guide.title) ~= "string" then
			index.incomplete = index.incomplete + 1
		elseif guide.missing then
			index.missing = index.missing + 1
		else
			index.guides[guide.title] = guide
			index.scanned = index.scanned + 1
			for _, step in ipairs(guide.steps or {}) do
				for _, goal in ipairs(step.goals or {}) do
					addReference(index, goal.questid, guide.title)
				end
			end
			if type(guide.rawdata) == "string" then
				scanText(index, provider, guide.title, guide.rawdata, 0)
			else
				index.incomplete = index.incomplete + 1
			end
		end
		coroutine.yield()
	end
	scanCache(index, provider.Quest_Cache_Accept)
	scanCache(index, provider.Quest_Cache)
	return index
end

function addon.GuideContext(index, provider)
	local current = provider.CurrentGuide
	local stepNumber = provider.CurrentStepNum
	local context = { current = current and current.title, currentUse = {}, linked = {} }
	if not current then return context end
	if type(stepNumber) == "number" and type(current.steps) == "table" then
		for number, step in ipairs(current.steps) do
			for _, goal in ipairs(step.goals or {}) do
				local id = tonumber(goal.questid)
				if id then
					local use = context.currentUse[id] or {}
					context.currentUse[id] = use
					if number >= stepNumber then
						use.upcoming = use.upcoming or number
					else
						use.past = number
					end
				end
			end
		end
	end
	local nextGuide = current.next
	while type(nextGuide) == "string" do
		local guide = index.guides[nextGuide] or provider:GetGuideByTitle(nextGuide)
		if not guide or guide.title == current.title or context.linked[guide.title] then break end
		context.linked[guide.title] = true
		nextGuide = guide.next
	end
	return context
end

function addon.FindMatches(index, context, questID)
	local matches = {}
	local use = context.currentUse[questID]
	if use and use.upcoming then
		matches[#matches + 1] = { title = context.current, label = "Current guide", step = use.upcoming, rank = 1 }
	end
	for title in pairs(index.references[questID] or {}) do
		if title == context.current then
			if not (use and use.upcoming) then
				local label = use and use.past and "Earlier step or conditional reference" or "Current guide reference"
				matches[#matches + 1] = { title = title, label = label, rank = 5 }
			end
		else
			local dungeon = title:lower():match("^dungeons?[%s\\]") ~= nil
			local label = context.linked[title] and "Follow-up guide" or dungeon and "Dungeon guide" or "Other guide"
			local rank = context.linked[title] and 2 or dungeon and 3 or 4
			matches[#matches + 1] = { title = title, label = label, rank = rank }
		end
	end
	if use and use.past and not use.upcoming and not (index.references[questID] or {})[context.current] then
		matches[#matches + 1] = { title = context.current, label = "Earlier step", step = use.past, rank = 5 }
	end
	table.sort(matches, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.title < b.title
	end)
	return matches
end
