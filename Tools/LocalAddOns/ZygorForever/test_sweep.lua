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
print(("OK: %d steps, %d turn-ins, %d conditions compiled"):format(steps, turnins, conds))
