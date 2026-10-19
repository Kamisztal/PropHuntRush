-- Scoreboard (Tab), in the colors of the Prop Hunt RUSH logo:
-- night blue background, gold hunters, light blue props, Lilita One font.

if GAMEMODE && IsValid(GAMEMODE.ScoreboardPanel) then
	GAMEMODE.ScoreboardPanel:Remove()
end

local menu

-- Lilita One (resource/fonts/LilitaOne-Regular.ttf, SIL Open Font License)
for _, size in ipairs({14, 18, 22, 28}) do
	surface.CreateFont("PHRush" .. size, {
		font = "Lilita One",
		size = math.Round(size * ScrH() / 1080 * 1.2),
		weight = 400,
		antialias = true
	})
end

local COLOR_BG = Color(11, 26, 61, 235)
local COLOR_PANEL = Color(255, 255, 255, 15)
local COLOR_LINE = Color(255, 255, 255, 12)
local COLOR_HOVER = Color(255, 255, 255, 18)
local COLOR_TEXT = Color(255, 255, 255)
local COLOR_MUTED = Color(159, 179, 217)
local COLOR_DEAD = Color(110, 125, 155)

local logo = Material("prophunt_rush/logo.png", "smooth")
local skull = Material("icon16/cross.png", "smooth")
local muted = Material("icon16/sound_mute.png", "smooth")

local function withAlpha(col, a)
	return Color(col.r, col.g, col.b, a)
end

-- Per team: which stat is shown and how it is read
local teamStats = {
	[TEAM_HUNTER] = {name = "Kills", get = function(ply) return ply:Frags() end},
	[TEAM_PROP] = {name = "Survived", get = function(ply) return ply:GetNWInt("PHSurvived", 0) end}
}

local phaseNames = {
	[ROUND_WAIT] = "Waiting",
	[ROUND_HIDE] = "Hiding",
	[ROUND_SEEK] = "Hunting",
	[ROUND_POST] = "Round over",
	[ROUND_MAPVOTE] = "Map vote"
}

-- Time left in the current phase, or nil
local function phaseTimeLeft()
	local state = GAMEMODE:GetGameState()
	local left
	if state == ROUND_HIDE then
		left = GAMEMODE.HidingTime:GetInt() - GAMEMODE:GetStateRunningTime()
	elseif state == ROUND_SEEK then
		local settings = GAMEMODE:GetRoundSettings()
		left = (settings.RoundTime || 5 * 60) - GAMEMODE:GetStateRunningTime()
	end

	if !left then return end
	left = math.max(0, math.floor(left))
	return string.format("%d:%02d", math.floor(left / 60), left % 60)
end

