-- Prop Hunt RUSH UI kit: the visual identity shared by every menu
-- (scoreboard, taunts, end of round...). Colors come from the logo.
-- Sizes are given for a 1080p screen and scaled to the player's resolution.

PHUI = PHUI || {}

PHUI.Colors = {
	Bg = Color(11, 26, 61, 242),
	Panel = Color(255, 255, 255, 14),
	Hover = Color(255, 255, 255, 24),
	Line = Color(255, 255, 255, 14),
	Text = Color(255, 255, 255),
	Muted = Color(159, 179, 217),
	Dead = Color(110, 125, 155),
	Gold = Color(255, 201, 40),
	Blue = Color(127, 211, 255),
	Shadow = Color(4, 12, 32, 160)
}

-- 1080p pixels -> screen pixels
function PHUI.Scale(v)
	return math.max(1, math.Round(v * ScrH() / 1080))
end

-- Lilita One fonts are created on demand, one per pixel size
local createdFonts = {}
function PHUI.Font(size)
	local px = PHUI.Scale(size)
	local name = "PHRush_" .. px
	if !createdFonts[name] then
		surface.CreateFont(name, {
			font = "Lilita One",
			size = px,
			weight = 400,
			antialias = true,
			extended = true
		})
		createdFonts[name] = true
	end

	return name
end

function PHUI.FontHeight(size)
	return draw.GetFontHeight(PHUI.Font(size))
end

-- Letter spacing: Lilita One is tight, a few pixels between letters make it easier to read
local function letterSpacing(font)
	return math.max(1, math.Round(draw.GetFontHeight(font) * 0.06))
end

local CHAR_PATTERN = "[%z\1-\127\194-\244][\128-\191]*"

function PHUI.TextSize(text, size)
	local font = PHUI.Font(size)
	text = tostring(text)
	surface.SetFont(font)

	local spacing = letterSpacing(font)
	local w, n = 0, 0
	for ch in text:gmatch(CHAR_PATTERN) do
		w = w + surface.GetTextSize(ch)
		n = n + 1
	end

	return w + math.max(0, n - 1) * spacing, draw.GetFontHeight(font)
end

-- Cuts the text with "..." so it never goes over maxW
function PHUI.Truncate(text, size, maxW)
	text = tostring(text)
	if PHUI.TextSize(text, size) <= maxW then return text end

	local chars = {}
	for ch in text:gmatch(CHAR_PATTERN) do table.insert(chars, ch) end

	while #chars > 0 do
		table.remove(chars)
		local cut = table.concat(chars) .. "..."
		if PHUI.TextSize(cut, size) <= maxW then return cut end
	end

	return ""
end

local function drawChars(text, font, x, y, col, spacing)
	surface.SetFont(font)
	surface.SetTextColor(col)
	for ch in text:gmatch(CHAR_PATTERN) do
		surface.SetTextPos(math.Round(x), math.Round(y))
		surface.DrawText(ch)
		x = x + surface.GetTextSize(ch) + spacing
	end
end

-- Draws text with letter spacing and a soft shadow.
-- alignX: TEXT_ALIGN_LEFT / CENTER / RIGHT, alignY: TEXT_ALIGN_TOP / CENTER / BOTTOM
function PHUI.Text(text, size, x, y, col, alignX, alignY, noShadow)
	text = tostring(text)
	local font = PHUI.Font(size)
	local w, h = PHUI.TextSize(text, size)

	if alignX == TEXT_ALIGN_CENTER then
		x = x - w / 2
	elseif alignX == TEXT_ALIGN_RIGHT then
		x = x - w
	end

	if alignY == TEXT_ALIGN_CENTER then
		y = y - h / 2
	elseif alignY == TEXT_ALIGN_BOTTOM then
		y = y - h
	end

	local spacing = letterSpacing(font)
	if !noShadow then
		local off = math.max(1, math.Round(h * 0.06))
		drawChars(text, font, x, y + off, ColorAlpha(PHUI.Colors.Shadow, PHUI.Colors.Shadow.a * (col.a / 255)), spacing)
	end
	drawChars(text, font, x, y, col, spacing)

	return w, h
end

function PHUI.Box(x, y, w, h, col, radius)
	draw.RoundedBox(radius || PHUI.Scale(10), x, y, w, h, col)
