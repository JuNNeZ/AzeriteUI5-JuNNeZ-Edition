local addon, ns = ...

local Theme = {}
ns.Theme = Theme

local media = "Interface\\AddOns\\" .. addon .. "\\Media\\"
local tooltipFill = "Interface\\Tooltips\\UI-Tooltip-Background"
local classicPalette = {
	ink = { 0.96, 0.91, 0.83 },
	muted = { 0.75, 0.69, 0.62 },
	ember = { 1, 0.73, 0.43 },
	live = { 1, 0.57, 0.34 },
	edge = { 0.29, 0.22, 0.17 },
	metal = { 0.92, 0.80, 0.69 }
}
local palette = {}
for role, color in pairs(classicPalette) do
	palette[role] = { unpack(color) }
end
Theme.Palette = palette
Theme.Current = "classic"
Theme.Variant = "classic"
local pack = ns.ThemePacks.classic
local listeners = {}
local dialogue
local dialogueStyles = {
	[1] = {
		folder = "Theme_Brown",
		palette = {
			ink = { .19, .17, .13 }, muted = { .30, .23, .16 }, ember = { .49, .17, .12 },
			live = { 1, .93, .80 }, edge = { .50, .36, .24 }, metal = { .50, .36, .24 }
		},
		controlInk = { .99, .95, .85 }
	},
	[2] = {
		folder = "Theme_Dark",
		palette = {
			ink = { .90, .90, .90 }, muted = { .70, .70, .70 }, ember = { 1, .90, .55 },
			live = { 1, .98, .80 }, edge = { .42, .41, .38 }, metal = { .50, .50, .50 }
		},
		controlInk = { 1, .98, .80 }
	}
}

local function GetDialogueStyle()
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if not isLoaded then return end
	local loading, loaded = isLoaded("DialogueUI")
	if (loaded == true or (loaded == nil and loading == true))
		and type(DialogueUI_DB) == "table" and DUIFont_Quest_Paragraph then
		return dialogueStyles[DialogueUI_DB.Theme == 2 and 2 or 1]
	end
end

local function DialogueArt(file)
	return "Interface/AddOns/DialogueUI/Art/" .. dialogue.folder .. "/" .. file
end