local function addPlayerRow(mlist, ply, pteam)
	local row = vgui.Create("DButton")
	row.player = ply
	row.ctime = CurTime()
	row:SetTall(math.Round(ScrH() * 0.04))
	row:SetText("")

	local avatar = vgui.Create("AvatarImage", row)
	avatar:SetPlayer(ply, 64)
	avatar:SetMouseInputEnabled(false)

	function row:PerformLayout(w, h)
		local s = h - 8
		avatar:SetSize(s, s)
		avatar:SetPos(8, 4)
	end

	function row:Paint(w, h)
		if !IsValid(ply) then return end

		local alive = ply:Alive()
		avatar:SetAlpha(alive && 255 || 70)

		if self:IsHovered() then
			draw.RoundedBox(6, 0, 0, w, h, COLOR_HOVER)
		end
		surface.SetDrawColor(COLOR_LINE)
		surface.DrawRect(0, h - 1, w, 1)

		local s = h - 8
		local x = 8 + s + 10

		-- dead: skull on the avatar, grey and struck name
		if !alive then
			surface.SetMaterial(skull)
			surface.SetDrawColor(255, 255, 255, 230)
			surface.DrawTexturedRect(8 + s / 2 - 8, h / 2 - 8, 16, 16)
		end

		local nameCol = alive && COLOR_TEXT || COLOR_DEAD
		local name = ply:Nick()
		surface.SetFont("PHRush18")
		local nw, nh = surface.GetTextSize(name)
		draw.SimpleText(name, "PHRush18", x, h / 2, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if !alive then
			surface.SetDrawColor(nameCol)
			surface.DrawRect(x, h / 2, nw, 2)
		end

		if ply:IsMuted() then
			surface.SetMaterial(muted)
			surface.SetDrawColor(255, 255, 255, 200)
			surface.DrawTexturedRect(x + nw + 8, h / 2 - 8, 16, 16)
		end

		-- columns: stat, ping
		local stat = teamStats[pteam]
		draw.SimpleText(ply:Ping(), "PHRush14", w - 12, h / 2, COLOR_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		if stat then
			draw.SimpleText(stat.get(ply), "PHRush18", w - 80, h / 2, nameCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	function row:DoClick()
		if IsValid(ply) then
			GAMEMODE:DoScoreboardActionPopup(ply)
		end
	end

	mlist:AddItem(row)
end

-- Adds new players and removes the ones who left or changed team
local function refreshPlayerRows(mlist, pteam)
	local now = CurTime()
	for _, ply in ipairs(team.GetPlayers(pteam)) do
		local found = false
		for _, row in ipairs(mlist:GetCanvas():GetChildren()) do
			if row.player == ply then
				found = true
				row.ctime = now
			end
		end

		if !found then
			addPlayerRow(mlist, ply, pteam)
		end
	end

	local removed = false
	for _, row in ipairs(mlist:GetCanvas():GetChildren()) do
		if !row.perm && row.ctime != now then
			row:Remove()
			removed = true
		end
	end

	if removed then
		timer.Simple(0, function()
			if IsValid(mlist) then mlist:GetCanvas():InvalidateLayout() end
		end)
	end
end

local function makeButton(parent, text, col, onClick)
	local but = vgui.Create("DButton", parent)
	but:SetText("")

	function but:Paint(w, h)
		local a = self:IsDown() && 70 || (self:IsHovered() && 55 || 35)
		draw.RoundedBox(8, 0, 0, w, h, withAlpha(col, a))
		draw.SimpleText(text, "PHRush18", w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	but.DoClick = onClick
	return but
end

local function makeTeamColumn(parent, pteam)
	local teamCol = team.GetColor(pteam)
	local stat = teamStats[pteam]

	local pnl = vgui.Create("DPanel", parent)
	function pnl:Paint(w, h)
		draw.RoundedBox(12, 0, 0, w, h, COLOR_PANEL)
	end

	-- header: team name + count
	local head = vgui.Create("DPanel", pnl)
	head:Dock(TOP)
	head:SetTall(math.Round(ScrH() * 0.05))
	function head:Paint(w, h)
		draw.RoundedBoxEx(12, 0, 0, w, h, withAlpha(teamCol, 36), true, true, false, false)
		draw.SimpleText(string.upper(team.GetName(pteam)), "PHRush22", 12, h / 2, teamCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local players = team.GetPlayers(pteam)
		local count = tostring(#players)
		if pteam == TEAM_PROP then
			local alive = 0
			for _, ply in ipairs(players) do
				if ply:Alive() then alive = alive + 1 end
			end
			count = alive .. " / " .. #players .. " alive"
		end
		draw.SimpleText(count, "PHRush18", w - 12, h / 2, COLOR_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	-- join button at the bottom
	local join = makeButton(pnl, "Join", teamCol, function()
		RunConsoleCommand("ph_jointeam", pteam)
	end)
	join:Dock(BOTTOM)
	join:DockMargin(10, 6, 10, 10)
	join:SetTall(math.Round(ScrH() * 0.035))

	local mlist = vgui.Create("DScrollPanel", pnl)
	mlist:Dock(FILL)
	mlist:DockMargin(4, 4, 4, 0)
	local canvas = mlist:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
	end

	-- column titles
	local titles = vgui.Create("DPanel")
	titles:SetTall(draw.GetFontHeight("PHRush14") + 6)
	titles.perm = true
	function titles:Paint(w, h)
		draw.SimpleText("Player", "PHRush14", 8, h / 2, COLOR_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if stat then
			draw.SimpleText(stat.name, "PHRush14", w - 80, h / 2, COLOR_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		draw.SimpleText("Ping", "PHRush14", w - 12, h / 2, COLOR_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end
	mlist:AddItem(titles)

	function pnl:Think()
		if !self.RefreshWait || self.RefreshWait < CurTime() then
			self.RefreshWait = CurTime() + 0.1
			refreshPlayerRows(mlist, pteam)
		end
	end

	return pnl
end

local function createScoreboardPanel()
	menu = vgui.Create("DFrame")
	GAMEMODE.ScoreboardPanel = menu
	menu:SetSize(math.min(ScrW() * 0.7, 1300), ScrH() * 0.8)
	menu:Center()
	menu:MakePopup()
	menu:SetKeyboardInputEnabled(false)
	menu:SetDeleteOnClose(false)
	menu:SetDraggable(false)
	menu:ShowCloseButton(false)
	menu:SetTitle("")
	menu:DockPadding(18, 14, 18, 14)

	function menu:Paint(w, h)
		Derma_DrawBackgroundBlur(self, self.OpenTime || 0)
		draw.RoundedBox(16, 0, 0, w, h, COLOR_BG)
	end

	-- header: logo on the left, map / round / phase on the right
	local header = vgui.Create("DPanel", menu)
	header:Dock(TOP)
	header:SetTall(math.Round(ScrH() * 0.1))
	header:DockMargin(0, 0, 0, 10)
	function header:Paint(w, h)
		local lh = h
		local lw = lh * logo:Width() / math.max(logo:Height(), 1)
		surface.SetMaterial(logo)
		surface.SetDrawColor(255, 255, 255)
		surface.DrawTexturedRect(-lh * 0.15, 0, lw, lh)

		local fh = draw.GetFontHeight("PHRush22")
		draw.SimpleText(game.GetMap(), "PHRush22", w, h / 2 - fh, COLOR_TEXT, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local round = GetGlobalInt("PHRound", 0)
		local limit = GAMEMODE.RoundLimit:GetInt()
		local roundTxt = "Round " .. round .. (limit > 0 && (" / " .. limit) || "")
		draw.SimpleText(roundTxt, "PHRush18", w, h / 2, COLOR_MUTED, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		local phase = phaseNames[GAMEMODE:GetGameState()] || ""
		local left = phaseTimeLeft()
		local phaseTxt = left && (phase .. "  " .. left) || phase
		draw.SimpleText(phaseTxt, "PHRush18", w, h / 2 + fh, team.GetColor(TEAM_HUNTER), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	-- footer: credits
	local credits = vgui.Create("DPanel", menu)
	credits:Dock(BOTTOM)
	credits:SetTall(draw.GetFontHeight("PHRush14") + 4)
	credits:DockMargin(0, 8, 0, 0)
	function credits:Paint(w, h)
		local txt = "Prop Hunt RUSH " .. tostring(GAMEMODE.Version || "") .. " by Gribouillage  -  based on Prop Hunters"
		draw.SimpleText(txt, "PHRush14", w / 2, h / 2, COLOR_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- spectators bar
	local specs = vgui.Create("DPanel", menu)
	specs:Dock(BOTTOM)
	specs:SetTall(math.Round(ScrH() * 0.045))
	specs:DockMargin(0, 10, 0, 0)
	specs:DockPadding(6, 6, 6, 6)
	function specs:Paint(w, h)
		draw.RoundedBox(10, 0, 0, w, h, COLOR_PANEL)

		local names = {}
		for _, ply in ipairs(team.GetPlayers(TEAM_SPEC)) do
			table.insert(names, ply:Nick())
		end
		local txt = "Spectators: " .. (#names > 0 && table.concat(names, ", ") || "none")
		draw.SimpleText(txt, "PHRush14", 12, h / 2, COLOR_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local specBut = makeButton(specs, "Spectate", COLOR_TEXT, function()
		RunConsoleCommand("ph_jointeam", TEAM_SPEC)
	end)
	specBut:Dock(RIGHT)
	surface.SetFont("PHRush18")
	specBut:SetWide(surface.GetTextSize("Spectate") + 30)

	-- the two teams side by side
	local main = vgui.Create("DPanel", menu)
	main:Dock(FILL)
	main.Paint = nil

	local hunters = makeTeamColumn(main, TEAM_HUNTER)
	hunters:Dock(LEFT)
	hunters:DockMargin(0, 0, 12, 0)
	local props = makeTeamColumn(main, TEAM_PROP)
	props:Dock(FILL)

	function main:PerformLayout(w, h)
		hunters:SetWide((w - 12) / 2)
	end
end

function GM:ScoreboardShow()
	if !IsValid(menu) then
		createScoreboardPanel()
	end

	menu.OpenTime = SysTime()
	menu:SetVisible(true)
end

function GM:ScoreboardHide()
	if IsValid(menu) then
		menu:Close()
	end
end

function GM:DoScoreboardActionPopup(ply)
	local actions = DermaMenu()

	local profile = actions:AddOption("Steam profile")
	profile:SetIcon("icon16/user.png")
	function profile:DoClick()
		if IsValid(ply) then ply:ShowProfile() end
	end

	if ply:IsAdmin() then
		local admin = actions:AddOption("Is an admin")
		admin:SetIcon("icon16/shield.png")
	end

	if ply != LocalPlayer() then
		local mute = actions:AddOption(ply:IsMuted() && "Unmute" || "Mute")
		mute:SetIcon("icon16/sound_mute.png")

		function mute:DoClick()
			if IsValid(ply) then
				ply:SetMuted(!ply:IsMuted())
			end
		end
	end

	actions:Open()
end