end

function PHUI.ButtonHeight(size)
	return PHUI.FontHeight(size || 18) + PHUI.Scale(16)
end

-- Rounded button tinted with a color. but.Selected keeps it highlighted.
function PHUI.Button(parent, label, col, onClick, size)
	size = size || 18
	local but = vgui.Create("DButton", parent)
	but:SetText("")
	but:SetTall(PHUI.ButtonHeight(size))
	but.Label = label
	but.Color = col || PHUI.Colors.Text
	but.Selected = false

	function but:Paint(w, h)
		local alpha = 32
		if self.Selected then
			alpha = 95
		elseif self:IsDown() then
			alpha = 80
		elseif self:IsHovered() then
			alpha = 55
		end

		PHUI.Box(0, 0, w, h, ColorAlpha(self.Color, alpha))
		local textCol = self.Selected && PHUI.Colors.Text || self.Color
		local pad = PHUI.Scale(10)
		PHUI.Text(PHUI.Truncate(self.Label, size, w - pad * 2), size, w / 2, h / 2, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	function but:DoClick()
		surface.PlaySound("ui/buttonclick.wav")
		if onClick then onClick(self) end
	end

	-- width that fits the label
	function but:SizeToLabel()
		self:SetWide(PHUI.TextSize(self.Label, size) + PHUI.Scale(40))
	end

	return but
end

-- Thin scrollbar in the menu colors
function PHUI.StyleScroll(scroll)
	local vbar = scroll:GetVBar()
	vbar:SetWide(PHUI.Scale(6))
	vbar:SetHideButtons(true)
	function vbar:Paint(w, h) draw.RoundedBox(w / 2, 0, 0, w, h, PHUI.Colors.Panel) end
	function vbar.btnGrip:Paint(w, h) draw.RoundedBox(w / 2, 0, 0, w, h, ColorAlpha(PHUI.Colors.Text, 70)) end
	scroll.Paint = nil
	return scroll
end

-- Window with the menu background, a title and an optional close button.
-- frame.Title / frame.Subtitle can be changed at any time.
function PHUI.Frame(w, h, title, opts)
	opts = opts || {}
	local frame = vgui.Create("DFrame")
	frame:SetSize(w, h)
	frame:Center()
	frame:SetTitle("")
	frame:ShowCloseButton(false)
	frame:SetDraggable(false)
	frame:SetDeleteOnClose(false)
	frame:MakePopup()
	frame:SetKeyboardInputEnabled(false)
	frame.Title = title
	frame.Subtitle = opts.subtitle
	frame.OpenTime = SysTime()

	local pad = PHUI.Scale(20)
	local titleH = title && PHUI.FontHeight(30) + PHUI.Scale(12) || 0
	frame:DockPadding(pad, pad + titleH, pad, pad)

	function frame:Paint(pw, ph)
		if opts.blur then Derma_DrawBackgroundBlur(self, self.OpenTime) end
		PHUI.Box(0, 0, pw, ph, PHUI.Colors.Bg, PHUI.Scale(16))

		if self.Title then
			local tw = PHUI.Text(self.Title, 30, pad, pad, opts.titleColor || PHUI.Colors.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			if self.Subtitle then
				local th = PHUI.FontHeight(30)
				PHUI.Text(PHUI.Truncate(self.Subtitle, 16, pw - pad * 3 - tw - PHUI.Scale(40)), 16, pad + tw + PHUI.Scale(14), pad + th * 0.85, PHUI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
			end
		end
	end

	if opts.close then
		local size = PHUI.FontHeight(30)
		local close = vgui.Create("DButton", frame)
		close:SetText("")
		close:SetSize(size, size)
		close:SetPos(w - pad - size, pad)
		function close:Paint(cw, ch)
			if self:IsHovered() then PHUI.Box(0, 0, cw, ch, PHUI.Colors.Hover) end
			PHUI.Text("X", 20, cw / 2, ch / 2, self:IsHovered() && PHUI.Colors.Text || PHUI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		function close:DoClick()
			surface.PlaySound("ui/buttonclick.wav")
			frame:Close()
		end
	end

	return frame
end

-- Fonts depend on the resolution
hook.Add("OnScreenSizeChanged", "PHUIFonts", function()
	createdFonts = {}
end)
