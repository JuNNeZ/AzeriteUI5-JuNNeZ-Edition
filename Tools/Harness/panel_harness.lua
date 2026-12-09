-- Drives the new panel over the addon's real option tables.
--
-- Opens it, walks every page in the rail, renders each one, searches, and
-- reports what got drawn. The point is that all ~590 real options go through
-- Config -> Renderer -> Controls without a single error, because that is the
-- path AceConfigDialog used to own.
--
-- Usage: lua panel_harness.lua <addon root> <scratchpad> [rounded|classic]
--
-- The window is built once per run, in one window style (Look.lua), so the
-- harness runs once per style. Rounded is the default, as it is in game.

local root, SP = arg[1], arg[2]
local S = dofile(SP .. "/stubs.lua")
local ns, Addon = S.ns, S.Addon

local STYLE = arg[3] or "rounded"
ns.db.global.optionsWindowStyle = STYLE

local failures, checks = 0, 0
local function check(ok, what, detail)
	checks = checks + 1
	if not ok then
		failures = failures + 1
		if failures <= 30 then
			print(string.format("  FAIL  %s%s", what, detail and ("  -- " .. tostring(detail)) or ""))
		end
	end
	return ok
end

local function section(name) print("\n== " .. name .. " ==") end

--------------------------------------------------------------------------
-- Build the real option tables
--------------------------------------------------------------------------
local autoMT
autoMT = { __index = function(t, k)
	-- t[nil] is a legal read in Lua and answers nil; only a write raises. Caching
	-- the miss would make this stub stricter than the language it stands in for.
	if k == nil then return nil end
	local v = setmetatable({}, autoMT); rawset(t, k, v); return v
end }

local dataFields = { db = true, defaults = true, settings = true, bars = true }
local moduleStubMT = { __index = function(t, k)
	local v
	if dataFields[k] then v = setmetatable({}, autoMT)
	else v = function() return setmetatable({}, autoMT) end end
	rawset(t, k, v); return v
end }

ns.GetModule = function(self, name)
	if S.modules[name] then return S.modules[name] end
	S.modules[name] = setmetatable({}, moduleStubMT)
	return S.modules[name]
end

local function load(rel)
	local chunk, err = loadfile(root .. "/" .. rel)
	if not chunk then error("could not load " .. rel .. ": " .. tostring(err)) end
	return chunk(Addon, ns)
end

section("The stubs themselves")
--------------------------------------------------------------------------
-- Three of the four bugs this panel has shipped were harness stubs that lied,
-- and each one passed every check it was supposed to fail. So the stub's own
-- contract is checked here, first, before anything trusts it.
do
	local f = CreateFrame("Frame", nil, nil)

	check(f.railOffset == nil, "an unset field reads as nil, not as a no-op function",
		type(f.railOffset))
	check(type(f.SetPoint) == "function", "an unasked-for widget method still exists",
		type(f.SetPoint))

	check(f:IsShown() == true, "a new frame starts shown", f:IsShown())
	f:Hide()
	check(f:IsShown() == false, "Hide is remembered", f:IsShown())
	f:SetShown(true)
	check(f:IsShown() == true, "SetShown is remembered", f:IsShown())

	f:SetHeight(120)
	check(f:GetHeight() == 120, "a height that was set reads back", f:GetHeight())

	local scroll = CreateFrame("ScrollFrame", nil, nil)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetHeight(1000)
	scroll:SetHeight(400)
	scroll:SetScrollChild(child)

	check(scroll:GetVerticalScrollRange() == 600,
		"the scroll range is the child minus the view", scroll:GetVerticalScrollRange())

	scroll:SetVerticalScroll(999999)
	check(scroll:GetVerticalScroll() == 600, "you cannot scroll past the end",
		scroll:GetVerticalScroll())

	-- Blizzard's popup hands back the dialog it showed, and nil only when every
	-- slot is taken. Code that refuses to act when it could not ask would look
	-- like code that never acts if this always answered nil.
	check(StaticPopup_Show("HARNESS_CONTRACT", "x") ~= nil,
		"the popup hands back the dialog it showed")

	local fired = 0
	scroll:SetScript("OnVerticalScroll", function() fired = fired + 1 end)
	scroll:SetVerticalScroll(600)
	check(fired == 0, "a scroll that does not move fires nothing", fired)
	scroll:SetVerticalScroll(0)
	check(fired == 1, "a scroll that does move fires once", fired)
end

--------------------------------------------------------------------------
section("Loading")
for _, file in ipairs({
	"Options/Kit/Kit.lua", "Options/Kit/Look.lua", "Options/Kit/Config.lua", "Options/Kit/Defaults.lua",
	"Options/Kit/Combat.lua", "Options/Kit/Controls.lua", "Options/Kit/Preview.lua",
	"Options/Kit/Renderer.lua", "Options/Kit/Views.lua",
	"Options/Changelog.lua", "Options/Kit/PanelOptions.lua",
	"Options/Kit/Panel.lua", "Options/Kit/Gallery.lua",
	"Options/Kit/Widgets.lua", "Options/Kit/Window.lua", "Options/Options.lua",
}) do
	local ok, err = pcall(load, file)
	check(ok, file:match("[^/]+$") .. " loads", err)
end

-- Components an option page builds from directly (Tools/Harness/option_components.lua).
check(pcall(dofile((arg[2] or ".") .. "/option_components.lua"), load, ns), "option components load (GroupIndicators, AuraSounds)")

local xml = io.open(root .. "/Options/Options.xml"):read("*a")
local pages, declaredPages = 0, 0
for file in xml:gmatch('<Script file="OptionsPages\\([%w_]+%.lua)"/>') do
	declaredPages = declaredPages + 1
	local ok = pcall(load, "Options/OptionsPages/" .. file)
	if ok then pages = pages + 1 end
end
check(declaredPages > 0 and pages == declaredPages,
	"all declared option pages load", string.format("%d of %d", pages, declaredPages))

local Options = S.modules["Options"]
Options:GenerateOptionsMenu()
local options = Options:GetOptionsObject()
check(options ~= nil, "the real options table is built")

do
	local toolbar
	for _, page in pairs(options.args) do
		if (type(page) == "table" and page.args and page.args.raidTools) then toolbar = page.args.raidTools end
	end
	check(toolbar and toolbar.args.enabled and toolbar.args.collapsed and toolbar.args.preview,
		"Group Frames includes the real marker-toolbar controls")
	check(toolbar and ns.OptionsKit.Defaults.GetBinding(toolbar) == "RaidTools",
		"marker-toolbar controls preserve their own module binding")
	local lite
	for _, page in pairs(options.args) do
		if (type(page) == "table" and page.args and page.args.targetMarkersLite) then lite = page.args.targetMarkersLite end
	end
	check(lite and lite.args.enabled and lite.args.preview, "Group Frames includes Target markers lite")
	check(lite and ns.OptionsKit.Defaults.GetBinding(lite) == "TargetMarkersLite", "lite owns its defaults binding")
end

