-- Offline check of the generated cleanup guide: loads it under stubs, compiles every condition,
-- and drives Cleanup.Quest/Cleanup.Item through synthetic quest log, bag and bank states.
-- Usage: lua.exe test_cleanup.lua <ZygorLevelingAllianceCleanup.lua>
local path = arg[1]
local registered = {}
ZygorGuidesViewer = { RegisterGuide = function(self, name, meta, text) registered[#registered+1] = {name=name, meta=meta, text=text} end }
function UnitFactionGroup() return "Alliance" end

local bags, bank, classes, completedQ, trivialQ = {}, {}, {}, {}, {}
C_Item = {
	GetItemCount = function(id, withBank) return (bags[id] or 0) + (withBank and (bank[id] or 0) or 0) end,
	GetItemInfoInstant = function(id) return id, "", "", "", 0, classes[id] or 12, 0 end,
}
C_QuestLog = {
	IsQuestFlaggedCompleted = function(q) return completedQ[q] == true end,
	IsQuestTrivial = function(q) return trivialQ[q] == true end,
}

assert(loadfile(path))()
assert(#registered == 1, "expected one guide")
local g = registered[1]
assert(g.meta.next == "Leveling Guides\\Mount Hyjal (58-60)", "handoff missing")

local steps, conds = 0, 0
for line in g.text:gsub("\r", ""):gmatch("[^\n]+") do
	if line == "step" then steps = steps + 1 end
	for c in line:gmatch("|only if ([^|]+)") do
		assert(loadstring("return (" .. c .. ")"), "bad condition: " .. c); conds = conds + 1
	end
	for c in line:gmatch("|complete ([^|]+)") do
		assert(loadstring("return (" .. c .. ")"), "bad complete: " .. c); conds = conds + 1
	end
	assert(not line:find("{}%s*$") or line:find("|"), "line ends in colour reset")
end

local C = ZygorGuidesViewer.Cleanup
-- pick real ids from the generated data
local protectedQ, freeQ
for q in pairs(C.protected) do protectedQ = q break end
local itemFree, itemQuest
for iid, qs in pairs(C.itemQuests) do
	local ok = not C.repItems[iid] and not C.xpItems[iid]
	for _, q in ipairs(qs) do if C.protected[q] then ok = false end end
	if ok then itemFree, itemQuest = iid, qs end
	if itemFree then break end
end
for q in pairs({[itemQuest[1]]=true}) do freeQ = q end
assert(protectedQ and itemFree and freeQ, "could not pick test ids")
local repItem; for iid in pairs(C.repItems) do if not C.itemQuests[iid] then repItem = iid break end end
assert(repItem, "no pure reputation item")

local byid = {}
ZygorGuidesViewer.questsbyid = byid
-- quests
assert(C.Quest(freeQ) == nil, "not in log")
byid[freeQ] = {inlog=true, complete=false}
assert(C.Quest(freeQ) == "optional", "unfinished non-trivial")
trivialQ[freeQ] = true
assert(C.Quest(freeQ) == "grey", "trivial")
byid[freeQ].complete = true
assert(C.Quest(freeQ) == nil, "ready quests are turned in, not abandoned")
byid[freeQ] = {inlog=true, failed=true}
assert(C.Quest(freeQ) == "grey", "failed")
byid[protectedQ] = {inlog=true, complete=false}; trivialQ[protectedQ] = true
assert(C.Quest(protectedQ) == nil, "protected quest never offered")
assert(C.AnyQuest("grey", protectedQ, freeQ) and not C.AnyQuest("optional", protectedQ, freeQ), "AnyQuest")

-- items
byid[freeQ] = nil
assert(C.Item(itemFree) == nil, "not held")
bags[itemFree] = 2
for _, q in ipairs(itemQuest) do completedQ[q] = false end
assert(C.Item(itemFree) == "old", "quest not done")
for _, q in ipairs(itemQuest) do completedQ[q] = true end
assert(C.Item(itemFree) == "done", "all quests turned in")
classes[itemFree] = 7
assert(C.Item(itemFree) == nil, "trade goods are never offered")
classes[itemFree] = nil
byid[itemQuest[1]] = {inlog=true}
assert(C.Item(itemFree) == nil, "quest in log still needs it")
byid[itemQuest[1]] = nil
assert(C.InBags(itemFree) and not C.InBank(itemFree), "bags only")
bags[itemFree], bank[itemFree] = 0, 3
assert(C.InBank(itemFree) and not C.InBags(itemFree), "bank only")
assert(C.AnyItem("done", "InBank", itemFree) and not C.AnyItem("done", "InBags", itemFree), "AnyItem")
bank[repItem] = 1
assert(C.Item(repItem) == "rep", "reputation item")
for iid in pairs(C.xpItems) do
	bags[iid] = 5
	local saved = C.repItems[iid]; C.repItems[iid] = "Test"   -- would otherwise be offered
	assert(C.Item(iid) == nil, "xp item kept")
	C.repItems[iid] = saved
end
-- an item belonging to a quest in a guide still ahead is kept until that quest is done
local protItem, protQ
for iid, qs in pairs(C.itemQuests) do
	if #qs == 1 and C.protected[qs[1]] and not C.repItems[iid] and not C.xpItems[iid] then protItem, protQ = iid, qs[1] break end
end
assert(protItem, "no item of a protected quest")
bags[protItem] = 1; completedQ[protQ] = false
assert(C.Item(protItem) == nil, "item for a quest ahead is kept")
completedQ[protQ] = true
assert(C.Item(protItem) == "done", "item for a finished quest ahead can go")

print(("OK: %d steps, %d conditions compiled, %d protected quests, %d item->quest links")
	:format(steps, conds, (function() local n=0 for _ in pairs(C.protected) do n=n+1 end return n end)(),
	        (function() local n=0 for _ in pairs(C.itemQuests) do n=n+1 end return n end)()))
