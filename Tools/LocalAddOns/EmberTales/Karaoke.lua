local _, ns = ...
local Karaoke = {}
ns.Karaoke = Karaoke

function Karaoke.New(prefix, text, seconds, now, pace, paused)
	local words, weight, cursor = {}, 0, 1
	while cursor <= #text do
		local first, last = text:find("%S+", cursor)
		if not first then break end
		local word = text:sub(first, last)
		local _, bytes = word:gsub("[\128-\191]", "")
		local letters = #word - bytes
		local pause = word:find("[.!?][\"']?$") and 1.55 or (word:find("[,;:][\"']?$") and .75 or 0)
		weight = weight + 1 + math.min(10, letters) * .14 + pause
		words[#words + 1] = { first = first, last = last, stop = weight }
		cursor = last + 1
	end
	return { prefix = prefix, text = text, duration = seconds, words = words, weight = weight,
		clock = now, elapsed = 0, pace = pace, paused = paused }
end

function Karaoke.WordAt(line, now, pace, paused)
	if not line.paused then
		line.elapsed = line.elapsed + math.max(0, now - line.clock) / line.pace
	end
	line.clock, line.pace, line.paused = now, pace, paused
	if line.elapsed >= line.duration then
		return
	end
	local cursor = line.elapsed / line.duration * line.weight
	for index, word in ipairs(line.words) do
		if cursor < word.stop then
			return index
		end
	end
end

function Karaoke.Format(line, active, highlight, muted)
	local word = active and line.words[active]
	if not word then
		return line.prefix .. line.text
	end
	local text = line.text
	return line.prefix .. muted .. text:sub(1, word.first - 1)
		.. highlight .. text:sub(word.first, word.last) .. muted .. text:sub(word.last + 1) .. "|r"
end
