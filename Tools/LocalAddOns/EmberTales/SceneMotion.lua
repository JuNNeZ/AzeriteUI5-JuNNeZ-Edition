local _, ns = ...

local COLUMNS, ROWS, TILE = 4, 8, 128
local FRAMES = COLUMNS * ROWS
local function Pose(scene, index)
	if scene.pose == index then
		return
	end
	scene.pose = index
	local x, y = index % COLUMNS, math.floor(index / COLUMNS)
	local inset = .5 / TILE
	scene.art:SetTexCoord((x + inset) / COLUMNS, (x + 1 - inset) / COLUMNS,
		(y + inset) / ROWS, (y + 1 - inset) / ROWS)
end

local function Step(scene, elapsed)
	scene.age = (scene.age + elapsed) % scene.period
	Pose(scene, math.floor(scene.age / scene.period * FRAMES) % FRAMES)
end

local function Sync(scene)
	if scene.period and scene.motion and scene:IsVisible() then
		scene:SetScript("OnUpdate", Step)
	else
		scene:SetScript("OnUpdate", nil)
	end
end

function ns.CreateHeaderScene(header)
	local scene = CreateFrame("Frame", nil, header)
	scene:SetPoint("TOPRIGHT", header, "TOPLEFT", 517, -9)
	scene:SetSize(136, 136)
	scene:Hide()
	scene.age, scene.motion = 0, true
	scene.art = scene:CreateTexture(nil, "ARTWORK")
	scene.art:SetAllPoints()
	scene:SetScript("OnShow", Sync)
	scene:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)

	function scene:SetScene(texture, period)
		self.period = period
		if period then
			self.art:SetTexture(texture)
			self.age = 0
			self.pose = false
			Pose(self, 0)
			self:Show()
			Sync(self)
		else
			self:Hide()
			Sync(self)
		end
	end

	function scene:SetMotion(enabled)
		self.motion = enabled
		if not enabled then
			self.age = 0
			Pose(self, 0)
		end
		Sync(self)
	end

	return scene
end
