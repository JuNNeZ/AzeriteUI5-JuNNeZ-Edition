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

--- Keeps the entries told the fewest times: untold stories when there are any,
--- then the least told, so a full repertoire keeps rotating instead of repeating
--- favourites. `storyOf` maps an entry to its story (defaults to the entry itself).
function Repertoire.LeastTold(choices, told, storyOf)
	local fewest, kept = nil, {}
	for _, choice in ipairs(choices) do
		local story = storyOf and storyOf(choice) or choice
		local count = Repertoire.TimesTold(told, story.id)
		if not fewest or count < fewest then
			fewest, kept = count, { choice }
		elseif count == fewest then
			kept[#kept + 1] = choice
		end
	end
	return kept
end

--- Kept for callers of 0.27: same as LeastTold on a list of stories.
function Repertoire.PreferUntold(choices, told)
	return Repertoire.LeastTold(choices, told)
end

--- Removes and returns a random entry among the least told in `list`.
function Repertoire.DrawLeastTold(list, told, storyOf, random)
	local fresh = Repertoire.LeastTold(list, told, storyOf)
	if #fresh == 0 then return nil end
	local pick = fresh[(random or math.random)(#fresh)]
	for index, choice in ipairs(list) do
		if choice == pick then
			return table.remove(list, index)
		end
	end
end

-- Audience votes, saved per character as votes[storyID] = { votes, offered, won }.
-- Recorded once per live offer when it closes; rehearsed offers never count.

local function VoteEntry(stats, storyID)
	local entry = type(stats) == "table" and stats[storyID]
	if type(entry) ~= "table" then return { votes = 0, offered = 0, won = 0 } end
	local function Count(value) return type(value) == "number" and value > 0 and math.floor(value) or 0 end
	return { votes = Count(entry.votes), offered = Count(entry.offered), won = Count(entry.won) }
end
Repertoire.VoteEntry = VoteEntry

--- Tallies one closed offer. `choices` are { story = ... } entries and `votes`
--- maps each listener to the index they chose last. A story wins when it alone
--- has the most votes and at least one.
function Repertoire.RecordOffer(stats, choices, votes)
	local counts = {}
	for _, index in pairs(votes or {}) do
		if type(index) == "number" and choices[index] then
			counts[index] = (counts[index] or 0) + 1
		end
	end
	local highest, leaders = 0, 0
	for index = 1, #choices do
		local count = counts[index] or 0
		if count > highest then
			highest, leaders = count, 1
		elseif count == highest and count > 0 then
			leaders = leaders + 1
		end
	end
	for index, choice in ipairs(choices) do
		local id = choice.story.id
		local entry = VoteEntry(stats, id)
		local count = counts[index] or 0
		entry.offered = entry.offered + 1
		entry.votes = entry.votes + count
		if count > 0 and count == highest and leaders == 1 then
			entry.won = entry.won + 1
		end
		stats[id] = entry
	end
end

--- Short label such as "5 audience votes", or nil without votes.
function Repertoire.VoteLabel(stats, storyID)
	local votes = VoteEntry(stats, storyID).votes
	if votes == 0 then return nil end
	return votes == 1 and "1 audience vote" or ("%d audience votes"):format(votes)
end

--- Returns up to `limit` stories with votes, most votes first, then most wins.
function Repertoire.TopVoted(stories, stats, limit)
	local ranked = {}
	for _, story in ipairs(stories) do
		local entry = VoteEntry(stats, story.id)
		if entry.votes > 0 then
			ranked[#ranked + 1] = { story = story, entry = entry }
		end
	end
	table.sort(ranked, function(a, b)
		if a.entry.votes ~= b.entry.votes then return a.entry.votes > b.entry.votes end
		if a.entry.won ~= b.entry.won then return a.entry.won > b.entry.won end
		return a.story.title < b.story.title
	end)
	for index = #ranked, (limit or #ranked) + 1, -1 do ranked[index] = nil end
	return ranked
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