function Theme.OnUpdate(paint)
	listeners[#listeners + 1] = paint
	paint()
end

function Theme.Apply(id)
	local selected = ns.ThemePacks[id]
	if not selected then
		return
	end
	local style = id == "folio" and GetDialogueStyle() or nil
	if Theme.Current == id and dialogue == style then
		return
	end
	dialogue = style
	Theme.Current, pack = id, selected
	Theme.Variant = style and style.folder or id
	for role, color in pairs((style or pack).palette or classicPalette) do
		local target = palette[role]
		target[1], target[2], target[3] = unpack(color)
	end
	for _, paint in ipairs(listeners) do
		paint()
	end
	return true
end

function Theme.HeaderExtra()
	return pack.period and 94 or 0
end

-- Art shared by every theme (quest seal, Library emblems).
function Theme.Media(name)
	return media .. name .. ".tga"
end

local function Art(name, classic)
	return media .. (pack.palette and ("Themes\\" .. Theme.Current .. "\\" .. name) or (classic or name)) .. ".tga"
end

local buttonTints = {
	normal = { 0.74, 0.68, 0.60 },
	quiet = { 0.56, 0.55, 0.53 },
	primary = { 1, 0.67, 0.38 },
	selected = { 1, 0.79, 0.55 },
	disabled = { 0.42, 0.40, 0.38 }
}
local icons = { close = 0, more = 1, down = 2, tick = 3 }

local casing = {
	bgFile = tooltipFill,
	edgeFile = media .. "options-casing-round.tga",
	edgeSize = 20,
	insets = { left = 4, right = 4, top = 8, bottom = 8 }
}
local inset = {
	bgFile = tooltipFill,
	edgeFile = media .. "options-well-round.tga",
	edgeSize = 10,
	insets = { left = 4, right = 4, top = 4, bottom = 4 }
}

function Theme.Texture(parent, layer, color, sublevel)
	local texture = parent:CreateTexture(nil, layer, nil, sublevel)
	Theme.OnUpdate(function()
		texture:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
	end)
	return texture
end

function Theme.Surface(parent, role)
	local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	local template = role == "window" and casing or inset
	local fallbackRole = role == "edit" and "inset" or role
	local art, border
	Theme.OnUpdate(function()
		if dialogue then
			frame:SetBackdrop(nil)
			if not art then
				art = frame:CreateTexture(nil, "BACKGROUND")
				art:SetAllPoints()
				if role == "window" then
					art:ClearAllPoints()
					art:SetPoint("TOPLEFT", -16, 16)
					art:SetPoint("BOTTOMRIGHT", 16, -16)
					art:SetTextureSliceMargins(80, 80, 80, 80)
					art:SetTextureSliceMode(1)
				elseif role == "inset" then
					art:SetTextureSliceMargins(8, 8, 8, 8)
					art:SetTextureSliceMode(1)
				elseif role == "menu" then
					border = frame:CreateTexture(nil, "BORDER")
					border:SetAllPoints()
					border:SetTexCoord(0, .25, 0, .25)
					border:SetTextureSliceMargins(16, 16, 16, 16)
					border:SetTextureSliceMode(1)
				end
			end
			if role == "edit" then
				art:SetTexture(DialogueArt("InputBox-SingleLine.png"))
				frame.dialogueInput = art
			elseif role == "window" then
				art:SetTexture(DialogueArt("GenericFrame-Tiled-Large.png"))
			elseif role == "menu" then
				art:SetTexture(DialogueArt("DropdownMenu-Background.jpg"))
				border:SetTexture(DialogueArt("DropdownMenu-Component.png"))
				border:Show()
			else
				art:SetTexture(DialogueArt("SubHeaderBackground.png"))
			end
			art:Show()
			return
		end
		if art then
			art:Hide()
			art:SetTexture(nil)
		end
		if border then
			border:Hide()
			border:SetTexture(nil)
		end
		if pack.palette then
			frame:SetBackdrop({
				bgFile = pack.paper and Art("paper") or tooltipFill, edgeFile = Art(role == "window" and "casing" or "well"),
				edgeSize = template.edgeSize, insets = template.insets
			})
			frame:SetBackdropColor(unpack(pack[fallbackRole]))
			frame:SetBackdropBorderColor(1, 1, 1)
		else
			frame:SetBackdrop(template)
			if role == "window" then
				frame:SetBackdropColor(0.096, 0.075, 0.060, 1)
				frame:SetBackdropBorderColor(unpack(palette.metal))
			elseif fallbackRole == "inset" then
				frame:SetBackdropColor(0.077, 0.060, 0.049, 1)
				frame:SetBackdropBorderColor(0.63, 0.51, 0.41, 1)
			else
				frame:SetBackdropColor(0.15, 0.113, 0.09, 1)
				frame:SetBackdropBorderColor(unpack(palette.metal))
			end
		end
	end)
	return frame
end

function Theme.Rule(parent, x, y, width)
	local rule = parent:CreateTexture(nil, "ARTWORK")
	Theme.OnUpdate(function()
		rule:SetTexture(dialogue and DialogueArt("Settings-Divider-H.png") or Art("rule", "bar-small"))
		if dialogue then
			rule:SetVertexColor(1, 1, 1, 1)
			rule:SetHeight(9)
		elseif pack.palette then
			rule:SetVertexColor(1, 1, 1, .90)
			rule:SetHeight(8)
		else
			rule:SetVertexColor(0.80, 0.64, 0.47, 0.8)
			rule:SetHeight(3)
		end
	end)
	rule:SetPoint("TOPLEFT", x, y)
	rule:SetWidth(width)
	return rule
end

function Theme.ControlInk(selected)
	local control = (dialogue or pack).controlInk
	if control then
		return selected and palette.live or control
	end
	return selected and palette.ember or palette.ink
end

function Theme.ColorCode(color)
	return ("|cff%02x%02x%02x"):format(
		math.floor(color[1] * 255 + .5), math.floor(color[2] * 255 + .5), math.floor(color[3] * 255 + .5))
end

function Theme.BindText(text, color)
	Theme.OnUpdate(function() text:SetTextColor(unpack(color)) end)
end

function Theme.Text(parent, font, x, y, width, color)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetPoint("TOPLEFT", x, y)
	text:SetWidth(width)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetWordWrap(true)
	local defaultFace, size, flags = text:GetFont()
	Theme.OnUpdate(function()
		local face = defaultFace
		if dialogue then
			local source = font == "GameFontNormalLarge" and DUIFont_Quest_Title_16 or DUIFont_Quest_Paragraph
			face = source and source:GetFont() or face
		end
		if face and size then text:SetFont(face, size, dialogue and "" or flags) end
		text:SetTextColor(unpack(color or palette.ink))
	end)
	return text
end

function Theme.DecorateHeader(header, rule)
	local picture = header:CreateTexture(nil, "BACKGROUND", nil, -2)
	picture:SetPoint("TOPLEFT", 16, -7)
	picture:SetSize(508, 122)
	local subtitle = Theme.Text(header, "GameFontNormal", 18, -57, 230, palette.muted)
	local scene = ns.CreateHeaderScene(header)
	Theme.OnUpdate(function()
		local extra = Theme.HeaderExtra()
		header:SetHeight(42 + extra)
		rule:ClearAllPoints()
		rule:SetPoint("TOPLEFT", 16, -39 - extra + (extra > 0 and 4 or 0))
		picture:SetShown(extra > 0)
		subtitle:SetShown(extra > 0)
		if extra > 0 then
			picture:SetTexture(Art("scene-background"))
			subtitle:SetText(pack.name)
		end
		scene:SetScene(Art("scene-atlas"), pack.period)
	end)
	return scene
end

local function ButtonTexture(button, layer)
	local texture = button:CreateTexture(nil, layer)
	texture:SetAllPoints()
	return texture
end

local function PaintButtonTexture(texture, file, margin, tiled, left, right, top, bottom)
	texture:SetTexture(file)
	texture:SetTexCoord(left or 0, right or 1, top or 0, bottom or 1)
	texture:SetTextureSliceMargins(margin, margin, margin, margin)
	texture:SetTextureSliceMode(tiled and 1 or 0)
end

local function PaintButton(button)
	local face, pressed, disabled, hover = button.skinFace, button.skinPressed, button.skinDisabled, button.skinHover
	if dialogue then
		local primary = button.skinSelected or button.skinRole == "primary"
		local file = DialogueArt(primary and "OptionBackground-Common.png" or "OptionBackground-Grey.png")
		if button.skinIconName == "close" then
			file = DialogueArt("Settings-CloseButton.png")
			PaintButtonTexture(face, file, 0, false, 0, .5, 0, .5)
			PaintButtonTexture(pressed, file, 0, false, 0, .5, 0, .5)
			PaintButtonTexture(disabled, file, 0, false, 0, .5, 0, .5)
			PaintButtonTexture(hover, file, 0, false, .5, 1, 0, .5)
		else
			PaintButtonTexture(face, file, 12, true)
			PaintButtonTexture(pressed, file, 12, true)
			local disabledFile = button.skinSelected and file or DialogueArt("OptionBackground-Grey.png")
			PaintButtonTexture(disabled, disabledFile, 12, true)
			PaintButtonTexture(hover, DialogueArt("Settings-ButtonHighlight.png"), 0)
		end
		face:SetVertexColor(1, 1, 1, 1)
		pressed:SetVertexColor(.76, .76, .76, 1)
		local shade = button.skinSelected and 1 or .66
		disabled:SetVertexColor(shade, shade, shade, button.skinSelected and 1 or .82)
		return
	end
	PaintButtonTexture(face, Art("button-face"), 8)
	PaintButtonTexture(pressed, Art("button-pressed"), 8)
	PaintButtonTexture(disabled, Art("button-face"), 8)
	PaintButtonTexture(hover, Art("button-hover"), 8)
	local tints = pack.tints or buttonTints
	local selected = button.skinSelected
	local tint = tints[selected and "selected" or button.skinRole]
	button.skinFace:SetVertexColor(unpack(tint))
	button.skinPressed:SetVertexColor(unpack(tint))
	button.skinDisabled:SetVertexColor(unpack(selected and tint or tints.disabled))
end

function Theme.SetButtonSelected(button, selected)
	if button.skinSelected ~= selected then
		button.skinSelected = selected
		PaintButton(button)
	end
end

function Theme.ButtonIcon(button, name, alignment)
	local cell = icons[name]
	local icon = button:CreateTexture(nil, "OVERLAY")
	button.skinIconName = name
	Theme.OnUpdate(function()
		if dialogue and name == "close" then
			icon:SetTexture(DialogueArt("Settings-CloseButton.png"))
			icon:SetTexCoord(.0625, .1875, .625, .875)
			icon:SetVertexColor(1, 1, 1, 1)
		else
			icon:SetTexture(Art("button-glyphs"))
			-- Sample inside the cell so filtering does not pick up its neighbour.
			icon:SetTexCoord((cell * 16 + 0.5) / 64, (cell * 16 + 15.5) / 64, 0.5 / 16, 15.5 / 16)
			icon:SetVertexColor(unpack(Theme.ControlInk(name == "tick")))
		end
	end)
	if dialogue and name == "close" then PaintButton(button) end
	icon:SetSize(14, 14)
	if alignment == "RIGHT" then
		icon:SetPoint("RIGHT", -7, 0)
		local text = button:GetFontString()
		text:ClearAllPoints()
		text:SetPoint("LEFT", 9, 0)
		text:SetPoint("RIGHT", -25, 0)
		text:SetJustifyH("LEFT")
	else
		icon:SetPoint("CENTER")
		button:GetFontString():SetAlpha(0)
	end
	return icon
end

function Theme.Button(parent, label, x, y, width, action, role, height)
	local button = CreateFrame("Button", nil, parent)
	if x then
		button:SetPoint("TOPLEFT", x, y)
	end
	button:SetSize(width, height or 24)
	button.skinRole = role or "normal"
	button.skinFace = ButtonTexture(button, "BACKGROUND")
	button.skinDisabled = ButtonTexture(button, "BACKGROUND")
	button.skinPressed = ButtonTexture(button, "BACKGROUND")
	button.skinHover = ButtonTexture(button, "HIGHLIGHT")
	button:SetNormalTexture(button.skinFace)
	button:SetDisabledTexture(button.skinDisabled)
	button:SetPushedTexture(button.skinPressed)
	button:SetHighlightTexture(button.skinHover)
	button:SetPushedTextOffset(0, -1)
	button.skinSelected = false
	Theme.OnUpdate(function() PaintButton(button) end)
	local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("LEFT", 6, 0)
	text:SetPoint("RIGHT", -6, 0)
	text:SetJustifyH("CENTER")
	text:SetMaxLines(1)
	button:SetFontString(text)
	button:SetNormalFontObject(GameFontHighlightSmall)
	button:SetDisabledFontObject(GameFontDisableSmall)
	button:SetText(label)
	button:SetScript("OnClick", action)
	return button
end

function Theme.EditBox(parent, x, y, width, height, limit)
	local box = CreateFrame("EditBox", nil, parent)
	box:SetPoint("TOPLEFT", x, y)
	box:SetSize(width, height)
	box:EnableMouse(true)
	box:SetFontObject(ChatFontNormal)
	Theme.BindText(box, palette.ink)
	box:SetTextInsets(8, 8, 0, 0)
	box:SetMaxBytes(limit)
	box:SetAutoFocus(false)
	local background = Theme.Surface(box, "edit")
	background:SetFrameLevel(math.max(0, box:GetFrameLevel() - 1))
	background:SetAllPoints()
	local function PaintFocus()
		if dialogue then
			local top = box:HasFocus() and .25 or 0
			background.dialogueInput:SetTexCoord(0, 1, top, top + .25)
		elseif box:HasFocus() then
			background:SetBackdropBorderColor(unpack(palette.ember))
		elseif pack.palette then
			background:SetBackdropBorderColor(1, 1, 1)
		else
			background:SetBackdropBorderColor(0.63, 0.51, 0.41, 1)
		end
	end
	box:SetScript("OnEditFocusGained", PaintFocus)
	box:SetScript("OnEditFocusLost", PaintFocus)
	Theme.OnUpdate(PaintFocus)
	return box
end

local tooltip, tooltipText, tooltipOwner

function Theme.Tooltip(button, getText)
	if not tooltip then
		tooltip = Theme.Surface(UIParent, "menu")
		tooltip:SetWidth(320)
		tooltip:SetFrameStrata("TOOLTIP")
		tooltip:SetClampedToScreen(true)
		tooltip:EnableMouse(false)
		tooltipText = Theme.Text(tooltip, "GameFontHighlightSmall", 11, -10, 298)
		tooltipText:SetSpacing(3)
		tooltip:Hide()
	end
	button:SetScript("OnEnter", function(self)
		local text = getText(self)
		if not text then
			return
		end
		tooltipOwner = self
		tooltip:ClearAllPoints()
		tooltip:SetPoint("BOTTOMLEFT", self, "TOPLEFT", 0, 4)
		tooltipText:SetText(text)
		tooltip:Show()
		tooltip:SetHeight(math.ceil(tooltipText:GetStringHeight()) + 20)
	end)
	local function Hide(self)
		if tooltipOwner == self then
			tooltip:Hide()
			tooltipOwner = nil
		end
	end
	button:SetScript("OnLeave", Hide)
	button:SetScript("OnHide", Hide)
end
