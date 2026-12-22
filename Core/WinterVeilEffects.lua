-- Seasonal effects use native animation groups and addon-owned regions.
local addon, ns = ...
local Effects = {}
ns.WinterVeilEffects = Effects

local assets = "Interface\\AddOns\\" .. addon .. "\\Assets\\"
-- Since the thresholded export (Tools/Build-WinterVeilAssets.py) each
-- painting fills its canvas. These sizes and centre shifts keep the
-- approved on-screen art of the earlier full-alpha export; only the snow
-- grows to the sizes it was designed at.
Effects.WindowHolly, Effects.TooltipHolly = 42.2, 30.1
Effects.WindowLantern, Effects.TooltipLantern = 27, 20.7

-- Minimap timing in seconds. A snow shower and a visit are events.
local FLURRY_FIRST, FLURRY_LOW, FLURRY_HIGH = 75, 75, 130
local VISIT_FIRST_LOW, VISIT_FIRST_HIGH, VISIT_LOW, VISIT_HIGH = 25, 45, 150, 240
local HOVER_COOLDOWN = 45
-- The host rests below the lower rim and peeks up this far (map fractions).
local HOST_REST, HOST_RISE = -.73, .37

-- Size and centre shift are fractions of the minimap size.
local portraits = {
	Alliance = { File = "winter-host-alliance", Size = .4013, Shift = { -.0014, -.0060 } },
	Horde = { File = "winter-host-horde", Size = .4154, Shift = { .0039, -.0181 } }
}

local IsSecret = function(value) return issecretvalue and issecretvalue(value) end
local Roll = function(low, high) return low + (high-low)*math.random() end

Effects.Size = function(frame)
	local width, height = frame:GetWidth(), frame:GetHeight()
	if (IsSecret(width) or IsSecret(height)) then return end
	if (type(width) == "number" and type(height) == "number" and width > 0 and height > 0) then
		return width, height
	end
end

local Visible = function(frame)
	local shown = frame:IsVisible()
	return not IsSecret(shown) and shown == true
end

Effects.Sprite = function(parent, name, layer, sublevel)
	local texture = parent:CreateTexture(nil, layer, nil, sublevel)
	texture:SetTexture(assets .. "WinterVeil\\" .. name .. ".tga")
	return texture
end

local Alpha = function(group, from, to, duration, order)
	local fade = group:CreateAnimation("Alpha")
	fade:SetFromAlpha(from)
	fade:SetToAlpha(to)
	fade:SetDuration(duration)
	fade:SetOrder(order)
	fade:SetSmoothing("IN_OUT")
	return fade
end

local NewSnowFade = function(group)
	return Alpha(group, 0, 1, 1, 1), Alpha(group, 1, 1, 1, 1),
		Alpha(group, 1, 0, 1, 1), Alpha(group, 0, 0, .45, 1)
end

local TimeSnowFade = function(flake, delay, duration, opacity, fadeIn, fadeOut)
	-- The path keeps moving after the flake disappears. Its anchor can then
	-- reset or be rolled again without a visible frame at the starting point.
	local appear = delay + .18
	local disappear = delay + duration - .45
	flake.FadeIn:SetStartDelay(appear)
	flake.FadeIn:SetDuration(fadeIn)
	flake.FadeIn:SetToAlpha(opacity)
	flake.Hold:SetStartDelay(appear + fadeIn)
	flake.Hold:SetDuration(disappear - fadeOut - appear - fadeIn)
	flake.Hold:SetFromAlpha(opacity)
	flake.Hold:SetToAlpha(opacity)
	flake.FadeOut:SetStartDelay(disappear - fadeOut)
	flake.FadeOut:SetDuration(fadeOut)
	flake.FadeOut:SetFromAlpha(opacity)
	flake.Cut:SetStartDelay(disappear)
end

local Stop = function(groups)
	for _, group in ipairs(groups) do
		if (group:IsPlaying()) then group:Stop() end
	end
end

local Play = function(groups)
	for _, group in ipairs(groups) do
		if (not group:IsPlaying()) then group:Play() end
	end
end

-- Parent visibility controls repeating effects. Refresh also resumes any
-- parent shown during combat, once the module can safely reconcile.
local Loop = function(parent, groups)
	local loop = { Enabled = false }
	loop.SetEnabled = function(self, enabled)
		self.Enabled = enabled
		if (enabled and Visible(parent)) then
			if (not InCombatLockdown()) then Play(groups) end
		else
			Stop(groups)
		end
	end
	parent:HookScript("OnShow", function() loop:SetEnabled(loop.Enabled) end)
	parent:HookScript("OnHide", function() Stop(groups) end)
	return loop
