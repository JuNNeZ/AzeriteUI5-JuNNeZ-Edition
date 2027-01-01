local _, ns = ...
local viewer = ZygorGuidesViewer
local prefix = "Reputation Guides\\Forever Reputation\\"
local rankNames = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
local rankStarts = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
local budgets = {}

-- Use faction IDs and the live standing. Names in the client can be localized
-- or refer to another faction (Darkspear Trolls and Darkspear Raiders).
local function getStanding(id)
	local reaction
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local faction = C_Reputation.GetFactionDataByID(id)
		reaction = faction and faction.reaction
		if faction and type(faction.currentStanding) == "number" then
			return reaction, faction.currentStanding
		end
	end
	if GetFactionInfoByID then
		local _, _, legacyReaction, _, _, standing = GetFactionInfoByID(id)
		return reaction or legacyReaction, standing
	end
	return reaction
end

function viewer.ForeverRepAtLeast(id, rank)
	local reaction = getStanding(id)
	return type(reaction) == "number" and reaction >= rank
end

local function diplomatRank()
	if not (C_Traits and C_Traits.GetConfigIDByTreeID and C_Traits.GetNodeInfo) then return end
	local configID = C_Traits.GetConfigIDByTreeID(1189)
	local talent = configID and C_Traits.GetNodeInfo(configID, 110314)
	return math.max(0, math.min(5, talent and (talent.activeRank or talent.currentRank) or 0))
end

local bankOpen
local function carriedAndBanked(id)
	local bags = C_Item.GetItemCount(id)
	local bank = math.max(0, C_Item.GetItemCount(id, true) - bags)
	if bankOpen or bank > 0 then return bags, bank end

	local inventory = viewer.Inventory
	if inventory and inventory.Bankdata and inventory.BankSummary and inventory:CharacterBankKnown() then
		return bags, inventory:CountBank(id), true
	end
	return bags
end

function viewer.ForeverRepBankBatch(id, amount)
	local bags, bank = carriedAndBanked(id)
	return bags < amount and bags + (bank or 0) >= amount
end

