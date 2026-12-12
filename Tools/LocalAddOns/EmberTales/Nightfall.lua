local _, ns = ...

-- Night fables: in the game's evening the druid reaches for a nursery tale.
-- Realm time (GetGameTime) drives the sky, so it decides what counts as night.
-- The setting is per character (db.nightFables, default on).
local Nightfall = {}
ns.Nightfall = Nightfall

Nightfall.FIRST_HOUR = 20 -- 20:00 realm time
Nightfall.LAST_HOUR = 5   -- up to 04:59

local function Readable(value)
	return not issecretvalue or not issecretvalue(value)
end

--- True from 20:00 to 04:59 realm time. False when the clock is unreadable.
function Nightfall.IsEvening(hour)
	if hour == nil then
		hour = GetGameTime and GetGameTime()
	end
	if not Readable(hour) or type(hour) ~= "number" then
		return false
	end
	return hour >= Nightfall.FIRST_HOUR or hour < Nightfall.LAST_HOUR
end

--- True when night fables are switched on and it is evening.
function Nightfall.Active(db, hour)
	return type(db) == "table" and db.nightFables ~= false and Nightfall.IsEvening(hour)
end

--- Keeps only the fables when there are any; otherwise returns the list unchanged.
--- `storyOf` maps an entry to its story (defaults to the entry itself).
function Nightfall.PreferFables(choices, storyOf)
	local fables = {}
	for _, choice in ipairs(choices) do
		local story = storyOf and storyOf(choice) or choice
		if story.fable then
			fables[#fables + 1] = choice
		end
	end
	return #fables > 0 and fables or choices
end

--- True when any entry in the list is a fable.
function Nightfall.HasFable(choices, storyOf)
	for _, choice in ipairs(choices) do
		local story = storyOf and storyOf(choice) or choice
		if story.fable then return true end
	end
	return false
end
