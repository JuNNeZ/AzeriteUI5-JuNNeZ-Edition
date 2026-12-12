-- Party pets (Party.lua PartyPet_Style, PartyPet.xml) and the party leader crown.
-- Source contracts only: the secure header, unit watch and rendering need the game.
-- lua Tools/Harness/party_pet_harness.lua .
local root = arg[1] or "."
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL  " .. label)
	end
end
local function read(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local text = file:read("*a")
	file:close()
	return (text:gsub("\r\n", "\n"))
end
local function has(text, needle) return text:find(needle, 1, true) ~= nil end

local party = read("Components/UnitFrames/Units/Party.lua")
local xml = read("Components/UnitFrames/Units/PartyPet.xml")
local ouf = read("Libs/oUF/ouf.lua")
local layout = read("Layouts/Data/PartyUnitFrames.lua")
local unitFrames = read("Components/UnitFrames/UnitFrames.xml")

-- The template: named as Party.lua names it, secure, following its owner's unit.
check(has(xml, 'name="AzeriteUI5JuNNeZPartyPetTemplate" virtual="true"'), "template is virtual and named")
check(has(party, 'PARTY_PET_TEMPLATE = "AzeriteUI5JuNNeZPartyPetTemplate"'), "Party.lua uses the template name")
check(has(xml, 'inherits="SecureUnitButtonTemplate"'), "pet button is a secure unit button")
check(has(xml, 'name="useparent-unit" type="boolean" value="true"'), "pet follows the owner's unit")
check(has(xml, 'name="unitsuffix" type="string" value="pet"'), "pet suffix")
check(has(xml, '<Size x="84" y="26"/>') and has(xml, 'relativePoint="BOTTOM"'), "size and anchor in XML, not in the style")
local xmlAt = unitFrames:find("Units\\PartyPet.xml", 1, true)
local partyAt = unitFrames:find("Units\\Party.lua", 1, true)
check(xmlAt and partyAt and xmlAt < partyAt, "template loads before Party.lua")

-- The header's button template: oUF's own list, then ours, set first.
local oufTemplate = ouf:match("header:SetAttribute%('template', '([^']+)'%)")
check(oufTemplate ~= nil, "oUF's button template found")
check(has(party, 'PARTY_BUTTON_TEMPLATE = "' .. tostring(oufTemplate) .. ', " .. PARTY_PET_TEMPLATE'),
	"party button template is oUF's list plus the pet template")
local attrs = party:match('return ns%.Prefix%.%."Party", nil,(.-)"sortMethod"')
check(attrs and attrs:find('"template", PARTY_BUTTON_TEMPLATE', 1, true)
	and attrs:find('"template"', 1, true) < attrs:find('"initial%-width"'), "template is the first header attribute")
check(attrs and attrs:find('if (not self:GetAttribute("unitsuffix")) then', 1, true), "header size skips the pet button")

-- Style: pets branch off before the party style builds anything.
local styleBody = party:match("local style = function%(self, unit, asPlayer%)(.-)local db = ns%.GetConfig")
check(styleBody and has(styleBody, 'GetAttribute("unitsuffix") == "pet"') and has(styleBody, "return PartyPet_Style(self, unit)"),
	"party style hands the pet button to PartyPet_Style")
local petStyle = party:match("local PartyPet_Style = function%(self, unit%)(.-)\nend\n")
check(petStyle ~= nil, "PartyPet_Style found")
if (petStyle) then
	check(not petStyle:find("self:SetPoint") and not petStyle:find("self:SetSize"), "pet style never moves the secure button")
	check(has(petStyle, "if (InCombatLockdown()) then") and has(petStyle, "PartyFrameMod.needPetUpdate = true"),
		"pet style queues the unit watch change in combat")
	check(has(petStyle, "PetUnits[self] = true"), "pet registered for UpdatePets")
end

-- Switch: out of combat only, replayed after combat, before the header branch returns.
local updatePets = party:match("PartyFrameMod%.UpdatePets = function%(self%)(.-)\nend\n")
check(updatePets and has(updatePets, "if (InCombatLockdown()) then") and has(updatePets, "self:UpdatePet(pet)"),
	"UpdatePets queues in combat, else updates every pet")
local updatePet = party:match("PartyFrameMod%.UpdatePet = function%(self, pet%)(.-)\nend\n")
check(updatePet and has(updatePet, "InCombatLockdown()") and has(updatePet, "PlacePartyPet(pet, profile)")
	and has(updatePet, "not IsPartyPetOwnerHidden(pet, profile)") and has(updatePet, "RegisterUnitWatch(pet)")
	and has(updatePet, "UnregisterUnitWatch(pet)"), "UpdatePet places, filters and switches out of combat only")
check(has(party, 'if (name ~= "unit") then return end') and has(party, "PartyFrameMod:UpdatePet(frame.PartyPet)"),
	"a new owner re-reads the class filter")
check(has(party, "showPartyPets = false,"), "pets are off by default")
local regen = party:match('if %(event ~= "PLAYER_REGEN_ENABLED"%) then(.-)PartyFrameMod%.UpdateAnchorAndMouseForLock')
check(regen and regen:find("needPetUpdate", 1, true) < regen:find("needHeaderUpdate", 1, true),
	"combat end replays pets before the header branch returns")
check(has(party, "self:UpdateHeader()\n\tself:UpdatePets()\n\tself:UpdateUnits()"), "Update applies the switch")

-- Auras under the frame move below the pet row while pets are on.
check(has(party, "frameGap = frameGap - rowHeight - math_max(0, -petY)")
	and has(party, "frameGap = frameGap + rowHeight + math_max(0, petY)"), "aura row clears the pet row on its side")
local helpersAt = party:find("local GetPartyPetPosition = function", 1, true)
check(helpersAt and helpersAt < party:find("local ApplyPartyAuraLayout = function", 1, true), "pet helpers defined before the aura layout uses them")
check(has(layout, "PartyPetRowHeight = 28,"), "pet row height in the layout")

-- oUF's insecure (Forever) header path sets up the template's unit buttons like the secure body.
check(has(ouf, "for _, sub in next, { child:GetChildren() } do") and has(ouf, "sub:SetAttribute('oUF-guessUnit', guessUnit(header, sub))")
	and has(ouf, "RegisterUnitWatch(sub)"), "insecure header path configures pet buttons")

-- Leader crown: over the role plate, on its top right edge.
check(has(party, "leaderHolder:SetFrameLevel(groupRoleIndicator:GetFrameLevel() + 1)"), "crown holder above the role plate")
check(has(party, 'local leaderIndicator = leaderHolder:CreateTexture(nil, "OVERLAY", nil, 3)')
	and has(party, 'local assistantIndicator = leaderHolder:CreateTexture(nil, "OVERLAY", nil, 3)'), "crown and assistant on the holder")
check(has(layout, 'LeaderIndicatorPosition = { "TOP", 15, 5 },'), "crown on the plate's top right edge")

-- Behaviour: the real position and class-filter helpers on fake pets.
local helperSource = party:match("(local PARTY_PET_POINTS = .-)\nlocal ApplyPartyAuraLayout")
check(helperSource ~= nil, "pet helper block found")
if (helperSource) then
	local SECRET = {}
	local classes = { party1 = "WARLOCK", party2 = "PRIEST", party3 = SECRET }
	local env = setmetatable({
		UnitClass = function(unit) local c = classes[unit]; return c and "x", c end,
		issecretvalue = function(v) return v == SECRET end,
		math_floor = math.floor, math_max = math.max, math_min = math.min,
	}, { __index = _G })
	local chunk = assert(loadstring(helperSource .. "\nreturn PlacePartyPet, IsPartyPetOwnerHidden, GetPartyPetPosition, GetPartyPetOffsets, GetPartyPetBaseRect, GetPartyPetOffsetsAt"))
	setfenv(chunk, env)
	local Place, Hidden, Position, Offsets, BaseRect, OffsetsAt = chunk()
	local function pet(unit)
		local owner = { unit = unit }
		return { points = {}, GetParent = function() return owner end,
			ClearAllPoints = function(self) self.points = {} end,
			SetPoint = function(self, ...) self.points[#self.points + 1] = { ... } end }
	end
	local p = pet("party1")
	Place(p, {})
	check(p.points[1][1] == "TOP" and p.points[1][3] == "BOTTOM" and p.points[1][5] == -2, "default: under the owner")
	Place(p, { partyPetPosition = "RIGHT", partyPetOffsetX = 5, partyPetOffsetY = -3 })
	check(#p.points == 1 and p.points[1][1] == "BOTTOMLEFT" and p.points[1][3] == "BOTTOMRIGHT"
		and p.points[1][4] == 7 and p.points[1][5] == 1, "right side with offsets, one point")
	Place(p, { partyPetPosition = "bogus", partyPetOffsetX = "x" })
	check(p.points[1][1] == "TOP" and p.points[1][4] == 0, "bad saved values fall back")
	check(Position({ partyPetPosition = "LEFT" }) == "LEFT" and Position(nil) == "BOTTOM", "position read")
	local hide = { partyPetHiddenClasses = { WARLOCK = true } }
	check(Hidden(pet("party1"), hide), "warlock pet hidden")
	check(not Hidden(pet("party2"), hide), "priest pet shown")
	-- Indexing a table with a secret raises in the game; the fake filter does the same.
	local strict = { partyPetHiddenClasses = setmetatable({ WARLOCK = true }, { __index = function(_, key)
		if (key == SECRET) then error("secret used as a key") end
	end }) }
	local okSecret, secretHidden = pcall(Hidden, pet("party3"), strict)
	check(okSecret and not secretHidden, "secret class is never read or used to hide")
	check(not Hidden(pet("party4"), hide) and not Hidden(pet(nil), hide), "unknown owner never hides")
	check(not Hidden(pet("party1"), {}) and not Hidden(pet("party1"), nil), "no filter hides nothing")
	local x, y = Offsets(nil)
	check(x == 0 and y == 0, "offsets default to 0")

	-- The /lock mover: owner at 100,200 (130x140), pet 84x26, in UIParent units.
	local bl, bb = BaseRect({}, 100, 200, 130, 140, 84, 26, 1)
	check(bl == 123 and bb == 172, "mover default: centred under the owner, 2 below")
	bl, bb = BaseRect({ partyPetPosition = "RIGHT" }, 100, 200, 130, 140, 84, 26, 1)
	check(bl == 232 and bb == 204, "mover default: right of the owner, on the bar row")
	bl, bb = BaseRect({ partyPetPosition = "TOP" }, 0, 0, 100, 100, 50, 20, 2)
	check(bl == 25 and bb == 104, "base offsets follow the party scale")
	bl, bb = BaseRect({ partyPetPosition = "LEFT" }, 0, 0, 100, 100, 40, 20, 2)
	check(bl == -44 and bb == 8, "side offsets follow the party scale too")
	local ox, oy = OffsetsAt(133, 162, 123, 172, 1)
	check(ox == 10 and oy == -10, "a drag becomes the same offsets as the sliders")
	ox, oy = OffsetsAt(128, 172, 123, 172, .5)
	check(ox == 10 and oy == 0, "offsets are in party units, not UIParent units")
	ox, oy = OffsetsAt(123.4, 172.6, 123, 172, 1)
	check(ox == 0 and oy == 1, "offsets are rounded to whole units")
	ox, oy = OffsetsAt(5000, -5000, 0, 0, 1)
	check(ox == 150 and oy == -150, "offsets stay inside the sliders' range")
	local rx, ry = OffsetsAt(bl + 7 * 2, bb - 3 * 2, bl, bb, 2)
	check(rx == 7 and ry == -3, "round trip: placed at offsets, read back the same")
end

-- The mover: unkeyed, its own callback key, refreshes without re-saving itself.
check(has(party, "local anchor = manager:RequestAnchor()"), "pet mover has no key (no links, no presets)")
check(has(party, "ns.RegisterCallback(listener, \"MFM_PositionUpdated\", moved)")
	and not has(party, "ns.RegisterCallback(self, \"MFM_PositionUpdated\", \"OnPetAnchorMoved\")"),
	"pet mover callbacks do not replace the module's own")
check(has(party, "if (anchor ~= self.petAnchor or self.placingPetAnchor) then return end"), "refreshing the mover is not a move")
check(has(party, "\tself:CreateAnchor(PARTY)\n\tself:CreatePetAnchor()") or has(party, "\tself:CreateAnchor(PARTY)\r\n\tself:CreatePetAnchor()"), "pet mover made with the party mover")
check(updatePets and updatePets:find("self:UpdatePetAnchor()", 1, true), "pets switched on/off show or hide the mover")
for _, locale in ipairs({ "enUS", "deDE", "esES", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
	check(has(read("Locale/" .. locale .. ".lua"), 'L["Party Pets"]'), "mover title in " .. locale)
end

-- The header can build a party button, pet included, in combat: InitializeUnitFrame must
-- not call RegisterForClicks on the pet (ADDON_ACTION_BLOCKED, Forever 5.62.0). Runs the
-- real IsSecureHeaderChild against stub frames.
local unitFrame = read("Components/UnitFrames/UnitFrame.lua")
local headerChildSrc = unitFrame:match("local IsSecureHeaderChild = (function%(frame%).-\nend)\n")
check(headerChildSrc ~= nil, "IsSecureHeaderChild found")
if (headerChildSrc) then
	local fn = assert(loadstring("return " .. headerChildSrc))()
	local function stub(parent, attrs)
		return { GetParent = function() return parent end, GetAttribute = function(_, k) return attrs and attrs[k] end }
	end
	local header = stub(nil, { ["oUF-headerType"] = "group" })
	local button = stub(header)
	local pet = stub(button, { unitsuffix = "pet" })
	local loose = stub(stub(stub(nil)))
	check(fn(button) == true, "header child is a header child")
	check(fn(pet) == true, "party pet (header grandchild) counts as a header child")
	check(fn(loose) == false, "self-driven button (Raid5) is not a header child")
	check(fn(stub(nil)) == false, "parentless frame is not a header child")
end
check(petStyle and has(petStyle, "ns.UnitFrame.RegisterGroupClicks(self)"), "pet registers clicks through the combat queue")

print(("Party pets: %d checks, %d failures (source contracts, offline only)"):format(checks, failures))
if (failures > 0) then os.exit(1) end
