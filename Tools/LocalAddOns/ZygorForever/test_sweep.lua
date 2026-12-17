-- Offline check of the generated sweep guide: loads it under a stub, compiles every condition,
-- and exercises SweepReady against synthetic quest log states.
local path = arg[1]
local registered = {}
ZygorGuidesViewer = { RegisterGuide = function(self, name, meta, text) registered[#registered+1] = {name=name, meta=meta, text=text} end }
function UnitFactionGroup() return "Alliance" end
assert(loadfile(path))()
assert(#registered == 1, "expected one guide")
local g = registered[1]
assert(g.meta.next == "Leveling Guides\\Quest Log and Item Cleanup -> Mount Hyjal (57-60)", "handoff missing")

local text = g.text:gsub("\r", "")
local conds, steps, turnins = 0, 0, 0
for line in text:gmatch("[^\n]+") do
	if line == "step" then steps = steps + 1 end
	if line:match("^turnin ") then turnins = turnins + 1
		assert(line:match("##%d+ |goto [^|]+/0 [%d.]+,[%d.]+"), "bad turnin line: " .. line) end
	local cc = line:match("|complete ([^|]+)")
	if cc then assert(loadstring("return (" .. cc .. ")"), "bad complete: " .. line); conds = conds + 1 end
	local c = line:match("|only if (.+)$")
	if c then
		assert(not c:find("|"), "pipe inside condition: " .. line)
		local f, err = loadstring("return (" .. c .. ")")
		assert(f, err)
		conds = conds + 1
	end
end

-- the Mount Hyjal breadcrumb is offered in Western Plaguelands, only while turning in there
local crumb = text:match("talk Argent Officer Pureheart##10840\naccept A Cousin Abroad##92842 [^\n]+\n[^\n]+\n(|only if [^\n]+)")
assert(crumb, "A Cousin Abroad step missing")
assert(crumb:find("not haveq%(92842%)") and crumb:find("not completedq%(92842%)") and crumb:find("SweepReady%(%d"),
	"A Cousin Abroad condition incomplete: " .. crumb)

local Z = ZygorGuidesViewer
local R = Z.SweepReady
assert(R(1) == false, "no questsbyid yet must be false")
Z.questsbyid = {
	[10] = {inlog=true, complete=true, goals={{}}},          -- finished with objectives
	[11] = {inlog=true, complete=false, goals={{}}},         -- unfinished
	[12] = {inlog=true, complete=false, goals={}},           -- delivery quest
	[13] = {inlog=false, complete=true, goals={{}}},         -- already turned in
	[14] = {inlog=true, complete=true, failed=true, goals={{}}}, -- failed
	[15] = {inlog=true, complete=false},                     -- goals not scanned yet
}
assert(R(10) and R(12), "ready quests")
assert(not R(11) and not R(13) and not R(14) and not R(15), "not-ready quests")
assert(R(11, 13, 10), "variadic any-of")
assert(not R(11, 13, 99), "variadic none")

-- bank pickup comes before the first turn-in and only lists items for unfinished quests in the log
local bankAt = text:find("Take these quest items out of the bank", 1, true)
assert(bankAt and bankAt < text:find("\nturnin ", 1, true), "bank step must come before the turn-ins")
local items = Z.SweepBankItems
local iid, qs = next(items)
assert(iid and #qs > 0, "no bank items")
assert(text:find("itembanked(" .. iid .. ")==0 |only if ZygorGuidesViewer.SweepBankNeeded(" .. iid .. ")", 1, true),
	"no goal for bank item " .. iid)
local bags, bank = {}, {}
C_Item = { GetItemCount = function(id, withBank) return (bags[id] or 0) + (withBank and (bank[id] or 0) or 0) end }
local N, qid = Z.SweepBankNeeded, qs[1]
Z.questsbyid = {}
bank[iid] = 3
assert(not N(iid), "quest not in log")
Z.questsbyid[qid] = {inlog=true, complete=false}
assert(N(iid), "banked item for an unfinished quest in the log")
Z.questsbyid[qid].complete = true
assert(not N(iid), "quest already complete")
Z.questsbyid[qid].complete = false
bank[iid], bags[iid] = 0, 3
assert(not N(iid), "item already in bags")
print(("OK: %d steps, %d turn-ins, %d conditions compiled"):format(steps, turnins, conds))
