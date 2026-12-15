-- Your own interrupted or failed cast on the player castbar (peer audit "own cast interrupted",
-- Components/UnitFrames/Units/PlayerCastBar.lua; FixLog 2026-12-15). Offline only.
--
-- oUF already holds a stopped cast for timeToHold seconds, filled, with the localized
-- Interrupted/Failed text; the player castbar never set its PostCastFail/PostCastInterrupted,
-- so the bar stayed the normal cast colour. The block between "-- An interrupted or failed cast
-- stays up" and "-- Frame Script Handlers" is cut out and run against stubs: red tint, backdrop,
-- timer text cleared, "Interrupted by <name>" for a readable and a secret name, nothing for a
-- missing GUID. Then source contracts for the wiring. No rendering or client timing.
-- lua Tools/Harness/own_cast_interrupted_harness.lua .

local root = arg[1] or "."
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

local function read(path)
	local f = io.open(root .. "/" .. path, "rb")
	if (not f) then return nil end
	local s = f:read("*a")
	f:close()
	return (s:gsub("\r\n", "\n"))
end

local src = read("Components/UnitFrames/Units/PlayerCastBar.lua") or ""
local first = src:find("-- An interrupted or failed cast stays up", 1, true)
local last = first and src:find("-- Frame Script Handlers", first, true)
check(first and last, "interrupt/fail block found")
if (not (first and last)) then
	print(string.format("Own cast interrupted: %d checks, %d failures (offline only)", checks, failures))
	os.exit(1)
end
local block = src:sub(first, last - 1)

---------------------------------------------------------------------------
-- Stubs
---------------------------------------------------------------------------
local secretMeta = {}
local function boom() error("secret value used in Lua logic", 2) end
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__concat", "__len" }) do secretMeta[k] = boom end
local function Secret() return setmetatable({}, secretMeta) end
local function IsSecret(v) return type(v) == "table" and getmetatable(v) == secretMeta end

local RED = { .8, .1, .1 }
local names = {}
local function FontString()
	local fs = {}
	function fs:SetText(t) self.text = t; self.formatArgs = nil end
	function fs:SetFormattedText(fmt, ...) self.text = fmt; self.formatArgs = { ... } end
	return fs
end
local function NewElement()
	local e = { Backdrop = { shown = false }, Text = FontString(), Time = FontString(), Delay = FontString() }
	function e.Backdrop:Show() self.shown = true end
	function e:SetStatusBarColor(r, g, b) self.color = { r, g, b } end
	e.Text:SetText("Interrupted")
	e.Time:SetText("1.2")
	e.Delay:SetText("+0.3")
	return e
end

local env = setmetatable({
	Colors = { red = RED },
	unpack = unpack,
	type = type, pcall = pcall,
	issecretvalue = IsSecret,
	SPELL_INTERRUPTED_BY = "Interrupted by %s",
	UnitNameFromGUID = function(guid) return names[guid] end,
}, { __index = _G })
local chunk = assert(loadstring(block .. "\nreturn Cast_PostCastFail, Cast_PostCastInterrupted", "block"))
setfenv(chunk, env)
local PostFail, PostInterrupted = chunk()
check(type(PostFail) == "function" and type(PostInterrupted) == "function", "both handlers defined")

-- Failed.
local e = NewElement()
PostFail(e, "player")
check(e.color and e.color[1] == RED[1] and e.color[3] == RED[3], "failed cast turns red")
check(e.Backdrop.shown, "failed cast shows the backdrop (protected casts hide it)")
check(e.Time.text == "" and e.Delay.text == "", "timer and pushback text cleared")
check(e.Text.text == "Interrupted", "oUF's Failed/Interrupted text left in place")

-- Interrupted by a readable name.
names["Creature-1"] = "Kobold Geomancer"
e = NewElement()
PostInterrupted(e, "player", "Creature-1")
check(e.color and e.color[1] == RED[1], "interrupted cast turns red")
check(e.Text.text == "Interrupted by %s" and e.Text.formatArgs and e.Text.formatArgs[1] == "Kobold Geomancer", "names the interrupter")

-- Secret name and GUID: handed to the widget, never tested.
local secretName, secretGUID = Secret(), Secret()
names[secretGUID] = secretName
e = NewElement()
local ok = pcall(PostInterrupted, e, "player", secretGUID)
check(ok, "secret GUID and name never compared")
check(e.Text.formatArgs and e.Text.formatArgs[1] == secretName, "secret name goes straight to SetFormattedText")

-- No or unknown interrupter: oUF's text stays.
e = NewElement()
PostInterrupted(e, "player", nil)
check(e.Text.text == "Interrupted" and e.color, "no GUID: red, plain Interrupted")
e = NewElement()
PostInterrupted(e, "player", "Player-unknown")
check(e.Text.text == "Interrupted", "unknown GUID: plain Interrupted")
e = NewElement()
PostInterrupted(e, "player", "")
check(e.Text.text == "Interrupted", "empty GUID: plain Interrupted")

-- Missing global string or API: no error.
env.SPELL_INTERRUPTED_BY = nil
e = NewElement()
ok = pcall(PostInterrupted, e, "player", "Creature-1")
check(ok and e.Text.text == "Interrupted" and e.color, "no SPELL_INTERRUPTED_BY: still red, no error")
env.SPELL_INTERRUPTED_BY = "Interrupted by %s"
env.UnitNameFromGUID = nil
e = NewElement()
ok = pcall(PostInterrupted, e, "player", "Creature-1")
check(ok and e.Text.text == "Interrupted", "no UnitNameFromGUID: no error")

---------------------------------------------------------------------------
-- Source contracts
---------------------------------------------------------------------------
check(src:find("\n\tcast.PostCastInterrupted = Cast_PostCastInterrupted\n", 1, true), "player castbar sets PostCastInterrupted")
check(src:find("\n\tcast.PostCastFail = Cast_PostCastFail\n", 1, true), "player castbar sets PostCastFail")
check(src:find("\n\tcast.PostCastStart = Cast_Update\n", 1, true), "next cast restores the colour (PostCastStart = Cast_Update)")
check(src:find("cast.timeToHold = db.CastBarTimeToHoldFailed", 1, true), "castbar holds a stopped cast")
local layout = read("Layouts/Data/PlayerCastBar.lua") or ""
local hold = tonumber(layout:match("CastBarTimeToHoldFailed%s*=%s*([%d%.]+)"))
check(hold and hold > 0, "layout hold time is above zero")

local ouf = read("Libs/oUF/elements/castbar.lua") or ""
local fail = ouf:match("local function CastFail%(.-\nend\n") or ""
check(fail:find("element.holdTime = element.timeToHold", 1, true), "oUF CastFail holds the bar")
check(fail:find("FAILED or INTERRUPTED", 1, true), "oUF CastFail sets the localized text")
check(fail:find("element:PostCastFail(unit)", 1, true) and fail:find("element:PostCastInterrupted(unit, interruptedBy)", 1, true), "oUF CastFail calls both callbacks")
local stop = ouf:match("local function CastStop%(.-\nend\n") or ""
check(stop:find("element:PostCastInterrupted(unit, interruptedBy)", 1, true), "oUF CastStop calls PostCastInterrupted for an interrupted channel")

print(string.format("Own cast interrupted: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)
