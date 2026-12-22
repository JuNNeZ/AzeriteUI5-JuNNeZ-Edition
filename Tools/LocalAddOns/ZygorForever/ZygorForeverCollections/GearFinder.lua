local _, addon = ...
local viewer = ZygorGuidesViewer
local finder = viewer and viewer.ItemScore and viewer.ItemScore.GearFinder
if not finder or type(finder.DisplayResults) ~= "function" then return end

local hookedIcons = setmetatable({}, { __mode = "k" })

local function FarmGuideFor(row)
	local link = row.link
	local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
	local title = id and addon.gearGuides[id]
	return title and viewer:GetGuideByTitle(title)
end

local function HookResults()
	local frame = finder.MainFrame
	if not frame or not frame.Buttons then return end

	for _, row in pairs(frame.Buttons) do
		local icon = row.tooltiphandler
		if icon and not hookedIcons[icon] then
			hookedIcons[icon] = true
			icon:HookScript("OnEnter", function()
				if FarmGuideFor(row) and GameTooltip:IsOwned(row) then
					GameTooltip:AddLine("Alt-click the icon to open its Forever farm guide.", 0.6, 0.85, 1)
					GameTooltip:Show()
				end
			end)
			icon:HookScript("OnMouseUp", function(self, button)
				if button ~= "LeftButton" or not self:IsMouseOver() or not IsAltKeyDown() or InCombatLockdown() then return end
				local guide = FarmGuideFor(row)
				if guide and viewer.Tabs and viewer.Tabs.LoadGuideToTab then
					viewer.Tabs:LoadGuideToTab(guide, 1)
				end
			end)
		end
	end
end

hooksecurefunc(finder, "DisplayResults", HookResults)
HookResults()