end

Effects.CreatePulse = function(texture)
	local group = texture:CreateAnimationGroup()
	Alpha(group, .18, .40, 3.8, 1)
	Alpha(group, .40, .18, 4.7, 2)
	group:SetLooping("REPEAT")
	return Loop(texture:GetParent(), { group })
end

local LanternSwing = function(lantern)
	local group = lantern:CreateAnimationGroup()
	-- Reverse the same eased motion so the turn has no separate keyframe.
	-- The painted loop sits under 1px below the top edge, so pivot on the
	-- edge itself: no origin offset to be read in another unit, and a small,
	-- slow arc (the 10 degree swing read as far too strong live).
	local swing = group:CreateAnimation("Rotation")
	swing:SetDegrees(-4)
	swing:SetOrigin("TOP", 0, 0)
	swing:SetDuration(3.6)
	swing:SetOrder(1)
	swing:SetSmoothing("IN_OUT")
	group:SetLooping("BOUNCE")
	return group
end

Effects.AddLantern = function(overlay, anchor, tooltip)
	local dimension = tooltip and Effects.TooltipLantern or Effects.WindowLantern
	local lantern = Effects.Sprite(overlay, "lantern", "OVERLAY", 7)
	lantern:SetSize(dimension, dimension)
	if (not tooltip) then
		lantern:SetPoint("TOPLEFT", anchor, "TOPLEFT", .3, -40.3)
	end
	return Loop(overlay, { LanternSwing(lantern) }), lantern
end

Effects.AddMenuFrost = function(overlay, anchor)
	local width = Effects.Size(anchor)
	local length = width and math.min(112, width*.58) or 44
	local frost = Effects.Sprite(overlay, "frost-rime", "ARTWORK")
	frost:SetSize(length, length/8)
	frost:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", -10, -3)
	frost:SetAlpha(.94)
	return frost
end

Effects.CreateOptionsHeader = function(header, logo, anchor)
	-- The ice crystal is drawn in ARTWORK. Its frost stays behind it.
	local frost = Effects.Sprite(header, "frost-sigil", "BACKGROUND")
	frost:SetSize(44, 44)
	frost:SetPoint("CENTER", logo)
	frost:SetVertexColor(.66, .84, 1)
	frost:SetAlpha(.58)

	local lantern = Effects.Sprite(header, "lantern", "ARTWORK")
	lantern:SetSize(30, 30)
	lantern:SetPoint("TOP", header, "TOP", 0, -9)

	local leftHolly = Effects.Sprite(header, "holly", "ARTWORK", 1)
	leftHolly:SetSize(34, 34)
	leftHolly:SetTexCoord(1, 0, 0, 1)
	leftHolly:SetPoint("TOPRIGHT", header, "TOP", 3, 5)
	local rightHolly = Effects.Sprite(header, "holly", "ARTWORK", 1)
	rightHolly:SetSize(34, 34)
	rightHolly:SetPoint("TOPLEFT", header, "TOP", -3, 5)

	local decorations = { frost, lantern, leftHolly, rightHolly, Effects.AddMenuFrost(header, anchor) }
	local effect = Loop(header, { LanternSwing(lantern) })
	effect.SetShown = function(self, shown, animate)
		for _, decoration in ipairs(decorations) do decoration:SetShown(shown) end
		self:SetEnabled(animate)
	end
	return effect
end

