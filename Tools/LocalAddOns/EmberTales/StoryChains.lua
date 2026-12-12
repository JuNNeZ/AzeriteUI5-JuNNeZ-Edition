local _, ns = ...

-- Story chains: when a story has been told to its end, the window offers the
-- next one on the same road. Each link follows a character or a place the two
-- stories share (Karna Remtravel, Linken and Donova, Darrowshire, Shadowglen).
local CHAINS = {
	iverron_antidote = "ferocitas_jewel", -- Shadowglen, then Dolanaar
	ferocitas_jewel = "zenn_redemption", -- Teldrassil
	thistle_bear = "remtravel_fossil", -- Darkshore
	remtravel_fossil = "ame01_escort", -- the extended ending meets Karna Remtravel
	hogger_bounty = "young_lovers", -- Elwynn Forest
	young_lovers = "princess_pig", -- Elwynn Forest
	linken_flame = "videre_elixir", -- Donova Snowden works on Linken's sword
	videre_elixir = "yeti_fur", -- Winterspring
	taelan_dreams = "janice_charm", -- Western Plaguelands
	janice_charm = "darrowshire_battle", -- Pamela and the Darrowshire chain
}
ns.StoryChains = CHAINS

local byId = {}
for _, story in ipairs(ns.stories) do
	byId[story.id] = story
end
for from, to in pairs(CHAINS) do
	if byId[from] and byId[to] then
		byId[from].nextStory = byId[to]
	end
end

-- True when a story is linked to a real Forever quest (shown as a seal in the Library).
function ns.HasQuestSeal(story)
	local link = story and ns.StoryKnowledge[story.id]
	return type(link) == "table" and type(link.quests) == "table" and link.quests[1] ~= nil
		and link.questName ~= nil
end