-- Zygor evaluates countexpr before displaying a goal, including passive goals.
-- Rebuild the text from live values when Zygor refreshes the step.
function viewer.ForeverRepUpdateBudget(goal, index)
	local budget = budgets[index]
	local reaction, standing = getStanding(budget.id)
	if type(standing) ~= "number" and reaction ~= 8 then
		goal.text = budget.label .. ": reputation data unavailable."
		return 0
	end

	local rank = diplomatRank()
	local bonus = rank and rank * 2 or 0
	local gain = math.floor(budget.base * (100 + bonus) / 100)
	local remaining = reaction == 8 and 0 or math.max(0, budget.target - standing)
	local turnins = math.ceil(remaining / gain)
	local bonusText = rank and ("Diplomat +%d%%"):format(bonus) or "base rate, Diplomat unavailable"
	local lines = {
		("%s: ~%d turn-ins to %s (%d rep left, %d per turn-in, %s)."):format(
			budget.label, turnins, budget.targetName, remaining, gain, bonusText),
	}
	local ready, covered, bankUnknown = turnins, turnins, false
	for _, material in ipairs(budget.materials) do
		local ids, amount, name = unpack(material)
		if type(ids) == "number" then ids = { ids } end
		local bags, bank, unknown, cached = 0, 0, false, false
		for _, id in ipairs(ids) do
			local carried, stored, saved = carriedAndBanked(id)
			bags = bags + carried
			bank = bank + (stored or 0)
			unknown = unknown or stored == nil
			cached = cached or saved
		end
		ready = math.min(ready, math.floor(bags / amount))
		covered = math.min(covered, math.floor((bags + bank) / amount))
		bankUnknown = bankUnknown or unknown
		local needed = turnins * amount
		local short = math.max(0, needed - bags - bank)
		local bankText = unknown and (bank == 0 and "unknown" or (bank .. "+"))
			or (bank .. (cached and " (saved)" or ""))
		local rest
		if unknown and short > 0 then
			rest = ("up to %d more. Open your bank to check"):format(short)
		else
			local withdraw = math.min(bank, math.max(0, needed - bags))
			rest = ("%d more"):format(short)
			if withdraw > 0 then rest = ("withdraw %d, %s"):format(withdraw, rest) end
		end
		lines[#lines + 1] = ("%s: %d needed. Bags %d, bank %s, %s."):format(name, needed, bags, bankText, rest)
	end
	if #budget.materials > 0 then
		local shortage = turnins - covered
		local shortageText = (bankUnknown and shortage > 0 and "up to " or "") .. shortage
		lines[#lines + 1] = ("Batches: %d ready in bags, %d more with known bank stock, %s still to gather."):format(
			ready, covered - ready, shortageText)
	end
	goal.text = table.concat(lines, "\n")
	return 0
end

-- Wait until Zygor has received the same event, especially when it saves
-- the bank snapshot on close. Coalesce bag and reputation events.
local refresh
local function onBudgetEvent(event)
	if event == "BANKFRAME_OPENED" then bankOpen = true end
	if event == "BANKFRAME_CLOSED" then bankOpen = false end
	local guide = viewer.CurrentGuide
	if not refresh and guide and guide.title:sub(1, #prefix) == prefix then
		refresh = viewer:ScheduleTimer(function()
			refresh = nil
			if viewer.CurrentGuide == guide then viewer:UpdateFrame(true) end
		end, 0)
	end
end

if viewer.AddEventHandler then
	for _, event in ipairs({ "UPDATE_FACTION", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
		"PLAYERBANKSLOTS_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
		viewer:AddEventHandler(event, onBudgetEvent)
	end
end

local route = {}

local function waypoint(location)
	return location and (" |goto " .. location) or ""
end

local function onlyIf(condition)
	return condition and (" |only if " .. condition) or ""
end

local function appendNotes(goals, notes)
	for _, note in ipairs(notes or {}) do
		goals[#goals + 1] = type(note) == "table" and note.budgetLine or ("|tip " .. note)
	end
end

function route:Budget(rank, baseRep, label, materials, points)
	local index = #budgets + 1
	budgets[index] = {
		id = self.id, base = baseRep, label = label, materials = materials or {},
		target = rankStarts[rank] + (points or 0),
		targetName = points and (points .. " into " .. rankNames[rank]) or rankNames[rank],
	}
	return { budgetLine = ("Turn-in estimate |n |countexpr ZygorGuidesViewer.ForeverRepUpdateBudget(goal,%d)"):format(index) }
end

function route:At(rank, points)
	local reached = ("ZygorGuidesViewer.ForeverRepAtLeast(%d,%d)"):format(self.id, rank)
	if points then
		return ("(%s and repval(%d,%d) >= %d)"):format(reached, self.id, rank, points)
	end
	return reached
end

function route:Step(condition, goals)
	local lines = self.lines
	lines[#lines + 1] = "step"
	for _, line in ipairs(goals) do
		lines[#lines + 1] = line .. onlyIf(condition)
	end
	if condition then
		lines[#lines + 1] = "|only if " .. condition
	end
end

function route:Check(text, location, notes, condition)
	local goals = { text .. waypoint(location) .. " |confirm" }
	appendNotes(goals, notes)
	self:Step(condition, goals)
end

function route:QuestDone(id, text, location, notes, extra)
	local done = ("completedq(%d)"):format(id)
	local goals = { text .. waypoint(location) .. " |complete " .. done }
	appendNotes(goals, notes)
	local condition = "not " .. done .. " and not " .. self:At(8)
	if extra then
		condition = condition .. " and (" .. extra .. ")"
	end
	self:Step(condition, goals)
end

function route:Reach(rank, text, location, notes, extra, points)
	local reached = self:At(rank, points)
	local condition = "not " .. reached
	if extra then
		condition = condition .. " and (" .. extra .. ")"
	end
	local goals = { text .. waypoint(location) .. " |complete " .. reached }
	local target = points and (points .. " into " .. rankNames[rank]) or rankNames[rank]
	goals[#goals + 1] = "|tip Target: " .. target .. " with " .. self.name .. "."
	appendNotes(goals, notes)
	self:Step(condition, goals)
end

function route:Donation(questID, item, npc, location)
	local condition = ("not %s and not completedq(%d)"):format(self:At(8), questID)
	self:Step(condition, {
		("collect 60 %s |usebank"):format(item),
	})
	self:Step(condition, {
		("talk %s"):format(npc),
		("accept A Donation of %s##%d%s |instant"):format(item:match("^(.-)##"):gsub(" Cloth$", ""), questID, waypoint(location)),
	})
end

-- Switch between farm, hand-in and bank as the next batch becomes available.
-- The stage ends when reputation reaches its target.
function route:Repeat(rank, baseRep, material, farm, farmAt, handin, handinAt, notes, extra)
	local itemID, amount, name = unpack(material)
	local reached = self:At(rank)
	local condition = "not " .. reached
	if extra then
		condition = condition .. " and (" .. extra .. ")"
	end
	local hasItems = ("itemcount(%d) >= %d"):format(itemID, amount)
	local useBank = ("ZygorGuidesViewer.ForeverRepBankBatch(%d,%d)"):format(itemID, amount)
	local done = " |complete " .. reached
	local goals = {
		farm .. waypoint(farmAt) .. done .. onlyIf("not (" .. hasItems .. ") and not " .. useBank),
		handin .. waypoint(handinAt) .. done .. onlyIf(hasItems),
		"Withdraw " .. name .. " from your bank for the next turn-in." .. done .. onlyIf(useBank),
		"|tip Target: " .. rankNames[rank] .. " with " .. self.name .. ".",
		self:Budget(rank, baseRep, "Turn-in estimate", { material }).budgetLine,
	}
	appendNotes(goals, notes)
	self.lines[#self.lines + 1] = "step"
	for index, line in ipairs(goals) do
		if index <= 3 then
			line = line .. " and (" .. condition .. ")"
		else
			line = line .. onlyIf(condition)
		end
		self.lines[#self.lines + 1] = line
	end
	self.lines[#self.lines + 1] = "|only if " .. condition
end

local groups = { exalted = "Exalted Routes", limited = "Limited or Unverified", system = "Faction Index" }

function ns.Register(id, name, side, status, description, build)
	if side and UnitFactionGroup("player") ~= side then return end
	local guide = setmetatable({ id = id, name = name, lines = {} }, { __index = route })
	build(guide)
	viewer:RegisterGuide(prefix .. groups[status] .. "\\" .. name, {
		description = description,
	}, table.concat(guide.lines, "\n"))
end