-- Every switch that shows the opposite of what its module stores is registered with
-- Defaults.SetInverted; one that is not shows its default as changed, and Revert saves the
-- opposite (review B3). Found by storing true and false under the switch's own key and reading
-- the switch back, so a new inverted switch is caught without a list to keep up to date.
do
	local inverted, unregistered = {}, {}
	local function WalkToggles(group, path)
		local keys, byKey = ns.OptionsKit.Config.SortedKeys(group, options, { unpack(path) }, Addon)
		for _, key in ipairs(keys) do
			local child = byKey[key]
			local childPath = { unpack(path) }
			childPath[#childPath + 1] = key
			if (child.type == "group") then
				WalkToggles(child, childPath)
			elseif (child.type == "toggle") then
				local moduleName = ns.OptionsKit.Defaults.ModuleNameFor(options, childPath)
				local module = moduleName and rawget(S.modules, moduleName)
				local profile = module and type(module.db) == "table" and module.db.profile
				if (type(profile) == "table") then
					local saved = rawget(profile, key)
					local function Read(stored)
						rawset(profile, key, stored)
						local read, value = pcall(ns.OptionsKit.Config.GetValue, child, options, childPath, Addon)
						return read and value
					end
					if (Read(true) == false and Read(false) == true) then
						local where = table.concat(childPath, ".")
						inverted[#inverted + 1] = where
						if (not ns.OptionsKit.Defaults.IsInverted(options, childPath)) then unregistered[#unregistered + 1] = where end
					end
					rawset(profile, key, saved)
				end
			end
		end
	end
	WalkToggles(options, {})
	check(#inverted >= 16, "inverted switches found in the real table", #inverted .. ": " .. table.concat(inverted, ", "))
	check(#unregistered == 0, "every inverted switch is registered with Defaults.SetInverted", table.concat(unregistered, ", "))
end

-- Thin pages folded into a related one (Options.lua MergePages; Options Navigation Review
-- 2026-11-22, step 4): each guest is a section of its host, keeps its own module binding, and
-- the host keeps its own rows and module.
do
	local Defaults = ns.OptionsKit.Defaults
	for _, case in ipairs({
		{ "Info Bar", "Minimap", "info", "Info", { "useHalfClock" } },
		{ "Objectives Tracker", "World Map", "tracker", "Tracker", { "enabled" } },
		{ "Widgets", "World Map", "widgets", "UIWidgetTopCenter", { "alwaysShow" } },
		{ "Game Menu", "Micro Menu", "gameMenu", "GameMenuSkin", { "enabled" } },
	}) do
		local guest, host, sub, moduleName, leaf = case[1], case[2], case[3], case[4], case[5]
		local hostGroup = options.args[host]
		check(options.args[guest] == nil and hostGroup and hostGroup.args[sub] and hostGroup.args[sub].type == "group",
			guest .. " is a section of " .. host)
		local path = { host, sub, leaf[1] }
		check(Defaults.ModuleNameFor(options, path) == moduleName, guest .. " keeps its module binding",
			tostring(Defaults.ModuleNameFor(options, path)))
		local moved = S.modules.Options:GetMovedPage(guest)
		check(moved and moved[1] == host and moved[2] == sub, guest .. " is recorded as moved")
		check(hostGroup and hostGroup.args[sub].childGroups == nil, guest .. " draws as a section, not tabs")
	end
	check(Defaults.ModuleNameFor(options, { "Minimap", "enabled" }) == "Minimap", "the host keeps its own module")
	check(options.args.sharing == nil and options.args.profiles.args.sharing, "Export and Import is a section of Profiles")
	check(options.args["AddOn Skins"] and options.args["AddOn Skins"].args.details, "AddOn Skins holds the Details switch")
	-- The bar tests need Core/ThemeBarPreview.lua, which real_options_harness loads and checks there.
	if (ns.ThemeBarPreview) then
		check(options.args["Debug tools"].args.tests, "the bar tests are on Debug Tools")
	end
end

local Kit = ns.OptionsKit
local Panel, Renderer, Config = Kit.Panel, Kit.Renderer, Kit.Config
check(Panel ~= nil, "Kit.Panel exists")

-- Every What's New button that names a section names a heading its page really has, so moving
-- sections (step 4 merges, step 5 Nameplates tabs) cannot leave a button on the page's top.
do
	local ok = pcall(load, "Options/WhatsNew.lua")
	local missing, linked = {}, 0
	for _, entry in ipairs(ok and ns.WhatsNew or {}) do
		for _, item in ipairs(entry.items or {}) do
			local page = item.page and options.args[item.page]
			if (type(page) == "table" and type(item.section) == "string") then
				linked = linked + 1
				-- The structure, hidden groups included: Zygor's section is hidden without Zygor.
				local found = false
				local function Walk(group)
					for _, child in pairs(group.args or {}) do
						if (type(child) == "table" and (child.type == "group" or child.type == "header")) then
							local name = child.name
							if (type(name) == "string" and name:lower() == item.section:lower()) then found = true end
							if (child.type == "group") then Walk(child) end
						end
					end
				end
				Walk(page)
				if (not found) then missing[#missing + 1] = item.page .. " > " .. item.section end
			end
		end
	end
	check(linked > 20, "What's New section links found", linked)
	check(#missing == 0, "every What's New section link names a heading on its page", table.concat(missing, ", "))
end
check(Renderer ~= nil, "Kit.Renderer exists")

--------------------------------------------------------------------------
section("Sections")
--------------------------------------------------------------------------
-- Every page must land in a named band, or the rail silently drops it into the
-- catch-all and the grouping stops meaning anything.
local keys = Config.SortedKeys(options, options, {}, Addon)
local sectioned, unsectioned = 0, {}
for _, key in ipairs(keys) do
	local option = Config.GetSubOption(options, key)
	if type(option) == "table" and option.type == "group" then
		local s = Options:GetSection(key)
		if s then sectioned = sectioned + 1 else unsectioned[#unsectioned + 1] = key end
	end
end
check(#unsectioned == 0, "every page names a rail section",
	table.concat(unsectioned, ", "))
print(string.format("  %d pages, all sectioned", sectioned))

--------------------------------------------------------------------------
section("Opening")
--------------------------------------------------------------------------
-- What's New's "All release notes" switches tab before the window has ever
-- been built (BugSack, 5.23.0: Panel.lua:335 headings nil). That has to be
-- remembered, not drawn.
do
	local okTab, errTab = pcall(function() Panel:SetTab("settings") end)
	check(okTab, "switching tab before the window is built does not raise", errTab)
	check(Panel.tab == "settings", "and the tab is remembered for when it opens", Panel.tab)
	okTab, errTab = pcall(function() Panel:SetTab("options") end)
	check(okTab and Panel.tab == "options", "and can be switched back", errTab or Panel.tab)
end

local ok, err = pcall(function() Panel:Open() end)
check(ok, "the panel builds and opens", err)
check(Panel.pages ~= nil and #Panel.pages > 0, "the rail has pages",
	Panel.pages and #Panel.pages)

-- Both scroll frames take their size from anchors, which nothing here resolves,
-- so they are given the sizes the real window lands at. Without this the
-- viewport is 24px tall, every page scrolls almost its whole height, and no
-- check can see content that cannot be brought to the top of the view.
local VIEWPORT, RAIL_VIEWPORT = 560, 620
local PAGE_WIDTH = 704

Panel.contentScroll:SetHeight(VIEWPORT)
Panel.railScroll:SetHeight(RAIL_VIEWPORT)

-- The page measures its wrapped text against this. Without a width every
-- paragraph measures as one line however long it is, which is exactly the bug
-- that drew the changelog on top of itself.
Panel.page.content:SetWidth(PAGE_WIDTH)

-- The existing control, geometry and keyboard batteries exercise the complete
-- page. Open its current tab's folds as a person would, instead of silently
-- losing coverage when a later section starts closed. The focused navigation
-- harness separately exercises production defaults, closed folds, inactive
-- tabs, search results and the full paths used to reach them.
local SelectExpandedPage = Panel.SelectPage
Panel.SelectPage = function(self, key)
	local result = SelectExpandedPage(self, key)
	for pass = 1, 200 do
		local button
		for _, entry in ipairs(self.page:GetSections()) do
			if entry.closed and entry.header and entry.header.button then
				button = entry.header.button
				break
			end
		end
		if not button then return result end
		local click = button:GetScript("OnClick")
		if not click then error("a closed section has no click handler") end
		click(button)
	end
	error("options sections did not settle after 200 clicks")
end

--------------------------------------------------------------------------
section("Rendering every page")
--------------------------------------------------------------------------
local totalControls, byKind = 0, {}

for _, entry in ipairs(Panel.pages or {}) do
	local ok2, err2 = pcall(function() Panel:SelectPage(entry.key) end)
	check(ok2, "renders: " .. entry.name, err2)

	if ok2 then
		local controls = Panel.page:GetControls()
		local invalidPaths = {}
		totalControls = totalControls + #controls
		for _, c in ipairs(controls) do
			local kind = c.segmented and "segmented" or c.kind
			byKind[kind] = (byKind[kind] or 0) + 1
			if c.kind ~= "header" and c.kind ~= "description" and c.kind ~= "tabs"
				and (type(c.path) ~= "table" or type(Config.GetGroup(options, c.path)) ~= "table") then
				invalidPaths[#invalidPaths + 1] = c.path and table.concat(c.path, ".") or c.labelText or c.kind
			end
		end
		check(#invalidPaths == 0, "rendered controls keep real option paths: " .. entry.name,
			table.concat(invalidPaths, ", "))
		-- A page that draws nothing is a page somebody cannot configure.
		check(#controls > 0, "page is not empty: " .. entry.name, #controls)
	end
end

print()
print(string.format("  %d controls drawn across %d pages", totalControls, #Panel.pages))
local ordered = {}
for kind, n in pairs(byKind) do ordered[#ordered + 1] = { kind, n } end
table.sort(ordered, function(a, b) return a[2] > b[2] end)
for _, row in ipairs(ordered) do
	print(string.format("    %-12s %4d", row[1], row[2]))
end

-- Every option must bind, and the ones that cannot must name themselves.
--
-- Two do not, and both are artefacts of this harness rather than faults in the
-- panel. ActionBars.lua:889 wraps those getters in `math_min(getter(info), max)`,
-- and the stubbed database hands back a table where the game hands back a
-- number. They are listed rather than tolerated silently, so that a third one
-- appearing is a failure and not a shrug.
local KNOWN_STUB_FAILURES = {
	["Action Bars > stancebar > fadeFrom"] = true,
	["Action Bars > stancebar > numbuttons"] = true,
}

local unexpected, stubbed = {}, 0
for _, pageKey in ipairs(keys) do
	local pageOption = Config.GetSubOption(options, pageKey)
	if type(pageOption) == "table" and pageOption.type == "group" then
		for _, entry in ipairs(Renderer:Collect(pageOption, options, { pageKey })) do
			if entry.option then
				local label = table.concat(entry.path, " > ")
				local ok5 = pcall(Config.GetValue, entry.option, options, entry.path, Addon)
				if not ok5 then
					if KNOWN_STUB_FAILURES[label] then
						stubbed = stubbed + 1
					else
						unexpected[#unexpected + 1] = label
					end
				end
			end
		end
	end
end

check(#unexpected == 0, "every option binds, bar the known stub artefacts",
	table.concat(unexpected, ", "))
check(stubbed == 2, "both known stub artefacts are still the only ones", stubbed)

-- A binding that fails must degrade to a labelled row, never take the page down.
local labelled = 0
for _, entry in ipairs(Panel.pages or {}) do
	Panel:SelectPage(entry.key)
	for _, c in ipairs(Panel.page:GetControls()) do
		local text = c.label and c.label.GetText and c.label:GetText()
		if type(text) == "string" and text:find("(failed)", 1, true) then
			labelled = labelled + 1
		end
	end
end
check(labelled == stubbed, "a failed binding shows as a labelled row", labelled)

-- Export and Import is unusable without its boxes, and they were skipped until
-- there was a multiline control to draw them with.
do
	-- A section of Profiles and Sharing since step 4 (Options.lua MergePages).
	Panel:SelectPage("profiles")
	Panel:RevealPath({ "profiles", "sharing" }, false)
	local multiline = 0
	for _, c in ipairs(Panel.page:GetControls()) do
		if c.multiline then multiline = multiline + 1 end
	end
	check(multiline > 0, "Export and Import draws its text boxes", multiline)
end

--------------------------------------------------------------------------
section("Page heading")
--------------------------------------------------------------------------
-- Every page has to name itself: which band it sits in, what it is called, and
-- what it is for. A page whose title is blank looks broken.
local blankTitles, blankCrumbs = {}, {}
for _, entry in ipairs(Panel.pages or {}) do
	Panel:SelectPage(entry.key)

	local title = Panel.pageTitle and Panel.pageTitle:GetText()
	local crumb = Panel.crumb and Panel.crumb:GetText()

	if type(title) ~= "string" or title == "" then blankTitles[#blankTitles + 1] = entry.key end
	if type(crumb) ~= "string" or crumb == "" then blankCrumbs[#blankCrumbs + 1] = entry.key end
end
check(#blankTitles == 0, "every page names itself", table.concat(blankTitles, ", "))
check(#blankCrumbs == 0, "every page names its section", table.concat(blankCrumbs, ", "))

check(Panel.count and Panel.count:GetText() ~= "", "the count is shown",
	Panel.count and Panel.count:GetText())

--------------------------------------------------------------------------
section("Defaults and modified marks")
--------------------------------------------------------------------------
local Defaults = Kit.Defaults
check(Defaults ~= nil, "Kit.Defaults exists")

-- What matters is whether a *setting* resolves, not whether its page does:
-- UnitFrames and ActionBars bind per sub-group, so their pages are deliberately
-- unbound while everything inside them is not.
local resolved, unresolved, byPage = 0, 0, {}

for _, entry in ipairs(Panel.pages or {}) do
	local pageOption = Config.GetSubOption(options, entry.key)
	local hit, miss = 0, 0

	for _, item in ipairs(Renderer:Collect(pageOption, options, { entry.key })) do
		if item.option and item.kind ~= "execute" then
			if Defaults.ModuleNameFor(options, item.path) then hit = hit + 1
			else miss = miss + 1 end
		end
	end

	resolved, unresolved = resolved + hit, unresolved + miss
	byPage[#byPage + 1] = { name = entry.name, key = entry.key, hit = hit, miss = miss }
end

local total = resolved + unresolved
print(string.format("  %d of %d settings resolve to a module (%.0f%%)",
	resolved, total, total > 0 and resolved / total * 100 or 0))
for _, row in ipairs(byPage) do
	if row.miss > 0 then
		print(string.format("    %-22s %d of %d unresolved", row.name, row.miss, row.hit + row.miss))
	end
end

-- The profile and sharing pages hold no module settings of their own, so their
-- settings are expected not to resolve. Every other page must.
-- Debug holds session input and existing global flags, not profile settings.
-- AddOn Skins reads other addons and per-character choices, not a profile.
-- Interface Parts writes the core profile's disabledParts (Core/Core.lua), not a module's.
local expectedUnbound = { profiles = true, sharing = true, ["Debug tools"] = true, ["AddOn Skins"] = true,
	["Interface Parts"] = true }
local surprises = {}
for _, row in ipairs(byPage) do
	if row.miss > 0 and not expectedUnbound[row.key] then
		surprises[#surprises + 1] = string.format("%s (%d)", row.name, row.miss)
	end
end
check(#surprises == 0, "every settings page resolves its settings to a module",
	table.concat(surprises, ", "))

-- A sub-group naming its own module must win over the page around it, which is
-- what UnitFrames and ActionBars need: one page, a module per section.
do
	local deep, shallow
	for _, entry in ipairs(Panel.pages or {}) do
		local group = Config.GetSubOption(options, entry.key)
		if type(group) == "table" then
			for _, childKey in ipairs(Config.SortedKeys(group, options, { entry.key }, Addon)) do
				local child = Config.GetSubOption(group, childKey)
				if type(child) == "table" and child.type == "group" then
					local outer = Defaults.ModuleNameFor(options, { entry.key })
					local inner = Defaults.ModuleNameFor(options, { entry.key, childKey })
					if inner and outer and inner ~= outer then deep = true end
					if inner and not outer then shallow = true end
				end
			end
		end
	end
	check(deep or shallow, "a sub-group can name a module of its own")
end

-- IsModified has to answer three ways, and "no idea" must not read as "no".
do
	local unknown = Defaults.IsModified(options, { "nope", "nothing" }, 1)
	check(unknown == nil, "an unknown default answers nil, not false", tostring(unknown))
	check(Defaults.Get(options, {}) == nil, "an empty path has no default")
end

-- Tables compare by content, since colours and positions are tables.
check(Defaults.Same({ 1, 2, 3 }, { 1, 2, 3 }), "identical tables compare equal")
check(not Defaults.Same({ 1, 2, 3 }, { 1, 2, 4 }), "differing tables compare unequal")
check(not Defaults.Same({ 1, 2 }, { 1, 2, 3 }), "a longer table is not equal")
check(Defaults.Same(5, 5) and not Defaults.Same(5, 6), "scalars compare directly")

-- Counting must not error on any real page.
for _, entry in ipairs(Panel.pages or {}) do
	local ok6 = pcall(Defaults.CountModified, options, { entry.key })
	check(ok6, "counting changes on " .. entry.name .. " does not error")
end

--------------------------------------------------------------------------
section("Live frame previews")
--------------------------------------------------------------------------
local Preview = Kit.Preview
check(Preview ~= nil, "Kit.Preview exists")
check(Kit.PreviewGlowBackdrop.edgeFile:find("border%-glow%.tga$") ~= nil,
	"the live preview uses the shipped glow art instead of the tooltip border",
	Kit.PreviewGlowBackdrop.edgeFile)
check(Kit.PreviewGlowLabelBackdrop.edgeFile:find("border%-glow%.tga$") ~= nil,
	"the preview label uses the same glow family",
	Kit.PreviewGlowLabelBackdrop.edgeFile)
check(Kit.PreviewGold[1] == ns.Colors.normal[1]
	and Kit.PreviewGold[2] == ns.Colors.normal[2]
	and Kit.PreviewGold[3] == ns.Colors.normal[3],
	"the preview glow keeps AzeriteUI gold independently of panel themes")

do
	local values = { enabled = false, size = 5, choice = "a", text = "old" }
	local mutations = 0
	local savedActionBars = S.modules.ActionBars
	local savedPlayerFrame = S.modules.PlayerFrame
	local savedActiveNamePlates = ns.ActiveNamePlates
	local target = CreateFrame("Frame", nil, UIParent)
	target:SetSize(180, 42)

	-- The preview may inspect the target and anchor its own sibling to it. It
	-- must not change the target itself, especially when it is protected in game.
	for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAlpha", "SetScale",
		"SetSize", "SetWidth", "SetHeight", "SetParent", "SetPoint", "ClearAllPoints" }) do
		target[method] = function() mutations = mutations + 1 end
	end

	S.modules.PreviewOuter = {
		GetProfileDefaults = function()
			return { enabled = false, size = 5, choice = "a", text = "old" }
		end
	}
	S.modules.PreviewInner = {
		frame = target,
		GetProfileDefaults = function()
			return { enabled = false, size = 5, choice = "a", text = "old" }
		end
	}

	local nested = {
		name = "Nested preview", type = "group", order = 1,
		args = {
			enabled = {
				name = "Preview Toggle", type = "toggle", order = 1,
				get = function(info) return values[info[#info]] end,
				set = function(info, value) values[info[#info]] = value end
			},
			size = {
				name = "Preview Range", type = "range", order = 2,
				min = 1, max = 10, step = 1,
				get = function(info) return values[info[#info]] end,
				set = function(info, value) values[info[#info]] = value end
			},
			choice = {
				name = "Preview Select", type = "select", order = 3,
				values = { a = "A", b = "B" },
				get = function(info) return values[info[#info]] end,
				set = function(info, value) values[info[#info]] = value end
			},
			text = {
				name = "Preview Input", type = "input", order = 4,
				get = function(info) return values[info[#info]] end,
				set = function(info, value) values[info[#info]] = value end
			},
			action = {
				name = "Preview Action", type = "execute", order = 5,
				func = function() end
			}
		}
	}
	local previewGroup = {
		name = "Preview page", type = "group", order = 1,
		args = { nested = nested }
	}
	local previewOptions = {
		type = "group",
		args = { preview = previewGroup }
	}

	Defaults.Bind(previewGroup, "PreviewOuter")
	Defaults.Bind(nested, "PreviewInner")

	local content = CreateFrame("Frame", nil, UIParent)
	content:SetWidth(600)
	local previewPage = Renderer:CreatePage(content)
	previewPage:Show(previewOptions, { "preview" })

	local FindControl = function(label)
		for _, control in ipairs(previewPage:GetControls()) do
			if control.labelText == label then return control end
		end
	end

	local toggle, action = FindControl("Preview Toggle"), FindControl("Preview Action")

	check(toggle ~= nil, "the preview test toggle is rendered")
	check(action ~= nil, "the preview test action is rendered")

	if toggle then
		toggle:Fire(true)
		local request = Preview:GetLastRequest()
		check(request and request.moduleName == "PreviewInner",
			"a changed nested setting previews its deepest bound module",
			request and request.moduleName)
		check(request and request.target == target,
			"the owning module's real frame is the preview target")
		check(request and request.label == "Preview Toggle",
			"the preview names the changed setting", request and request.label)
		check(request and request.style == "golden-glow",
			"the preview records the golden glow treatment", request and request.style)
		check(mutations == 0, "the preview never mutates the target frame", mutations)

		local beforeRevert = request and request.id or 0
		if toggle.onRevert then toggle.onRevert(toggle) end
		local reverted = Preview:GetLastRequest()
		check(reverted and reverted.id > beforeRevert,
			"reverting one setting requests a new preview")
	end

	for _, change in ipairs({
		{ label = "Preview Range", value = 7 },
		{ label = "Preview Select", value = "b" },
		{ label = "Preview Input", value = "new" }
	}) do
		local control = FindControl(change.label)
		local before = Preview:GetLastRequest()
		before = before and before.id or 0
		if control then control:Fire(change.value) end
		local request = Preview:GetLastRequest()
		check(control and request and request.id > before and request.label == change.label,
			change.label .. " requests the owning frame preview",
			request and request.label)
	end

	local beforeAction = Preview:GetLastRequest()
	beforeAction = beforeAction and beforeAction.id or 0
	action = FindControl("Preview Action")
	if action then action:Fire(true) end
	local afterAction = Preview:GetLastRequest()
	check((afterAction and afterAction.id or 0) == beforeAction,
		"an execute action does not request a frame preview")

	S.modules.NoFramePreview = {
		GetProfileDefaults = function() return { enabled = false } end
	}
	local noFrameGroup = {
		name = "No frame", type = "group", order = 1,
		args = {
			enabled = {
				name = "No Frame Toggle", type = "toggle", order = 1,
				get = function() return false end,
				set = function() end
			}
		}
	}
	local noFrameOptions = { type = "group", args = { noframe = noFrameGroup } }
	Defaults.Bind(noFrameGroup, "NoFramePreview")
	previewPage:Show(noFrameOptions, { "noframe" })
	local noFrameToggle = previewPage:GetControls()[1]
	if noFrameToggle then noFrameToggle:Fire(true) end
	local noFrameRequest = Preview:GetLastRequest()
	check(noFrameRequest and noFrameRequest.moduleName == "NoFramePreview"
		and noFrameRequest.target == nil,
		"a bound setting without a live object records an honest no-frame result")
	check(Panel.previewText and Panel.previewText:GetText():find("No visible frame", 1, true),
		"the panel explains when no live frame can be outlined",
		Panel.previewText and Panel.previewText:GetText())

	local beforeUnbound = noFrameRequest and noFrameRequest.id or 0
	local unboundGroup = {
		name = "Unbound", type = "group", order = 1,
		args = {
			enabled = {
				name = "Unbound Toggle", type = "toggle", order = 1,
				get = function() return false end,
				set = function() end
			}
		}
	}
	local unboundOptions = { type = "group", args = { unbound = unboundGroup } }
	previewPage:Show(unboundOptions, { "unbound" })
	previewPage:GetControls()[1]:Fire(true)
	check((Preview:GetLastRequest() and Preview:GetLastRequest().id or 0) == beforeUnbound,
		"an unbound profile or panel setting requests no preview")

	local thirdBar = CreateFrame("Frame", nil, UIParent)
	thirdBar:SetSize(300, 36)
	S.modules.ActionBars = { bars = { [3] = thirdBar } }
	check(Preview:ResolveModuleTarget("ActionBars", { "actionbars", "bar3", "enabled" }) == thirdBar,
		"Action Bar 3 settings resolve to Action Bar 3")

	local player = CreateFrame("Frame", nil, UIParent)
	player:SetSize(240, 70)
	S.modules.PlayerFrame = { frame = player }
	-- Phase 5c: UnitFrames owns no frame. Its settings each carry a policy, and
	-- one added later without an entry must not quietly flash the player frame,
	-- which is the bug live 5.7.0 feedback reported.
	check(Preview:ResolveModuleTarget("UnitFrames", { "Unit Frames", "someFutureSetting" }) == nil,
		"an unlisted Unit Frames setting previews nothing rather than the player frame")
	check(Preview:ResolveModuleTarget("ExplorerMode", { "explorer", "fadePlayerFrame" }) == player,
		"Explorer Mode resolves an element setting to that element's frame")
	check(Preview:ResolveModuleTarget("ExplorerMode", { "explorer", "someFutureSetting" }) == nil,
		"an unknown Explorer Mode setting previews nothing rather than the player frame")

	local livePlate = CreateFrame("Frame", nil, UIParent)
	livePlate:SetSize(120, 24)
	livePlate.isTarget = true
	ns.ActiveNamePlates = { [livePlate] = true }
	check(Preview:ResolveModuleTarget("NamePlates", { "nameplates", "scale" }) == livePlate,
		"nameplate settings resolve to the addon-owned live target plate")

	-- The rest of this harness still drives the addon's real option tables.
	S.modules.ActionBars = savedActionBars
	S.modules.PlayerFrame = savedPlayerFrame
	ns.ActiveNamePlates = savedActiveNamePlates
end

--------------------------------------------------------------------------
section("Semantic previews")
--------------------------------------------------------------------------
-- Phase 5c. A binding says whose profile a setting is stored in, not what it
-- changes on screen. Everything here goes through the real option table's own
-- paths, so a renamed setting or a moved binding fails here, not in game.
do
	-- Every leaf of the real table, hidden ones included: the class- and
	-- client-specific settings are exactly the ones a rendered page skips.
	local leaves = {}
	local function walkLeaves(group, path)
		if type(group) ~= "table" or type(group.args) ~= "table" then return end
		for key, option in pairs(group.args) do
			if type(option) == "table" and option.type then
				local childPath = {}
				for i = 1, #path do childPath[i] = path[i] end
				childPath[#childPath + 1] = key
				if option.type == "group" then
					walkLeaves(option, childPath)
				elseif option.type ~= "header" and option.type ~= "description"
					and option.type ~= "execute" then
					leaves[#leaves + 1] = {
						path = childPath,
						key = key,
						module = Defaults.ModuleNameFor(options, childPath)
					}
				end
			end
		end
	end
	walkLeaves(options, {})

	local function HasBarKey(path)
		for _, key in ipairs(path) do
			if type(key) == "string" and key:match("^bar%d+$") then return true end
		end
	end

	-- "Module:key" -> the shallowest real path, so a page-level Action Bars
	-- setting wins over a per-bar one that happens to share its key.
	local pathFor, barLeaf = {}, nil
	for _, leaf in ipairs(leaves) do
		if leaf.module then
			local id = leaf.module .. ":" .. leaf.key
			if not pathFor[id] or #leaf.path < #pathFor[id] then pathFor[id] = leaf.path end
			if leaf.module == "ActionBars" and not barLeaf then
				for _, key in ipairs(leaf.path) do
					if key == "bar3" then barLeaf = leaf end
				end
			end
		end
	end

	-- The audit, as an assertion. Each of these is a class of setting that
	-- used to be shown on a frame it does not own.
	local explorerKeys = {}
	local explorerSource = io.open(root .. "/Core/ExplorerMode.lua"):read("*a")
	local fadeBlock = explorerSource:match("local FADE_OPTION_KEYS = (%b{})")
	for key in (fadeBlock or ""):gmatch('"([%w_]+)"') do explorerKeys[key] = true end
	check(next(explorerKeys) ~= nil, "the Explorer Mode element list is read from its module")

	local missingElements, extraElements = {}, {}
	for key in pairs(explorerKeys) do
		if not Preview.ExplorerTargets[key] then missingElements[#missingElements + 1] = key end
	end
	for key in pairs(Preview.ExplorerTargets) do
		if not explorerKeys[key] then extraElements[#extraElements + 1] = key end
	end
	check(#missingElements == 0 and #extraElements == 0,
		"the preview names exactly the elements Explorer Mode fades",
		table.concat(missingElements, ", ") .. " / " .. table.concat(extraElements, ", "))

	local unlisted, outcome = {}, { exact = 0, family = 0, explain = 0, module = 0 }
	for _, leaf in ipairs(leaves) do
		local policy = leaf.module and Preview:GetPolicy(leaf.module, leaf.path)
		if leaf.module then
			if policy then outcome[policy.kind] = outcome[policy.kind] + 1
			else outcome.module = outcome.module + 1 end
		end

		local needsPolicy =
			(leaf.module == "UnitFrames")
			or (leaf.module == "ExplorerMode" and not explorerKeys[leaf.key])
			or (leaf.module == "ActionBars" and not HasBarKey(leaf.path))
		if needsPolicy and not policy then
			unlisted[#unlisted + 1] = leaf.module .. ":" .. leaf.key
		end
	end
	print(string.format("  %d bound settings: %d by module frame, %d exact, %d family, %d explained",
		outcome.module + outcome.exact + outcome.family + outcome.explain,
		outcome.module, outcome.exact, outcome.family, outcome.explain))
	check(#unlisted == 0,
		"every shared, general Explorer and page-level Action Bars setting has a preview policy",
		table.concat(unlisted, ", "))

	-- The other direction: a policy for a setting that no longer exists means
	-- the setting was renamed and has lost its policy without anyone noticing.
	local stale = {}
	for moduleName, set in pairs(Preview.Policies) do
		for key in pairs(set) do
			if key ~= "*" and not pathFor[moduleName .. ":" .. key] then
				stale[#stale + 1] = moduleName .. ":" .. key
			end
		end
	end
	check(#stale == 0, "every preview policy names a setting the real table has",
		table.concat(stale, ", "))

	-- Every explanation has to fit the footer at the smallest window size.
	check(type(Panel.PreviewMinWidth) == "number" and Panel.PreviewMinWidth > 0,
		"the panel says how wide its preview line can get", tostring(Panel.PreviewMinWidth))
	local tooLong = {}
	for moduleName, set in pairs(Preview.Policies) do
		for key, policy in pairs(set) do
			local text = policy.explain
			if text and #text * 6.2 > (Panel.PreviewMinWidth or 0) then
				tooLong[#tooLong + 1] = string.format("%s:%s (%d chars)", moduleName, key, #text)
			end
		end
	end
	table.sort(tooLong)
	check(#tooLong == 0, "every explanation fits the footer at the smallest window",
		table.concat(tooLong, ", "))

	-- Live frames standing in for the game. None of them may be touched.
	local saved = {}
	for _, name in ipairs({ "PlayerFrame", "TargetFrame", "PartyFrames", "RaidFrame25", "BossFrames",
		"ActionBars", "ExplorerMode", "MicroMenu", "NamePlates", "PetFrame" }) do
		saved[name] = S.modules[name]
	end
	local savedPlates, savedRaidBar = ns.ActiveNamePlates, _G.CompactRaidFrameManager

	local touched = 0
	local function Frame(w, h, shown)
		local f = CreateFrame("Frame", nil, UIParent)
		f:SetSize(w, h)
		if shown == false then f:Hide() end
		for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAlpha", "SetScale",
			"SetSize", "SetWidth", "SetHeight", "SetParent", "SetPoint", "ClearAllPoints" }) do
			f[method] = function() touched = touched + 1 end
		end
		return f
	end
	local function SetVisible(f, shown) rawset(f, "shownValue", shown) end

	local player, target, party = Frame(240, 70), Frame(240, 70), Frame(180, 300)
	-- Raid25 keeps a container for Edit Mode that is always shown; its header
	-- is empty outside a raid. Boss keeps one too, holding a frame per boss.
	local raidContainer = Frame(300, 300)
	raidContainer.content = Frame(0, 0)
	local bossContainer = Frame(250, 485)
	local boss1, boss2 = Frame(250, 90), Frame(250, 90, false)
	bossContainer.units = { boss1, boss2 }

	local enemyPlate, friendlyPlate = Frame(120, 24), Frame(120, 24)
	enemyPlate.isTarget, enemyPlate.canAttack = true, true
	friendlyPlate.canAssist, friendlyPlate.isPlayerUnit = true, true

	S.modules.PlayerFrame = { frame = player }
	S.modules.TargetFrame = { frame = target }
	S.modules.PartyFrames = { frame = party }
	S.modules.RaidFrame25 = { frame = raidContainer }
	S.modules.BossFrames = { frame = bossContainer }
	S.modules.NamePlates = {}
	ns.ActiveNamePlates = { [enemyPlate] = true, [friendlyPlate] = true }

	local function Targets(id)
		local path = pathFor[id]
		if not path then return {}, nil, nil end
		local targets, moduleName, kind = Preview:ResolveTargets(options, path)
		return targets or {}, moduleName, kind
	end
	local function Has(list, frame)
		for _, f in ipairs(list) do if f == frame then return true end end
		return false
	end
	local function Request(id, label)
		Preview:Request(options, pathFor[id], label)
		return Preview:GetLastRequest()
	end

	-- The two settings live feedback reported.
	local raidBar = Frame(200, 300, false)
	_G.CompactRaidFrameManager = raidBar
	local hiddenBar = Request("UnitFrames:showBlizzardRaidBar", "Show Blizzard raid bar")
	check(hiddenBar and #hiddenBar.targets == 0 and not Has(hiddenBar.targets, player),
		"Show Blizzard Raid Bar no longer flashes the player frame")
	check(hiddenBar and hiddenBar.explanation and hiddenBar.explanation:find("party or raid", 1, true),
		"a hidden raid bar is explained, not outlined where it last was",
		hiddenBar and hiddenBar.explanation)
	check(Panel.previewText:GetText():find("party or raid", 1, true),
		"the footer shows the explanation", Panel.previewText:GetText())
	SetVisible(raidBar, true)
	local shownBar = Request("UnitFrames:showBlizzardRaidBar", "Show Blizzard raid bar")
	check(shownBar and shownBar.targets[1] == raidBar and #shownBar.targets == 1,
		"a shown raid bar is Blizzard's raid frame manager itself")

	local cast = Targets("UnitFrames:colorCastSpellTextByState")
	check(#cast == 2 and Has(cast, target) and Has(cast, enemyPlate) and not Has(cast, player),
		"Color Cast Spell Text By State shows the target frame and nameplates, not the player",
		#cast)

	local sorting = Targets("UnitFrames:disableAuraSorting")
	check(Has(sorting, target) and Has(sorting, party) and Has(sorting, enemyPlate)
		and not Has(sorting, player),
		"aura sorting shows the frames that sort auras, and the player frame does not",
		#sorting)

	local health, healthModule, healthKind = Targets("UnitFrames:showIncomingHeals")
	check(healthModule == "UnitFrames" and healthKind == "family",
		"health prediction is a family setting", tostring(healthKind))
	check(#health == 5 and Has(health, player) and Has(health, target) and Has(health, party)
		and Has(health, boss1) and Has(health, enemyPlate),
		"health prediction shows every visible health bar", #health)
	check(not Has(health, raidContainer) and not Has(health, raidContainer.content),
		"an empty group container is not a visible member")
	check(not Has(health, bossContainer) and not Has(health, boss2),
		"only the boss frames actually shown are members")
	SetVisible(target, false)
	check(not Has(Targets("UnitFrames:showIncomingHeals"), target),
		"a hidden frame is not outlined as a family member")
	SetVisible(target, true)

	-- One label, a count in the footer, and no stale glow left behind.
	local family = Request("UnitFrames:showIncomingHeals", "Show incoming heals")
	local overlays, shown = Preview:GetOverlays(), 0
	for _, overlay in ipairs(overlays) do if overlay:IsShown() then shown = shown + 1 end end
	check(family and shown == #family.targets, "a family draws one glow per member",
		string.format("%d glows, %d members", shown, family and #family.targets or -1))
	check(overlays[1].label and overlays[1].label:GetText() == "Show incoming heals"
		and overlays[2] and overlays[2].label == nil,
		"only the first glow of a family carries the label")
	check(Panel.previewText:GetText():find("Previewing 5 frames", 1, true),
		"the footer counts the frames a family setting reaches", Panel.previewText:GetText())
	Request("UnitFrames:showBlizzardRaidBar", "Show Blizzard raid bar")
	shown = 0
	for _, overlay in ipairs(overlays) do if overlay:IsShown() then shown = shown + 1 end end
	check(shown == 1, "a single-frame preview clears the rest of a family's glows", shown)
	Preview:Hide()
	shown = 0
	for _, overlay in ipairs(overlays) do if overlay:IsShown() then shown = shown + 1 end end
	check(shown == 0, "hiding the preview hides every glow", shown)

	-- Action Bars: the page-level settings reach every bar, one of them
	-- changes nothing you can see, and a bar's own settings keep that bar.
	local bar1, bar2, bar3 = Frame(300, 36), Frame(300, 36), Frame(300, 36, false)
	S.modules.ActionBars = { bars = { bar1, bar2, bar3 } }
	local hotkeys = Targets("ActionBars:hideElementsHotkey")
	check(#hotkeys == 2 and Has(hotkeys, bar1) and Has(hotkeys, bar2),
		"a page-level Action Bars setting shows every visible bar, not bar one", #hotkeys)
	local keyDown = Request("ActionBars:clickOnDown", "Cast action keybinds on key down")
	check(keyDown and keyDown.kind == "explain" and #keyDown.targets == 0 and keyDown.explanation,
		"key-down casting is explained rather than outlined")
	-- 6.2px a character is the stub's font model, the same one the wrapping
	-- checks use. The footer line does not wrap, so a longer line is cut off.
	check(keyDown and keyDown.explanation
		and #keyDown.explanation * 6.2 <= Panel.PreviewMinWidth,
		"the explanation the footer actually shows fits on its one line",
		keyDown and keyDown.explanation)
	check(barLeaf ~= nil, "the real table has an Action Bar 3 setting")
	if barLeaf then
		local own = Preview:ResolveTargets(options, barLeaf.path)
		check(own and own[1] == bar3 and #own == 1,
			"a per-bar setting still shows its own bar, even hidden",
			table.concat(barLeaf.path, "."))
	end

	-- Explorer Mode's general settings reach the elements it is set to fade.
	local pet = Frame(160, 50)
	S.modules.PetFrame = { frame = pet }
	S.modules.ExplorerMode = { db = { profile = {
		fadeActionBars = true, fadePlayerFrame = true, fadePetFrame = false
	} } }
	local explorer = Targets("ExplorerMode:fadeInCombat")
	check(Has(explorer, player) and Has(explorer, bar1) and Has(explorer, bar2),
		"an Explorer Mode condition shows the elements it fades", #explorer)
	check(not Has(explorer, pet), "an element Explorer Mode does not fade is left out")
	local allBars = Targets("ExplorerMode:fadeActionBars")
	check(#allBars == 2 and Has(allBars, bar1) and Has(allBars, bar2),
		"Fade ActionBars shows every bar, not bar one", #allBars)
	check(Targets("ExplorerMode:fadePlayerFrame")[1] == player,
		"an Explorer element toggle still shows that element")

	-- Nameplates: a friendly-only setting must not glow a hostile target.
	check(Targets("NamePlates:friendlyScale")[1] == friendlyPlate,
		"a friendly nameplate setting shows a friendly plate, not the enemy target")
	check(Targets("NamePlates:enemyScale")[1] == enemyPlate,
		"an enemy nameplate setting shows an enemy plate")
	check(Targets("NamePlates:hideFriendlyPlayerHealthBar")[1] == friendlyPlate,
		"a friendly player setting shows a friendly player's plate")
	-- Blizzard's own plate is there too, and carries none of the flags a
	-- friendly-only setting needs, so it must not be picked as a fallback.
	local savedNamePlateAPI = C_NamePlate
	local blizzardPlate = Frame(120, 24)
	C_NamePlate = { GetNamePlateForUnit = function() return { UnitFrame = blizzardPlate } end }
	local friendlyTarget = Request("NamePlates:friendlyTargetScale", "Friendly/player target size (%)")
	C_NamePlate = savedNamePlateAPI
	check(friendlyTarget and #friendlyTarget.targets == 0
		and friendlyTarget.explanation and friendlyTarget.explanation:find("Target a friendly", 1, true),
		"a friendly target setting with only an enemy targeted asks for a friendly target",
		friendlyTarget and friendlyTarget.explanation)
	check(Targets("NamePlates:nameplateTargetScale")[1] == enemyPlate,
		"the enemy target setting shows the targeted enemy")
	local distance = Request("NamePlates:maxDistance", "Maximum distance")
	check(distance and distance.kind == "explain" and #distance.targets == 0,
		"maximum distance is explained rather than pinned on one plate")
	check(Targets("NamePlates:castBarOffsetY")[1] == enemyPlate,
		"a setting every plate shares still shows the target plate")

	-- The cog, not the popup it opens.
	local cog, popup = Frame(32, 32), Frame(300, 40, false)
	S.modules.MicroMenu = { bar = popup, toggle = cog }
	check(Targets("MicroMenu:enabled")[1] == cog,
		"Show AzeriteUI Cog Wheel shows the cog, not its hidden popup")

	-- A closed tooltip has no place on screen.
	SetVisible(GameTooltip, false)
	local closedTip = Request("Tooltips:theme", "Set Tooltip Theme")
	check(closedTip and #closedTip.targets == 0 and closedTip.explanation,
		"a closed tooltip is explained, not outlined where it last was")
	SetVisible(GameTooltip, true)
	check(Targets("Tooltips:theme")[1] == GameTooltip, "a shown tooltip is outlined")

	check(touched == 0, "no semantic preview touches a frame it identifies", touched)

	Preview:Hide()
	for name, module in pairs(saved) do S.modules[name] = module end
	ns.ActiveNamePlates, _G.CompactRaidFrameManager = savedPlates, savedRaidBar
end

--------------------------------------------------------------------------
section("Quick Start and changed settings")
--------------------------------------------------------------------------
-- Phase 8. Two pages the option table does not have, drawn from settings that
-- live on other pages, each row bound to its real path. Under these stubs a
-- value written through a real setter differs from the stub module's default,
-- which is what lets a change be made and counted here.
do
	local Views = Kit.Views
	check(Views ~= nil, "Kit.Views exists")
	-- The stub locale answers every key with itself, as enUS does.
	local L = LibStub("AceLocale-3.0"):GetLocale(Addon)

	local function ValueControls()
		local out = {}
		for _, control in ipairs(Panel.page:GetControls()) do
			if control.kind ~= "header" and control.kind ~= "description" then
				out[#out + 1] = control
			end
		end
		return out
	end
	local function Find(label)
		for _, control in ipairs(Panel.page:GetControls()) do
			if control.labelText == label then return control end
		end
	end
	local function Headings()
		local out = {}
		for _, control in ipairs(Panel.page:GetControls()) do
			if control.kind == "header" then out[#out + 1] = control.labelText or "" end
		end
		return out
	end
	local function RailRow(key)
		for _, row in ipairs(Panel.railRows or {}) do
			if row:IsShown() and row.key == key then return row end
		end
	end

	-- Quick Start: first in the rail, so a first visit lands on it.
	check(Panel.pages[1] and Panel.pages[1].key == Views.QUICKSTART,
		"Quick Start is the first page in the rail", Panel.pages[1] and Panel.pages[1].key)
	check(Panel.railLayout[1] and Panel.railLayout[1].kind == "band"
		and Panel.railLayout[2] and Panel.railLayout[2].label == L["Quick Start"],
		"Quick Start leads the Setup band")
	local listedChanged = false
	for _, entry in ipairs(Panel.pages) do
		if entry.key == Views.CHANGED then listedChanged = true end
	end
	check(not listedChanged, "the Changed view is not a rail page")

	Panel.selected = nil
	Panel:Close()
	Panel:Open()
	check(Panel.selected == Views.QUICKSTART, "a first open lands on Quick Start", Panel.selected)

	-- Every Quick Start entry resolves on this client, to the setting it names.
	local rows = Views.CollectQuickStart(options, Panel.pages)
	local items, bar2 = {}, nil
	for _, entry in ipairs(rows) do
		if entry.option then
			items[#items + 1] = entry
			local moduleName = Defaults.ModuleNameFor(options, entry.path)
			if moduleName == "ActionBars" and entry.path[#entry.path] == "enabled" then bar2 = entry end
		end
	end
	check(#items == #Views.QuickStart, "every Quick Start setting is found on Retail",
		string.format("%d of %d", #items, #Views.QuickStart))
	local inBar2 = false
	for _, key in ipairs(bar2 and bar2.path or {}) do if key == "bar2" then inBar2 = true end end
	check(inBar2, "a Quick Start entry naming a bar gets that bar, not the first one it meets",
		bar2 and table.concat(bar2.path, "."))
	local pageLevel
	for _, entry in ipairs(items) do
		if entry.path[#entry.path] == "dimWhenInactive" then pageLevel = entry end
	end
	check(pageLevel and #pageLevel.path == 2,
		"an entry without a group gets the page-level setting", pageLevel and table.concat(pageLevel.path, "."))

	Panel:SelectPage(Views.QUICKSTART)
	check(Panel.pageTitle:GetText() == L["Quick Start"], "Quick Start names itself",
		Panel.pageTitle:GetText())
	check(#ValueControls() == #Views.QuickStart, "Quick Start draws a real control for each setting",
		#ValueControls())
	check(#Panel.page:GetSections() == 0, "Quick Start lists no sections in the rail",
		#Panel.page:GetSections())
	local trailed = false
	for _, heading in ipairs(Headings()) do
		if heading:find(" > ", 1, true) then trailed = true end
	end
	check(trailed, "a Quick Start heading names the page and section a setting lives in",
		table.concat(Headings(), " | "))

	-- A change made on Quick Start writes the real setting and is counted on
	-- that setting's own page, without the panel being refreshed. Under these
	-- stubs some settings already read as changed; only the difference counts.
	local before = Panel.totalChanged or 0
	print("  changed before the test: " .. before)
	local explorer = Find(L["Enable Explorer Mode"])
	check(explorer ~= nil, "Quick Start shows Enable Explorer Mode")
	if explorer then explorer:Fire(true) end
	check(S.modules.ExplorerMode.db.profile.enabled == true,
		"a Quick Start control writes the setting it stands for")
	check((Panel.totalChanged or 0) == before + 1,
		"the header tally counts the change at once",
		string.format("%d -> %d", before, Panel.totalChanged or 0))
	check(Panel.count:GetText():find(tostring(before + 1) .. " changed", 1, true),
		"the header says how many are changed", Panel.count:GetText())
	check(Panel.countButton:IsShown(), "with something changed, the tally is a way in")

	-- The gem, on a page with nothing changed before. Explorer Mode already
	-- carries one under these stubs, so it could not show a gem appearing.
	local chatPage
	for _, entry in ipairs(Panel.pages) do
		if Defaults.ModuleNameFor(options, { entry.key }) == "ChatFrames" then chatPage = entry.key end
	end
	local chatRow = RailRow(chatPage)
	check(chatRow and not chatRow.dot:IsShown(), "the Chat page starts without a gem")
	local fade = Find(L["Fade chat"])
	check(fade ~= nil, "Quick Start shows Fade Chat")
	if fade then fade:Fire(true) end
	check(chatRow and chatRow.dot:IsShown(), "a change on Quick Start lights its own page's gem at once")
	fade = Find(L["Fade chat"])
	if fade and fade.onRevert then fade.onRevert(fade) end
	check(chatRow and not chatRow.dot:IsShown(), "and putting it back puts the gem out")

	-- A change on an ordinary page is counted at once too. Group Frames binds the
	-- same module since the 2026-10-13 split, so take the first: Unit Frames.
	local unitsPage
	for _, entry in ipairs(Panel.pages) do
		if not unitsPage and Defaults.ModuleNameFor(options, { entry.key }) == "UnitFrames" then unitsPage = entry.key end
	end
	Panel:SelectPage(unitsPage)
	local castText = Find(L["Color cast spell text by state"])
	check(castText ~= nil, "Color Cast Spell Text By State is on the Unit Frames page")
	if castText then castText:Fire(true) end
	check((Panel.totalChanged or 0) == before + 2,
		"a change on its own page is counted without reopening", Panel.totalChanged)

	-- The Changed view: every changed setting, as controls, grouped by page.
	local cameFrom = Panel.selected
	Panel:ToggleChanged()
	check(Panel.selected == Views.CHANGED, "the tally opens the Changed view", Panel.selected)
	check(Panel.pageTitle:GetText() == L["Changed from default"], "the Changed view names itself",
		Panel.pageTitle:GetText())
	check(#ValueControls() == (Panel.totalChanged or 0),
		"the Changed view holds exactly the settings the tally counts",
		string.format("%d rows, %d counted", #ValueControls(), Panel.totalChanged or 0))
	check(Find(L["Enable Explorer Mode"]) and Find(L["Color cast spell text by state"]),
		"both changes are listed, from their different pages")
	check(Panel.countButton:IsShown(), "the tally stays a link while the view is open")

	-- Putting one back removes its row, and the tally follows.
	local row = Find(L["Enable Explorer Mode"])
	if row and row.onRevert then row.onRevert(row) end
	check(Find(L["Enable Explorer Mode"]) == nil, "a reverted setting leaves the Changed view")
	check((Panel.totalChanged or 0) == before + 1, "and the tally drops with it", Panel.totalChanged)
	check(Panel.pageDesc:GetText():find(tostring(before + 1), 1, true),
		"the view's own description keeps count", Panel.pageDesc:GetText())

	row = Find(L["Color cast spell text by state"])
	if row and row.onRevert then row.onRevert(row) end
	check((Panel.totalChanged or 0) == before, "both changes are put back", Panel.totalChanged)
	check(Panel.countButton:IsShown(), "the way back stays open")

	-- Under these stubs the real table always has settings that read as
	-- changed, so the empty case is shown on a table where nothing is.
	do
		local values = { flag = false }
		S.modules.ViewsProbe = { GetProfileDefaults = function() return { flag = false } end }
		local probePage = {
			name = "Probe Page", type = "group", order = 1,
			args = {
				flag = {
					name = "Probe Flag", type = "toggle", order = 1,
					get = function(info) return values[info[#info]] end,
					set = function(info, value) values[info[#info]] = value end
				}
			}
		}
		local probe = { type = "group", args = { probe = probePage } }
		Defaults.Bind(probePage, "ViewsProbe")
		local probePages = { { key = "probe", name = "Probe Page" } }

		local empty, none = Views.CollectChanged(probe, probePages)
		check(none == 0 and #empty == 1 and empty[1].kind == "description"
			and empty[1].label == L["Nothing here differs from its default."],
			"with nothing changed, the view says so rather than showing a blank page")

		values.flag = true
		local one, count = Views.CollectChanged(probe, probePages)
		check(count == 1 and one[1].kind == "header" and one[1].label == "Probe Page"
			and one[2].option and one[2].path[2] == "flag",
			"a page-level change is filed under its page's name")
		S.modules.ViewsProbe = nil
	end

	Panel:ToggleChanged()
	check(Panel.selected == cameFrom, "the tally leads back to the page you came from", Panel.selected)

	Panel:Close()
	Panel:Open(Views.CHANGED)
	check(Panel.selected == Views.CHANGED, "the panel can be opened straight onto a view", Panel.selected)
	Panel:SelectPage(cameFrom)

	-- A search owns the tally while it is up.
	Panel:ShowResults("scale")
	check(not Panel.countButton:IsShown(), "the tally is not a link during a search")
	Panel:ClearSearch()

	-- The Settings tab has no module defaults, so no view and no link.
	Panel:SetTab("settings")
	check(not Panel.countButton:IsShown(), "the Settings tab has no Changed view")
	local anyView = false
	for _, entry in ipairs(Panel.pages or {}) do if entry.view then anyView = true end end
	check(not anyView, "the Settings tab lists no views")
	Panel:SetTab("options")

	-- The view and the tally have to agree on the real table, not only on the
	-- two settings changed above.
	local _, rowsCounted = Views.CollectChanged(options, Panel.pages)
	local counted = 0
	for _, entry in ipairs(Panel.pages) do
		if not entry.view then counted = counted + Defaults.CountModified(options, { entry.key }) end
	end
	check(rowsCounted == counted, "the Changed view and the rail count the same settings",
		string.format("%d listed, %d counted", rowsCounted, counted))
end

--------------------------------------------------------------------------
section("Search")
--------------------------------------------------------------------------
for _, term in ipairs({ "player", "scale", "aura", "font", "minimap", "zzzznothing" }) do
	local ok3, err3 = pcall(function() Panel:ShowResults(term) end)
	check(ok3, "search '" .. term .. "'", err3)
end
check(pcall(function() Panel:ClearSearch() end), "clearing search restores the rail")

--------------------------------------------------------------------------
section("Section navigation")
--------------------------------------------------------------------------
-- A page of a hundred and fifty rows needs a way in. Flattening its sub-groups
-- was right, but it left nothing to navigate by until the rail listed them.
do
	local widest, widestName, widestSections = 0, nil, 0
	for _, entry in ipairs(Panel.pages or {}) do
		Panel:SelectPage(entry.key)
		local n = #Panel.page:GetControls()
		local sections = Panel.page:GetSections()
		if n > widest then
			widest, widestName, widestSections = n, entry.name, #sections
		end
	end
	print(string.format("  longest page: %s, %d rows in %d sections",
		widestName, widest, widestSections))

	check(widestSections > 1, "the longest page is divided into sections", widestSections)

	-- Offsets must climb, or a jump would land above where it came from.
	Panel:SelectPage("Unit Frames")
	local sections = Panel.page:GetSections()
	local climbing, last = true, -1
	for _, sec in ipairs(sections) do
		if sec.offset <= last then climbing = false end
		last = sec.offset
		if type(sec.label) ~= "string" or sec.label == "" then climbing = false end
	end
	check(climbing, "each section starts below the one before it")
	check(#(Panel.sectionRows or {}) > 0, "the rail lists them",
		#(Panel.sectionRows or {}))

	-- Frame positions cannot be read back outside the game, so the rail writes
	-- its layout down. Nothing may sit on top of anything else: the first cut of
	-- this drew each page's sections over the page row itself and left a gap the
	-- height of a row at the end, and every check still passed.
	local overlaps, gaps = {}, {}
	local previous
	for _, item in ipairs(Panel.railLayout or {}) do
		if previous then
			local bottom = previous.offset + previous.height
			if item.offset < bottom then
				overlaps[#overlaps + 1] = string.format("%s over %s", item.label, previous.label)
			elseif item.offset > bottom then
				gaps[#gaps + 1] = string.format("%s after %s (%d)",
					item.label, previous.label, item.offset - bottom)
			end
		end
		previous = item
	end

	check(#overlaps == 0, "nothing in the rail is drawn on top of anything else",
		table.concat(overlaps, ", "))
	check(#gaps == 0, "the rail has no holes in it", table.concat(gaps, ", "))

	-- And the scroll child has to be tall enough to hold all of it.
	if previous then
		check((Panel.railHeight or 0) >= previous.offset + previous.height,
			"the rail is tall enough for its contents",
			string.format("%d for %d", Panel.railHeight or 0, previous.offset + previous.height))
	end

	-- Sections are navigation, not headings: they keep the case they were
	-- written in rather than the shouting the page draws them with.
	local shouted = {}
	for _, item in ipairs(Panel.railLayout or {}) do
		if item.kind == "section" and item.label == item.label:upper()
			and item.label:lower() ~= item.label then
			shouted[#shouted + 1] = item.label
		end
	end
	check(#shouted == 0, "section names keep the case they were written in",
		table.concat(shouted, ", "))
end

--------------------------------------------------------------------------
section("Which section is showing")
--------------------------------------------------------------------------
-- Listing the sections is only half of it. Without a mark you can see where you
-- could go but not where you are.
do
	Panel:SelectPage("Action Bars")

	local sections = Panel.page:GetSections()
	local rows = Panel.sectionRows or {}
	check(#sections > 2, "the test page has sections to move between", #sections)

	local function activeLabel()
		for i = 1, #rows do
			if rows[i]:IsShown() and rows[i].active then return rows[i].label end
		end
	end

	-- At the top you are in the first section, not in none of them.
	Panel.contentScroll:SetVerticalScroll(0)
	Panel:UpdateActiveSection()
	local first = activeLabel()
	check(first ~= nil, "a page at the top is in its first section", tostring(first))

	-- Scrolling past each heading moves the mark, and never backwards.
	local seen = {}
	local wrong = {}
	for i, sec in ipairs(sections) do
		Panel.contentScroll:SetVerticalScroll(sec.offset + 1)

		local label = activeLabel()
		seen[#seen + 1] = label

		if label ~= sec.label then
			wrong[#wrong + 1] = string.format("at %s expected %s, got %s",
				sec.offset, tostring(sec.label), tostring(label))
		end
	end

	check(#wrong == 0, "scrolling to a heading marks that section",
		table.concat(wrong, " | "))

	-- A page that scrolls shows a scroll bar, so nobody takes the fold for the end.
	local bar = Panel.contentBar
	check(bar ~= nil and Panel.railBar ~= nil, "the page and the rail have scroll bars")
	if bar then
		bar:SetHeight(400)
		Panel.contentScroll:SetVerticalScroll(0)
		bar:Update()
		check(bar:IsShown(), "a long page shows its scroll bar")
		local range = Panel.contentScroll:GetVerticalScrollRange()
		Panel.contentScroll:SetVerticalScroll(range)
		bar:Update()
		check(math.abs((bar.offset or -1) - (400 - bar.thumb:GetHeight())) < 1,
			"at the end of the page the thumb is at the bottom", tostring(bar.offset))
		rawset(Panel.contentScroll, "scrollRange", 0)
		bar:Update()
		check(not bar:IsShown(), "a page that fits hides the bar")
		rawset(Panel.contentScroll, "scrollRange", nil)
	end

	-- Exactly one may be marked at a time.
	Panel.contentScroll:SetVerticalScroll(sections[2] and sections[2].offset + 1 or 40)
	local marked = 0
	for i = 1, #rows do
		if rows[i]:IsShown() and rows[i].active then marked = marked + 1 end
	end
	check(marked == 1, "exactly one section is marked", marked)

	-- The rail is on the far left, so the crumb says it again above the page.
	local crumbs, base = {}, nil
	Panel.contentScroll:SetVerticalScroll(0)
	base = Panel.crumbBase
	check(type(base) == "string" and base ~= "", "the page knows its own crumb", tostring(base))

	for _, sec in ipairs(sections) do
		Panel.contentScroll:SetVerticalScroll(sec.offset + 1)
		local want = base .. " > " .. sec.label
		if Panel.crumb:GetText() ~= want then
			crumbs[#crumbs + 1] = string.format("at %s wanted %q, got %q",
				sec.offset, want, tostring(Panel.crumb:GetText()))
		end
	end
	check(#crumbs == 0, "the crumb names the section being read",
		table.concat(crumbs, " | "))

	-- A mark you cannot see is not a mark. The rail scrolls to keep it in view.
	-- Squeezed to a height the rail cannot fit in, so there is something to
	-- scroll: on a tall window the whole list is visible and this proves nothing.
	local offscreen = {}
	local railHeight = 240
	Panel.railScroll:SetHeight(railHeight)

	for _, sec in ipairs(sections) do
		Panel.contentScroll:SetVerticalScroll(sec.offset + 1)

		local row
		for i = 1, #rows do
			if rows[i]:IsShown() and rows[i].active then row = rows[i] end
		end

		if row then
			local at = Panel.railScroll:GetVerticalScroll()
			local top, bottom = row.railOffset, row.railOffset + 19
			if top < at or bottom > at + railHeight then
				offscreen[#offscreen + 1] = string.format("%s at %d, rail at %d",
					row.label, top, at)
			end
		end
	end
	check(#offscreen == 0, "the rail scrolls the marked section into view",
		table.concat(offscreen, " | "))

	-- Searching replaces the page, so no section is the one being read.
	Panel:ShowResults("scale")
	Panel:UpdateActiveSection()
	local duringSearch = 0
	for i = 1, #rows do
		if rows[i]:IsShown() and rows[i].active then duringSearch = duringSearch + 1 end
	end
	check(duringSearch == 0, "no section is marked while searching", duringSearch)
	check(Panel.crumb:GetText() ~= base, "the crumb stops naming a section while searching",
		tostring(Panel.crumb:GetText()))
	Panel:ClearSearch()
	Panel.railScroll:SetHeight(RAIL_VIEWPORT)
end

--------------------------------------------------------------------------
section("The sections at the end of a page")
--------------------------------------------------------------------------
-- Reported from the game: clicking Arena Enemy Frames, Cast Bar or Class Power
-- under Unit Frame Settings leaves the mark on Boss Frames. They are the last
-- sections on the page and a scroll frame stops at the end of its content, so
-- their headings can never reach the top of the view. You are looking straight
-- at Arena Enemy Frames and the rail says Boss Frames.
--
-- The page is right to stop where it does. The rule for the mark is what is
-- wrong: "the last heading past the top" has nothing to say about the sections
-- stranded below the last scroll position.
--
-- This is about the click doing what it says, so it clicks: the rail row's own
-- OnClick, not SetVerticalScroll.
do
	local unmarked, offscreen, tails = {}, {}, 0

	for _, entry in ipairs(Panel.pages) do
		Panel:SelectPage(entry.key)

		local rows = Panel.sectionRows or {}
		local sections = Panel.page:GetSections()
		local range = Panel.contentScroll:GetVerticalScrollRange()

		for i, sec in ipairs(sections) do
			local row = rows[i]
			if row and row:IsShown() then
				if sec.offset > range then tails = tails + 1 end

				row:GetScript("OnClick")(row)

				local marked
				for j = 1, #rows do
					if rows[j]:IsShown() and rows[j].active then marked = rows[j].label end
				end
				if marked ~= sec.label then
					unmarked[#unmarked + 1] = string.format("%s / clicked %s, marked %s",
						entry.key, sec.label, tostring(marked))
				end

				-- Marking something you cannot see would be a worse lie than
				-- marking the wrong one, so the heading has to be on screen.
				local at = Panel.contentScroll:GetVerticalScroll()
				local top = sec.offset - at
				if top < 0 or top >= VIEWPORT then
					offscreen[#offscreen + 1] = string.format("%s / %s sits %d into a %d view",
						entry.key, sec.label, top, VIEWPORT)
				end
			end
		end
	end

	print(string.format("  %d section headings cannot be brought to the top of their page", tails))
	check(tails > 0, "some sections really are past the last scroll position", tails)
	check(#unmarked == 0, "clicking a section marks the section you clicked",
		table.concat(unmarked, " | "))
	check(#offscreen == 0, "and the section it marks is on screen",
		table.concat(offscreen, " | "))

	-- The mark is pinned only while the page is stuck at its end. Scroll back up
	-- and the ordinary rule takes over again, or the rail would be stale.
	Panel:SelectPage("Unit Frames")
	local rows, sections = Panel.sectionRows, Panel.page:GetSections()
	local last = #sections
	rows[last]:GetScript("OnClick")(rows[last])
	check(rows[last].active == true, "the last section can be marked at all")

	Panel.contentScroll:SetVerticalScroll(sections[1].offset)
	check(rows[1].active == true and rows[last].active ~= true,
		"scrolling back up hands the mark over again",
		tostring(rows[1].active) .. "/" .. tostring(rows[last].active))

	-- Away from the end, a section that can be scrolled to the top needs no
	-- pin and must not keep one: the reader has moved and the rail follows.
	local reachable
	local range = Panel.contentScroll:GetVerticalScrollRange()
	for i, sec in ipairs(sections) do
		if sec.offset > 0 and sec.offset < range - VIEWPORT then reachable = i end
	end
	check(reachable ~= nil, "the page has a section in its middle", tostring(reachable))

	if reachable then
		rows[reachable]:GetScript("OnClick")(rows[reachable])
		check(rows[reachable].active == true, "clicking a reachable section marks it")

		-- Back up by less than a view, so its heading is still on screen below.
		Panel.contentScroll:SetVerticalScroll(sections[reachable].offset - 40)
		check(rows[reachable].active ~= true,
			"and scrolling up out of it hands the mark back",
			tostring(rows[reachable].active))
	end

	-- A page too short to scroll is the same problem with no scrolling at all:
	-- every section is on screen, no heading will ever pass the top, and the
	-- ordinary rule can only ever answer "the first one". A window tall enough
	-- to hold a whole page reaches that state - so does a short page in a normal
	-- window, which is why it is worth checking.
	Panel.contentScroll:SetHeight(20000)

	local shortPages = {}
	for _, entry in ipairs(Panel.pages) do
		Panel:SelectPage(entry.key)
		if Panel.contentScroll:GetVerticalScrollRange() <= 0 and #Panel.page:GetSections() > 1 then
			shortPages[#shortPages + 1] = entry.key
		end
	end

	check(#shortPages >= 2, "there are pages that do not scroll at all", #shortPages)

	local shortPage = shortPages[1]
	if shortPage and shortPages[2] then
		local r = Panel.sectionRows

		-- Leave a live mark on one page, then walk to another. Nothing about the
		-- second page's scroll position can dislodge a pin - it does not scroll -
		-- so if changing page does not clear it, the new page opens on the wrong
		-- section. This is the only place that shows it.
		Panel:SelectPage(shortPage)
		r[2]:GetScript("OnClick")(r[2])
		check(r[2].active == true, "a section is marked before leaving the page")

		Panel:SelectPage(shortPages[2])
		check(r[1].active == true and r[2].active ~= true,
			"a page you have just opened marks its own first section",
			tostring(r[1].active) .. "/" .. tostring(r[2].active))

		Panel:SelectPage(shortPage)
		r[2]:GetScript("OnClick")(r[2])
		check(r[2].active == true,
			"a section on a page that does not scroll can still be marked",
			shortPage .. ": " .. tostring(r[1].active) .. "/" .. tostring(r[2].active))

		r[1]:GetScript("OnClick")(r[1])
		check(r[1].active == true and r[2].active ~= true,
			"and the mark moves back when another is asked for",
			tostring(r[1].active) .. "/" .. tostring(r[2].active))
	end

	Panel.contentScroll:SetHeight(VIEWPORT)
end

--------------------------------------------------------------------------
section("The rail drawer closes")
--------------------------------------------------------------------------
-- Maintainer: clicking the category you already have open should close its
-- drawer. Opening a different one is not the only way to shut the first.
do
	local function shownSections()
		local n = 0
		for _, row in ipairs(Panel.sectionRows or {}) do
			if row:IsShown() then n = n + 1 end
		end
		return n
	end

	local function pageRow(key)
		for _, row in ipairs(Panel.railRows or {}) do
			if row:IsShown() and row.key == key then return row end
		end
	end

	Panel:SelectPage("Unit Frames")
	local open = shownSections()
	check(open > 2, "the open page shows its sections", open)

	local row = pageRow("Unit Frames")
	check(row ~= nil, "the open page has a row in the rail")

	row:GetScript("OnClick")(row)
	check(shownSections() == 0, "clicking it again closes the drawer", shownSections())
	check(Panel.selected == "Unit Frames", "and leaves you on the page", tostring(Panel.selected))

	-- The rail has to shrink with it, or the list ends in a hole.
	local collapsedHeight = Panel.railHeight
	row:GetScript("OnClick")(row)
	check(shownSections() == open, "clicking once more opens it again", shownSections())
	check(Panel.railHeight > collapsedHeight, "the rail is shorter while it is closed",
		string.format("%d closed, %d open", collapsedHeight, Panel.railHeight))

	-- And moving to another page opens that one's drawer rather than staying shut.
	row:GetScript("OnClick")(row)
	Panel:SelectPage("Action Bars")
	check(shownSections() > 2, "a different page opens its own drawer", shownSections())

	local previous = Panel.railLayout
	check(previous ~= nil, "the rail still records its layout")
end

--------------------------------------------------------------------------
section("Search on the page")
--------------------------------------------------------------------------
-- Results belong where there is room for them, and the rail must survive.
do
	Panel:ShowResults("scale")
	check(Panel.searching == true, "searching takes over the page")
	check(#Panel.page:GetControls() == 0, "the page's own rows stand down",
		#Panel.page:GetControls())

	check(Panel.pageTitle:GetText() ~= "", "the heading says what is being searched")

	-- The rail still offers every page while a search is up.
	local railShown = 0
	for _, entry in ipairs(Panel.pages or {}) do railShown = railShown + 1 end
	check(railShown > 0, "the rail still lists the pages", railShown)

	-- And leaving a result returns to a real page.
	Panel:ClearSearch()
	check(Panel.searching ~= true, "clearing the search hands the page back")
	check(#Panel.page:GetControls() > 0, "the page draws its rows again",
		#Panel.page:GetControls())
end

--------------------------------------------------------------------------
section("The Settings tab")
--------------------------------------------------------------------------
-- The window's own settings, and the changelog, on a tab of their own at the
-- bottom of the rail. They are not settings for the interface, and the theme
-- picker filed under Profiles was the proof that putting them there confuses
-- everyone including the code.
do
	check(#(Panel.tabs or {}) == 2, "there are two tabs", #(Panel.tabs or {}))

	local labels = {}
	for _, button in ipairs(Panel.tabs or {}) do
		labels[#labels + 1] = button.text:GetText()
	end
	check(table.concat(labels, "/") == "Options/Settings", "and they are named",
		table.concat(labels, "/"))

	-- Where we were on the Options tab, to come back to.
	Panel:SelectPage("Unit Frames")
	local wasOn = Panel.selected

	local selectedTabs = 0
	for _, button in ipairs(Panel.tabs) do
		if button.selected then selectedTabs = selectedTabs + 1 end
	end
	check(selectedTabs == 1, "exactly one tab is selected", selectedTabs)

	----------------------------------------------------------------
	-- Over to Settings
	----------------------------------------------------------------
	local settingsTab = Panel.tabs[2]
	settingsTab:GetScript("OnClick")(settingsTab)

	check(Panel.tab == "settings", "clicking the tab switches to it", Panel.tab)
	check(settingsTab.selected == true, "and the tab shows as selected")
	check(Panel.tabs[1].selected ~= true, "and the other one does not")

	local keys = {}
	for _, entry in ipairs(Panel.pages or {}) do keys[#keys + 1] = entry.key end
	check(table.concat(keys, ",") == "appearance,changelog",
		"the rail lists the window's own pages", table.concat(keys, ","))

	-- The window's own settings are not the addon's, so the bands say so.
	local bands = {}
	for _, item in ipairs(Panel.railLayout or {}) do
		if item.kind == "band" then bands[#bands + 1] = item.label end
	end
	check(table.concat(bands, "/") == "Options Panel/About",
		"under bands of its own", table.concat(bands, "/"))

	-- The gems mean "differs from the module default", and these have no module.
	-- Counting reads every setting on a page, so it should not even be asked.
	local gems = 0
	for _, row in ipairs(Panel.railRows or {}) do
		if row:IsShown() and row.dot:IsShown() then gems = gems + 1 end
	end
	check(gems == 0, "nothing on this tab carries a changed gem", gems)

	local counted = 0
	local realCount = Kit.Defaults.CountModified
	Kit.Defaults.CountModified = function(...) counted = counted + 1 return realCount(...) end

	Panel.changedByPage = {}
	Panel:BuildRail()
	check(counted == 0, "and nothing is counted to find that out", counted)

	Kit.Defaults.CountModified = realCount

	----------------------------------------------------------------
	-- Appearance
	----------------------------------------------------------------
	Panel:SelectPage("appearance")

	local kinds = {}
	local rounded = STYLE == "rounded"
	local settingIcons, windowIcon = 0, false
	for _, control in ipairs(Panel.page:GetControls()) do
		kinds[control.kind] = (kinds[control.kind] or 0) + 1
		if control.settingIcon and control.settingIcon:IsShown() then settingIcons = settingIcons + 1 end
		if control.key == "windowHeader" then windowIcon = control.icon:IsShown() end
	end
	check(settingIcons == (rounded and 5 or 0), "Appearance draws all five setting icons", settingIcons)
	check(windowIcon == rounded, "Window header follows the panel's icon style")
	check((settingsTab.icon and settingsTab.icon:IsShown() or false) == rounded,
		"the Settings tab follows the panel's icon style")
	check((kinds.select or 0) >= 1, "the theme picker is drawn", kinds.select)
	check((kinds.range or 0) >= 1, "the opacity slider is drawn", kinds.range)
	check((kinds.execute or 0) >= 1, "the reset button is drawn", kinds.execute)

	-- Picking a theme has to repaint this window. It used to call
	-- Window:SetTheme, which repainted the old one and left this one alone.
	check(type(Panel.SetTheme) == "function", "the panel can set its own theme")

	local before = Kit.GetTheme()
	local painted = 0
	local realApply = Panel.ApplyTheme
	Panel.ApplyTheme = function(self, ...) painted = painted + 1 return realApply(self, ...) end

	Panel:SetTheme(before == "dark" and "light" or "dark")
	check(painted > 0, "and setting it repaints the window", painted)
	check(Kit.GetTheme() ~= before, "and the theme actually changed", Kit.GetTheme())

	Panel.ApplyTheme = realApply
	Panel:SetTheme(before)

	----------------------------------------------------------------
	-- Changelog
	----------------------------------------------------------------
	Panel:SelectPage("changelog")

	local changelogIcons = 0
	for _, control in ipairs(Panel.page:GetControls()) do
		if control.settingIcon and control.settingIcon:IsShown() then changelogIcons = changelogIcons + 1 end
	end
	check(changelogIcons == (rounded and 1 or 0), "Changelog draws the What's New setting icon", changelogIcons)

	local versions = Panel.page:GetSections()
	check(#versions >= 5, "the changelog lists its releases in the rail", #versions)
	check(versions[1] and versions[1].label:match("^%d+%.%d+"),
		"and the newest release is first",
		versions[1] and versions[1].label or "none")

	-- A paragraph keeps its words on control.text; only a row with a label has a
	-- control.label. Reading the wrong one said every note was blank.
	local notes, empty = 0, 0
	for _, control in ipairs(Panel.page:GetControls()) do
		if control.kind == "description" then
			notes = notes + 1
			local text = control.text and control.text:GetText() or ""
			if text == "" then empty = empty + 1 end
		end
	end
	print(string.format("  %d releases, %d notes", #versions, notes))
	check(notes >= 20, "the notes themselves are on the page", notes)
	check(empty == 0, "and none of them are blank", empty)

	-- Markdown marks would show up as literal asterisks and backticks.
	local marked = {}
	for _, release in ipairs(ns.Changelog or {}) do
		for _, group in ipairs(release.groups or {}) do
			for _, text in ipairs(group.items or {}) do
				if text:match("%*") or text:match("`") then
					marked[#marked + 1] = text:sub(1, 40)
				end
			end
		end
	end
	check(#marked == 0, "no markdown survives into the game",
		table.concat(marked, " | "))

	----------------------------------------------------------------
	-- The generator, on input the real file does not happen to contain
	----------------------------------------------------------------
	-- The 12 releases that ship use ** and backticks but no single-* italics,
	-- so the rule that strips those had nothing to prove itself against. This
	-- feeds the generator a release that uses every mark at once.
	do
		local fixture = SP .. "/changelog_fixture.md"
		local built = SP .. "/changelog_built.lua"

		local f = io.open(fixture, "w")
		f:write([[
# Changelog

## 9.9.9-Test (2026-01-02) - A **Bold** Title

### Fixed

- **Bold lead.** Body with *italics*, a `code span` and a [link](http://example.com),
  continued on a second line.
- A plain note.

### Internal

- Another one.
]])
		f:close()

		local saved = arg
		arg = { "--source", fixture, "--target", built, "--releases", "5" }

		local chunk = loadfile(root .. "/Tools/BuildChangelog.lua")
		check(chunk ~= nil, "the changelog generator loads")

		if chunk then
			local quiet = print
			print = function() end
			local built_ok = pcall(chunk)
			print = quiet
			arg = saved

			check(built_ok, "and runs over a fixture")

			local data = { }
			local loaded = loadfile(built)
			check(loaded ~= nil, "and writes loadable Lua")

			if loaded then
				loaded("Test", data)

				local release = data.Changelog and data.Changelog[1]
				check(release ~= nil, "the fixture release is read back")
				check(release and release.version == "9.9.9-Test", "with its version",
					release and release.version)
				check(release and release.title == "A Bold Title",
					"and a title with no marks left in", release and release.title)

				local all = {}
				for _, group in ipairs(release and release.groups or {}) do
					for _, text in ipairs(group.items) do all[#all + 1] = text end
				end
				check(#all == 3, "every note is kept", #all)

				local joined = table.concat(all, " ")
				check(not joined:match("%*"), "no asterisk survives", joined:match("%*[^%s]*"))
				check(not joined:match("`"), "no backtick survives")
				check(not joined:match("%["), "no link brackets survive")
				check(joined:match("italics"), "the words inside the marks are kept")
				check(joined:match("continued on a second line"),
					"and a note that wraps is joined up")
			end
		end
	end

	----------------------------------------------------------------
	-- Back again
	----------------------------------------------------------------
	local optionsTab = Panel.tabs[1]
	optionsTab:GetScript("OnClick")(optionsTab)

	check(Panel.tab == "options", "clicking the other tab goes back", Panel.tab)
	check(Panel.selected == wasOn, "and lands on the page you left",
		tostring(Panel.selected) .. " wanted " .. tostring(wasOn))

	local backKeys = 0
	for _, entry in ipairs(Panel.pages or {}) do backKeys = backKeys + 1 end
	check(backKeys > 10, "and the rail lists the addon's pages again", backKeys)

	-- The window's own settings must not also be on a page of the addon's.
	Panel:SelectPage("profiles")
	local strays = {}
	for _, control in ipairs(Panel.page:GetControls()) do
		local text = (control.label and control.label:GetText())
			or (control.text and control.text:GetText()) or ""
		if text == "Theme" or text == "Background Opacity" or text == "OPTIONS PANEL" then
			strays[#strays + 1] = text
		end
	end
	check(#strays == 0, "the theme and opacity have left the profile page",
		table.concat(strays, ", "))

	Panel:SelectPage(wasOn)
end

--------------------------------------------------------------------------
section("Text that does not fit")
--------------------------------------------------------------------------
-- Reported from the game: a help line clipped to one line ending in an
-- ellipsis, and the changelog drawing its releases on top of one another. Both
-- are the same thing - a row asked how tall it is before anything knows how
-- wide it is - so both are checked the same way: every row has to be at least
-- as tall as the text inside it.
do
	local short, tall = {}, 0

	-- Both tabs. The changelog is where this went most wrong, and it is not on
	-- the tab the panel opens on - selecting one of its pages from the Options
	-- tab silently renders nothing, which is how an earlier draft of this check
	-- passed on an empty page.
	for _, tab in ipairs({ "options", "settings" }) do
		Panel:SetTab(tab)
		check(Panel.tab == tab, "the " .. tab .. " tab is up to be walked", Panel.tab)

		for _, entry in ipairs(Panel.pages) do
			Panel:SelectPage(entry.key)
			check(#Panel.page:GetControls() > 0, tab .. "/" .. entry.key .. " draws something",
				#Panel.page:GetControls())

			for _, item in ipairs(Panel.page.layout or {}) do
				if item.textHeight and item.textHeight > 0 then
					if item.textHeight > 13 then tall = tall + 1 end
					if item.height < item.textHeight then
						short[#short + 1] = string.format("%s / %s: %dpx row, %dpx of text",
							entry.key, tostring(item.label):sub(1, 30), item.height, item.textHeight)
					end
				end
			end
		end
	end

	print(string.format("  %d rows carry more than one line of text", tall))
	check(tall > 20, "there really is text that has to wrap", tall)
	check(#short == 0, "no row is shorter than the text inside it",
		table.concat(short, " | "))

	-- Rows are placed one after another, so a row that is too short does not
	-- overlap the next by itself - the text spills over it. This catches the
	-- placement going wrong as well.
	Panel:SetTab("settings")
	Panel:SelectPage("changelog")
	check(#Panel.page:GetControls() > 40, "the changelog page is a long one",
		#Panel.page:GetControls())

	local overlaps, previous = {}, nil
	for _, item in ipairs(Panel.page.layout or {}) do
		if previous and item.offset < previous.offset + previous.height then
			overlaps[#overlaps + 1] = string.format("%s over %s",
				tostring(item.label):sub(1, 24), tostring(previous.label):sub(1, 24))
		end
		previous = item
	end
	check(#overlaps == 0, "the changelog does not draw on top of itself",
		table.concat(overlaps, " | "))

	----------------------------------------------------------------
	-- A narrower window re-wraps
	----------------------------------------------------------------
	local wide = Panel.page.content:GetHeight()
	check(wide > 200, "the changelog has a real height to compare", wide)

	-- Through the resize handler, not by calling Layout directly. Nothing used
	-- to re-lay the page out when the window changed width, and a test that
	-- calls Layout itself cannot see that.
	local resized = Panel.contentScroll:GetScript("OnSizeChanged")
	check(resized ~= nil, "the page reacts to its scroll frame changing size")

	Panel.contentScroll:SetWidth(360)
	resized(Panel.contentScroll, 360)
	local narrow = Panel.page.content:GetHeight()

	check(narrow > wide, "a narrower page is a taller one",
		string.format("%d wide, %d narrow", wide, narrow))

	Panel.contentScroll:SetWidth(PAGE_WIDTH)
	resized(Panel.contentScroll, PAGE_WIDTH)
	check(Panel.page.content:GetHeight() == wide, "and widening it back gives the height back",
		string.format("%d, was %d", Panel.page.content:GetHeight(), wide))

	----------------------------------------------------------------
	-- The help line
	----------------------------------------------------------------
	Panel:SetTab("options")
	Panel:SelectPage("Unit Frames")

	local shortest, longest
	for _, control in ipairs(Panel.page:GetControls()) do
		if control.helpText then
			if not longest or #control.helpText > #longest.helpText then longest = control end
			if not shortest or #control.helpText < #shortest.helpText then shortest = control end
		end
	end

	check(longest ~= nil and shortest ~= nil, "the page has help lines of both lengths")

	if longest and shortest and #longest.helpText > #shortest.helpText * 2 then
		check(longest:GetHeight() > shortest:GetHeight(),
			"a long help line makes its row taller",
			string.format("%d vs %d", longest:GetHeight(), shortest:GetHeight()))
	end

	check(longest and longest.help:GetText() == longest.helpText,
		"the row is given the whole help text, not a trimmed one")

	-- Giving the row the whole string is not enough on its own: a FontString
	-- with word wrap off clips it to one line and ends in an ellipsis, which is
	-- what was reported. These read back what SetWordWrap and SetMaxLines were
	-- called with.
	check(longest and longest.help.wraps == true, "and the help line wraps rather than clipping",
		tostring(longest and longest.help.wraps))
	check(longest and longest.help.maxLines == 2, "to at most two lines",
		tostring(longest and longest.help.maxLines))

	-- However tall the row, the tooltip carries all of it.
	check(longest and longest.textArea ~= nil, "the text column takes the mouse")
	check(longest and longest.textArea:GetScript("OnEnter") ~= nil,
		"and has something to show on hover")

	local shown = {}
	GameTooltip.AddLine = function(self, text) shown[#shown + 1] = text end
	longest.textArea:GetScript("OnEnter")(longest.textArea)

	check(#shown == 2, "the tooltip carries the label and the help", #shown)
	check(shown[2] == longest.helpText, "and the help in full, however much fits on the row")
end

--------------------------------------------------------------------------
section("Opacity, theme and scale")
--------------------------------------------------------------------------
do
	----------------------------------------------------------------
	-- Changing the theme after the opacity
	----------------------------------------------------------------
	-- Reported from the game: change the opacity, then the theme, and the
	-- background keeps the colour it had until the opacity is nudged again.
	Kit.SetOpacity(0.5)
	Panel:SetTheme("azerite")
	local azerite = { Panel.frame:GetBackdropColor() }

	Panel:SetTheme("light")
	local light = { Panel.frame:GetBackdropColor() }

	check(light[1] ~= nil, "the window is painted at all", tostring(light[1]))
	check(light[1] ~= azerite[1],
		"changing the theme repaints the background straight away",
		string.format("%.3f then %.3f", azerite[1] or -1, light[1] or -1))

	check(math.abs((light[4] or 0) - Kit.WindowColor[4]) < .001,
		"and paints it at the opacity that was already set",
		string.format("%.3f painted, %.3f wanted", light[4] or -1, Kit.WindowColor[4]))

	check((light[4] or 1) < 0.6, "which is still the reduced one", light[4])

	----------------------------------------------------------------
	-- 100% means opaque
	----------------------------------------------------------------
	for _, key in ipairs(({ Kit.GetThemeChoices() }) [2] or { "azerite", "dark", "light", "class" }) do
		Kit.SetTheme(key)
		Kit.SetOpacity(1)
		check(math.abs(Kit.WindowColor[4] - 1) < .001,
			"100% is fully opaque under " .. key, Kit.WindowColor[4])
	end

	-- And the layering survives it: a backdrop on the window is not more solid
	-- than the window, and an inset is not more solid than the backdrop.
	Kit.SetTheme("azerite")
	Kit.SetOpacity(1)
	-- Strictly less, not equal. Setting all three to the slider's value would
	-- pass a "no more solid than" check while throwing away the depth the theme
	-- is drawn with.
	check(Kit.BackdropColor[4] < Kit.WindowColor[4],
		"a backdrop is less solid than the window it sits on",
		string.format("%.3f on %.3f", Kit.BackdropColor[4], Kit.WindowColor[4]))
	check(Kit.InsetColor[4] < Kit.BackdropColor[4],
		"and an inset less than the backdrop",
		string.format("%.3f in %.3f", Kit.InsetColor[4], Kit.BackdropColor[4]))

	-- The bottom of the slider is still see-through.
	Kit.SetOpacity(Kit.MinOpacity)
	check(Kit.WindowColor[4] < .35, "and the bottom of the slider is not",
		Kit.WindowColor[4])
	Kit.SetOpacity(1)

	----------------------------------------------------------------
	-- Scale
	----------------------------------------------------------------
	check(type(Panel.SetPanelScale) == "function", "the panel can be scaled")

	Panel:SetPanelScale(1.2)
	check(math.abs(Panel.frame:GetScale() - 1.2) < .001, "the window takes the scale",
		Panel.frame:GetScale())
	check(math.abs(Panel:GetPanelScale() - 1.2) < .001, "and reads it back", Panel:GetPanelScale())
	check(ns.db.global.optionsScale == 1.2, "and remembers it", ns.db.global.optionsScale)

	-- Out of range is clamped, not accepted: a window at 10% cannot be clicked
	-- back to a readable size.
	Panel:SetPanelScale(9)
	check(Panel.frame:GetScale() <= Panel.MaxScale + .001, "too large is clamped",
		Panel.frame:GetScale())
	Panel:SetPanelScale(0.01)
	check(Panel.frame:GetScale() >= Panel.MinScale - .001, "too small is clamped",
		Panel.frame:GetScale())

	Panel:SetPanelScale(1)
	Panel:SetTheme("azerite")
end

--------------------------------------------------------------------------
section("The window's own edge")
--------------------------------------------------------------------------
-- Phase 7, the half of it that is not art: the casing is drawn the way the
-- tooltip's is, above everything the window holds, and the fill underneath it
-- takes the alpha the slider asks for. kit_harness checks the numbers against
-- the tooltip's own layout data; this checks what the window did with them.
--
-- Both styles draw the casing this way. Rounded swaps only its edge file and
-- the fill's overhang, so every check below holds for each.
do
	local fill = Panel.frame:GetBackdrop()
	local wantFill = (STYLE == "classic") and Kit.WindowFill or Kit.Look.WindowFill
	local wantCasing = (STYLE == "classic") and Kit.WindowCasing or Kit.Look.CasingBackdrop
	check(fill == wantFill, "the window is painted with the fill backdrop")
	check(fill and fill.edgeFile == nil,
		"which carries no border of its own", fill and fill.edgeFile)

	check(Panel.casing ~= nil, "the casing is a frame of its own")
	check(Panel.casing and Panel.casing:GetBackdrop() == wantCasing,
		"drawn with the casing backdrop")

	-- Above everything. A backdrop's border is on the BORDER layer of its own
	-- frame, which puts it under every child frame the window has - the header,
	-- the rail, the footer, a control's own inset. That is what made the border
	-- read as something the window was drawn over.
	local frames = {
		Panel.contentScroll, Panel.railScroll, Panel.page.content,
		Panel.searchBox, Panel.searchBackdrop, Panel.previewStatus, Panel.countButton
	}
	for _, row in ipairs(Panel.railRows) do frames[#frames + 1] = row end
	for _, tab in ipairs(Panel.tabs or {}) do frames[#frames + 1] = tab end
	for _, control in ipairs(Panel.page:GetControls()) do
		frames[#frames + 1] = control.frame
		if control.area then frames[#frames + 1] = control.area end
		if control.revert then frames[#frames + 1] = control.revert end
	end

	local deepest = 0
	for _, f in ipairs(frames) do
		if f and f.GetFrameLevel then deepest = math.max(deepest, f:GetFrameLevel() or 0) end
	end

	local casingLevel = Panel.casing and Panel.casing:GetFrameLevel() or 0
	check(#frames > 20, "there is a window's worth of frames to be above", #frames)
	check(casingLevel > deepest, "the casing is above everything the window holds",
		casingLevel .. " over " .. deepest)

	-- A control nests several levels below its row, and a page can be rebuilt
	-- with deeper ones than are on screen right now, so the gap is deliberately
	-- much larger than the deepest thing measured above.
	check(casingLevel - Panel.frame:GetFrameLevel() >= 20,
		"with room to spare for controls that nest deeper",
		casingLevel - Panel.frame:GetFrameLevel())

	-- Raising the window moves its level, and the casing has to go with it. The
	-- game re-levels children on a raise; Panel:Open asks for it explicitly, and
	-- this is that ask.
	local was = Panel.frame:GetFrameLevel()
	Panel.frame:SetFrameLevel(was + 100)
	Panel:RaiseCasing()
	check(Panel.casing:GetFrameLevel() == casingLevel + 100,
		"raising the window takes the casing with it", Panel.casing:GetFrameLevel())

	-- And opening the window is where that has to be asked for: Panel:Open
	-- raises it, which moves its level out from under the casing.
	Panel.casing:SetFrameLevel(0)
	Panel:Open()
	check(Panel.casing:GetFrameLevel() > Panel.frame:GetFrameLevel() + 20,
		"opening the window puts the casing back above it",
		Panel.casing:GetFrameLevel() .. " over " .. Panel.frame:GetFrameLevel())

	Panel.frame:SetFrameLevel(was)
	Panel:RaiseCasing()

	-- The casing hangs outside the window, so the clamp has to be told, or the
	-- window can be dragged until its own border is off the screen.
	local l, r, t, b = Panel.frame:GetClampRectInsets()
	local outset = Kit.WindowOutset
	check(l == -outset.left and r == outset.right and t == outset.top and b == -outset.bottom,
		"the clamp knows how far the casing hangs out",
		string.format("%s/%s/%s/%s", tostring(l), tostring(r), tostring(t), tostring(b)))

	-- Untinted under every theme. Tinting this art is what turned the sculpted
	-- bronze edge grey, and a theme that re-tinted it would undo the whole thing.
	local _, themeOrder = Kit.GetThemeChoices()
	for _, key in ipairs(themeOrder) do
		Panel:SetTheme(key)
		local cr, cg, cb, ca = Panel.casing:GetBackdropBorderColor()
		check(cr == 1 and cg == 1 and cb == 1 and ca == 1,
			"the casing stays untinted under " .. key,
			string.format("%s,%s,%s,%s", tostring(cr), tostring(cg), tostring(cb), tostring(ca)))
	end
	Panel:SetTheme("azerite")

	-- And 100% on the slider reaches the window as alpha 1.
	Kit.SetOpacity(1)
	Panel:ApplyTheme()
	local _, _, _, alpha = Panel.frame:GetBackdropColor()
	check(alpha == 1, "at 100% the fill is painted fully opaque", alpha)

	Kit.SetOpacity(0.5)
	Panel:ApplyTheme()
	local _, _, _, half = Panel.frame:GetBackdropColor()
	check(half and half < 0.55 and half > 0.45, "and the slider thins it out", half)

	Kit.SetOpacity(1)
	Panel:ApplyTheme()
end

--------------------------------------------------------------------------
section("The window style")
--------------------------------------------------------------------------
-- Rounded (Look.lua) is AzeriteUI's own borders with round corners, a shadow,
-- a rail well and sculpted rules. Classic is the window as it was.
do
	local Look = Kit.Look
	check(Panel.rounded == (STYLE == "rounded"), "the window was built in the " .. STYLE .. " style")

	if (STYLE == "rounded") then
		check(Look.CasingBackdrop.edgeSize == Kit.WindowCasing.edgeSize,
			"the rounded casing is drawn at the casing's own edge size")
		check(Look.InsetBackdrop.edgeSize == Kit.InsetBackdrop.edgeSize,
			"and the well at the inset's")
		check(Panel.railWell and Panel.railWell:GetBackdrop() == Look.InsetBackdrop, "the rail is a well")
		check(Panel.railWell and Panel.railWell:GetFrameLevel() < Panel.railScroll:GetFrameLevel(),
			"below the rows that scroll in it")
		check(Panel.railEdge == nil, "which replaces the rail's dividing line")
		check(Panel.searchBackdrop:GetBackdrop() == Look.InsetBackdrop, "the search box is the same inset")
		check(#Panel.chromeRules == 2, "the top and bottom bands are ruled off", #Panel.chromeRules)
		check(Panel.shadow and Panel.shadow:GetFrameLevel() < Panel.frame:GetFrameLevel(),
			"the shadow sits below the window")

		-- The well is tinted like the inset it replaces, under every theme.
		local _, themeOrder = Kit.GetThemeChoices()
		for _, key in ipairs(themeOrder) do
			Panel:SetTheme(key)
			local r, g, b = Panel.railWell:GetBackdropBorderColor()
			local want = Kit.BorderIdle
			check(r == want[1] and g == want[2] and b == want[3], "the well takes the border colour under " .. key)
		end
		Panel:SetTheme("azerite")

		if (not Look.PageIconsAvailable) then
			local icons = 0
			for _, row in ipairs(Panel.railRows) do if row.icon then icons = icons + 1 end end
			check(icons == 0, "no page icons until the art ships", icons)
		end
	else
		check(Panel.railWell == nil and Panel.railEdge ~= nil, "the rail keeps its line")
		check(Panel.shadow == nil and #Panel.chromeRules == 0, "and nothing else is added")
	end

	-- Every page has a cell, and no shipped page falls back to the generic one.
	local generic = {}
	for _, entry in ipairs(Panel.pages or {}) do
		if (Look.PageIconFor(entry.key) == "generic") then generic[#generic + 1] = entry.key end
	end
	check(#generic == 0, "every page in the rail has its own icon cell", table.concat(generic, ", "))

	-- Section icons: every motif named has a cell on its sheet, and the open
	-- page's sections show theirs in the rail and on their headings.
	local missing = {}
	for key, icon in pairs(Look.SectionIcons) do
		local pageIcon = icon:match("^page:(.+)$")
		if (pageIcon and Look.PageIconCells[pageIcon] == nil) or (not pageIcon and Look.SectionIconCells[icon] == nil) then
			missing[#missing + 1] = key .. "=" .. icon
		end
	end
	check(#missing == 0, "every section icon names a real cell", table.concat(missing, ", "))
	-- Exercise the same texture instances through repeated theme switches.
	-- This catches an atlas that only changes when a page is reopened.
	do
		local theme = Kit.GetTheme()
		local page, section = {}, {}
		for _, texture in ipairs({ page, section }) do
			function texture:SetTexture(file) self.file = file end
			function texture:SetTexCoord(...) self.coords = { ... } end
		end
		Look.SetPageIcon(page, "Themes")
		Look.SetSectionIcon(section, "mageTheme")
		local coords = section.coords
		for _, key in ipairs({ "light", "dark", "light", "azerite" }) do
			Kit.SetTheme(key)
			local suffix = key == "light" and "-light" or ""
			check(page.file == Kit.GetMedia("options-pages" .. suffix)
				and section.file == Kit.GetMedia("options-sections" .. suffix),
				"existing page and section icons use the " .. key .. " atlas")
			check(section.coords == coords, "theme switch preserves icon coordinates: " .. key)
		end
		Kit.SetTheme(theme)
	end
	check(Look.SectionIconFor("bar7") == "actionbar" and Look.SectionIconFor("someNewThing") == nil,
		"numbered bars share a motif, and an unknown section gets none")
	if (Panel.rounded and Look.PageIconsAvailable) then
		local unitFrames = "Unit Frames"
		Panel:SelectPage(unitFrames)
		local withIcon, rows = {}, 0
		for _, row in ipairs(Panel.sectionRows or {}) do
			if (row:IsShown()) then
				rows = rows + 1
				if (row.icon and row.icon:IsShown()) then withIcon[#withIcon + 1] = row.label end
			end
		end
		check(rows > 0 and #withIcon >= 8, "Unit Frames' sections show their icons in the rail",
			string.format("%d of %d", #withIcon, rows))
		local headed = 0
		for _, control in ipairs(Panel.page:GetControls()) do
			if (control.kind == "header" and control.major and control.icon and control.icon:IsShown()) then
				headed = headed + 1
			end
		end
		check(headed == #withIcon, "each of those headings carries the same icon", headed .. " vs " .. #withIcon)
	end

	-- The shipped atlas must reach every visible page row, including Settings.
	-- Classic deliberately keeps its original rail without page icons.
	local previousTab = Panel.tab
	for _, tab in ipairs({ "options", "settings" }) do
		Panel:SetTab(tab)
		local visible, missing, unexpected = 0, 0, 0
		for _, row in ipairs(Panel.railRows or {}) do
			if (row:IsShown()) then
				visible = visible + 1
				if (not row.icon or not row.icon:IsShown()) then missing = missing + 1 end
				if (row.icon) then unexpected = unexpected + 1 end
			end
		end
		check(visible > 0, tab .. " has page rows to check")
		if (STYLE == "rounded" and Look.PageIconsAvailable) then
			check(missing == 0, "every " .. tab .. " page row shows its icon", missing)
		else
			check(unexpected == 0, tab .. " keeps its rail without page icons", unexpected)
		end
	end
	Panel:SetTab(previousTab)

	-- The style is a choice that waits for a reload. Choosing it stores it and
	-- asks; it does not rebuild anything under the open window.
	local style = Kit.PanelOptions.GetTable().args.appearance.args.windowStyle
	check(style ~= nil, "Appearance offers the window style")
	local values = style and style.values() or {}
	check(values.rounded and values.classic, "with both styles to choose from")
	check(style and style.get() == STYLE, "and shows the one in use", style and style.get())
	local other = (STYLE == "rounded") and "classic" or "rounded"
	style.set(nil, other)
	check(ns.db.global.optionsWindowStyle == other, "choosing one stores it", ns.db.global.optionsWindowStyle)
	check(Panel.rounded == (STYLE == "rounded"), "without rebuilding the open window")
	style.set(nil, STYLE)
	check(ns.db.global.optionsWindowStyle == STYLE, "and choosing back stores that",
		ns.db.global.optionsWindowStyle)
end

--------------------------------------------------------------------------
section("Changes made in combat")
--------------------------------------------------------------------------
-- Phase 10. The footer has promised since Phase 3 that settings which move or
-- rebuild frames wait until combat ends, and until now nothing waited: the
-- write went straight through and the line was decoration.
do
	local Combat = Kit.Combat
	check(Combat ~= nil, "the combat queue exists")

	check(Combat.watcher and Combat.watcher:IsEventRegistered("PLAYER_REGEN_ENABLED"),
		"and listens for the end of combat itself, so a closed panel still applies")

	local store = { enabled = false, size = 7 }
	local ran = 0

	S.modules.CombatTest = {
		GetProfileDefaults = function() return { enabled = false, size = 3 } end
	}

	local group = {
		name = "Combat test", type = "group", order = 1,
		args = {
			enabled = { name = "Combat Toggle", type = "toggle", order = 1,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end },
			size = { name = "Combat Range", type = "range", order = 2,
				min = 1, max = 10, step = 1,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end },
			action = { name = "Combat Action", type = "execute", order = 3,
				func = function() ran = ran + 1 end }
		}
	}
	local combatOptions = { type = "group", args = { combat = group } }
	Kit.Defaults.Bind(group, "CombatTest")

	local content = CreateFrame("Frame", nil, UIParent)
	content:SetWidth(600)

	local combatPage = Renderer:CreatePage(content)
	-- Wired like the real page, so the footer is reached the way it is in game.
	combatPage.OnChanged = function(_, path) Panel:OnSettingChanged(path) end
	combatPage:Show(combatOptions, { "combat" })

	local Find = function(label)
		for _, control in ipairs(combatPage:GetControls()) do
			if control.labelText == label then return control end
		end
	end

	----------------------------------------------------------------
	-- Out of combat nothing changes
	----------------------------------------------------------------
	Find("Combat Toggle"):Fire(true)
	check(store.enabled == true, "out of combat a setting is written straight away", store.enabled)
	check(Combat:Count() == 0, "with nothing queued", Combat:Count())
	check(Find("Combat Toggle").pending ~= true, "and no row marked as waiting")

	----------------------------------------------------------------
	-- In combat it waits
	----------------------------------------------------------------
	store.enabled = false
	InCombatLockdown = function() return true end
	combatPage:Show(combatOptions, { "combat" })

	Find("Combat Toggle"):Fire(true)
	check(store.enabled == false, "in combat the setting is not written", store.enabled)
	check(Combat:Count() == 1, "the change is held instead", Combat:Count())

	local toggle = Find("Combat Toggle")
	check(toggle:GetValue() == true,
		"and the control goes on showing what was chosen", toggle:GetValue())
	check(toggle.pending == true, "the row says it is waiting")
	check(toggle.waiting:IsShown() == true, "with the waiting mark drawn")

	-- The gem reads the profile, which has not changed, so the two marks cannot
	-- both be right. A row that is waiting says so.
	local range = Find("Combat Range")
	check(range.gem:IsShown() == true, "a changed setting shows its gem before it is touched")
	range:Fire(9)

	range = Find("Combat Range")
	check(Combat:Count() == 2, "a second setting queues behind the first", Combat:Count())
	check(range.waiting:IsShown() == true, "the row it was changed on is marked waiting")
	check(range.gem:IsShown() == false, "and the gem stands down while it waits")
	check(range.revert:IsShown() == true, "the revert arrow stays reachable")

	-- A slider dragged across its range is one held change, not forty.
	range:Fire(4)
	range = Find("Combat Range")
	check(Combat:Count() == 2, "the same setting changed again is still one held change",
		Combat:Count())
	check(range:GetValue() == 4, "showing the last value chosen", range:GetValue())

	-- An action waits too, and does not run.
	Find("Combat Action"):Fire(true)
	check(ran == 0, "an execute action does not run in combat", ran)
	check(Combat:Count() == 3, "it is held like anything else", Combat:Count())
	check(Find("Combat Action").waiting:IsShown() == true, "and its row is marked")

	-- The footer, which is the whole point of the phase.
	check(Panel.combatText:IsShown() == true, "the footer notice is up")
	check(Panel.combatText:GetText():find("3 changes are waiting", 1, true) ~= nil,
		"and counts what is waiting", Panel.combatText:GetText())

	-- The window's own settings are never held: they change nothing the game
	-- protects, and holding them would be a lie in the other direction.
	check(Combat:ShouldQueue(Kit.PanelOptions.GetTable()) == false,
		"the panel's own settings are written in combat")
	check(Combat:ShouldQueue(options) == true, "the addon's settings are not")

	----------------------------------------------------------------
	-- Reverting a held change
	----------------------------------------------------------------
	range = Find("Combat Range")
	range.onRevert(range)
	range = Find("Combat Range")
	check(range:GetValue() == 3, "reverting in combat shows the default it will go back to",
		range:GetValue())
	check(store.size == 7, "without writing it yet", store.size)
	check(Combat:Count() == 3, "and it is still one held change for that setting",
		Combat:Count())

	----------------------------------------------------------------
	-- Combat ends
	----------------------------------------------------------------
	InCombatLockdown = function() return false end

	-- Through the queue's own event handler rather than by calling the flush,
	-- because "it happens when combat ends" is a claim about that wiring.
	local handler = Combat.watcher:GetScript("OnEvent")
	check(type(handler) == "function", "the queue has something to do when combat ends")
	handler(Combat.watcher, "PLAYER_REGEN_ENABLED")

	check(store.enabled == true, "the toggle lands", store.enabled)
	check(store.size == 3, "the reverted slider lands on its default", store.size)
	check(ran == 1, "the action runs once", ran)
	check(Combat:Count() == 0, "and the queue is empty", Combat:Count())
	check(Panel.combatText:IsShown() == false, "the footer notice goes away")

	combatPage:Show(combatOptions, { "combat" })
	check(Find("Combat Toggle").pending ~= true, "no row is left marked as waiting")

	----------------------------------------------------------------
	-- One bad setter must not strand the changes queued behind it
	----------------------------------------------------------------
	local landed = 0
	Combat:Queue({ "combat", "bad" }, "Bad", true, true, function() error("nope") end)
	Combat:Queue({ "combat", "good" }, "Good", true, true, function() landed = landed + 1 end)

	local ok2, bad2 = Combat:Flush()
	check(ok2 == 1 and bad2 == 1, "a setter that throws is counted and the rest still apply",
		string.format("%d applied, %d failed", ok2, bad2))
	check(landed == 1, "the change behind it landed", landed)

	Combat:Clear()
	Panel:UpdateCombatNotice()
end

--------------------------------------------------------------------------
section("The keyboard")
--------------------------------------------------------------------------
-- Phase 12. The thing worth checking hardest is the thing that is *not* done:
-- a shown frame with EnableKeyboard(true) receives every key the player
-- presses, so a config window that listened while it merely happened to be
-- open would eat the movement keys.
do
	Panel:SelectPage(Panel.pages[1] and Panel.pages[1].key)
	Panel:ClearKeyboardFocus()

	check(Panel:GetKeyboardFocus() == nil, "the window starts with the keyboard nowhere")
	check(Panel.keyboardHost == nil, "and nothing listening for keys")

	-- Every frame the window owns, asked directly: is anything listening?
	local listening = 0
	local frames = { Panel.frame, Panel.contentScroll, Panel.railScroll, Panel.page.content,
		Panel.casing, Panel.previewStatus, Panel.countButton }
	for _, row in ipairs(Panel.railRows) do frames[#frames + 1] = row end
	for _, control in ipairs(Panel.page:GetControls()) do frames[#frames + 1] = control.frame end
	for _, f in ipairs(frames) do
		if (f and f.IsKeyboardEnabled and f:IsKeyboardEnabled()) then listening = listening + 1 end
	end
	check(listening == 0, "no frame of the window listens until it is asked to", listening)

	----------------------------------------------------------------
	-- Tab out of the search box is the way in
	----------------------------------------------------------------
	local tab = Panel.searchBox:GetScript("OnTabPressed")
	check(type(tab) == "function", "Tab in the search box does something")

	tab(Panel.searchBox)
	local kind = Panel:GetKeyboardFocus()
	check(kind == "rail", "Tab from the search box steps into the rail", kind)
	check(Panel.keyboardHost ~= nil, "and something is listening now")
	check(Panel.keyboardHost:IsKeyboardEnabled() == true, "on the row the keyboard is on")

	----------------------------------------------------------------
	-- What is taken from the game, and what is handed back
	----------------------------------------------------------------
	-- The stub records what SetPropagateKeyboardInput was told, because this is
	-- a claim about exactly that call. Inside the ring, a letter searches - the
	-- same bargain a focused edit box already makes in this game - but only the
	-- keys the window has a use for are taken, and only while it is on.
	local Propagated = function(key)
		local host = Panel.keyboardHost
		Panel:OnKey(key)
		return host.propagateValue
	end

	check(Propagated("F1") ~= false, "a key the window has no use for reaches the game")
	check(Propagated("F5") ~= false, "and so does another")

	Panel:ClearKeyboardFocus()
	tab(Panel.searchBox)
	check(Propagated("TAB") == false, "Tab is taken by the window")

	Panel:ClearKeyboardFocus()
	tab(Panel.searchBox)
	check(Propagated("ENTER") == false, "and so is Enter")

	Panel:ClearKeyboardFocus()
	tab(Panel.searchBox)
	check(Propagated("W") == false, "a letter is taken, because it searches")

	-- ...and the moment the ring is let go, every key is the game's again.
	Panel.searchBox:SetText("")
	Panel:ClearSearch()
	Panel:ClearKeyboardFocus()
	check(Panel.keyboardHost == nil, "nothing is listening once the ring is let go")

	----------------------------------------------------------------
	-- Walking the window
	----------------------------------------------------------------
	Panel:ClearKeyboardFocus()
	tab(Panel.searchBox)

	-- Tab is the search box's own script while the caret is in it, and the
	-- window's OnKeyDown everywhere else, so pressing it means one of two
	-- things depending on where the ring stands. As it does in the game.
	local PressTab = function()
		if (not Panel.keyboardHost) then
			tab(Panel.searchBox)
		else
			Panel:OnKey("TAB")
		end
	end

	local _, firstRow = Panel:GetKeyboardFocus()
	Panel:OnKey("DOWN")
	local kind2, secondRow = Panel:GetKeyboardFocus()
	check(kind2 == "rail" and secondRow == firstRow + 1,
		"Down moves to the next page in the rail", tostring(secondRow))

	Panel:OnKey("UP")
	local _, backRow = Panel:GetKeyboardFocus()
	check(backRow == firstRow, "and Up moves back", tostring(backRow))

	-- ...and stops there. The stop above the first rail row is the search box,
	-- which is a different list; arrowing off the end of one into another is
	-- not navigation, and Tab is what crosses between them.
	Panel:OnKey("UP")
	local kindUp, stillRow = Panel:GetKeyboardFocus()
	check(kindUp == "rail" and stillRow == firstRow,
		"Up at the top of the rail stays in the rail", tostring(kindUp))

	-- Tab walks the whole window: the rail, then the page. Up and Down do not.
	local seen = {}
	for i = 1, 400 do
		PressTab()
		local k = Panel:GetKeyboardFocus()
		seen[k] = (seen[k] or 0) + 1
		if (seen.control) then break end
	end
	check(seen.control ~= nil, "Tab reaches the page's own controls")

	-- Enter on a control does what a click does.
	local kind3, index3 = Panel:GetKeyboardFocus()
	check(kind3 == "control", "the keyboard is on a control", kind3)

	local control = Panel.page:GetControls()[index3]
	check(control.focused == true, "which is marked as the one the keyboard is on")
	check(control.focusEdge:IsShown() == true, "with a mark that is drawn")

	----------------------------------------------------------------
	-- A toggle, activated and nudged with the keyboard alone
	----------------------------------------------------------------
	local toggle
	for i, c in ipairs(Panel.page:GetControls()) do
		if (c.kind == "toggle" and not c.disabled and not toggle) then toggle = { c, i } end
	end

	if (toggle) then
		local stops = 0
		for i = 1, 400 do
			PressTab()
			local k, index = Panel:GetKeyboardFocus()
			stops = i
			if (k == "control" and index == toggle[2]) then break end
		end

		local was = toggle[1]:GetValue()
		Panel:OnKey("ENTER")
		local now = Panel.page:GetControls()[toggle[2]]

		check(now and now:GetValue() ~= was,
			"Enter on a toggle changes it, as a click would", tostring(now and now:GetValue()))

		-- Put it back the same way.
		Panel:OnKey("ENTER")
		now = Panel.page:GetControls()[toggle[2]]
		check(now and now:GetValue() == was, "and again puts it back", tostring(now and now:GetValue()))
		check(stops > 0, "reached by Tab alone", stops)
	end

	----------------------------------------------------------------
	-- Typing goes to the search, and Escape hands the keyboard back
	----------------------------------------------------------------
	Panel.searchBox:SetText("")
	Panel:OnKey("Z")
	check(Panel.searchBox:GetText() == "z", "a letter typed anywhere in the ring searches",
		Panel.searchBox:GetText())
	check(Panel:GetKeyboardFocus() == "search", "and the keyboard follows it to the box")

	Panel.searchBox:SetText("")
	Panel:ClearSearch()

	Panel:ClearKeyboardFocus()
	tab(Panel.searchBox)
	check(Panel:GetKeyboardFocus() ~= nil, "the ring is up again")

	Panel:OnKey("ESCAPE")
	check(Panel:GetKeyboardFocus() == nil, "Escape gives the keyboard back to the game")
	check(Panel.keyboardHost == nil, "and nothing is left listening")

	-- Closing the window must do the same, whatever the keyboard was on.
	tab(Panel.searchBox)
	local closing = Panel.frame:GetScript("OnHide")
	if (closing) then closing(Panel.frame) end
	check(Panel.keyboardHost == nil, "closing the window stops it listening too")

	Panel:Open()
end

--------------------------------------------------------------------------
section("Asking first, and refusing")
--------------------------------------------------------------------------
-- Phase 11. An option table can carry `confirm` and `validate`; Config has
-- resolved both since Phase 1 and nothing called either, so Delete Profile
-- deleted on one click and an invalid profile name was accepted in silence.
do
	local POPUP = "AZERITEUI_OPTIONS_CONFIRM"

	local Popup = function() return S.popups[#S.popups] end
	local Answer = function(accepted)
		local dialog = StaticPopupDialogs[POPUP]
		if (not dialog) then return end
		if (accepted) then
			if (dialog.OnAccept) then dialog.OnAccept() end
		elseif (dialog.OnCancel) then
			dialog.OnCancel()
		end
	end

	local store = { armed = false, name = "ok" }
	local ran = 0

	S.modules.ConfirmTest = {
		GetProfileDefaults = function() return { armed = false, name = "ok" } end
	}

	local group = {
		name = "Confirm test", type = "group", order = 1,
		args = {
			-- Ace3 resolves a confirm function's returned string as the question.
			armed = { name = "Armed", type = "toggle", order = 1,
				confirm = function() return "Really do the thing?" end,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end },
			-- `confirm = true` carries no words, so they come from name and desc.
			generic = { name = "Generic", type = "toggle", order = 2,
				desc = "What it does.",
				confirm = true,
				get = function() return false end,
				set = function() end },
			-- A string names a method on a handler this option does not have.
			-- Ace3 errors; the panel asks anyway rather than act unasked.
			broken = { name = "Broken", type = "toggle", order = 5,
				confirm = "NoSuchMethod",
				get = function() return false end,
				set = function(info, value) store.brokenWritten = true end },
			name = { name = "Name", type = "input", order = 3,
				validate = function(info, value)
					if (value == "") then return "That name is empty." end
					if (value == "taken") then return false end
					return true
				end,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end },
			act = { name = "Act", type = "execute", order = 4,
				confirm = "Run it?",
				func = function() ran = ran + 1 end }
		}
	}
	local confirmOptions = { type = "group", args = { confirm = group } }
	Kit.Defaults.Bind(group, "ConfirmTest")

	local content = CreateFrame("Frame", nil, UIParent)
	content:SetWidth(600)

	local confirmPage = Renderer:CreatePage(content)
	confirmPage:Show(confirmOptions, { "confirm" })

	local Find = function(label)
		for _, control in ipairs(confirmPage:GetControls()) do
			if control.labelText == label then return control end
		end
	end

	----------------------------------------------------------------
	-- Confirming
	----------------------------------------------------------------
	local before = #S.popups

	-- Activated rather than fired: a click flips the control *and* calls back,
	-- so the control is already showing the new value while the question is up.
	-- Firing alone would leave nothing for a cancel to put back, and the check
	-- below would pass against a control that never moved.
	Find("Armed"):Activate()

	check(#S.popups == before + 1, "a setting that asks first shows the question",
		#S.popups - before)
	check(Popup().text == "Really do the thing?", "in the words the option gave",
		Popup() and Popup().text)
	check(store.armed == false, "and nothing is written while it is being asked",
		store.armed)

	check(Find("Armed"):GetValue() == true,
		"the control shows what was clicked while the question is up",
		Find("Armed"):GetValue())

	Answer(false)
	check(store.armed == false, "cancelling writes nothing", store.armed)
	check(Find("Armed"):GetValue() == false,
		"and the control goes back to what it was", Find("Armed"):GetValue())

	Find("Armed"):Activate()
	Answer(true)
	check(store.armed == true, "accepting writes it", store.armed)

	-- `confirm = true` has no words of its own, so the panel supplies them.
	before = #S.popups
	Find("Generic"):Fire(true)
	check(#S.popups == before + 1, "a bare confirm still asks")
	check(Popup().text:find("Generic", 1, true) ~= nil,
		"and the question names the setting", Popup() and Popup().text)
	check(Popup().text:find("What it does.", 1, true) ~= nil,
		"and says what it does, as Ace3 words it", Popup() and Popup().text)
	Answer(false)

	-- A confirm that cannot be resolved must not become "no need to ask".
	before = #S.popups
	Find("Broken"):Fire(true)
	check(#S.popups == before + 1, "a confirm that cannot be resolved still asks")
	check(store.brokenWritten == nil, "and writes nothing meanwhile", store.brokenWritten)
	Answer(false)

	-- An action, which is what the Profiles page is mostly made of.
	before, ran = #S.popups, 0
	Find("Act"):Fire(true)
	check(#S.popups == before + 1, "an action asks too")
	check(ran == 0, "and does not run until it is answered", ran)
	Answer(true)
	check(ran == 1, "then runs once", ran)

	-- There being no room to ask is not permission to act.
	local realShow = StaticPopup_Show
	StaticPopup_Show = function() return nil end
	store.armed = false
	Find("Armed"):Fire(true)
	check(store.armed == false, "a question that cannot be shown writes nothing", store.armed)
	StaticPopup_Show = realShow

	----------------------------------------------------------------
	-- Refusing
	----------------------------------------------------------------
	store.name = "ok"
	confirmPage:Show(confirmOptions, { "confirm" })

	Find("Name"):Fire("")
	local nameRow = Find("Name")
	check(store.name == "ok", "a refused value is not written", store.name)
	check(nameRow.errorText == "That name is empty.",
		"and the row carries the reason it was refused", nameRow.errorText)
	check(nameRow.help:GetText() == "That name is empty.",
		"where the help line is read", nameRow.help:GetText())
	check(nameRow.help:IsShown() == true, "and it is drawn")

	-- `false` is a refusal with no reason given, which still has to say
	-- something rather than look like nothing happened.
	nameRow:Fire("taken")
	nameRow = Find("Name")
	check(store.name == "ok", "a bare refusal is not written either", store.name)
	check(nameRow.errorText ~= nil and nameRow.errorText ~= "",
		"and still says something", nameRow.errorText)

	nameRow:Fire("fine")
	nameRow = Find("Name")
	check(store.name == "fine", "an acceptable value is written", store.name)
	check(nameRow.errorText == nil, "and the refusal is cleared", nameRow.errorText)

	-- A refusal is never queued for combat: it never became a change.
	InCombatLockdown = function() return true end
	local queued = Kit.Combat:Count()
	Find("Name"):Fire("")
	check(Kit.Combat:Count() == queued, "a refused value is not held for combat either",
		Kit.Combat:Count())
	Kit.Combat:Clear()
	InCombatLockdown = function() return false end

	----------------------------------------------------------------
	-- The page this was really about
	----------------------------------------------------------------
	-- Deleting a profile is the one click in this window that destroys
	-- something. Driven through the real options table, on the real page.
	local deletes = 0
	local realDelete = ns.DeleteProfile
	ns.DeleteProfile = function(...) deletes = deletes + 1 return realDelete(...) end

	Panel:SelectPage("profiles")

	local deleteRow
	for _, control in ipairs(Panel.page:GetControls()) do
		-- The locale stub answers with the key, so this is the shipped label.
		if (control.labelText == "Delete") then deleteRow = control end
	end

	check(deleteRow ~= nil, "the Profiles page has its Delete button")
	if (deleteRow) then
		before = #S.popups
		deleteRow:Fire(true)
		check(#S.popups == before + 1, "deleting a profile asks first")
		check(deletes == 0, "and deletes nothing until it is answered", deletes)

		Answer(false)
		check(deletes == 0, "cancelling keeps the profile", deletes)

		deleteRow:Fire(true)
		Answer(true)
		check(deletes == 1, "accepting deletes it", deletes)
	end

	ns.DeleteProfile = realDelete
	Panel:SelectPage(Panel.pages[1] and Panel.pages[1].key)
end

--------------------------------------------------------------------------
section("A type the panel cannot draw")
--------------------------------------------------------------------------
-- The trap that says so, which is all this section used to be about: color,
-- keybinding and multiselect are drawn for real now (see the section below),
-- so the type that has to be caught here is one nobody has thought of.
do
	local group = {
		type = "group",
		name = "Undrawable",
		args = {
			ordinary = { type = "toggle", name = "An ordinary toggle", order = 1,
				get = function() return true end, set = function() end },
			odd = { type = "cheese", name = "Some Cheese", order = 2,
				get = function() return 1 end, set = function() end }
		}
	}

	local entries = Renderer:Collect(group, group, {})
	check(#entries == 2, "nothing is dropped on the floor", #entries)

	local named = 0
	for _, entry in ipairs(entries) do
		if entry.unsupported then
			named = named + 1
			check(entry.unsupported == "cheese",
				"the line names the type it wanted", entry.unsupported)
			check(entry.label:match("cheese") ~= nil,
				"and says so where it would have been drawn", entry.label)
		end
	end
	check(named == 1, "a type with no control of ours still says so", named)

	-- And the ordinary toggle beside it is untouched.
	local ordinary = 0
	for _, entry in ipairs(entries) do
		if entry.kind == "toggle" then ordinary = ordinary + 1 end
	end
	check(ordinary == 1, "a type we can draw is still drawn", ordinary)
end

--------------------------------------------------------------------------
section("Colour, keybinding and multiselect")
--------------------------------------------------------------------------
-- Phase 9. No page uses any of these today, which is what made them dangerous
-- and is also why every check here runs against a table built for the purpose.
do
	local store = { tint = { 1, 1, 1, 1 }, bind = nil, many = { alpha = true, beta = false } }

	S.modules.TypesTest = {
		GetProfileDefaults = function()
			return { tint = { 1, 1, 1, 1 }, bind = nil, many = { alpha = true, beta = false } }
		end
	}

	local group = {
		name = "Types test", type = "group", order = 1,
		args = {
			tint = { name = "Tint", type = "color", order = 1, hasAlpha = true,
				get = function() return store.tint[1], store.tint[2], store.tint[3], store.tint[4] end,
				set = function(info, r, g, b, a) store.tint = { r, g, b, a } end },
			bind = { name = "Bind", type = "keybinding", order = 2,
				get = function() return store.bind end,
				set = function(info, value) store.bind = value end },
			many = { name = "Many", type = "multiselect", order = 3,
				values = { alpha = "Alpha", beta = "Beta" },
				get = function(info, key) return store.many[key] end,
				set = function(info, key, value) store.many[key] = value end }
		}
	}
	local typeOptions = { type = "group", args = { types = group } }
	Kit.Defaults.Bind(group, "TypesTest")

	local content = CreateFrame("Frame", nil, UIParent)
	content:SetWidth(600)

	local typePage = Renderer:CreatePage(content)
	typePage:Show(typeOptions, { "types" })

	local Find = function(label)
		for _, control in ipairs(typePage:GetControls()) do
			if control.labelText == label then return control end
		end
	end

	local kinds = {}
	for _, control in ipairs(typePage:GetControls()) do
		kinds[control.kind] = (kinds[control.kind] or 0) + 1
	end

	check(kinds.color == 1, "a colour setting draws a colour control", kinds.color)
	check(kinds.keybinding == 1, "a keybinding setting draws a keybinding control",
		kinds.keybinding)

	----------------------------------------------------------------
	-- Colour
	----------------------------------------------------------------
	local tint = Find("Tint")
	local r, g, b, a = tint:GetValue()
	check(r == 1 and g == 1 and b == 1 and a == 1, "the swatch reads the setting's colour",
		string.format("%s,%s,%s,%s", tostring(r), tostring(g), tostring(b), tostring(a)))
	check(tint.hasAlpha == true, "and knows it has an alpha to show")

	-- Four values out of the picker, four values into the setter.
	tint:Fire(0.2, 0.4, 0.6, 0.8)
	check(store.tint[1] == 0.2 and store.tint[4] == 0.8,
		"a colour is written as four values, not one",
		table.concat({ tostring(store.tint[1]), tostring(store.tint[4]) }, ","))

	tint = Find("Tint")
	check(tint.modified == true, "and the row is marked as changed", tint.modified)

	-- Held for combat, a colour has to come back as a colour.
	InCombatLockdown = function() return true end
	Find("Tint"):Fire(0.9, 0.1, 0.1, 1)
	local heldTint = Find("Tint")
	local hr, _, _, ha = heldTint:GetValue()
	check(store.tint[1] == 0.2, "a colour changed in combat is not written yet", store.tint[1])
	check(hr == 0.9 and ha == 1, "but the swatch shows what was chosen",
		string.format("%s,%s", tostring(hr), tostring(ha)))
	Kit.Combat:Clear()
	InCombatLockdown = function() return false end

	----------------------------------------------------------------
	-- Keybinding
	----------------------------------------------------------------
	typePage:Show(typeOptions, { "types" })

	local bind = Find("Bind")
	check(bind.text:GetText() ~= "", "an unbound keybinding says so rather than being blank",
		bind.text:GetText())

	local listen = bind.box:GetScript("OnClick")
	check(type(listen) == "function", "clicking a keybinding does something")

	listen(bind.box)
	check(bind.listening == true, "it listens for the next key")
	check(bind.box:IsKeyboardEnabled() == true, "and takes the keyboard while it does")

	local record = bind.box:GetScript("OnKeyDown")
	record(bind.box, "LSHIFT")
	check(bind.listening == true, "a modifier on its own is not a binding")

	record(bind.box, "F")
	check(store.bind == "F", "the key pressed becomes the binding", store.bind)

	bind = Find("Bind")
	check(bind.listening ~= true, "and it stops listening once it has one")
	check(bind.box:IsKeyboardEnabled() == false, "handing the keyboard back",
		bind.box:IsKeyboardEnabled())
	check(bind.text:GetText() == "F", "the button shows the binding", bind.text:GetText())

	-- Escape clears it, which is the only way to unbind.
	listen(bind.box)
	bind.box:GetScript("OnKeyDown")(bind.box, "ESCAPE")
	check(store.bind == nil, "Escape clears the binding", tostring(store.bind))

	----------------------------------------------------------------
	-- Multiselect
	----------------------------------------------------------------
	typePage:Show(typeOptions, { "types" })

	local alpha, beta = Find("Alpha"), Find("Beta")
	check(alpha ~= nil and beta ~= nil, "a multiselect draws one row per value")
	check(alpha.kind == "toggle" and beta.kind == "toggle", "each of them a toggle")

	local heading = 0
	for _, control in ipairs(typePage:GetControls()) do
		if (control.kind == "header" and control.labelText == "Many") then heading = heading + 1 end
	end
	check(heading == 1, "under a heading naming the setting they belong to", heading)

	check(alpha:GetValue() == true and beta:GetValue() == false,
		"each row reads its own key")

	beta:Fire(true)
	check(store.many.beta == true, "and writes its own key", tostring(store.many.beta))
	check(store.many.alpha == true, "without touching the others", tostring(store.many.alpha))

	beta = Find("Beta")
	check(beta.modified == true, "a key that differs from its default is marked", beta.modified)
	check(Find("Alpha").modified == false, "and one that does not, is not")

	-- Reverting one key puts that key back, not the whole table.
	store.many.alpha = false
	typePage:Show(typeOptions, { "types" })
	local row = Find("Alpha")
	row.onRevert(row)
	check(store.many.alpha == true, "reverting one key restores that key",
		tostring(store.many.alpha))
	check(store.many.beta == true, "and leaves the others alone", tostring(store.many.beta))

	-- Two keys of one setting changed in combat are two held changes, not one
	-- that overwrote the other.
	store.many.alpha, store.many.beta = true, false
	typePage:Show(typeOptions, { "types" })

	InCombatLockdown = function() return true end
	Kit.Combat:Clear()

	Find("Alpha"):Fire(false)
	Find("Beta"):Fire(true)
	check(Kit.Combat:Count() == 2, "two keys of one setting are two held changes",
		Kit.Combat:Count())
	check(Find("Alpha"):GetValue() == false and Find("Beta"):GetValue() == true,
		"each showing its own choice")

	InCombatLockdown = function() return false end
	Kit.Combat:Flush()
	check(store.many.alpha == false and store.many.beta == true,
		"and both land when combat ends",
		tostring(store.many.alpha) .. "," .. tostring(store.many.beta))

	Kit.Combat:Clear()
end

--------------------------------------------------------------------------
section("Dragging a slider")
--------------------------------------------------------------------------
-- Reported from the first in-game pass: dragging Panel Scale fought the cursor.
-- Applying a scale rescales the window, so the track slides out from under the
-- cursor mid-drag, the knob chases it, and the value runs away. Those settings
-- commit once, on release. Everything else still writes as it is dragged, which
-- is what makes a preview-while-you-drag work at all.
do
	local store = { live = 5, deferred = 5 }

	S.modules.DragTest = {
		GetProfileDefaults = function() return { live = 5, deferred = 5 } end
	}

	local group = {
		name = "Drag test", type = "group", order = 1,
		args = {
			live = { name = "Live", type = "range", order = 1, min = 0, max = 10, step = 1,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end },
			deferred = { name = "Deferred", type = "range", order = 2, min = 0, max = 10, step = 1,
				commitOnRelease = true,
				get = function(info) return store[info[#info]] end,
				set = function(info, value) store[info[#info]] = value end }
		}
	}
	local dragOptions = { type = "group", args = { drag = group } }
	Kit.Defaults.Bind(group, "DragTest")

	local content = CreateFrame("Frame", nil, UIParent)
	content:SetWidth(600)

	local dragPage = Renderer:CreatePage(content)
	dragPage:Show(dragOptions, { "drag" })

	local Find = function(label)
		for _, control in ipairs(dragPage:GetControls()) do
			if control.labelText == label then return control end
		end
	end

	-- A drag is mouse down, some movement, mouse up. The stub's cursor sits at a
	-- fixed point, so the value it lands on is whatever the track's geometry
	-- gives - which is fine: what is being checked is *when* it is written.
	local Drag = function(control)
		local down = control.input:GetScript("OnMouseDown")
		local up = control.input:GetScript("OnMouseUp")
		local track = control.input:GetScript("OnUpdate")

		down(control.input)
		track = control.input:GetScript("OnUpdate")
		if (track) then track(control.input) end

		return function() up(control.input) end
	end

	local live = Find("Live")
	check(live ~= nil and live.commitOnRelease ~= true,
		"an ordinary slider writes as it is dragged")

	local release = Drag(live)
	check(store.live ~= 5, "which it does before the button is let go", store.live)
	release()

	local deferred = Find("Deferred")
	check(deferred ~= nil and deferred.commitOnRelease == true,
		"a slider that moves itself is marked to wait")

	local was = store.deferred
	release = Drag(deferred)

	check(store.deferred == was, "nothing is written while it is being dragged", store.deferred)
	check(deferred:GetValue() ~= was,
		"but the knob and the number still follow the cursor", deferred:GetValue())

	local moved = deferred:GetValue()
	release()
	check(store.deferred == moved, "and the value is written once, on release", store.deferred)

	-- The real one this was reported against.
	local scale = Kit.PanelOptions.GetTable().args.appearance.args.scale
	check(scale.commitOnRelease == true, "Panel Scale is one of them")
	check(scale.step == 0.01, "and moves in single percents", scale.step)

	local opacity = Kit.PanelOptions.GetTable().args.appearance.args.opacity
	check(opacity.step == 0.01, "so does Background Opacity", opacity.step)
	check(opacity.commitOnRelease ~= true,
		"which still writes as it is dragged, because it does not move the window")
end

--------------------------------------------------------------------------
section("The Control Types page")
--------------------------------------------------------------------------
-- The page that exists so these three can be tested in the game at all. It is
-- hidden unless Development Mode is on, which means the rest of this harness
-- never renders it - so it is rendered here deliberately, on the real options
-- table, with the flag set.
do
	local PAGE = "Control Types"

	local listed = function()
		for _, entry in ipairs(Panel.pages or {}) do
			if (entry.key == PAGE) then return true end
		end
		return false
	end

	ns.db.global.enableDevelopmentMode = nil
	Panel:BuildRail()
	check(listed() == false, "the page is not in the rail without Development Mode")

	ns.db.global.enableDevelopmentMode = true
	Panel:BuildRail()
	check(listed() == true, "and is there with it")

	Panel:SelectPage(PAGE)

	local kinds = {}
	for _, control in ipairs(Panel.page:GetControls()) do
		kinds[control.kind] = (kinds[control.kind] or 0) + 1
	end

	check((kinds.color or 0) == 2, "it draws both shapes of colour setting", kinds.color)
	check((kinds.keybinding or 0) == 1, "and a keybinding", kinds.keybinding)
	check((kinds.toggle or 0) == 3, "and the multiselect's three keys as toggles", kinds.toggle)

	-- The report line reads every one of them back, so a broken getter shows up
	-- here rather than as a blank row in the game.
	local report
	for _, control in ipairs(Panel.page:GetControls()) do
		if (control.kind == "description" and (control.labelText or ""):find("Keybinding", 1, true)) then
			report = control.labelText
		end
	end
	check(report ~= nil, "and says back what it is holding", report)

	ns.db.global.enableDevelopmentMode = nil
	Panel:BuildRail()
	Panel:SelectPage(Panel.pages[1] and Panel.pages[1].key)
end

--------------------------------------------------------------------------
section("Themes")
--------------------------------------------------------------------------
local _, order = Kit.GetThemeChoices()
for _, key in ipairs(order) do
	Kit.SetTheme(key)
	local ok4, err4 = pcall(function() Panel:ApplyTheme() end)
	check(ok4, "the panel restyles under " .. key, err4)
end
Kit.SetTheme("azerite")

--------------------------------------------------------------------------
section("Refresh and close")
--------------------------------------------------------------------------
-- Opacity is applied through the theme, so re-skinning must not lose it.
Kit.SetOpacity(0.55)
check(pcall(function() Panel:ApplyTheme() end), "the panel restyles at reduced opacity")
check(math.abs(Kit.GetOpacity() - 0.55) < .001, "the panel does not reset opacity")
Kit.SetOpacity(1)

check(pcall(function() Panel:Refresh() end), "the panel refreshes")
check(pcall(function() Panel:Close() end), "the panel closes")

--------------------------------------------------------------------------
section("Command routing")
--------------------------------------------------------------------------
-- Phase 6 makes the new panel the ordinary command while deliberately keeping
-- both older escape hatches. Exercise the dispatch itself, not just the three
-- windows in isolation, so a later cleanup cannot silently swap them back.
do
	local Window = Kit.Window
	local Dialog = S.AceConfigDialog
	local calls = {}

	local realPanelToggle, realPanelClose = Panel.Toggle, Panel.Close
	local realWindowOpen, realWindowClose = Window.Open, Window.Close
	local realRemove = Window.RemoveDialogControls
	local realDialogOpen, realDialogClose = Dialog.Open, Dialog.Close

	Panel.Toggle = function() calls[#calls + 1] = "panel" return true end
	Panel.Close = function() calls[#calls + 1] = "panel-close" end
	Window.Open = function() calls[#calls + 1] = "classic" return true end
	Window.Close = function() calls[#calls + 1] = "classic-close" end
	Window.RemoveDialogControls = function() calls[#calls + 1] = "controls-remove" end
	Dialog.Open = function() calls[#calls + 1] = "stock" end
	Dialog.Close = function() calls[#calls + 1] = "stock-close" end

	Options:OpenOptionsMenu()
	check(calls[#calls] == "panel", "bare /az opens the new panel", calls[#calls])

	Options:OpenOptionsMenu("new")
	check(calls[#calls] == "panel", "/az new remains a new-panel alias", calls[#calls])

	Options:OpenOptionsMenu("classic")
	check(calls[#calls] == "classic", "/az classic opens the retained window", calls[#calls])

	Options:OpenOptionsMenu("legacy")
	check(calls[#calls] == "stock", "/az legacy opens stock Ace3", calls[#calls])
	check(calls[#calls - 1] == "controls-remove",
		"the stock fallback removes custom dialog controls", calls[#calls - 1])

	Panel.Toggle = function() calls[#calls + 1] = "panel-failed" return false end
	Options:OpenOptionsMenu()
	check(calls[#calls] == "classic", "a failed new panel falls back to classic", calls[#calls])

	Window.Open = function() calls[#calls + 1] = "classic-failed" return false end
	Options:OpenOptionsMenu("classic")
	check(calls[#calls] == "stock", "a failed classic window falls back to stock", calls[#calls])

	Panel.Toggle, Panel.Close = realPanelToggle, realPanelClose
	Window.Open, Window.Close = realWindowOpen, realWindowClose
	Window.RemoveDialogControls = realRemove
	Dialog.Open, Dialog.Close = realDialogOpen, realDialogClose
end

--------------------------------------------------------------------------
section("Frame settings panel")
--------------------------------------------------------------------------
-- Options/Kit/FramePanel.lua: built, opened beside a mover, refreshed and closed on
-- these stubs. Paths and the rows themselves are frame_panel_harness.lua's job; this
-- is that the window builds and lays out without error.
do
	local ok, err = pcall(load, "Options/Kit/FramePanel.lua")
	check(ok and Kit.FramePanel, "FramePanel.lua loads", err)
	local FramePanel = Kit.FramePanel
	if (FramePanel) then
		local scaleValue = 1
		local positionOptions = { type = "group", name = "", args = {
			scale = { type = "range", name = "Scale", min = 25, max = 250, step = 1,
				get = function() return scaleValue * 100 end, set = function(_, v) scaleValue = v / 100 end },
			anchorTarget = { type = "select", name = "Anchor To", values = { NONE = "Not anchored" },
				get = function() return "NONE" end, set = function() end },
			anchorPoint = { type = "select", name = "Point", values = { CENTER = "Center" }, hidden = function() return true end,
				get = function() return "CENTER" end, set = function() end }
		} }
		local manager = S.modules.MovableFramesManager or {}
		S.modules.MovableFramesManager = manager
		manager.GetPositionOptions = function() return positionOptions end

		local title = { GetText = function() return "Action Bar 1" end }
		local anchor = { Title = title, GetKey = function() return "ActionBars.bar1" end,
			Overlay = { GetRight = function() return 400 end } }

		local opened, openErr = pcall(FramePanel.Open, FramePanel, anchor)
		check(opened and openErr == true, "the panel opens for a mover", openErr)
		check(FramePanel:IsShown(), "and is shown")
		check(FramePanel:GetAnchor() == anchor, "for that mover")
		check(pcall(FramePanel.Refresh, FramePanel), "it refreshes")
		check(pcall(FramePanel.Reposition, FramePanel), "it follows the mover")

		local noOptions = { Title = title, GetKey = function() return "AlertFrames" end, Overlay = anchor.Overlay }
		check(pcall(FramePanel.Open, FramePanel, noOptions) and FramePanel:GetAnchor() == noOptions,
			"a frame with no settings opens with Position only")

		FramePanel:Open(anchor)
		local more, moreErr = pcall(FramePanel.OpenMore, FramePanel)
		check(more and Panel:IsShown(), "More settings opens the options window", moreErr)
		check(not FramePanel:IsShown(), "and closes the frame settings panel")
		Panel:Close()

		-- Forever keeps the native editor open. Retail continues to use its close callback.
		local closes, hides, editActive = 0, 0, true
		local window = _G[ns.Prefix .. "OptionsPanel"]
		local setFrameStrata = window.SetFrameStrata
		local strata
		window.SetFrameStrata = function(self, value)
			strata = value
			return setFrameStrata(self, value)
		end
		local oldTrace = ns.TaintTrace
		local marks = {}
		ns.TaintTrace = { Mark = function(_, label) marks[#marks + 1] = label end }
		local oldHideUIPanel = HideUIPanel
		_G.HideUIPanel = function() hides = hides + 1 end
		_G.EditModeManagerFrame = {
			IsEditModeActive = function() return editActive end,
			onCloseCallback = function() closes = closes + 1 end
		}
		FramePanel:Open(anchor)
		FramePanel:OpenMore()
		local expectedCloses = ns.IsForever and 0 or 1
		check(closes == expectedCloses, "More settings uses the native close callback only on Retail", closes)
		check(Panel:IsShown() and Panel.selected == FramePanel.Settings[anchor:GetKey()].section[1],
			"More settings opens the selected frame's full options in Edit Mode", Panel.selected)
		check(strata == (ns.IsForever and "DIALOG" or "HIGH"), "only the Forever Edit Mode handoff raises the options strata", strata)
		check((ns.IsForever and #marks == 2 and marks[2]:find("after opening", 1, true)) or (not ns.IsForever and #marks == 0),
			"Forever traces the options handoff before and after the open")
		Panel:Close()
		Panel:Open()
		check(strata == "HIGH", "a normal options open restores the standard strata", strata)
		Panel:Close()

		_G.EditModeManagerFrame.onCloseCallback = nil
		FramePanel:Open(anchor)
		FramePanel:OpenMore()
		local expectedHides = ns.IsForever and 0 or 1
		check(hides == expectedHides, "More settings uses the panel-hide fallback only on Retail", hides)
		Panel:Close()
		local realLockdown = InCombatLockdown
		_G.InCombatLockdown = function() return true end
		FramePanel:Open(anchor)
		FramePanel:OpenMore()
		check(closes == expectedCloses and hides == expectedHides, "in combat Edit Mode is left open", hides)
		Panel:Close()
		_G.InCombatLockdown = realLockdown
		editActive = false
		FramePanel:Open(anchor)
		FramePanel:OpenMore()
		check(closes == expectedCloses and hides == expectedHides and strata == "HIGH", "outside Edit Mode the standard options open leaves the native frame alone")
		Panel:Close()
		_G.EditModeManagerFrame = nil
		_G.HideUIPanel = oldHideUIPanel
		ns.TaintTrace = oldTrace
		window.SetFrameStrata = setFrameStrata

		-- Debug tools -> Smooth bars -> Toggle preview builds the side-by-side bars and toggles them.
		local debugGroup = options.args["Debug tools"]
		local smoothArgs = debugGroup and type(debugGroup.args) == "table" and debugGroup.args.smooth and debugGroup.args.smooth.args
		check(smoothArgs and smoothArgs.preview, "Smooth bars has a preview button")
		if (smoothArgs and smoothArgs.preview) then
			local okOpen, errOpen = pcall(smoothArgs.preview.func)
			check(okOpen, "the preview opens", errOpen)
			local okClose, errClose = pcall(smoothArgs.preview.func)
			check(okClose, "and toggles", errClose)
		end

		FramePanel:Close()
		check(not FramePanel:IsShown(), "it closes")

		manager.GetPositionOptions = function() return nil end
		check(FramePanel:Open(anchor) == false, "no Position table, no panel")

		-- Stacked rows (Controls SetStacked): the narrow panel gives the label and help the
		-- full width and puts the control on a line of its own; normal pages are untouched.
		local Controls = Kit.Controls
		local row = Controls.Create(UIParent, "toggle")
		row:SetLabel("Show health percent")
		row:SetHelp("Toggle whether to show health percent on this unit frame.")
		local normalHeight = row:Measure(600)
		check(row.stacked == false, "a new row is not stacked")
		row:SetStacked(false)
		check(row:Measure(600) == normalHeight, "SetStacked(false) on a normal row changes nothing")
		row:SetStacked(true)
		local stackedHeight = row:Measure(300)
		check(row.stacked and stackedHeight > normalHeight, "a stacked row is taller: text above, control below",
			tostring(stackedHeight) .. " vs " .. tostring(normalHeight))
		row:SetStacked(false)
		check(row:Measure(600) == normalHeight, "and unstacked it is a normal row again")
		local multi = Controls.CreateMultiline and Controls.CreateMultiline(UIParent)
		if (multi) then
			multi:SetStacked(true)
			check(not multi.stacked, "the multiline field keeps its own layout")
		end
	end
end

--------------------------------------------------------------------------
print()
print(string.format("%d checks, %d failures", checks, failures))
os.exit(failures == 0 and 0 or 1)
