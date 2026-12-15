-- Peer audit items 1 and 2 (Docs/Peer Audit - Check In Game First.md), offline only.
--
-- 1. The extra action / zone ability buttons must leave the geometry of Blizzard's
--    own cooldown alone (12.1: a resized or re-anchored cooldown drops the secret
--    SetCooldown update in combat; DiabolicUI3 fix). Swipe stays off.
-- 2. Offline group members: every place that reacts to UNIT_CONNECTION also listens
--    to PARTY_MEMBER_ENABLE/DISABLE (oUF issue 818; oUF upstream and ElvUI do).
--    The oUF elements are loaded with a recording frame, so the events registered
--    by Enable, Disable and SetColorDisconnected are checked, not only the text.
--
-- Usage: lua.exe Tools/Harness/peer_audit_offline_extra_harness.lua <addon root>

local root = (arg and arg[1]) or "."
local checks, failures = 0, 0
local function check(ok, label)
	checks = checks + 1
	if (not ok) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

local function read(path)
	local f = assert(io.open(root .. "/" .. path, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

---------------------------------------------------------------------------
-- 1. Extra button cooldown geometry
---------------------------------------------------------------------------
do
	local src = read("Components/ActionBars/Elements/ExtraButtons.lua")
	check(not src:find("cooldown:SetSize%("), "extra cooldown is not resized")
	check(not src:find("cooldown:ClearAllPoints%("), "extra cooldown anchors are not cleared")
	check(not src:find("cooldown:SetPoint%("), "extra cooldown is not re-anchored")
	check(not src:find("cooldown:SetAllPoints%("), "extra cooldown is not set to all points")
	check(src:find("cooldown:SetDrawSwipe%(false%)") ~= nil, "extra cooldown swipe is off")
	check(src:find('"SetDrawSwipe", function%(c,h%) if h then c:SetDrawSwipe%(false%)') ~= nil,
		"extra cooldown swipe stays off when Blizzard turns it on")
	check(src:find("SetHideCountdownNumbers%(false%)") ~= nil, "extra cooldown keeps its countdown numbers")
end

---------------------------------------------------------------------------
-- 2. oUF elements: load them with a recording frame
---------------------------------------------------------------------------
local function LoadElement(path)
	local added
	local oUF = {
		AddElement = function(_, name, update, enable, disable) added = { name = name, enable = enable, disable = disable } end,
		colors = {},
	}
	local ns = { oUF = oUF }
	-- Elements read Private helpers off oUF; give them harmless defaults.
	oUF.Private = setmetatable({}, { __index = function() return function() end end })
	local env = setmetatable({}, { __index = function(_, k)
		local v = _G[k]
		if (v ~= nil) then return v end
		return function() end
	end })
	env._G = env
	env.Enum = { StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }, PowerType = { Alternate = 10 } }
	local chunk = assert(loadfile(root .. "/" .. path))
	setfenv(chunk, env)
	chunk("AzeriteUI5_JuNNeZ_Edition", ns)
	return added
end

local function Recorder()
	local registered = {}
	local frame = {}
	frame.RegisterEvent = function(_, event) registered[event] = true end
	frame.UnregisterEvent = function(_, event) registered[event] = nil end
	frame.SetAlpha = function() end
	return frame, registered
end

local function StatusBarElement(extra)
	local e = {
		IsObjectType = function() return true end,
		GetStatusBarTexture = function() return true end,
		SetStatusBarTexture = function() end,
		SetMinMaxValues = function() end, SetValue = function() end,
		Show = function() end, Hide = function() end,
		colorDisconnected = true,
	}
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end

for _, case in ipairs({
	{ path = "Libs/oUF/elements/health.lua", key = "Health" },
	{ path = "Libs/oUF/elements/power.lua", key = "Power" },
}) do
	local ok, el = pcall(LoadElement, case.path)
	check(ok and el and el.enable, case.key .. " element loads")
	if (ok and el and el.enable) then
		local frame, registered = Recorder()
		frame[case.key] = StatusBarElement()
		local enabled, err = pcall(el.enable, frame, "party1")
		check(enabled, case.key .. " Enable runs (" .. tostring(err) .. ")")
		check(registered.UNIT_CONNECTION, case.key .. " Enable registers UNIT_CONNECTION")
		check(registered.PARTY_MEMBER_ENABLE, case.key .. " Enable registers PARTY_MEMBER_ENABLE")
		check(registered.PARTY_MEMBER_DISABLE, case.key .. " Enable registers PARTY_MEMBER_DISABLE")

		local element = frame[case.key]
		if (element.SetColorDisconnected) then
			element:SetColorDisconnected(false)
			check(not registered.PARTY_MEMBER_ENABLE and not registered.PARTY_MEMBER_DISABLE,
				case.key .. " SetColorDisconnected(false) drops the party events")
			element:SetColorDisconnected(true)
			check(registered.PARTY_MEMBER_ENABLE and registered.PARTY_MEMBER_DISABLE,
				case.key .. " SetColorDisconnected(true) adds the party events")
		else
			check(false, case.key .. " exposes SetColorDisconnected")
		end

		pcall(el.disable, frame)
		check(not registered.UNIT_CONNECTION and not registered.PARTY_MEMBER_ENABLE and not registered.PARTY_MEMBER_DISABLE,
			case.key .. " Disable drops the connection events")
	end
end

do
	local ok, el = pcall(LoadElement, "Libs/oUF/elements/range.lua")
	check(ok and el and el.enable, "Range element loads")
	if (ok and el and el.enable) then
		local frame, registered = Recorder()
		frame.Range = {}
		el.enable(frame, "party")
		check(registered.UNIT_IN_RANGE_UPDATE and registered.UNIT_CONNECTION, "Range listens to range and connection")
		check(registered.PARTY_MEMBER_ENABLE and registered.PARTY_MEMBER_DISABLE, "Range on a party header listens to the party events")
		el.disable(frame)
		check(not next(registered), "Range Disable drops every event")

		local solo, soloRegistered = Recorder()
		solo.Range = {}
		el.enable(solo, "target")
		check(not soloRegistered.PARTY_MEMBER_ENABLE, "Range outside a group header skips the party events")
	end
end

---------------------------------------------------------------------------
-- 2b. Tags and the party frame (source contracts)
---------------------------------------------------------------------------
do
	local tags = read("Components/UnitFrames/Tags.lua")
	for _, name in ipairs({ "Health", "HealthCurrent", "HealthPercent", "Dead", "Offline", "DeadOrOffline" }) do
		local events = tags:match('Events%[prefix%("%*:' .. name .. '"%)%] = "([^"]*)"')
		check(events ~= nil, "tag " .. name .. " has events")
		if (events) then
			local list = " " .. events .. " "
			check(list:find(" UNIT_CONNECTION ") and list:find(" PARTY_MEMBER_ENABLE ") and list:find(" PARTY_MEMBER_DISABLE "),
				"tag " .. name .. " listens to the connection and party events")
		end
	end

	local ouftags = read("Libs/oUF/elements/tags.lua")
	for _, name in ipairs({ "offline", "status" }) do
		local events = ouftags:match("%['" .. name .. "'%]%s*= '([^']*)'")
		check(events and events:find("PARTY_MEMBER_ENABLE") and events:find("PARTY_MEMBER_DISABLE"),
			"oUF tag " .. name .. " listens to the party events")
	end

	local party = read("Components/UnitFrames/Units/Party.lua")
	check(party:find('RegisterEvent%("PARTY_MEMBER_ENABLE", UnitFrame_OnEvent%)') and
		party:find('RegisterEvent%("PARTY_MEMBER_DISABLE", UnitFrame_OnEvent%)'),
		"party frame refreshes on the party events")
end

print(string.format("Peer audit offline/extra: %d checks, %d failures (offline only)", checks, failures))
if (failures > 0) then os.exit(1) end
