-- Scoreboard (Tab), built with the UI kit (cl_ui.lua)

if GAMEMODE && IsValid(GAMEMODE.ScoreboardPanel) then
	GAMEMODE.ScoreboardPanel:Remove()
end

local menu
local C = PHUI.Colors

local logo = Material("prophunt_rush/logo.png", "smooth")
local skull = Material("icon16/cross.png", "smooth")
local muted = Material("icon16/sound_mute.png", "smooth")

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

-- Column layout shared by the titles and the player rows: everything aligned on the right
local function columns(w)
	local pad = PHUI.Scale(14)
	local pingW = PHUI.Scale(56)
	local statW = PHUI.Scale(100)
	return {
		ping = w - pad,
		stat = w - pad - pingW,
		nameEnd = w - pad - pingW - statW
	}
end

local NAME_SIZE = 20
local SMALL_SIZE = 15

local function addPlayerRow(mlist, ply, pteam)
	local row = vgui.Create("DButton")
	row.player = ply
	row.ctime = CurTime()
	row:SetTall(PHUI.FontHeight(NAME_SIZE) + PHUI.Scale(18))
	row:SetText("")

	local avatar = vgui.Create("AvatarImage", row)
	avatar:SetPlayer(ply, 64)
	avatar:SetMouseInputEnabled(false)

	function row:PerformLayout(w, h)
		local s = h - PHUI.Scale(12)
		avatar:SetSize(s, s)
		avatar:SetPos(PHUI.Scale(10), (h - s) / 2)
	end

	function row:Paint(w, h)
		if !IsValid(ply) then return end

		local alive = ply:Alive()
		avatar:SetAlpha(alive && 255 || 70)

		if self:IsHovered() then
			PHUI.Box(0, 0, w, h, C.Hover, PHUI.Scale(8))
		end
		surface.SetDrawColor(C.Line)
		surface.DrawRect(PHUI.Scale(8), h - 1, w - PHUI.Scale(16), 1)

		local col = columns(w)
		local s = h - PHUI.Scale(12)
		local x = PHUI.Scale(10) + s + PHUI.Scale(12)

		-- dead: skull over the avatar, grey and struck name
		if !alive then
			local is = PHUI.Scale(16)
			surface.SetMaterial(skull)
			surface.SetDrawColor(255, 255, 255, 230)
			surface.DrawTexturedRect(PHUI.Scale(10) + s / 2 - is / 2, h / 2 - is / 2, is, is)
		end

		local nameCol = alive && C.Text || C.Dead
		local iconW = ply:IsMuted() && PHUI.Scale(24) || 0
		local name = PHUI.Truncate(ply:Nick(), NAME_SIZE, col.nameEnd - x - iconW - PHUI.Scale(8))
		local nw = PHUI.Text(name, NAME_SIZE, x, h / 2, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if !alive then
			surface.SetDrawColor(nameCol)
			surface.DrawRect(x, h / 2, nw, PHUI.Scale(2))
		end

		if ply:IsMuted() then
			local is = PHUI.Scale(16)
			surface.SetMaterial(muted)
			surface.SetDrawColor(255, 255, 255, 200)
			surface.DrawTexturedRect(x + nw + PHUI.Scale(8), h / 2 - is / 2, is, is)
		end

		local stat = teamStats[pteam]
		if stat then
			PHUI.Text(stat.get(ply), NAME_SIZE, col.stat, h / 2, nameCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		PHUI.Text(ply:Ping(), SMALL_SIZE, col.ping, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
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

local function makeTeamColumn(parent, pteam)
	local teamCol = team.GetColor(pteam)
	local stat = teamStats[pteam]

	local pnl = vgui.Create("DPanel", parent)
	function pnl:Paint(w, h)
		PHUI.Box(0, 0, w, h, C.Panel, PHUI.Scale(12))
	end

	-- header: team name + count
	local head = vgui.Create("DPanel", pnl)
	head:Dock(TOP)
	head:SetTall(PHUI.FontHeight(26) + PHUI.Scale(22))
	function head:Paint(w, h)
		local r = PHUI.Scale(12)
		draw.RoundedBoxEx(r, 0, 0, w, h, ColorAlpha(teamCol, 36), true, true, false, false)
		local pad = PHUI.Scale(16)
		PHUI.Text(string.upper(team.GetName(pteam)), 26, pad, h / 2, teamCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		local players = team.GetPlayers(pteam)
		local count = tostring(#players)
		if pteam == TEAM_PROP then
			local alive = 0
			for _, ply in ipairs(players) do
				if ply:Alive() then alive = alive + 1 end
			end
			count = alive .. " / " .. #players .. " alive"
		end
		PHUI.Text(count, 18, w - pad, h / 2, C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local join = PHUI.Button(pnl, "Join " .. team.GetName(pteam), teamCol, function()
		RunConsoleCommand("ph_jointeam", pteam)
	end)
	join:Dock(BOTTOM)
	join:DockMargin(PHUI.Scale(12), PHUI.Scale(8), PHUI.Scale(12), PHUI.Scale(12))

	local mlist = PHUI.StyleScroll(vgui.Create("DScrollPanel", pnl))
	mlist:Dock(FILL)
	mlist:DockMargin(PHUI.Scale(6), PHUI.Scale(6), PHUI.Scale(6), 0)
	local canvas = mlist:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
	end

	-- column titles
	local titles = vgui.Create("DPanel")
	titles:SetTall(PHUI.FontHeight(SMALL_SIZE) + PHUI.Scale(10))
	titles.perm = true
	function titles:Paint(w, h)
		local col = columns(w)
		PHUI.Text("Player", SMALL_SIZE, PHUI.Scale(10), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, true)
		if stat then
			PHUI.Text(stat.name, SMALL_SIZE, col.stat, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, true)
		end
		PHUI.Text("Ping", SMALL_SIZE, col.ping, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, true)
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
	menu = PHUI.Frame(math.min(ScrW() * 0.72, PHUI.Scale(1400)), ScrH() * 0.82, nil, {blur = true})
	GAMEMODE.ScoreboardPanel = menu

	-- header: logo on the left, map / round / phase on the right
	local header = vgui.Create("DPanel", menu)
	header:Dock(TOP)
	header:SetTall(PHUI.Scale(110))
	header:DockMargin(0, 0, 0, PHUI.Scale(14))
	function header:Paint(w, h)
		local lw = h * logo:Width() / math.max(logo:Height(), 1)
		surface.SetMaterial(logo)
		surface.SetDrawColor(255, 255, 255)
		surface.DrawTexturedRect(-h * 0.2, 0, lw, h)

		local round = GetGlobalInt("PHRound", 0)
		local limit = GAMEMODE.RoundLimit:GetInt()
		local phase = phaseNames[GAMEMODE:GetGameState()] || ""
		local left = phaseTimeLeft()

		local lines = {
			{PHUI.Truncate(game.GetMap(), 24, w * 0.45), 24, C.Text},
			{"Round " .. round .. (limit > 0 && (" / " .. limit) || ""), 18, C.Muted},
			{left && (phase .. "   " .. left) || phase, 18, C.Gold}
		}

		local gap = PHUI.Scale(4)
		local total = -gap
		for _, l in ipairs(lines) do total = total + PHUI.FontHeight(l[2]) + gap end

		local y = (h - total) / 2
		for _, l in ipairs(lines) do
			PHUI.Text(l[1], l[2], w, y, l[3], TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
			y = y + PHUI.FontHeight(l[2]) + gap
		end
	end

	-- footer: credits
	local credits = vgui.Create("DPanel", menu)
	credits:Dock(BOTTOM)
	credits:SetTall(PHUI.FontHeight(14) + PHUI.Scale(4))
	credits:DockMargin(0, PHUI.Scale(12), 0, 0)
	function credits:Paint(w, h)
		local txt = "Prop Hunt RUSH " .. tostring(GAMEMODE.Version || "") .. " by Gribouillage  -  based on Prop Hunters"
		PHUI.Text(txt, 14, w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, true)
	end

	-- spectators bar
	local specs = vgui.Create("DPanel", menu)
	specs:Dock(BOTTOM)
	specs:SetTall(PHUI.ButtonHeight(18) + PHUI.Scale(16))
	specs:DockMargin(0, PHUI.Scale(14), 0, 0)
	specs:DockPadding(PHUI.Scale(8), PHUI.Scale(8), PHUI.Scale(8), PHUI.Scale(8))

	local specBut = PHUI.Button(specs, "Spectate", C.Text, function()
		RunConsoleCommand("ph_jointeam", TEAM_SPEC)
	end)
	specBut:Dock(RIGHT)
	specBut:SizeToLabel()

	function specs:Paint(w, h)
		PHUI.Box(0, 0, w, h, C.Panel, PHUI.Scale(12))

		local names = {}
		for _, ply in ipairs(team.GetPlayers(TEAM_SPEC)) do
			table.insert(names, ply:Nick())
		end
		local txt = "Spectators:  " .. (#names > 0 && table.concat(names, ", ") || "none")
		local maxW = w - specBut:GetWide() - PHUI.Scale(40)
		PHUI.Text(PHUI.Truncate(txt, 16, maxW), 16, PHUI.Scale(16), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, true)
	end

	-- the two teams side by side
	local main = vgui.Create("DPanel", menu)
	main:Dock(FILL)
	main.Paint = nil

	local gap = PHUI.Scale(14)
	local hunters = makeTeamColumn(main, TEAM_HUNTER)
	hunters:Dock(LEFT)
	hunters:DockMargin(0, 0, gap, 0)
	local props = makeTeamColumn(main, TEAM_PROP)
	props:Dock(FILL)

	function main:PerformLayout(w, h)
		hunters:SetWide((w - gap) / 2)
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