Effects.CreateOptionsSnow = function(anchor)
	local overlay = CreateFrame("Frame", nil, anchor)
	overlay:SetAllPoints(anchor)
	overlay:EnableMouse(false)
	overlay:SetClipsChildren(true)

	local drifts, flakes = {}, {}
	for index = 1, 12 do
		-- Crop the lower half of the soft flake for a flat base on the rim.
		local drift = Effects.Sprite(overlay, "flake-soft", "BACKGROUND")
		drift:SetTexCoord(0, 1, 0, .62)
		drift:SetVertexColor(.84, .93, 1)
		drift:SetAlpha(.28)
		drifts[index] = { Texture = drift, Snow = .28 }
	end

	for index = 1, #drifts * 3 do
		local isSoft = index % 4 ~= 0
		local sprite = Effects.Sprite(overlay, isSoft and "flake-soft" or "flake", "ARTWORK")
		local size = isSoft and (3 + index % 5) or (8 + index % 4)
		local margin = size/2 + 2
		sprite:SetSize(size, size)
		sprite:SetVertexColor(.8, .91, 1)
		sprite:SetAlpha(0)
		flakes[index] = {
			Texture = sprite, Drift = drifts[(index-1) % #drifts + 1],
			Y = -margin, Margin = margin, Wait = Roll(0, 4), FallTime = Roll(7.5, 14),
			Wind = Roll(-30, 30), Sway = Roll(-16, 16), Landing = Roll(-.38, .38),
			Opacity = isSoft and .36 or .45
		}
	end

	local effect = {}
	local width, height, spacing
	local Layout = function()
		if (InCombatLockdown()) then return end
		local newWidth, newHeight = Effects.Size(anchor)
		if (not newWidth or (width == newWidth and height == newHeight)) then return end
		width, height = newWidth, newHeight
		spacing = width / #drifts
		for index, drift in ipairs(drifts) do
			drift.X = spacing * (index-.5)
			local edge = index == 1 or index == #drifts
			local spread = edge and .96 or (1.38 + index % 3 * .15)
			drift.Height = 7 + index % 4 * 3
			drift.Texture:SetSize(spacing * spread, drift.Height * (.4 + .7*drift.Snow))
			drift.Texture:ClearAllPoints()
			drift.Texture:SetPoint("BOTTOM", overlay, "BOTTOMLEFT", drift.X, 2)
		end
	end

	local elapsedSincePaint = 0
	local Update = function(_, elapsed)
		if (not height or InCombatLockdown()) then return end
		elapsedSincePaint = elapsedSincePaint + elapsed
		if (elapsedSincePaint < 1/60) then return end
		local step = math.min(elapsedSincePaint, .1)
		elapsedSincePaint = 0
		for _, flake in ipairs(flakes) do
			local fallStep = step
			if (flake.Wait > 0) then
				flake.Wait = flake.Wait - step
				fallStep = 0
			end
			if (flake.Wait <= 0) then
				local fall = height + 2*flake.Margin
				local y = flake.Y + fallStep * fall/flake.FallTime
				local drift = flake.Drift
				if (y >= height + flake.Margin) then
					-- The texture stays below the window until a later update
					-- places it at the top. It is already transparent by then.
					flake.Texture:SetAlpha(0)
					flake.Y = -flake.Margin
					flake.Wait = Roll(.25, .9)
					drift.Snow = math.min(.85, drift.Snow + .065)
					drift.Texture:SetAlpha(drift.Snow)
					drift.Texture:SetHeight(drift.Height * (.4 + .7*drift.Snow))
				else
					flake.Y = y
					local progress = (y + flake.Margin)/fall
					local x = drift.X + spacing * flake.Landing
						- flake.Wind*(1-progress) + flake.Sway*math.sin(math.pi*progress)
					x = math.max(flake.Margin, math.min(width-flake.Margin, x))
					local fade = math.max(0, math.min(1, y/28, (height-y)/24))
					flake.Texture:SetPoint("CENTER", overlay, "TOPLEFT", x, -y)
					flake.Texture:SetAlpha(flake.Opacity*fade)
				end
			end
		end
	end

	anchor:HookScript("OnSizeChanged", Layout)
	overlay:SetScript("OnHide", function(self)
		elapsedSincePaint = 0
		self:SetScript("OnUpdate", nil)
	end)
	overlay:SetScript("OnShow", function(self)
		if (effect.Animate and not InCombatLockdown()) then self:SetScript("OnUpdate", Update) end
	end)
	effect.SetShown = function(self, shown, animate)
		self.Animate = animate
		overlay:SetFrameLevel(anchor:GetFrameLevel()+40)
		Layout()
		for _, flake in ipairs(flakes) do flake.Texture:SetShown(animate) end
		overlay:SetShown(shown)
		overlay:SetScript("OnUpdate", animate and Visible(overlay) and Update or nil)
	end
	return effect
end

-- The orb clips to its own art; the minimap to the opaque mask its skins
-- use (Components/Misc/Minimap.lua `Shapes.Round`), never the transparent one,
-- which would also fade the snow.
local Clip = function(parent, anchor, maskName)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetAllPoints(anchor)
	frame:EnableMouse(false)
	frame:SetClipsChildren(true)
	local mask = frame:CreateMaskTexture()
	mask:SetAllPoints(anchor)
	mask:SetTexture(assets .. maskName .. ".tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	return frame, mask
end

-- One path and one fade can overlap. Their durations (including the delay)
-- match so repeating flakes stay staggered throughout the snow-globe loop.
local Motion = function(texture, duration, delay, opacity, fadeIn, fadeOut, loop)
	local travel = texture:CreateAnimationGroup()
	local path = travel:CreateAnimation("Path")
	path:SetCurveType("SMOOTH")
	path:SetDuration(duration)
	path:SetStartDelay(delay)
	path:SetOrder(1)
	local fade = texture:CreateAnimationGroup()
	Alpha(fade, 0, opacity, fadeIn, 1):SetStartDelay(delay)
	Alpha(fade, opacity, opacity, duration - fadeIn - fadeOut, 2)
	Alpha(fade, opacity, 0, fadeOut, 3)
	texture:SetAlpha(0)
	if (loop) then
		travel:SetLooping("REPEAT")
		fade:SetLooping("REPEAT")
	else
		fade:SetToFinalAlpha(true)
	end
	return travel, fade, path
end

-- Keep the normalized coordinates so frame dimensions can change without
-- replacing textures or allocating more animation groups.
local Mover = function(texture, path, size, points)
	local controls = {}
	for index = 1, #points do
		controls[index] = path:CreateControlPoint(nil, nil, index)
	end
	return { Texture = texture, Size = size, Points = points, Controls = controls }
end

local Place = function(movers, anchor, width, height)
	local unit = math.min(width, height)
	for _, mover in ipairs(movers) do
		local start = mover.Points[1]
		local texture = mover.Texture
		local shift = mover.Shift
		texture:ClearAllPoints()
		texture:SetPoint("CENTER", anchor, "CENTER", (start[1]+(shift and shift[1] or 0))*width,
			(start[2]+(shift and shift[2] or 0))*height)
		texture:SetSize(unit*mover.Size, unit*mover.Size)
		for index, point in ipairs(mover.Points) do
			mover.Controls[index]:SetOffset((point[1]-start[1])*width, (point[2]-start[2])*height)
		end
	end
end

-- Snow globe: each flake falls once on a path of its own, then rolls a new
-- one at the top (OnFinished), so the six never trace a fixed line. In combat
-- a finished flake only replays its last path: no layout writes there.
local GLOBE_FLAKES, GLOBE_POINTS = 6, 4
local RollGlobeFlake = function(flake, orb, width, height, delay)
	local duration = Roll(14, 20)
	local opacity = Roll(.34, .48)
	local unit = math.min(width, height)
	local size = unit*Roll(.085, .12)
	local x = Roll(-.32, .32)
	local startX, startY = x, .5 + size/height*.5 + .01
	local texture = flake.Texture
	texture:SetSize(size, size)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", orb, "CENTER", startX*width, startY*height)
	flake.Controls[1]:SetOffset(0, 0)
	for index = 2, GLOBE_POINTS do
		x = math.max(-.36, math.min(.36, x + Roll(-.07, .07)))
		local y = startY - (index-1)*2*startY/(GLOBE_POINTS-1) + (index < GLOBE_POINTS and Roll(-.04, .04) or 0)
		flake.Controls[index]:SetOffset((x-startX)*width, (y-startY)*height)
	end
	flake.Path:SetDuration(duration)
	flake.Path:SetStartDelay(delay)
	TimeSnowFade(flake, delay, duration, opacity, 2, 2)
end

Effects.CreateGlobe = function(orb)
	local frame, mask = Clip(orb, orb, "orb2")
	local groups, flakes = {}, {}
	local globe
	for i = 1, GLOBE_FLAKES do
		local flake = { Texture = Effects.Sprite(frame, i % 2 == 0 and "flake-soft" or "flake", "BORDER", -1) }
		flake.Texture:AddMaskTexture(mask)
		flake.Texture:SetAlpha(0)
		-- Path and fade share one group (all order 1, timed by start delays).
		local group = flake.Texture:CreateAnimationGroup()
		flake.Path = group:CreateAnimation("Path")
		flake.Path:SetCurveType("SMOOTH")
		flake.Path:SetOrder(1)
		flake.Controls = {}
		for index = 1, GLOBE_POINTS do
			flake.Controls[index] = flake.Path:CreateControlPoint(nil, nil, index)
		end
		flake.FadeIn, flake.Hold, flake.FadeOut, flake.Cut = NewSnowFade(group)
		group:SetToFinalAlpha(true)
		group:SetScript("OnFinished", function(self)
			if (not globe.Enabled or not Visible(frame)) then return end
			if (not InCombatLockdown() and globe.Width) then
				RollGlobeFlake(flake, orb, globe.Width, globe.Height, Roll(0, 3))
			end
			self:Play()
		end)
		flake.Group = group
		groups[i], flakes[i] = group, flake
	end
	globe = Loop(frame, groups)
	globe.Frame, globe.Flakes = frame, flakes
	globe.Update = function(self, width, height)
		local case = orb.Glass and orb.Glass:GetParent()
		frame:SetFrameLevel(case and math.max(0, case:GetFrameLevel()-1) or orb:GetFrameLevel()+1)
		if (self.Width == width and self.Height == height) then return end
		self.Width, self.Height = width, height
		Stop(groups)
		-- The first fall is staggered so the globe never starts empty or full.
		for i, flake in ipairs(flakes) do
			RollGlobeFlake(flake, orb, width, height, (i-1)*2.4 + Roll(0, 1))
		end
	end
	return globe
end

-- One glow sprite per painted bulb (Tools/Build-WinterVeilTwinkle.py), each
-- a 64px tile centred on the bulb. Centres on the 256px light texture; they
-- must match Assets/WinterVeil/manifest-lights.json (the harness compares).
local BULB_TILE = 64
local BULBS = {
	crystal = { {67,135}, {110,151}, {113,92}, {151,110}, {174,146} },
	orb = { {59,109}, {93,151}, {104,86}, {156,66}, {160,118}, {196,88} }
}

-- Each blink rolls its own slow timing, so no two bulbs keep step.
local RollBlink = function(bulb)
	local peak = Roll(.55, .9)
	bulb.Rise:SetStartDelay(Roll(.8, 4.5))
	bulb.Rise:SetDuration(Roll(1.2, 2.0))
	bulb.Rise:SetToAlpha(peak)
	bulb.Hold:SetFromAlpha(peak)
	bulb.Hold:SetToAlpha(peak)
	bulb.Hold:SetDuration(Roll(.4, 1.5))
	bulb.Fall:SetFromAlpha(peak)
	bulb.Fall:SetDuration(Roll(1.4, 2.4))
end

Effects.CreateTwinkle = function(lights, key)
	local parent = lights:GetParent()
	local groups, bulbs = {}, {}
	local twinkle
	for index, centre in ipairs(BULBS[key]) do
		local glow = Effects.Sprite(parent, "lights-" .. key .. "-" .. index, "OVERLAY", 1)
		glow:SetBlendMode("ADD")
		glow:SetAlpha(0)
		local group = glow:CreateAnimationGroup()
		local bulb = { Texture = glow, Centre = centre, Group = group }
		bulb.Rise = Alpha(group, 0, 1, 1, 1)
		bulb.Hold = Alpha(group, 1, 1, 1, 2)
		bulb.Fall = Alpha(group, 1, 0, 1, 3)
		group:SetToFinalAlpha(true)
		group:SetScript("OnFinished", function(self)
			if (not twinkle.Enabled or not Visible(parent)) then return end
			RollBlink(bulb)
			self:Play()
		end)
		RollBlink(bulb)
		groups[index], bulbs[index] = group, bulb
	end
	twinkle = Loop(parent, groups)
	twinkle.Bulbs = bulbs
	-- Place the tiles over the bulbs of a light string of this size.
	twinkle.Place = function(self, width, height)
		if (self.Width == width and self.Height == height) then return end
		self.Width, self.Height = width, height
		for _, bulb in ipairs(bulbs) do
			local texture = bulb.Texture
			texture:SetSize(width*BULB_TILE/256, height*BULB_TILE/256)
			texture:ClearAllPoints()
			texture:SetPoint("CENTER", lights, "CENTER", (bulb.Centre[1]-128)/256*width, (128-bulb.Centre[2])/256*height)
		end
	end
	twinkle.SetShown = function(self, shown)
		for _, bulb in ipairs(bulbs) do bulb.Texture:SetShown(shown) end
		self:SetEnabled(shown)
	end
	return twinkle
end

Effects.CreateMinimap = function(anchor, front)
	local passage, mask = Clip(anchor, anchor, "minimap-mask-opaque")
	passage:SetFrameLevel(anchor:GetFrameLevel()+1)
	local fx = { Passage = passage, Movers = {}, Flakes = {}, Visits = {}, HostX = 0 }

	-- A shower is finite. Reuse its sprites only after they have gone clear.
	for i = 1, 12 do
		local sprite = i%6 == 0 and "flakes" or i%3 == 0 and "flake-soft" or "flake"
		local flake = Effects.Sprite(passage, sprite, "ARTWORK", 0)
		flake:AddMaskTexture(mask)
		flake:SetAlpha(0)
		fx.Flakes[i] = { Texture = flake, Cluster = sprite == "flakes" }
	end

	local showerTime, elapsedSincePaint, needsClear
	local StopFlurry = function()
		if (showerTime) then
			passage:SetScript("OnUpdate", nil)
			showerTime, needsClear = nil, true
		end
		if (needsClear and not InCombatLockdown()) then
			for _, flake in ipairs(fx.Flakes) do flake.Texture:SetAlpha(0) end
			needsClear = nil
		end
	end

	local UpdateFlurry = function(_, elapsed)
		if (not showerTime or InCombatLockdown()) then return end
		elapsedSincePaint = elapsedSincePaint + elapsed
		if (elapsedSincePaint < 1/60) then return end
		showerTime = showerTime + math.min(elapsedSincePaint, .1)
		elapsedSincePaint = 0
		local active = false
		for _, flake in ipairs(fx.Flakes) do
			if (not flake.Done) then
				local age = showerTime - flake.Delay
				if (age < flake.Duration) then active = true end
				if (age >= 0) then
					local progress = math.min(1, age/flake.Duration)
					local x = flake.StartX + flake.Wind*progress + flake.Sway*math.sin(math.pi*progress)
					local y = flake.Extent*(1-2*progress)
					local fade = math.max(0, math.min(1, age/.32, (flake.Duration-age)/.6))
					flake.Texture:SetPoint("CENTER", anchor, "CENTER", x, y)
					flake.Texture:SetRotation(flake.Spin*progress)
					flake.Texture:SetAlpha(flake.Opacity*fade)
					flake.Done = progress == 1
				end
			end
		end
		if (not active) then StopFlurry() end
	end

	-- The faction host peeks straight up over the lower rim, holds a moment
	-- and sinks back. Below the rim it is clipped, so nothing shows at rest.
	local host = Effects.Sprite(passage, "winter-host-alliance", "OVERLAY", 1)
	host:AddMaskTexture(mask)
	host:SetAlpha(0)
	local peek = host:CreateAnimationGroup()
	Alpha(peek, 0, 1, .35, 1)
	local rise = peek:CreateAnimation("Translation")
	rise:SetDuration(1.5)
	rise:SetOrder(1)
	rise:SetSmoothing("OUT")
	local sink = peek:CreateAnimation("Translation")
	sink:SetStartDelay(2.6)
	sink:SetDuration(1.3)
	sink:SetOrder(2)
	sink:SetSmoothing("IN")
	Alpha(peek, 1, 0, .35, 2):SetStartDelay(3.55)
	peek:SetToFinalAlpha(true)
	fx.Visits.Host = { peek }
	local hostPortrait = portraits.Alliance
	local PlaceHost = function(self)
		local width, height = self.Width, self.Height
		if (not width) then return end
		local shift = hostPortrait.Shift
		local size = math.min(width, height)*hostPortrait.Size
		host:SetSize(size, size)
		host:ClearAllPoints()
		host:SetPoint("CENTER", anchor, "CENTER", (self.HostX+shift[1])*width, (HOST_REST+shift[2])*height)
		rise:SetOffset(0, HOST_RISE*height)
		sink:SetOffset(0, -HOST_RISE*height)
	end

	-- The sled flies in from the right, climbs into a turn above the map and
	-- flies back out to the right, always runners first (the propeller at the
	-- back pushes). The turn is two sprites on one route: the inbound one
	-- (mirrored) folds flat at the top of the turn and the outbound one
	-- (as painted) unfolds there, as Blizzard combines Scale with Path on one
	-- texture (MainMenuBarBagButtons.xml FlyIn). The route is symmetric about
	-- its middle point, so the turn lands on it however the client spaces time.
	local SLED_TIME, SLED_TURN, SLED_SIZE = 11, .45, .5614
	local SLED_ROUTE = {
		{1.02,.50}, {.66,.66}, {.30,.54},
		{-.08,.70},
		{.30,.86}, {.66,.74}, {1.02,.84}
	}
	local half = SLED_TIME/2
	local Fold = function(group, from, to, delay)
		local scale = group:CreateAnimation("Scale")
		scale:SetOrigin("CENTER", 0, 0)
		scale:SetScaleFrom(from, 1)
		scale:SetScaleTo(to, 1)
		scale:SetDuration(SLED_TURN)
		scale:SetStartDelay(delay)
		scale:SetOrder(1)
		scale:SetSmoothing(from > to and "IN" or "OUT")
		return scale
	end
	local SledLeg = function(mirrored)
		local sled = Effects.Sprite(front, "gift-sled", "ARTWORK", 0)
		if (mirrored) then sled:SetTexCoord(1, 0, 0, 1) end
		sled:SetAlpha(0)
		local travel = sled:CreateAnimationGroup()
		local path = travel:CreateAnimation("Path")
		path:SetCurveType("SMOOTH")
		path:SetDuration(SLED_TIME)
		path:SetOrder(1)
		local fade = sled:CreateAnimationGroup()
		if (mirrored) then
			-- Inbound: appear, fly in, fold flat into the top of the turn.
			Fold(travel, 1, .05, half - SLED_TURN)
			Alpha(fade, 0, 1, .9, 1)
			Alpha(fade, 1, 1, half - .9 - SLED_TURN, 2)
			Alpha(fade, 1, 0, SLED_TURN, 3)
		else
			-- Outbound: unfold out of the turn, fly out, fade at the edge.
			Fold(travel, .05, 1, half)
			Alpha(fade, 0, 0, half, 1)
			Alpha(fade, 0, 1, SLED_TURN, 2)
			Alpha(fade, 1, 1, half - SLED_TURN - 1.15, 3)
			Alpha(fade, 1, 0, 1.15, 4)
		end
		fade:SetToFinalAlpha(true)
		fx.Movers[#fx.Movers+1] = Mover(sled, path, SLED_SIZE, SLED_ROUTE)
		return travel, fade
	end
	local inbound, inboundFade = SledLeg(true)
	local outbound, outboundFade = SledLeg(false)
	fx.Visits.Sled = { inbound, inboundFade, outbound, outboundFade }

	-- Snow blown back by the propeller: puffs follow the sled's route far
	-- enough behind to leave from its tail, each a little lower and turning on
	-- its own. Through the turn they swirl where the sled turned.
	for i, drop in ipairs({ -.015, -.045, -.025, -.06 }) do
		local puff = Effects.Sprite(front, i % 2 == 0 and "flake-soft" or "flake", "ARTWORK", -1)
		local lag = .45 + i*.2
		local drift, puffFade, puffPath = Motion(puff, SLED_TIME, lag, .55 - i*.08, .9, 1.15)
		local turn = drift:CreateAnimation("Rotation")
		turn:SetDegrees((i % 2 == 0 and 1 or -1)*(140 + i*35))
		turn:SetOrigin("CENTER", 0, 0)
		turn:SetDuration(SLED_TIME)
		turn:SetStartDelay(lag)
		turn:SetOrder(1)
		local trail = Mover(puff, puffPath, .045 + i*.006, SLED_ROUTE)
		trail.Shift = { 0, drop }
		fx.Movers[#fx.Movers+1] = trail
		fx.Visits.Sled[#fx.Visits.Sled+1] = drift
		fx.Visits.Sled[#fx.Visits.Sled+1] = puffFade
	end

	fx.Update = function(self, width, height)
		if (self.Width ~= width or self.Height ~= height) then
			self.Width, self.Height = width, height
			StopFlurry()
			Stop(self.Visits.Host)
			Stop(self.Visits.Sled)
			Place(self.Movers, anchor, width, height)
			PlaceHost(self)
		end
		local faction = UnitFactionGroup("player")
		local portrait = not IsSecret(faction) and portraits[faction]
		local name = portrait and portrait.File
		if (name ~= self.Portrait) then
			Stop(self.Visits.Host)
			self.Portrait = name
			host:SetTexture(name and assets .. "WinterVeil\\" .. name .. ".tga" or nil)
			if (portrait) then
				hostPortrait = portrait
				PlaceHost(self)
			end
		end
	end

	local RollFlake = function(flake, width, height, wind)
		local unit = math.min(width, height)
		local size = unit*(flake.Cluster and Roll(.14, .20) or Roll(.045, .095))
		flake.Done = false
		flake.Duration, flake.Delay = Roll(6, 10.5), Roll(0, 8)
		flake.Opacity = Roll(.6, .92)
		flake.StartX = Roll(-.46, .46)*width
		flake.Wind = (wind + Roll(-.1, .1))*width
		flake.Sway = Roll(-.16, .16)*width
		flake.Spin = math.rad((Roll(0, 1) < .5 and -1 or 1)*Roll(20, 120))
		-- Use the half-diagonal so spinning clusters clear the mask too.
		flake.Extent = height/2 + size*math.sqrt(.5) + 2
		local texture = flake.Texture
		texture:SetAlpha(0)
		texture:SetSize(size, size)
		texture:SetPoint("CENTER", anchor, "CENTER", flake.StartX, flake.Extent)
		texture:SetRotation(0)
	end

	local Ready = function(self)
		return self.Enabled and ns.WinterVeil:IsVisible() and Visible(anchor)
	end
	fx.Burst = function(self)
		if (InCombatLockdown() or not Ready(self)) then return false end
		local now = GetTime()
		if (not self.Width or (self.LastBurst and now-self.LastBurst < HOVER_COOLDOWN)) then return false end
		self.LastBurst = now
		StopFlurry()
		-- A light, shared wind for this shower: the snow leans, it is not blown.
		local wind = Roll(-.16, .16)
		for _, flake in ipairs(self.Flakes) do
			RollFlake(flake, self.Width, self.Height, wind)
		end
		showerTime, elapsedSincePaint = 0, 0
		passage:SetScript("OnUpdate", UpdateFlurry)
		return true
	end
	fx.Visit = function(self)
		if (InCombatLockdown() or not Ready(self)) then return false end
		Stop(self.Visits.Host)
		Stop(self.Visits.Sled)
		local selection = self.Portrait and math.random(2) == 1 and "Host" or "Sled"
		if (selection == "Host") then
			self.HostX = Roll(-.16, .16)
			PlaceHost(self)
		end
		Play(self.Visits[selection])
		return selection
	end
	local function Schedule(self, key, low, high, callback, firstLow, firstHigh)
		if (self[key] or not Ready(self)) then return end
		local timer
		timer = C_Timer.NewTimer(math.random(firstLow or low, firstHigh or high), function()
			if (self[key] ~= timer) then return end
			self[key] = nil
			callback(self)
			Schedule(self, key, low, high, callback)
		end)
		self[key] = timer
	end
	local Start = function(self)
		Schedule(self, "FlurryTimer", FLURRY_LOW, FLURRY_HIGH, self.Burst, FLURRY_FIRST, FLURRY_HIGH)
		-- On Winter Veil's day itself (25 December) the visitors come twice as often.
		local feast = ns.WinterVeil.IsFeastDay and ns.WinterVeil:IsFeastDay()
		local scale = feast and .5 or 1
		Schedule(self, "VisitTimer", math.floor(VISIT_LOW*scale), math.floor(VISIT_HIGH*scale), self.Visit,
			math.floor(VISIT_FIRST_LOW*scale), math.floor(VISIT_FIRST_HIGH*scale))
	end
	local StopEffects = function(self)
		for _, key in ipairs({ "FlurryTimer", "VisitTimer" }) do
			local timer = self[key]
			if (timer) then timer:Cancel(); self[key] = nil end
		end
		StopFlurry()
		Stop(self.Visits.Host)
		Stop(self.Visits.Sled)
	end
	fx.SetEnabled = function(self, enabled)
		local wasEnabled = self.Enabled
		self.Enabled = enabled
		passage:SetShown(enabled)
		if (enabled) then
			if (not showerTime) then StopFlurry() end
			if (not wasEnabled) then self:Burst() end
			Start(self)
		else
			StopEffects(self)
		end
	end
	anchor:HookScript("OnEnter", function() fx:Burst() end)
	anchor:HookScript("OnShow", function() fx:Burst(); Start(fx) end)
	anchor:HookScript("OnHide", function() StopEffects(fx) end)
	return fx
end
