local _, ns = ...

-- The told log records live performances that reached the end of an ending.
-- Saved per character as told[storyID] = { count = number, last = time() }.
-- Rehearsals never count, so a story stays untold until an audience heard it.
local Repertoire = {}
ns.Repertoire = Repertoire

--- Returns how many times the story has been told live (0 when never or unreadable).
function Repertoire.TimesTold(told, storyID)
	local entry = type(told) == "table" and told[storyID]
	if type(entry) ~= "table" or type(entry.count) ~= "number" or entry.count < 1 then
		return 0
	end
	return math.floor(entry.count)
end

--- Adds one live telling and returns the updated entry. Repairs damaged entries.
function Repertoire.Record(told, storyID, stamp)
	local entry = { count = Repertoire.TimesTold(told, storyID) + 1 }
	if type(stamp) == "number" then
		entry.last = stamp
	end
	told[storyID] = entry
	return entry
end

--- Short label for the story note, or nil for an untold story.
function Repertoire.Label(told, storyID)
	local count = Repertoire.TimesTold(told, storyID)
	if count == 0 then
		return nil
	end
	return count == 1 and "Told once" or ("Told %d times"):format(count)
end

--- Keeps only untold stories when there are any; otherwise returns the full list.
function Repertoire.PreferUntold(choices, told)
	local untold = {}
	for _, story in ipairs(choices) do
		if Repertoire.TimesTold(told, story.id) == 0 then
			untold[#untold + 1] = story
		end
	end
	return #untold > 0 and untold or choices
end

--- Returns the number of told stories and the most recently told story, if any.
function Repertoire.Summary(stories, told)
	local count, latest, latestStamp = 0, nil, nil
	for _, story in ipairs(stories) do
		if Repertoire.TimesTold(told, story.id) > 0 then
			count = count + 1
			local stamp = told[story.id].last
			if type(stamp) == "number" and (not latestStamp or stamp > latestStamp) then
				latest, latestStamp = story, stamp
			end
		end
	end
	return count, latest, latestStamp
end
