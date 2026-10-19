-- Taunt menu (F3), built with the UI kit (cl_ui.lua)
include("sh_taunt.lua")

local menu
local lastCursorX
local lastCursorY
local C = PHUI.Colors

local function accentColor()
	return team.GetColor(LocalPlayer():Team())
end

local function saveCursor()
	lastCursorX, lastCursorY = input.GetCursorPos()
end

local function restoreCursor()
	if !lastCursorX then return end

	input.SetCursorPos(lastCursorX, lastCursorY)
	lastCursorX = nil
	lastCursorY = nil
end

local function playTaunt(command, arg)
	if arg then
		RunConsoleCommand(command, arg)
	else
		RunConsoleCommand(command)
	end

	saveCursor()
	menu:Close()
end

local function fillList(mlist, taunts, cat)
	menu.CurrentTaunts = taunts
	menu.CurrentTauntCat = cat
	for _, but in ipairs(menu.CatList:GetCanvas():GetChildren()) do
		but.Selected = but.CatName == cat
	end

	mlist:Clear()
	for _, t in pairs(taunts) do
		if !TauntAllowedForPlayer(LocalPlayer(), t) then continue end

		local row = vgui.Create("DButton")
		row:SetTall(PHUI.FontHeight(18) + PHUI.Scale(16))
		row:SetText("")

		local duration = math.Round(t.soundDuration * 10) / 10 .. "s"

		function row:Paint(w, h)
			local pad = PHUI.Scale(12)
			if self:IsDown() then
				PHUI.Box(0, 0, w, h, ColorAlpha(accentColor(), 70), PHUI.Scale(8))
			elseif self:IsHovered() then
				PHUI.Box(0, 0, w, h, C.Hover, PHUI.Scale(8))
			end

			local dw = PHUI.TextSize(duration, 15)
			local name = PHUI.Truncate(t.name, 18, w - pad * 3 - dw)
			PHUI.Text(name, 18, pad, h / 2, self:IsHovered() && accentColor() || C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			PHUI.Text(duration, 15, w - pad, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, true)
		end

		function row:DoClick()
			playTaunt("ph_taunt", t.sound[math.random(#t.sound)])
		end

		mlist:AddItem(row)
	end
end

local function addCat(clist, name, taunts, mlist, col)
	local dname = name:lower():gsub("[_]", " ")
	dname = dname:sub(1, 1):upper() .. dname:sub(2)

	local but = PHUI.Button(nil, dname, col || accentColor(), function()
		fillList(mlist, taunts, name)
	end)
	but.CatName = name

	clist:AddItem(but)
	return but
end

local function countAllowed(taunts)
	local count = 0
	for _, t in pairs(taunts) do
		if TauntAllowedForPlayer(LocalPlayer(), t) then
			count = count + 1
		end
	end

	return count
end

local function fillCats(clist, mlist)
	clist:Clear()
	addCat(clist, "all", Taunts, mlist)

	-- the server's own sounds first, in gold
	local custom = TauntCategories["custom"]
	if custom && countAllowed(custom) > 0 then
		addCat(clist, "custom", custom, mlist, C.Gold)
	end

	for name, taunts in SortedPairs(TauntCategories) do
		if name == "custom" then continue end

		local count = 0
		for _, t in pairs(taunts) do
			if TauntAllowedForPlayer(LocalPlayer(), t) then
				count = count + 1
			end
		end

		if count > 0 then
			addCat(clist, name, taunts, mlist)
		end
	end
end

local function openTauntMenu()
	restoreCursor()
	if IsValid(menu) then
		if menu:IsVisible() then
			saveCursor()
			menu:Close()
			return
		end

		-- the team (and so the allowed taunts and the colors) may have changed
		fillCats(menu.CatList, menu.TauntList)
		fillList(menu.TauntList, menu.CurrentTaunts || Taunts, menu.CurrentTauntCat || "all")
		menu:SetVisible(true)
		return
	end

	menu = PHUI.Frame(math.min(ScrW() * 0.45, PHUI.Scale(860)), ScrH() * 0.75, "TAUNTS", {close = true, subtitle = TauntMenuPhrase})

	local gap = PHUI.Scale(14)
	local leftpnl = vgui.Create("DPanel", menu)
	leftpnl:Dock(LEFT)
	leftpnl:DockMargin(0, 0, gap, 0)
	leftpnl:SetWide(menu:GetWide() * 0.3)
	leftpnl.Paint = nil

	local random = PHUI.Button(leftpnl, "Random", C.Gold, function()
		playTaunt("ph_taunt_random")
	end)
	random:Dock(BOTTOM)
	random:DockMargin(0, PHUI.Scale(8), 0, 0)

	local clist = PHUI.StyleScroll(vgui.Create("DScrollPanel", leftpnl))
	menu.CatList = clist
	clist:Dock(FILL)
	local canvas = clist:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, PHUI.Scale(6), PHUI.Scale(6))
	end

	local right = vgui.Create("DPanel", menu)
	right:Dock(FILL)
	right:DockPadding(PHUI.Scale(8), PHUI.Scale(8), PHUI.Scale(8), PHUI.Scale(8))
	function right:Paint(w, h)
		PHUI.Box(0, 0, w, h, C.Panel, PHUI.Scale(12))
	end

	local mlist = PHUI.StyleScroll(vgui.Create("DScrollPanel", right))
	menu.TauntList = mlist
	mlist:Dock(FILL)
	local canvas2 = mlist:GetCanvas()
	function canvas2:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, PHUI.Scale(6), PHUI.Scale(2))
	end

	fillCats(clist, mlist)
	fillList(mlist, Taunts, "all")
end

concommand.Add("ph_menu_taunt", openTauntMenu)
net.Receive("open_taunt_menu", openTauntMenu)

net.Receive("ph_set_taunt_menu_phrase", function()
	local value_new = net.ReadString()

	-- Prevent this from being done more than once. GMod is weird.
	if TauntMenuPhrase == value_new then return end
	TauntMenuPhrase = value_new
	if IsValid(menu) then menu.Subtitle = value_new end
end)
