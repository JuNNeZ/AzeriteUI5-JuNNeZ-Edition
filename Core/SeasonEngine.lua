-- What every seasonal toy is made of: something falls, settles on the interface,
-- can be swept off, packed into a ball, thrown and broken. A look with a Figure
-- also stacks. On the whole screen the other holidays play a game of their own
-- instead of packing balls (Core/SeasonStage.lua, Core/SeasonGames/).
-- A season only brings a look: paintings, colours and a few numbers
-- (Core/SeasonLooks.lua). Core/SeasonPlay.lua decides when and where.
local addon, ns = ...
local Engine = {}
ns.SeasonEngine = Engine

local assets = "Interface\\AddOns\\" .. addon .. "\\Assets\\"
local IsSecret = function(value) return issecretvalue and issecretvalue(value) end
local Roll = function(low, high) return low + (high-low)*math.random() end

-- A name alone is Winter Veil's; other art is named with its folder.
Engine.Paint = function(texture, name)
	texture:SetTexture(assets .. (name:find("\\", 1, true) and name or "WinterVeil\\" .. name) .. ".tga")
end
local Tint = function(texture, tints, index)
	local tint = tints and tints[(index-1) % #tints + 1]
	if (tint) then texture:SetVertexColor(tint[1], tint[2], tint[3]) end
end

Engine.Size = function(frame)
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

Engine.Sprite = function(parent, name, layer, sublevel)
	local texture = parent:CreateTexture(nil, layer, nil, sublevel)
	Engine.Paint(texture, name)
	return texture
end

-- Settled snow. A ledge is a row of quads over the upper edge of something:
-- its nodes hold a snow depth each, and moving the quads' corners draws one
-- smooth outline through them. Half, Base and Top are in the units of the
-- art it was measured on; Scale turns those into the size on screen.
local BANK_GROW = 80 -- seconds from bare to full
local NewLedge = function(parent, layer, sublevel, anchor, spec, look)
	local count = spec.Nodes
	local ledge = { Anchor = anchor, Spec = spec, Depth = {}, Full = {}, Sink = {}, X = {}, Base = {}, Quads = {}, Shown = true }
	local bump = Roll(0, 6)
	for node = 0, count do
		local at = node/count*2 - 1
		-- Thin at both ends, uneven in between.
		local taper = math.min(1, (1-math.abs(at))/spec.Taper)
		ledge.Full[node] = spec.Top*math.sqrt(taper)*(.72 + .18*math.sin(node*.55+bump) + .1*math.sin(node*1.7+bump*2))
		ledge.Depth[node] = 0
		ledge.Sink[node] = spec.Sink*taper
	end
	for index = 1, count do
		local quad = Engine.Sprite(parent, look.Bank, layer, sublevel)
		quad:SetSnapToPixelGrid(false)
		quad:SetTexelSnappingBias(0)
		local u = (index-1)%4/4
		quad:SetTexCoord(u, u+.25, 0, 1)
		ledge.Quads[index] = quad
	end

	local Draw = function(index)
		local left, right = ledge.Depth[index-1], ledge.Depth[index]
		local quad = ledge.Quads[index]
		quad:SetAlpha(math.min(1, math.max(left, right)/(spec.Top*.15)))
		-- The quad is one unit high at the anchor's centre line; its corners
		-- carry the shape. Upper left, lower left, upper right, lower right.
		quad:SetVertexOffset(1, 0, ledge.Base[index-1] + left*ledge.Scale - 1)
		quad:SetVertexOffset(2, 0, ledge.Base[index-1] - ledge.Sink[index-1]*ledge.Scale)
		quad:SetVertexOffset(3, 0, ledge.Base[index] + right*ledge.Scale - 1)
		quad:SetVertexOffset(4, 0, ledge.Base[index] - ledge.Sink[index]*ledge.Scale)
	end
	local NodeAt = function(self, x)
		return (x-self.X[0])/(self.X[count]-self.X[0])*count
	end
	ledge.Draw = function(self)
		for index = 1, count do Draw(index) end
	end

	local PlaceQuads = function(self)
		for index, quad in ipairs(self.Quads) do
			quad:SetSize(self.X[index]-self.X[index-1], 1)
			quad:ClearAllPoints()
			quad:SetPoint("BOTTOMLEFT", anchor, "CENTER", self.X[index-1], 0)
		end
		self:Draw()
	end

	-- Fallen snow piles up this far above the natural cover, except where the
	-- edge is too steep to hold any.
	local Limit = function(self, node)
		local full = self.Full[node]
		return full > spec.Top*.08 and full + spec.Top*1.4 or full
	end

	-- Lays the ledge along a measured edge: a height above the anchor's centre
	-- per node, false where there is none. Steep parts hold little or no snow.
	ledge.Trace = function(self, first, last, heights)
		local moved = self.Scale ~= 1 or self.X[0] ~= first or self.X[count] ~= last
		for node = 0, count do
			if (self.Edge and self.Edge[node] ~= heights[node]) then moved = true end
		end
		if (not moved and self.Edge) then return end
		self.Scale, self.Edge = 1, heights
		local width = (last-first)/count
		local known = 0
		for node = 0, count do
			known = heights[node] or known
			local here = heights[node]
			local flat = 0
			if (here) then
				local before, after = heights[node-1], heights[node+1]
				local slope = math.max(before and math.abs(here-before) or width*2, after and math.abs(here-after) or width*2)/width
				flat = math.max(0, math.min(1, 1.6-slope*1.25))
			end
			self.X[node], self.Base[node] = first + node*width, known
			self.Full[node] = spec.Top*flat*(.76 + .16*math.sin(node*.55+bump) + .08*math.sin(node*1.7+bump*2))
			self.Sink[node] = spec.Sink
		end
		-- One soft pass, so no single node stands up as a spike.
		local left = 0
		for node = 0, count do
			local here = self.Full[node]
			self.Full[node] = math.min(here*1.2, (left + here*2 + (self.Full[node+1] or 0))/4)
			self.Depth[node] = math.min(self.Depth[node], Limit(self, node))
			left = here
		end
		PlaceQuads(self)
	end

	ledge.Place = function(self, scale, half, base)
		if (self.Scale == scale and self.Half == half and self.Shift == base) then return end
		self.Scale, self.Half, self.Shift = scale, half, base
		for node = 0, count do
			local x = (node/count*2 - 1)*half
			self.X[node] = x*scale
			self.Base[node] = (base or spec.Base(x))*scale
		end
		PlaceQuads(self)
	end

	-- Where it is, in the units of the screen the cursor is measured on.
	ledge.Locate = function(self, screenScale, left, bottom)
		self.CenterX = nil
		if (not self.Shown or not self.Scale or not Visible(anchor)) then return end
		local x, y = anchor:GetCenter()
		local scale, alpha = anchor:GetEffectiveScale(), anchor:GetEffectiveAlpha()
		if (IsSecret(x) or IsSecret(y) or IsSecret(scale) or IsSecret(alpha)) then return end
		if (type(x) ~= "number" or type(y) ~= "number" or alpha < .1) then return end
		self.Ratio = scale/screenScale
		self.CenterX, self.CenterY = x*self.Ratio - left, y*self.Ratio - bottom
	end

	ledge.Fill = function(self, share)
		for node = 0, count do self.Depth[node] = self.Full[node]*share end
		if (self.Scale) then self:Draw() end
	end

	-- Keeps this much of what lies there; the scene lowers it to nothing.
	ledge.Melt = function(self, keep)
		for node = 0, count do self.Depth[node] = self.Depth[node]*keep end
		if (self.Scale) then self:Draw() end
	end

	-- Spreads an area of loose snow around a point on the screen as a mound.
	-- False when nothing there can hold it.
	ledge.Pour = function(self, screenX, area, spread)
		if (not self.CenterX) then return false end
		local x, spacing = (screenX-self.CenterX)/self.Ratio, self.X[1]-self.X[0]
		spread = math.max(spacing*1.01, spread/self.Ratio)
		local total = 0
		for node = 0, count do
			local away = math.abs(self.X[node]-x)/spread
			if (away < 1 and self.Full[node] > spec.Top*.08) then total = total + 1-away*away end
		end
		if (total == 0) then return false end
		local depth = area/(self.Scale*self.Ratio*self.Ratio*spacing*total)
		for node = 0, count do
			local away = math.abs(self.X[node]-x)/spread
			if (away < 1 and self.Full[node] > spec.Top*.08) then
				self.Depth[node] = math.min(Limit(self, node), self.Depth[node] + depth*(1-away*away))
			end
		end
		self:Draw()
		return true
	end

	-- Height of the snow, or of the bare edge, at a point on the screen.
	ledge.SurfaceAt = function(self, screenX)
		if (not self.CenterX) then return end
		local at = NodeAt(self, (screenX-self.CenterX)/self.Ratio)
		if (at < 0 or at > count) then return end
		local node = math.min(count-1, math.floor(at))
		local part = at-node
		local left = self.Base[node] + self.Depth[node]*self.Scale
		local right = self.Base[node+1] + self.Depth[node+1]*self.Scale
		return self.CenterY + (left*(1-part) + right*part)*self.Ratio
	end

	-- Whether there is snow to take hold of at a point.
	ledge.Touches = function(self, screenX, screenY)
		if (not self.CenterX) then return false end
		local x, y = (screenX-self.CenterX)/self.Ratio, (screenY-self.CenterY)/self.Ratio
		local node = math.floor(NodeAt(self, x) + .5)
		if (node < 0 or node > count or self.Depth[node] < spec.Top*.12) then return false end
		return y > self.Base[node] - 3 and y < self.Base[node] + self.Depth[node]*self.Scale + 6
	end

	-- Fresh snow up to the natural cover, and anything steeper than about 35
	-- degrees sliding down: the edge of a sweep, or the side of a mound.
	ledge.Grow = function(self, seconds)
		local depth, full = self.Depth, self.Full
		local changed = false
		for node = 0, count do
			if (depth[node] < full[node]) then
				depth[node] = math.min(full[node], depth[node] + full[node]*seconds/BANK_GROW)
				changed = true
			end
		end
		local steep = (self.X[1]-self.X[0])*.7/self.Scale
		for _ = 1, 3 do
			for node = 1, count do
				local slide = depth[node-1] - depth[node]
				if (math.abs(slide) > steep) then
					slide = (slide > 0 and slide-steep or slide+steep)*.35
					local target = slide > 0 and node or node-1
					local room = Limit(self, target) - depth[target]
					if (full[target] > spec.Top*.08 and room > 0) then
						slide = math.max(-room, math.min(room, slide))
						depth[node-1], depth[node] = depth[node-1]-slide, depth[node]+slide
						changed = true
					end
				end
			end
		end
		if (changed) then self:Draw() end
	end

	ledge.Add = function(self, x, amount)
		local node = math.floor(NodeAt(self, x) + .5)
		if (node < 0 or node > count) then return end
		self.Depth[node] = math.max(self.Depth[node], math.min(self.Full[node], self.Depth[node] + amount))
		if (node > 0) then Draw(node) end
		if (node < count) then Draw(node+1) end
	end

	ledge.Surface = function(self, x)
		local at = NodeAt(self, x)
		local node = math.max(0, math.min(count-1, math.floor(at)))
		local part = math.max(0, math.min(1, at-node))
		return (self.Depth[node]*(1-part) + self.Depth[node+1]*part)*self.Scale
	end

	-- Takes a share of the snow within reach of a point, and returns the area
	-- taken in screen units. Snow that is not gathered is thrown as powder.
	ledge.Sweep = function(self, screenX, screenY, reach, strength, throw)
		if (not self.CenterX) then return 0 end
		local x, y = (screenX-self.CenterX)/self.Ratio, (screenY-self.CenterY)/self.Ratio
		reach = reach/self.Ratio
		if (x < self.X[0]-reach or x > self.X[count]+reach) then return 0 end
		local taken = 0
		for node = 0, count do
			local away = math.abs(self.X[node]-x)
			if (away < reach and self.Depth[node] > spec.Top*.02) then
				local base = self.Base[node]
				local top = base + self.Depth[node]*self.Scale
				if (y > base-reach*.6 and y < top+reach*.6) then
					local gone = self.Depth[node]*(1-(away/reach)^2)*strength
					self.Depth[node] = self.Depth[node]-gone
					taken = taken + gone
					if (throw and gone > spec.Top*.08) then
						throw(self.CenterX+self.X[node]*self.Ratio, self.CenterY+top*self.Ratio)
					end
				end
			end
		end
		if (taken == 0) then return 0 end
		self:Draw()
		return taken*self.Scale*self.Ratio*(self.X[1]-self.X[0])*self.Ratio
	end

	ledge.SetShown = function(self, shown)
		if (self.Shown == shown) then return end
		self.Shown = shown
		if (not shown) then self.CenterX = nil end
		for _, quad in ipairs(self.Quads) do quad:SetShown(shown) end
	end
	-- What a snowball bounces on: a round body, or half the width and height of a box.
	ledge.Bounds = function(self)
		if (not self.CenterX) then return end
		if (self.Box) then
			local box = self.Box
			return self.CenterX + box[1]*self.Ratio, self.CenterY + box[2]*self.Ratio, box[3]*self.Ratio, box[4]*self.Ratio
		elseif (spec.Body) then
			local size = spec.Body*self.Scale*self.Ratio
			return self.CenterX, self.CenterY, size, spec.Square and size or nil
		end
	end
	return ledge
end

-- Upper edges, measured on the painted borders of a 64 unit button and as a
-- fraction of the minimap (Assets/actionbutton-border*.tga, minimap-border.tga).
local Arc = function(radius)
	return function(x) return math.sqrt(math.max(0, radius*radius - x*x)) end
end
local BUTTON_LEDGES = {
	circle = { Body = 33, Nodes = 12, Half = 25, Top = 7, Taper = .8, Sink = 1.5, Base = Arc(33) },
	square = { Body = 29, Square = true, Nodes = 12, Half = 29, Top = 7, Taper = .3, Sink = 1.5, Base = function() return 28.8 end },
	rounded = { Body = 28, Square = true, Nodes = 12, Half = 26, Top = 7, Taper = .45, Sink = 1.5, Base = function(x)
		return 27.8 - math.max(0, math.abs(x)-16)^2*.055
	end },
	hex = { Body = 32, Nodes = 12, Half = 26, Top = 7, Taper = .7, Sink = 1.5, Base = function(x) return 34.6 - math.abs(x)*.62 end }
}
Engine.NewButtonLedge = function(button, shape, look)
	local spec = BUTTON_LEDGES[shape] or BUTTON_LEDGES.circle
	-- Over the metal border, under the keybind and count texts.
	local ledge = NewLedge(button.OverlayFrame, "BORDER", 2, button, spec, look)
	ledge.Kind = "Button"
	ledge.Fit = function(self)
		local width = Engine.Size(button)
		if (width) then self:Place(width/64, spec.Half) end
	end
	return ledge
end

-- The upper edge of whatever art a unit frame shows at the moment, whichever
-- theme drew it: every painting measured in Core/SeasonContours.lua that
-- is visible under the given frames, joined to one outline.
local folder = ("interface/addons/" .. addon .. "/assets/"):lower()
local handles
local ArtKey = function(texture)
	local contours = ns.SeasonContours
	local file = texture:GetTextureFilePath()
	if (IsSecret(file)) then return end
	if (type(file) == "string") then
		local name = file:lower():gsub("\\", "/"):gsub("%.%a+$", "")
		local at = name:find(folder, 1, true)
		if (at) then
			name = name:sub(at+#folder)
			return contours[name] and name
		end
	end
	-- A client that names the file some other way: compare what it calls the
	-- same painting on a texture of our own. Never read as a path.
	file = texture:GetTexture()
	if (IsSecret(file) or not file or not handles) then return end
	return handles[file]
end
Engine.LearnHandles = function(probe, names)
	handles = handles or {}
	for _, name in ipairs(names) do
		if (ns.SeasonContours[name]) then
			probe:SetTexture(assets .. name:gsub("/", "\\") .. ".tga")
			local file = probe:GetTexture()
			if (not IsSecret(file) and file) then handles[file] = name end
		end
	end
	probe:SetTexture(nil)
end

-- Only a client that does not give file paths needs this; there the current
-- theme's paintings and the stock ones are named once.
Engine.LearnThemeArt = function(part)
	local backdrop = part.Backdrop
	if (not backdrop or not backdrop.GetTextureFilePath) then return end
	local file = backdrop:GetTextureFilePath()
	if (IsSecret(file) or type(file) == "string" and file:lower():gsub("\\", "/"):find(folder, 1, true)) then return end
	local theme = ns.ThemeEffects and ns.ThemeEffects:GetTheme() or ""
	local names = {}
	for name in pairs(ns.SeasonContours) do
		local own = name:match("^([^/]+)/")
		if (not own or own == theme) then names[#names+1] = name end
	end
	local probe = part:CreateTexture()
	probe:Hide()
	Engine.LearnHandles(probe, names)
end

local SAMPLES = 128
-- Height of the painted edge at a point, as a fraction down the file.
local Sample = function(contour, u)
	if (u < 0 or u >= 1) then return end
	local at = math.floor(u*SAMPLES)*2
	local value = tonumber(contour:sub(at+1, at+2), 16)
	return value ~= 255 and value/254 or nil
end

local Gather
Gather = function(found, frame, wanted, depth)
	if (not frame or not frame.GetRegions or (frame.IsForbidden and frame:IsForbidden())) then return end
	local shown = frame:IsVisible()
	if (IsSecret(shown) or not shown) then return end
	for _, region in ipairs({ frame:GetRegions() }) do
		if (region:GetObjectType() == "Texture") then
			local visible, alpha = region:IsShown(), region:GetAlpha()
			if (not IsSecret(visible) and not IsSecret(alpha) and visible and alpha > .2) then
				local key = ArtKey(region)
				if (key and wanted(key:match("[^/]+$"))) then
					found[#found+1] = { Region = region, Contour = ns.SeasonContours[key] }
					found.Level = math.max(found.Level or 0, frame:GetFrameLevel())
				end
			end
		end
	end
	if (depth > 0) then
		for _, child in ipairs({ frame:GetChildren() }) do Gather(found, child, wanted, depth-1) end
	end
end

local ReadRect = function(region)
	local left, bottom, width, height = region:GetRect()
	local scale = region:GetEffectiveScale()
	if (IsSecret(left) or IsSecret(bottom) or IsSecret(width) or IsSecret(height) or IsSecret(scale)) then return end
	if (type(left) ~= "number" or type(width) ~= "number" or width <= 0 or height <= 0) then return end
	return left*scale, bottom*scale, width*scale, height*scale
end

-- Which paintings make up which part of a unit frame.
local PARTS = {
	Health = function(name) return name:find("^hp_") or name:find("^ornament%-") or name:find("^endcap%-") end,
	Power = function(name) return name:find("crystal", 1, true) end,
	ManaOrb = function(name) return name:find("^orb") end
}
Engine.NewArtLedge = function(owner, key, look)
	local part = owner[key]
	local frame = CreateFrame("Frame", nil, part)
	frame:SetAllPoints(part)
	frame:EnableMouse(false)
	local isBar = key == "Health"
	local spec = { Nodes = isBar and 90 or 32, Top = isBar and 6 or 6.5, Taper = .05, Sink = 1.2 }
	local ledge = NewLedge(frame, "OVERLAY", 0, part, spec, look)
	ledge.Kind = key
	ledge.Fit = function(self)
		self.Usable = false
		local partLeft, partBottom, partWidth, partHeight = ReadRect(part)
		local shown = part:IsVisible()
		if (not partLeft or IsSecret(shown) or not shown) then return end
		local scale = part:GetEffectiveScale()
		local centerX, centerY = partLeft+partWidth/2, partBottom+partHeight/2
		local found = {}
		Gather(found, part, PARTS[key], 4)
		if (part.Backdrop and part.Backdrop:GetParent() ~= part) then
			-- The casing and some themes' ornaments belong to the unit frame itself.
			Gather(found, owner, PARTS[key], 0)
			for _, child in ipairs({ owner:GetChildren() }) do
				if (child ~= part and child ~= owner.Auras and child ~= owner.Castbar) then Gather(found, child, PARTS[key], 1) end
			end
		end
		local art, first, last = {}, nil, nil
		for _, entry in ipairs(found) do
			local left, bottom, width, height = ReadRect(entry.Region)
			if (left) then
				local u1, v1, _, v2, u2 = entry.Region:GetTexCoord()
				entry.Left, entry.Top, entry.Width, entry.Height = left, bottom+height, width, height
				entry.U, entry.V, entry.UWidth, entry.VHeight = u1, v1, u2-u1, v2-v1
				if (entry.UWidth ~= 0 and entry.VHeight > 0) then
					art[#art+1] = entry
					first, last = math.min(first or left, left), math.max(last or left, left+width)
				end
			end
		end
		local EdgeAt = function(x)
			local best
			for _, entry in ipairs(art) do
				local value = Sample(entry.Contour, entry.U + (x-entry.Left)/entry.Width*entry.UWidth)
				if (value and value >= entry.V and value <= entry.V+entry.VHeight) then
					local y = entry.Top - (value-entry.V)/entry.VHeight*entry.Height
					best = math.max(best or y, y)
				end
			end
			return best
		end
		if (first) then
			-- The canvases are wider than what is painted on them.
			local probe = (last-first)/200
			while (first < last and not EdgeAt(first)) do first = first+probe end
			while (last > first and not EdgeAt(last)) do last = last-probe end
		end
		local border = owner.LegacyBorder
		if (not first or last-first < 10) then
			-- No measured art, as in the Legacy HUD: the top of its plain box.
			if (not isBar or not border) then return end
			local left, bottom, width, height = ReadRect(border)
			if (not left) then return end
			first, last = left+4*scale, left+width-4*scale
			EdgeAt = function() return bottom+height-3*scale end
			found.Level = border:GetFrameLevel()
		end
		local heights = {}
		for node = 0, spec.Nodes do
			local y = EdgeAt(first + (last-first)*node/spec.Nodes)
			heights[node] = y and (y-centerY)/scale or false
		end
		frame:SetFrameLevel((found.Level or part:GetFrameLevel())+1)
		self:Trace((first-centerX)/scale, (last-centerX)/scale, heights)
		self.Usable = true
		if (isBar) then
			self.Box = { 0, 2, partWidth/scale/2, partHeight/scale/2+6 }
		else
			-- Slightly narrower than the frame: the crystal tapers.
			self.Box = nil
			spec.Body = math.min(partWidth, partHeight)/scale*.42
		end
	end
	return ledge
end

-- A button cased by the Legacy HUD: flat along the top of its border.
Engine.NewLegacyButtonLedge = function(button, look)
	local spec = { Body = 32, Square = true, Nodes = 12, Half = 31, Top = 6, Taper = .3, Sink = 1.2, Base = function() return 31 end }
	local ledge = NewLedge(button.OverlayFrame, "BORDER", 2, button, spec, look)
	ledge.Kind = "Button"
	ledge.Fit = function(self)
		local width = Engine.Size(button)
		if (width) then self:Place(width/64, spec.Half) end
	end
	return ledge
end

Engine.NewMinimapLedge = function(anchor, radius, look)
	local frame = CreateFrame("Frame", nil, anchor)
	frame:SetAllPoints(anchor)
	frame:EnableMouse(false)
	frame:SetFrameLevel(anchor:GetFrameLevel()+9)
	local spec = { Body = radius, Nodes = 28, Half = radius*.74, Top = .055, Taper = .8, Sink = .012, Base = Arc(radius*.985) }
	local ledge = NewLedge(frame, "OVERLAY", 0, anchor, spec, look)
	ledge.Kind = "Minimap"
	ledge.Fit = function(self)
		local width = Engine.Size(anchor)
		if (width) then self:Place(width, spec.Half) end
	end
	return ledge
end

-- A scene over a frame, described for snow and painted by its look: near flakes are larger, brighter and faster than
-- far ones, and all share one slow wind. Snow settles along the bottom and on
-- the ledges the scene is given. A quick cursor blows flakes aside and sweeps
-- settled snow off; holding the left button on it packs a snowball, which can
-- be thrown, bounces, rolls up more snow and breaks. The mouse is only caught
-- by a small "hand" while the cursor rests on snow or a ball.
-- All frames are addon-owned and nothing moves in combat.
local FADE, MELT, BALLS, POWDER = 1.5, 25, 6, 90
local SWEEP_REACH, BLOW_REACH = 20, 85
local SPECK = 8 -- smaller than this, what falls is only a dot
local IDLE = 5 -- seconds without a cursor before what falls moves every other step
-- Loose snow packs down to this share of its area, and takes it up again.
local PACKED = .55
-- A thrown ball breaks at this speed into a surface; a ball set down or rolled
-- holds together until options.Break.
local THROWN, SPLASH, CHUNKS = 260, 170, 56

Engine.Screen = { Strata = "BACKGROUND", Flakes = 110, Size = 1, Pace = 1, Nodes = 72, Top = 20,
	Gravity = 900, Break = 750, Ball = 34 }
Engine.Menu = { Level = 40, Flakes = 40, Size = .75, Pace = .7, Nodes = 40, Top = 14, Share = .5,
	Gravity = 700, Break = 650, Ball = 24, KeepRight = 30 }

Engine.CreateScene = function(anchor, options, look)
	local overlay = CreateFrame("Frame", nil, anchor)
	overlay:SetAllPoints(anchor)
	overlay:EnableMouse(false)
	overlay:SetAlpha(0)
	overlay:Hide()
	-- Balls and powder fly in front of the interface; inside a window they
	-- stay in it.
	local air = CreateFrame("Frame", nil, options.Strata and anchor or overlay)
	air:SetAllPoints(anchor)
	air:EnableMouse(false)
	if (options.Strata) then
		overlay:SetFrameStrata(options.Strata)
		overlay:SetFrameLevel(0)
		air:SetFrameStrata("HIGH")
		air:Hide()
	else
		overlay:SetFrameLevel(anchor:GetFrameLevel()+options.Level)
		overlay:SetClipsChildren(true)
		air:SetFrameLevel(anchor:GetFrameLevel()+options.Level+2)
	end

	local scene = { Frame = overlay, Air = air, Flakes = {}, Powder = {}, Balls = {}, Ledges = {} }
	for index = 1, options.Flakes do
		-- Cubed, so most flakes are far away and only a few drift past close by.
		local depth = Roll(0, 1)^3
		local isNear = depth > .3
		local size = (3.5 + 13*depth)*options.Size*(look.FlakeSize or 1)
		local texture = Engine.Sprite(overlay, (isNear or not look.Far) and look.Near or look.Far, "BACKGROUND")
		texture:SetSize(size, size)
		Tint(texture, look.Tints, index)
		texture:SetAlpha(0)
		scene.Flakes[index] = {
			Texture = texture, Margin = size, Depth = depth,
			-- Fractions of the frame, so a new size keeps the snowfall.
			-- Negative is above it: the first flakes arrive one by one.
			X = Roll(0, 1), Y = -Roll(0, 1), PushX = 0, PushY = 0,
			Speed = (26 + 52*depth + Roll(0, 14))*options.Pace,
			Sway = Roll(5, 12) + 10*depth, Pace = Roll(.35, .8), Phase = Roll(0, 2*math.pi),
			-- Nobody sees a speck turn.
			Spin = (isNear or not look.Far) and size >= SPECK and Roll(-.5, .5) or nil, Size = size,
			Flutters = look.Flutters and size >= SPECK,
			Opacity = .42 + .4*depth
		}
	end

	local ground = NewLedge(overlay, "BORDER", 0, overlay,
		{ Nodes = options.Nodes, Top = options.Top, Taper = .04, Sink = 2 }, look)
	ground:Fill(options.Share or 0)
	scene.Ground = ground
	scene.Ledges[1] = ground

	for index = 1, POWDER do
		local texture = Engine.Sprite(air, look.Dust or "flake-soft", "OVERLAY")
		texture:SetAlpha(0)
		scene.Powder[index] = { Texture = texture, Life = 0 }
	end
	-- What a ball breaks into: every lump carries its share of the snow.
	scene.Chunks = {}
	for index = 1, CHUNKS do
		local texture = Engine.Sprite(air, look.Piece or look.Near, "OVERLAY", -1)
		texture:SetAlpha(0)
		Tint(texture, look.PieceTints or look.Tints, index)
		scene.Chunks[index] = { Texture = texture, Area = 0 }
	end
	for index = 1, BALLS do
		local body = Engine.Sprite(air, look.Ball, "ARTWORK", index*2-9)
		local shade = Engine.Sprite(air, look.Shade or look.Ball, "ARTWORK", index*2-8)
		if (not look.Shade) then shade:SetVertexColor(0, 0, 0, 0) end
		Tint(body, look.BallTints, index)
		body:Hide()
		shade:Hide()
		scene.Balls[index] = { Body = body, Shade = shade, Area = 0, Age = 0, Free = 0 }
	end
	-- Only the whole screen has room for a game.
	local game = options.Strata and ns.SeasonGames and ns.SeasonGames[look.Game]
	local stage = game and Engine.NewStage(scene, game, look.Game)
	scene.Stage = stage
	-- One set of clothes: the first stack of three gets dressed.
	local figure = look.Figure or {}
	local wear = { Shown = 0 }
	for name, layer in pairs({ Face = 1, Buttons = 1, Hat = 2, Band = 3, LeftArm = 0, RightArm = 0 }) do
		local file = figure[name] or layer == 0 and figure.Arm
		local texture = Engine.Sprite(air, file or look.Ball, layer == 0 and "BORDER" or "OVERLAY", layer)
		texture:Hide()
		texture.Used = file and true or false
		wear[name] = texture
	end
	wear.LeftArm:SetTexCoord(1, 0, 0, 1)
	scene.Wear = wear

	local gravity, spring = options.Gravity*(look.Gravity or 1), look.Spring or 1.3
	local clock, pending, fade, slow, turn, nextPuff, flow, melted = 0, 0, 0, 0, 0, 0, 1, 0
	local cursorX, cursorY, moveX, moveY = nil, nil, 0, 0
	local idle, owed = 0, 0
	local width, height, left, bottom, scale
	local held

	local Measure = function()
		local w, h = Engine.Size(anchor)
		local x, y, size = anchor:GetLeft(), anchor:GetBottom(), anchor:GetEffectiveScale()
		if (not w or IsSecret(x) or IsSecret(y) or IsSecret(size)) then return false end
		if (type(x) ~= "number" or type(y) ~= "number" or type(size) ~= "number") then return false end
		width, height, left, bottom, scale = w, h, x, y, size
		ground:Place(1, width/2, -height/2)
		return true
	end

	local Puff = function(x, y, speedX, speedY, water)
		nextPuff = nextPuff % POWDER + 1
		local puff = scene.Powder[nextPuff]
		puff.X, puff.Y, puff.SpeedX, puff.SpeedY = x, y, speedX, speedY
		puff.Life = Roll(.7, 1.3)
		puff.Whole = puff.Life
		local size = water and Roll(2, 3.2) or Roll(2.5, 6.5)
		puff.Texture:SetSize(size, size)
		if (water) then
			puff.Texture:SetVertexColor(.55, .78, 1)
		elseif (look.DustTint) then
			puff.Texture:SetVertexColor(unpack(look.DustTint))
		else
			Tint(puff.Texture, look.Tints, nextPuff)
		end
	end
	local Throw = function(x, y)
		for _ = 1, 2 do
			Puff(x + Roll(-4, 4), y + Roll(-2, 3),
				math.max(-260, math.min(260, moveX*.35)) + Roll(-28, 28),
				math.max(-60, math.min(190, moveY*.3)) + Roll(15, 75))
		end
	end

	-- Snowballs
	local Radius = function(ball) return math.sqrt(ball.Area/math.pi) end
	local MAX_AREA, MIN_AREA = math.pi*options.Ball^2, math.pi*3.5^2
	local hat = { Life = 0 }
	scene.Hat = hat
	-- Whatever stood on or under a ball is on its own again.
	local Unstack = function(ball)
		if (ball.Below) then ball.Below.Above = nil end
		if (ball.Above) then ball.Above.Below = nil end
		ball.Above, ball.Below = nil, nil
		ball.Free = clock + .8
	end
	-- The three balls of a snowman standing on this one.
	local Figure = function(base)
		local middle = not base.Below and base.Above
		local head = middle and middle.Above
		if (head) then return middle, head end
	end
	local DropHat = function(speedX, speedY)
		if (not hat.Worn) then return end
		-- Only the scene over the whole screen has room for confetti.
		if (hat.Party and options.Strata and not scene.Melting and Engine.OnPartyHat) then Engine.OnPartyHat(hat.X, hat.Y) end
		hat.Worn = nil
		hat.SpeedX, hat.SpeedY, hat.Spin, hat.Life = speedX, speedY, Roll(-4, 4), 14
	end
	local Remove = function(ball)
		if (hat.Worn == ball) then DropHat(Roll(-20, 20), 30) end
		Unstack(ball)
		ball.Thrown = nil
		ball.Area = 0
		if (held == ball) then held = nil end
		ball.Body:Hide()
		ball.Shade:Hide()
	end
	local nextChunk = 0
	local Chunk = function(x, y, speedX, speedY, area)
		nextChunk = nextChunk % CHUNKS + 1
		local chunk = scene.Chunks[nextChunk]
		-- One still in the air when its turn comes again lands at once.
		if (chunk.Area > 0) then ground:Pour(chunk.X, chunk.Area, 14) end
		chunk.X, chunk.Y, chunk.SpeedX, chunk.SpeedY, chunk.Area = x, y, speedX, speedY, area
		chunk.Life, chunk.Angle, chunk.Spin = 6, Roll(0, 6), Roll(-9, 9)
		-- Shown at the size of the packed lump it is.
		chunk.Radius = math.max(1.2, math.sqrt(area*PACKED/math.pi))
		chunk.Texture:SetSize(chunk.Radius*2.2, chunk.Radius*2.2)
	end
	scene.Puff, scene.Chunk = Puff, Chunk

	-- A ball bursts on a surface facing (normalX, normalY). Its snow is all
	-- accounted for: part sticks where it hit, the rest flies on as lumps that
	-- keep most of the speed along the surface, spray sideways from the force
	-- of the blow and spring back only a little.
	local Shatter = function(ball, normalX, normalY, ledge)
		normalX, normalY = normalX or 0, normalY or 1
		local radius, loose = Radius(ball), ball.Area/PACKED
		local blow = math.max(0, -(ball.SpeedX*normalX + ball.SpeedY*normalY))
		local alongX, alongY = ball.SpeedX + blow*normalX, ball.SpeedY + blow*normalY
		local hitX, hitY = ball.X - normalX*radius, ball.Y - normalY*radius
		if (normalY > .35 and ledge and not scene.Melting) then
			-- The harder it lands, the more of it is flung away.
			local stays = math.max(.2, .55 - blow/2500)
			if (ledge:Pour(hitX, loose*stays, radius*1.3)) then loose = loose*(1-stays) end
		end
		local pieces = math.max(6, math.min(24, 5 + math.floor(radius*.6)))
		local weights, total = {}, 0
		for index = 1, pieces do weights[index] = Roll(.35, 1)^2; total = total + weights[index] end
		for index = 1, pieces do
			local share = weights[index]/total
			-- Small lumps fly further than heavy ones.
			local light = 1.25 - math.min(.7, share*pieces*.35)
			local side, back, keep = Roll(-1, 1)*blow*.5*light, Roll(.12, .5)*blow*light, Roll(.45, .9)
			local off, out = Roll(-.7, .7)*radius, Roll(.7, 1.5)*radius
			Chunk(math.max(1, math.min(width-1, hitX + normalX*out - normalY*off)), hitY + normalY*out + normalX*off,
				alongX*keep + normalX*back - normalY*side + Roll(-20, 20),
				alongY*keep + normalY*back + normalX*side + Roll(-10, 30), loose*share)
		end
		for _ = 1, 6 + math.floor(radius*.4) do
			Puff(hitX + Roll(-radius, radius)*.6, hitY + Roll(0, radius)*.6,
				alongX*.3 + normalX*blow*.2 + Roll(-70, 70), alongY*.2 + normalY*blow*.2 + Roll(0, 80))
		end
		Remove(ball)
	end
	local Gain = function(ball, area)
		if (area > 0) then ball.Area = math.min(MAX_AREA, ball.Area + area*PACKED) end
	end

	-- A stack comes down: every ball goes its own way.
	local Topple = function(ball, speedX)
		while (ball.Below) do ball = ball.Below end
		if (hat.Worn) then DropHat(speedX*.5 + Roll(-40, 40), Roll(190, 280)) end
		local height = 0
		while (ball) do
			local above = ball.Above
			Unstack(ball)
			ball.SpeedX, ball.SpeedY = speedX*(.15 + height*.22) + Roll(-25, 25), Roll(20, 60)*height
			ball, height = above, height+1
		end
	end

	-- Takes the speed into a surface out of the ball. True when it broke.
	local Hit = function(ball, normalX, normalY, ledge)
		local into = ball.SpeedX*normalX + ball.SpeedY*normalY
		if (into >= 0) then return false end
		if (-into > (ball.Thrown and SPLASH or options.Break)) then Shatter(ball, normalX, normalY, ledge) return true end
		local back = -into > 60 and spring or 1
		ball.SpeedX, ball.SpeedY = ball.SpeedX - into*back*normalX, ball.SpeedY - into*back*normalY
		return false
	end

	local Collide = function(ball, ledge)
		local x, y, size, tall = ledge:Bounds()
		if (not x) then return false end
		local radius = Radius(ball)
		local awayX, awayY = ball.X-x, ball.Y-y
		if (math.abs(awayX) > size+radius or math.abs(awayY) > (tall or size)+radius) then return false end
		-- Nearest point of a box, or the centre of a round body.
		local nearX = tall and math.max(-size, math.min(size, awayX)) or 0
		local nearY = tall and math.max(-tall, math.min(tall, awayY)) or 0
		local outX, outY = awayX-nearX, awayY-nearY
		local distance = math.sqrt(outX*outX + outY*outY)
		local limit = tall and radius or size+radius
		if (distance >= limit) then return false end
		if (distance < .01) then outX, outY, distance, nearY = 0, 1, 1, tall or 0 end
		outX, outY = outX/distance, outY/distance
		ball.X, ball.Y = x + nearX + outX*limit, y + nearY + outY*limit
		if (Hit(ball, outX, outY, ledge)) then return true end
		Gain(ball, ledge:Sweep(ball.X - outX*radius, ball.Y - outY*radius, radius*.8 + 3, .8))
		return false
	end

	local MoveBall = function(ball, step)
		ball.SpeedY = ball.SpeedY - gravity*step
		local speed = math.sqrt(ball.SpeedX^2 + ball.SpeedY^2)
		local parts = math.max(1, math.min(16, math.ceil(speed*step/math.max(3, Radius(ball)*.6))))
		local part = step/parts
		for _ = 1, parts do
			local radius = Radius(ball)
			ball.X, ball.Y = ball.X + ball.SpeedX*part, ball.Y + ball.SpeedY*part
			if (ball.X < radius) then
				ball.X = radius
				if (Hit(ball, 1, 0)) then return end
			elseif (ball.X > width-radius) then
				ball.X = width-radius
				if (Hit(ball, -1, 0)) then return end
			end
			if (not options.Strata and ball.Y > height-radius) then
				ball.Y = height-radius
				if (Hit(ball, 0, -1)) then return end
			end
			for index = 2, #scene.Ledges do
				if (Collide(ball, scene.Ledges[index])) then return end
			end
			-- It sinks halfway into the bank and rolls more snow up from it.
			local floor = ground:Surface(ball.X-width/2)*.5 + radius*.92
			if (ball.Y < floor) then
				ball.Y = floor
				if (Hit(ball, 0, 1, ground)) then return end
				local rolled = math.abs(ball.SpeedX)*part
				if (rolled > .05) then
					Gain(ball, ground:Sweep(ball.X, floor-radius*.92, radius*.7 + 4, math.min(.6, rolled*.08)))
				end
				ball.SpeedX = ball.SpeedX*math.exp(-.9*part)
				if (math.abs(ball.SpeedX) < 5 or ball.Above) then ball.SpeedX, ball.Thrown = 0, nil end
			end
			ball.Angle = ball.Angle - ball.SpeedX*part/math.max(4, radius)
		end
	end

	-- Set down gently on top of a larger one, a ball stays there. Real balls
	-- would roll off each other, so the stack is held together until it is hit.
	local Settle = function(upper, lower)
		if (not look.Figure) then return false end
		if (upper == held or lower == held or upper.Area < MIN_AREA or scene.Melting) then return false end
		if (upper.Below or upper.Above or lower.Above or upper.Free > clock or lower.Free > clock) then return false end
		if (lower.Below and lower.Below.Below) then return false end
		if (not lower.Below and (math.abs(lower.SpeedX) > 5 or math.abs(lower.SpeedY) > 40)) then return false end
		if (upper.Area > lower.Area*.97) then return false end
		local reach = Radius(upper) + Radius(lower)
		if (upper.Y-lower.Y < reach*.5) then return false end
		if ((upper.SpeedX-lower.SpeedX)^2 + (upper.SpeedY-lower.SpeedY)^2 > 340^2) then return false end
		upper.Below, lower.Above = lower, upper
		upper.SpeedX, upper.SpeedY, lower.SpeedX = 0, 0, 0
		return true
	end

	-- Two balls push each other apart; the heavier one gives way less, and a
	-- stack not at all until something hits it hard.
	local Meet = function(a, b)
		if (a.Below == b or b.Below == a) then return end
		local reach = Radius(a) + Radius(b)
		local x, y = b.X-a.X, b.Y-a.Y
		local distance = math.sqrt(x*x + y*y)
		if (distance >= reach or distance < .01) then return end
		if ((a.Y > b.Y and Settle(a, b)) or (b.Y > a.Y and Settle(b, a))) then return end
		x, y = x/distance, y/distance
		local share = b.Area/(a.Area+b.Area)
		local closing = (a.SpeedX-b.SpeedX)*x + (a.SpeedY-b.SpeedY)*y
		local aStands, bStands = a.Below or a.Above, b.Below or b.Above
		if (aStands and bStands) then return end
		if ((aStands or bStands) and closing > 260) then
			Topple(aStands and a or b, aStands and b.SpeedX or a.SpeedX)
		elseif (aStands) then
			share = 0
		elseif (bStands) then
			share = 1
		end
		if (a == held) then share = 0 elseif (b == held) then share = 1 end
		local gap = reach-distance
		a.X, a.Y, b.X, b.Y = a.X - x*gap*share, a.Y - y*gap*share, b.X + x*gap*(1-share), b.Y + y*gap*(1-share)
		if (closing > SPLASH and (a.Thrown or b.Thrown)) then
			-- The thrown one bursts and leaves its push in the other.
			local push = closing*1.1
			local burstA, burstB = a.Thrown and a ~= held, b.Thrown and b ~= held
			if (not burstA and a ~= held) then a.SpeedX, a.SpeedY = a.SpeedX - x*push*share, a.SpeedY - y*push*share end
			if (not burstB and b ~= held) then b.SpeedX, b.SpeedY = b.SpeedX + x*push*(1-share), b.SpeedY + y*push*(1-share) end
			if (burstA) then Shatter(a, -x, -y) end
			if (burstB) then Shatter(b, x, y) end
			return
		end
		if (closing > 0) then
			closing = closing*1.3
			a.SpeedX, a.SpeedY = a.SpeedX - x*closing*share, a.SpeedY - y*closing*share
			b.SpeedX, b.SpeedY = b.SpeedX + x*closing*(1-share), b.SpeedY + y*closing*(1-share)
		end
	end

	-- A stacked ball sits a little way into the one below, and all of them turn
	-- upright: a heart or a face should not end on its head.
	local Upright = function(ball, step)
		local whole = math.floor(ball.Angle/(2*math.pi)+.5)*2*math.pi
		ball.Angle = ball.Angle + (whole-ball.Angle)*math.min(1, step*6)
	end
	local Carry = function(base, step)
		local ball = base.Above
		if (ball) then Upright(base, step) end
		while (ball) do
			Upright(ball, step)
			local below = ball.Below
			ball.X, ball.Y = below.X, below.Y + (Radius(below)+Radius(ball))*.84
			ball.SpeedX, ball.SpeedY = 0, 0
			ball = ball.Above
		end
	end

	local PlaceWear = function(texture, x, y, size, shown)
		shown = shown and texture.Used
		texture:SetShown(shown)
		if (not shown) then return end
		texture:SetSize(size, size)
		texture:SetPoint("CENTER", air, "BOTTOMLEFT", x, y)
	end
	local PlaceHat = function(x, y, size, angle, alpha)
		for _, texture in ipairs({ wear.Hat, wear.Band }) do
			PlaceWear(texture, x, y, size, alpha > 0 and not (hat.Party and texture == wear.Band))
			texture:SetRotation(angle)
			texture:SetAlpha(alpha)
		end
	end
	local Dress = function(step)
		local middle, head
		for _, ball in ipairs(scene.Balls) do
			if (ball.Area > 0 and ball.Above and not middle) then middle, head = Figure(ball) end
		end
		if (head and scene.Man ~= head and not scene.Melting) then
			-- It comes to life with a puff of snow.
			scene.Man, wear.Shown = head, 0
			hat.Worn, hat.Life = head, 0
			hat.Party = figure.PartyHat ~= nil and scene.Party == true
			if (figure.Hat) then Engine.Paint(wear.Hat, hat.Party and figure.PartyHat or figure.Hat) end
			local faction = UnitFactionGroup("player")
			if (IsSecret(faction)) then faction = nil end
			if (faction == "Horde") then wear.Band:SetVertexColor(.82, .12, .1)
			elseif (faction == "Alliance") then wear.Band:SetVertexColor(.16, .38, .9)
			else wear.Band:SetVertexColor(.2, .62, .26) end
			for _ = 1, 14 do Puff(head.X + Roll(-20, 20), head.Y + Roll(-10, 14), Roll(-90, 90), Roll(20, 120)) end
		elseif (not head) then
			scene.Man = nil
		end
		local dressed = head ~= nil and scene.Man == head
		wear.Shown = dressed and math.min(1, wear.Shown + step*3) or 0
		-- Overshoots a little, like something popping out.
		local grow = wear.Shown*(1 + .5*(1-wear.Shown))
		local top, belly = dressed and Radius(head) or 0, dressed and Radius(middle) or 0
		PlaceWear(wear.Face, dressed and head.X, dressed and head.Y, top*2*grow, dressed)
		PlaceWear(wear.Buttons, dressed and middle.X, dressed and middle.Y, belly*2*grow, dressed)
		PlaceWear(wear.LeftArm, dressed and middle.X-belly*1.45, dressed and middle.Y+belly*.45, belly*1.5*grow, dressed)
		PlaceWear(wear.RightArm, dressed and middle.X+belly*1.45, dressed and middle.Y+belly*.45, belly*1.5*grow, dressed)
		if (dressed and hat.Worn == head) then
			hat.Size, hat.Angle = top*1.9, .1
			hat.X, hat.Y = head.X - top*.08, head.Y + top*1.42
			PlaceHat(hat.X, hat.Y, hat.Size*grow, hat.Angle, 1)
		elseif (hat.Life > 0) then
			hat.Life = hat.Life-step
			hat.SpeedY = hat.SpeedY - gravity*.7*step
			hat.X, hat.Y = hat.X + hat.SpeedX*step, hat.Y + hat.SpeedY*step
			hat.Angle = hat.Angle + hat.Spin*step
			hat.X = math.max(hat.Size*.4, math.min(width-hat.Size*.4, hat.X))
			local floor = ground:Surface(hat.X-width/2)*.7 + hat.Size*.34
			if (hat.Y <= floor) then
				hat.Y, hat.SpeedX, hat.SpeedY, hat.Spin = floor, hat.SpeedX*math.exp(-6*step), math.max(0, -hat.SpeedY*.25-20), 0
				hat.Angle = hat.Angle + (math.floor(hat.Angle/(2*math.pi)+.5)*2*math.pi - hat.Angle)*math.min(1, step*7)
			end
			local alpha = math.max(0, math.min(1, hat.Life/1.5))
			if (scene.Melting) then alpha = math.min(alpha, (MELT+1-melted)/1.5) end
			PlaceHat(hat.X, hat.Y, hat.Size, hat.Angle, math.max(0, alpha))
		else
			PlaceHat(0, 0, 1, 0, 0)
		end
	end

	local PaintBall = function(ball)
		local size = Radius(ball)*2/.9
		for _, texture in ipairs({ ball.Body, ball.Shade }) do
			texture:SetSize(size, size)
			texture:SetPoint("CENTER", air, "BOTTOMLEFT", ball.X, ball.Y)
			texture:SetShown(ball.Area >= MIN_AREA*.4)
		end
		ball.Body:SetRotation(ball.Angle)
	end

	local BallAt = function(x, y)
		for _, ball in ipairs(scene.Balls) do
			if (ball.Area > 0 and (ball.X-x)^2 + (ball.Y-y)^2 < (Radius(ball)+5)^2) then return ball end
		end
	end

	-- The hand
	local hand = CreateFrame("Frame", nil, air)
	hand:SetSize(26, 26)
	hand:SetFrameLevel(air:GetFrameLevel()+5)
	hand:EnableMouse(true)
	hand:Hide()
	scene.Hand = hand

	local LetGo = function()
		local ball = held
		held = nil
		if (not ball) then return end
		if (ball.Area < MIN_AREA) then
			if (ball.Area > 0 and width) then Shatter(ball) else Remove(ball) end
			return
		end
		local speed = math.sqrt(ball.SpeedX^2 + ball.SpeedY^2)
		if (speed > 1600) then ball.SpeedX, ball.SpeedY = ball.SpeedX*1600/speed, ball.SpeedY*1600/speed end
		ball.Thrown = speed > THROWN or nil
	end
	scene.LetGo = LetGo

	hand:SetScript("OnMouseDown", function(_, button)
		if (button ~= "LeftButton" or not cursorX or scene.Melting) then return end
		if (stage) then return stage:Press() end
		local ball = BallAt(cursorX, cursorY)
		if (ball and (ball.Above or ball.Below)) then
			-- Lifting one out lets the rest come down; the top one just comes off.
			if (ball.Above) then Topple(ball, 0) end
			if (hat.Worn == ball) then DropHat(Roll(-60, 60), 160) end
			Unstack(ball)
		end
		if (not ball) then
			-- A free ball, or else the oldest one crumbles.
			for _, entry in ipairs(scene.Balls) do
				if (entry.Area == 0) then ball = entry break end
				-- What has been built stays standing as long as there is another.
				local built, best = entry.Above or entry.Below, ball and (ball.Above or ball.Below)
				if (not ball or (best and not built) or ((not built) == (not best) and entry.Age < ball.Age)) then ball = entry end
			end
			if (ball.Area > 0) then
				if (ball.Above) then Topple(ball, 0) end
				Shatter(ball)
			end
			ball.Area, ball.Age, ball.Angle = .01, clock, Roll(0, 6)
		end
		ball.X, ball.Y, ball.SpeedX, ball.SpeedY, ball.Thrown = cursorX, cursorY, 0, 0, nil
		held = ball
	end)
	hand:SetScript("OnMouseUp", function() if (stage) then stage:Release() else LetGo() end end)

	local PlaceHand = function()
		local show = held ~= nil or stage ~= nil and stage.Held ~= nil
		if (not show and cursorX and not scene.Melting and not IsMouseButtonDown()
			and cursorX > 0 and cursorX < width - (options.KeepRight or 0)) then
			if (stage) then show = stage:At(cursorX, cursorY) ~= nil end
		end
		if (not show and not stage and cursorX and not scene.Melting and not IsMouseButtonDown()
			and cursorX > 0 and cursorX < width - (options.KeepRight or 0)) then
			show = BallAt(cursorX, cursorY) ~= nil
			for _, ledge in ipairs(scene.Ledges) do
				if (show) then break end
				show = ledge:Touches(cursorX, cursorY)
			end
		end
		if (show) then hand:SetPoint("CENTER", air, "BOTTOMLEFT", cursorX or (held or stage.Held).X, cursorY or (held or stage.Held).Y) end
		hand:SetShown(show)
	end

	-- A fast sweep skips far between two frames, so it is walked in steps.
	local Sweep = function(fromX, fromY, speed)
		local reach = held and 14 + Radius(held)*.7 or SWEEP_REACH
		-- A slow hand leaves the snow lying, so it can be taken hold of.
		local strength = held and .85 or math.max(0, math.min(1, (speed-300)/600))
		-- What a game puts in the hand does not sweep, and sowing must not clear.
		if (strength == 0 or stage and (stage.Held or game.Keeps)) then return end
		local steps = math.max(1, math.min(100, math.ceil(math.sqrt((cursorX-fromX)^2 + (cursorY-fromY)^2)/(reach*.8))))
		for step = 1, steps do
			local x, y = fromX + (cursorX-fromX)*step/steps, fromY + (cursorY-fromY)*step/steps
			for _, ledge in ipairs(scene.Ledges) do
				if (ledge.CenterX) then
					local area = ledge:Sweep(x, y, reach, strength, not held and Throw or nil)
					if (held) then Gain(held, area) end
				end
			end
		end
	end

	local ReadCursor = function(step)
		moveX, moveY = 0, 0
		local x, y = GetCursorPosition()
		-- The pointer is hidden and parked while the camera is being turned.
		if (IsSecret(x) or IsSecret(y) or type(x) ~= "number" or type(y) ~= "number"
			or (IsMouselooking and IsMouselooking())) then
			cursorX = nil
			return
		end
		local fromX, fromY = cursorX, cursorY
		cursorX, cursorY = x/scale - left, y/scale - bottom
		if (fromX) then
			moveX, moveY = (cursorX-fromX)/step, (cursorY-fromY)/step
			if (held or moveX ~= 0 or moveY ~= 0) then
				-- Reaching down for the snow is not a sweep; moving along it is.
				Sweep(fromX, fromY, math.sqrt(moveX*moveX + moveY*moveY*.12))
			end
		end
	end

	local MoveBalls = function(step)
		-- The release can be missed when another frame takes the mouse.
		if (held and (not cursorX or not IsMouseButtonDown("LeftButton"))) then LetGo() end
		if (held) then
			local follow = 1-math.exp(-16*step)
			held.X = math.max(0, math.min(width, cursorX))
			held.Y = math.max(0, math.min(height, cursorY))
			held.SpeedX = held.SpeedX + (moveX-held.SpeedX)*follow
			held.SpeedY = held.SpeedY + (moveY-held.SpeedY)*follow
			held.Angle = held.Angle - moveX*step/math.max(8, Radius(held))
		end
		for _, ball in ipairs(scene.Balls) do
			if (ball.Area > 0 and ball ~= held and not ball.Below) then
				MoveBall(ball, step)
				if (ball.Area > 0) then Carry(ball, step) end
			end
		end
		for index = 1, BALLS-1 do
			for other = index+1, BALLS do
				local a, b = scene.Balls[index], scene.Balls[other]
				if (a.Area > 0 and b.Area > 0) then Meet(a, b) end
			end
		end
		for _, ball in ipairs(scene.Balls) do
			if (ball.Area > 0) then PaintBall(ball) end
		end
		Dress(step)
	end

	local MoveFlakes = function(step)
		local wind = (9*math.sin(clock*.11) + 5*math.sin(clock*.29))*options.Pace
		local moving = cursorX and (moveX ~= 0 or moveY ~= 0)
		local calm = math.exp(-2.2*step)
		for _, flake in ipairs(scene.Flakes) do
			local texture, margin = flake.Texture, flake.Margin
			if (moving and flake.ScreenX) then
				local away = math.sqrt((flake.ScreenX-cursorX)^2 + (flake.ScreenY-cursorY)^2)
				if (away < BLOW_REACH) then
					local force = (1-away/BLOW_REACH)*math.min(1, step*14)
					flake.PushX = math.max(-420, math.min(420, flake.PushX + (moveX*.45-flake.PushX)*force))
					flake.PushY = math.max(-420, math.min(420, flake.PushY + (moveY*.45-flake.PushY)*force))
				end
			end
			flake.PushX, flake.PushY = flake.PushX*calm, flake.PushY*calm
			flake.Y = math.max(-1, flake.Y + (flake.Speed-(look.Rises and -flake.PushY or flake.PushY))*step/height)
			flake.X = (flake.X + (wind*(.4 + flake.Depth) + flake.PushX)*step/width) % 1
			local y = flake.Y*height
			-- Wraps outside both edges.
			local x = flake.X*(width + 2*margin + 2*flake.Sway) - margin - flake.Sway
				+ flake.Sway*math.sin(clock*flake.Pace + flake.Phase)
			-- What rises, like sparks and bubbles, runs the same way upside down.
			local above = look.Rises and height-y or height-y - ground:Surface(x-width/2)
			if (above <= 0) then
				if (not scene.Melting and not look.Rises) then ground:Add(x-width/2, margin*.16) end
				flake.Y, flake.X = -margin/height, Roll(0, 1)
				flake.PushX, flake.PushY, flake.ScreenX, flake.Gone = 0, 0, nil, true
				texture:SetAlpha(0)
			elseif (y >= -margin) then
				flake.ScreenX, flake.ScreenY = x, look.Rises and y or height-y
				texture:SetPoint("CENTER", overlay, "TOPLEFT", x, flake.ScreenY-height)
				-- Petals and leaves show their edge and their face in turn.
				if (flake.Flutters) then
					texture:SetSize(flake.Size, flake.Size*(.3 + .7*math.abs(math.cos(clock*flake.Pace*2.4 + flake.Phase))))
				end
				if (flake.Spin) then texture:SetRotation(clock*flake.Spin) end
				texture:SetAlpha(flake.Opacity*flow*math.min(1, above/12))
				flake.Gone = nil
			elseif (not flake.Gone) then
				flake.ScreenX, flake.Gone = nil, true
				texture:SetAlpha(0)
			end
		end
	end

	local MovePowder = function(step)
		local drag = math.exp(-1.6*step)
		for _, puff in ipairs(scene.Powder) do
			if (puff.Life > 0) then
				puff.Life = puff.Life-step
				puff.SpeedX, puff.SpeedY = puff.SpeedX*drag, puff.SpeedY*drag - 230*step
				puff.X, puff.Y = puff.X + puff.SpeedX*step, puff.Y + puff.SpeedY*step
				puff.Texture:SetPoint("CENTER", air, "BOTTOMLEFT", puff.X, puff.Y)
				puff.Texture:SetAlpha(math.max(0, math.min(.9, puff.Life/puff.Whole*1.5)))
			end
		end
	end

	-- Lumps fall, glance off round bodies and end as snow where they land.
	local MoveChunks = function(step)
		local drag = math.exp(-.35*step)
		for _, chunk in ipairs(scene.Chunks) do
			if (chunk.Area > 0) then
				local fromY = chunk.Y
				chunk.Life = chunk.Life-step
				chunk.SpeedX, chunk.SpeedY = chunk.SpeedX*drag, chunk.SpeedY*drag - gravity*step
				chunk.X, chunk.Y = chunk.X + chunk.SpeedX*step, chunk.Y + chunk.SpeedY*step
				chunk.Angle = chunk.Angle + chunk.Spin*step
				if (chunk.X < 0 or chunk.X > width) then
					chunk.X, chunk.SpeedX = math.max(0, math.min(width, chunk.X)), -chunk.SpeedX*.2
				end
				local landed = chunk.Life <= 0
				if (chunk.SpeedY < 0) then
					for index = 2, #scene.Ledges do
						local ledge = scene.Ledges[index]
						local top = not landed and ledge:SurfaceAt(chunk.X)
						-- Only from above: what passes in front of a frame falls on.
						if (top and chunk.Y <= top and fromY >= top-3) then
							if (scene.Melting or ledge:Pour(chunk.X, chunk.Area, chunk.Radius*2.2)) then
								landed = true
							else
								-- Too steep to lie on: it tumbles off to its side.
								chunk.Y = top
								chunk.SpeedX = chunk.SpeedX*.6 + (chunk.X > ledge.CenterX and 1 or -1)*math.abs(chunk.SpeedY)*.35
								chunk.SpeedY = chunk.SpeedY*.4
							end
						end
					end
					if (not landed and chunk.Y <= ground:Surface(chunk.X-width/2)) then
						if (not scene.Melting) then ground:Pour(chunk.X, chunk.Area, chunk.Radius*2.2) end
						landed = true
					end
				end
				if (landed) then
					chunk.Area = 0
					chunk.Texture:SetAlpha(0)
				else
					chunk.Texture:SetPoint("CENTER", air, "BOTTOMLEFT", chunk.X, chunk.Y)
					chunk.Texture:SetRotation(chunk.Angle)
					chunk.Texture:SetAlpha(1)
				end
			end
		end
	end

	-- Meltwater falls from the middle of a ledge that still holds snow.
	local Drip = function(ledge)
		if (not look.Drips or ledge == ground or Roll(0, 1) > .35) then return end
		local node = math.floor(Roll(1, ledge.Spec.Nodes-.01))
		if (ledge.Depth[node] > ledge.Spec.Top*.1) then
			Puff(ledge.CenterX + ledge.X[node]*ledge.Ratio, ledge.CenterY + ledge.Base[node]*ledge.Ratio, 0, -10, true)
		end
	end

	local Update = function(self, elapsed)
		if (InCombatLockdown()) then return end
		-- Uncapped frame rates gain nothing from more than about 80 steps a second.
		pending = pending + elapsed
		if (pending < .012) then return end
		local step = math.min(pending, .1)
		pending = 0
		if (not Measure()) then return end
		clock = clock + step
		if (fade < 1) then
			fade = math.min(1, fade + step/FADE)
			self:SetAlpha(fade)
		end
		if (scene.Melting) then
			melted = melted + step
			if (melted > MELT+1) then return scene:Clear() end
			for _, ball in ipairs(scene.Balls) do
				if (ball.Area > 0) then
					ball.Area = ball.Area - MAX_AREA*step/MELT
					if (ball.Area <= MIN_AREA*.4) then Remove(ball) end
				end
			end
		end
		-- It stops snowing before the last of it has melted.
		flow = math.max(0, math.min(1, flow + (scene.Melting and -step/9 or step/3)))
		-- Every ledge twice a second, a few at a time.
		local ledges = scene.Ledges
		slow = math.min(#ledges, slow + #ledges*step*2)
		while (slow >= 1) do
			slow, turn = slow-1, turn % #ledges + 1
			local ledge = ledges[turn]
			ledge:Locate(scale, left, bottom)
			if (ledge.CenterX) then
				if (scene.Melting) then
					local left = math.max(0, MELT-melted)
					ledge:Melt(left/(left+.5))
					Drip(ledge)
				else
					local share = scene.Hurry
					local middle = math.floor(ledge.Spec.Nodes/2)
					ledge:Grow(share and ledge.Depth[middle] < ledge.Full[middle]*share and 5 or .5)
				end
			end
		end
		ReadCursor(step)
		-- Watched closely while the hand moves; while playing on, half as often.
		idle = (moveX ~= 0 or moveY ~= 0) and 0 or idle+step
		owed = owed+step
		if (idle < IDLE or owed > step) then
			MoveFlakes(owed)
			owed = 0
		end
		if (stage) then stage:Update(step, width, height, cursorX, cursorY, moveX, moveY) else MoveBalls(step) end
		MoveChunks(step)
		MovePowder(step)
		PlaceHand()
	end

	overlay:SetScript("OnShow", function(self)
		fade, pending, slow, cursorX = 0, 0, #scene.Ledges, nil
		self:SetAlpha(scene.Still and 1 or 0)
		Measure()
	end)
	overlay:SetScript("OnHide", function() scene:Rest() end)
	overlay:SetScript("OnSizeChanged", Measure)

	-- Everything it settles on besides the ground; the owner keeps the ledges.
	scene.SetLedges = function(self, ledges)
		for index = #self.Ledges, 2, -1 do self.Ledges[index] = nil end
		for _, ledge in ipairs(ledges) do
			ledge:Fit()
			self.Ledges[#self.Ledges+1] = ledge
		end
	end

	-- Drops what is in the hand and in the air, and gives the mouse back.
	scene.Rest = function(self)
		for _, ball in ipairs(self.Balls) do Remove(ball) end
		self.Man, hat.Worn, hat.Life = nil, nil, 0
		for _, name in ipairs({ "Face", "Buttons", "Hat", "Band", "LeftArm", "RightArm" }) do wear[name]:Hide() end
		for _, puff in ipairs(self.Powder) do puff.Life = 0; puff.Texture:SetAlpha(0) end
		for _, chunk in ipairs(self.Chunks) do chunk.Area = 0; chunk.Texture:SetAlpha(0) end
		hand:Hide()
		if (stage) then stage:Clear() end
	end

	-- The big moment at once, for /azseason finale: three balls already stacked,
	-- or what the season's game works towards.
	scene.Build = function(self)
		if (stage) then
			if (not overlay:IsShown() or self.Melting or not Measure()) then return false end
			if (not stage.Running) then stage:After(2, function() game.Finale(stage) end) else game.Finale(stage) end
			return true
		end
		if (not overlay:IsShown() or self.Melting or not Measure()) then return false end
		for _, ball in ipairs(self.Balls) do Remove(ball) end
		local below
		for index, share in ipairs({ .94, .7, .5 }) do
			local ball = self.Balls[index]
			local radius = options.Ball*share
			ball.Area, ball.Age, ball.Angle, ball.Free = math.pi*radius^2, clock, Roll(0, 6), 0
			ball.X, ball.SpeedX, ball.SpeedY = width*.5, 0, 0
			ball.Y = below and below.Y + (Radius(below)+radius)*.84 or ground:Surface(0)*.5 + radius*.92
			if (below) then ball.Below, below.Above = below, ball end
			below = ball
		end
		return true
	end

	-- For a window: there whenever the window is; still means settled snow only.
	scene.SetShown = function(self, shown, animate)
		self.Still = not animate
		if (not animate) then
			self:Rest()
			for _, flake in ipairs(self.Flakes) do flake.Texture:SetAlpha(0) end
			fade = 1
			overlay:SetAlpha(1)
		end
		overlay:SetScript("OnUpdate", animate and Update or nil)
		if (overlay:IsShown() ~= shown) then overlay:SetShown(shown) end
		if (shown) then Measure() end
	end

	-- For the screen: snow from bare, or let what lies there melt away. A
	-- short occasion hurries the first snow along, up to a share of the full depth.
	scene.Start = function(self, share)
		self.Melting = false
		self.Hurry = share
		for _, ledge in ipairs(self.Ledges) do ledge:SetShown(true) end
		if (overlay:IsShown()) then return end
		for _, flake in ipairs(self.Flakes) do flake.Y = share and Roll(-.6, .8) or -Roll(0, 1) end
		flow = 1
		overlay:SetScript("OnUpdate", Update)
		air:Show()
		overlay:Show()
	end
	scene.Thaw = function(self)
		if (self.Melting or not overlay:IsShown()) then return end
		self.Melting, melted = true, 0
		LetGo()
		hand:Hide()
	end
	scene.Clear = function(self)
		self.Melting = false
		overlay:SetScript("OnUpdate", nil)
		self:Rest()
		for _, ledge in ipairs(self.Ledges) do
			ledge:Fill(0)
			ledge:SetShown(false)
		end
		air:Hide()
		overlay:Hide()
	end
	return scene
end

-- The switch in the options header, drawn as what falls: lit while it does.
Engine.CreateToggle = function(header, version, onClick, onTooltip)
	local button = CreateFrame("Button", nil, header)
	button:SetSize(24, 24)
	if (version) then
		button:SetPoint("RIGHT", version, "LEFT", -6, 0)
	else
		button:SetPoint("RIGHT", header, "RIGHT", -36, 0)
	end
	local flake = Engine.Sprite(button, "flake", "ARTWORK")
	button.Tint = { .78, .93, 1 }
	flake:SetSize(20, 20)
	flake:SetPoint("CENTER", button, "CENTER", 0, 0)
	local lit, hovered = false, false
	local Paint = function()
		if (lit) then flake:SetVertexColor(unpack(button.Tint)) else flake:SetVertexColor(.5, .5, .5) end
		flake:SetAlpha(hovered and 1 or lit and .9 or .45)
	end
	button.Flake = flake
	button.SetLook = function(_, look)
		Engine.Paint(flake, look.Near)
		button.Tint = look.Tints and look.Tints[1] or { 1, 1, 1 }
		Paint()
	end
	button.SetLit = function(_, value) lit = value and true or false; Paint() end
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self) hovered = true; Paint(); onTooltip(self) end)
	button:SetScript("OnLeave", function() hovered = false; Paint(); GameTooltip:Hide() end)
	Paint()
	return button
end
