-- Help menu (F1), built with the UI kit (cl_ui.lua)

local C = PHUI.Colors

-- {key binding or nil, fallback label, prefix, description}
local function helpSections()
	return {
		{title = "PROPS", color = team.GetColor(TEAM_PROP), lines = {
			{"attack", "LEFT CLICK", "", "Disguise as the prop you are looking at"},
			{"menu_context", "C", "", "Lock your prop's rotation when disguised"},
			{"speed", "SHIFT", "HOLD ", "Place a fake prop to fool the hunters (disguised, 2s)"},
			{"duck", "CTRL", "HOLD ", "Go back to human form (disguised, 3s)"},
			{"reload", "R", "HOLD ", "Make the object you look at disappear (2s, 50s cooldown)"},
			{"gm_showspare1", "F3", "", "Taunt menu"},
			{"gm_showspare2", "F4", "", "Watch a teammate's view: your prop stays still where it is. F4 again for the next one, SPACE to come back. Any damage brings you back"}
		}},
		{title = "HUNTERS", color = team.GetColor(TEAM_HUNTER), lines = {
			{"speed", "SHIFT", "", "Shockwave: pushes the objects in front of you, disguised props don't move (costs 10 HP, 30s cooldown)"},
			{"menu_context", "C", "", "Ping: the closest prop plays a sound (50s cooldown)"}
		}},
		{title = "OBJECTIVES", color = C.Text, lines = {
			{nil, "", "", "Hunters have to find and kill all the props. Don't shoot real objects too much: a wrong guess costs health!"},
			{nil, "", "", "Props have to hide from the hunters and survive until the timer runs out."}
		}},
		{title = "COMMANDS", color = C.Text, lines = {
			{nil, "ph_taunt_random", "", "Plays a random taunt"},
			{nil, "ph_taunt <file>", "", "Plays a taunt given its file name"}
		}}
	}
end

local function keyLabel(line)
	local key = line[1] && input.LookupBinding(line[1])
	return line[3] .. (key && key:upper() || line[2])
end

-- Splits a text into lines that fit in maxW
local function wrap(text, size, maxW)
	local lines, current = {}, ""
	for word in text:gmatch("%S+") do
		local try = current == "" && word || current .. " " .. word
		if current != "" && PHUI.TextSize(try, size) > maxW then
			table.insert(lines, current)
			current = word
		else
			current = try
		end
	end
	if current != "" then table.insert(lines, current) end
	return lines
end

local TEXT_SIZE = 17
local menu

local function createHelpMenu()
	menu = PHUI.Frame(math.min(ScrW() * 0.45, PHUI.Scale(880)), ScrH() * 0.7, "HELP", {close = true, subtitle = "Prop Hunt RUSH"})
	GAMEMODE.HelpMenu = menu
	menu:SetVisible(false)

	local scroll = PHUI.StyleScroll(vgui.Create("DScrollPanel", menu))
	scroll:Dock(FILL)
	local canvas = scroll:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, PHUI.Scale(8), 0)
	end

	for _, section in ipairs(helpSections()) do
		-- the widest key of the section sets the key column
		local keyW = 0
		for _, line in ipairs(section.lines) do
			keyW = math.max(keyW, PHUI.TextSize(keyLabel(line), TEXT_SIZE))
		end
		local gap = keyW > 0 && PHUI.Scale(20) || 0

		local title = vgui.Create("DPanel")
		title:SetTall(PHUI.FontHeight(22) + PHUI.Scale(18))
		function title:Paint(w, h)
			PHUI.Text(section.title, 22, 0, h - PHUI.Scale(6), section.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		end
		scroll:AddItem(title)

		for _, line in ipairs(section.lines) do
			local row = vgui.Create("DPanel")
			row.Lines = {line[4]}
			local lineH = PHUI.FontHeight(TEXT_SIZE) + PHUI.Scale(2)

			function row:PerformLayout(w, h)
				self.Lines = wrap(line[4], TEXT_SIZE, w - PHUI.Scale(24) - keyW - gap)
				local tall = #self.Lines * lineH + PHUI.Scale(12)
				if self:GetTall() != tall then self:SetTall(tall) end
			end

			function row:Paint(w, h)
				PHUI.Box(0, 0, w, h - PHUI.Scale(4), C.Panel, PHUI.Scale(8))
				local x = PHUI.Scale(12)
				local y = PHUI.Scale(4)
				PHUI.Text(keyLabel(line), TEXT_SIZE, x, y, section.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				for i, l in ipairs(self.Lines) do
					PHUI.Text(l, TEXT_SIZE, x + keyW + gap, y + (i - 1) * lineH, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, true)
				end
			end

			scroll:AddItem(row)
		end
	end
end

local function toggleHelpMenu()
	if !IsValid(menu) then
		createHelpMenu()
	end

	menu:SetVisible(!menu:IsVisible())
end

net.Receive("ph_openhelpmenu", toggleHelpMenu)
