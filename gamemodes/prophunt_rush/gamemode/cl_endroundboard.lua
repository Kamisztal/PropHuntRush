-- End of round menu (results, awards, map vote), built with the UI kit (cl_ui.lua)

local menu
local C = PHUI.Colors

local function createEndRoundMenu()
	menu = PHUI.Frame(math.min(ScrW() * 0.42, PHUI.Scale(820)), ScrH() * 0.66, "ROUND RESULTS", {close = true, blur = true})
	menu:SetMouseInputEnabled(true)

	menu.changeTitle = function(newTitle)
		menu.Title = newTitle
	end

	-- Results section: winner, awards and time left
	local resultsPanel = vgui.Create("DPanel", menu)
	resultsPanel:Dock(FILL)
	resultsPanel.Paint = nil

	menu.setResultsPanelVisibility = function(isVisible)
		resultsPanel:SetVisible(isVisible)
	end

	-- Who won, big and in the team color
	local winner = vgui.Create("DPanel", resultsPanel)
	winner:Dock(TOP)
	winner:SetTall(PHUI.FontHeight(48) + PHUI.Scale(20))
	winner:DockMargin(0, 0, 0, PHUI.Scale(12))
	winner.Text = ""
	winner.Color = C.Text

	function winner:Paint(w, h)
		PHUI.Box(0, 0, w, h, ColorAlpha(self.Color, 30), PHUI.Scale(12))
		PHUI.Text(self.Text, 48, w / 2, h / 2, self.Color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	menu.setWinningTeamText = function(winState)
		if winState == WIN_NONE then
			winner.Text = "ROUND TIED"
			winner.Color = C.Muted
		else
			winner.Text = string.upper(team.GetName(winState)) .. " WIN!"
			winner.Color = team.GetColor(winState)
		end
	end

	-- Time left until the next round, at the bottom
	local resultsTimeLeft = vgui.Create("DPanel", resultsPanel)
	resultsTimeLeft:Dock(BOTTOM)
	resultsTimeLeft:SetTall(PHUI.FontHeight(18) + PHUI.Scale(10))
	resultsTimeLeft:DockMargin(0, PHUI.Scale(10), 0, 0)

	function resultsTimeLeft:Paint(w, h)
		if GAMEMODE:GetGameState() == ROUND_POST then
			local settings = GAMEMODE:GetRoundSettings()
			local roundTime = settings.NextRoundTime || 30
			local time = math.max(0, roundTime - GAMEMODE:GetStateRunningTime())
			PHUI.Text("Next round in " .. math.ceil(time), 18, w, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, true)
		end
	end

	-- Player awards
	local awards = PHUI.StyleScroll(vgui.Create("DScrollPanel", resultsPanel))
	awards:Dock(FILL)

	local canvas = awards:GetCanvas()
	function canvas:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, PHUI.Scale(6), PHUI.Scale(8))
	end

	menu.setPlayerAwards = function(allAwards)
		awards:Clear()

		for _, award in pairs(allAwards) do
			local card = vgui.Create("DPanel")
			card:SetTall(PHUI.FontHeight(20) + PHUI.FontHeight(15) + PHUI.Scale(24))

			function card:Paint(w, h)
				PHUI.Box(0, 0, w, h, C.Panel, PHUI.Scale(10))

				local pad = PHUI.Scale(16)
				local teamCol = team.GetColor(award.winnerTeam)
				local winnerW = math.min(PHUI.TextSize(award.winnerName, 22), w * 0.45)
				local textW = w - pad * 3 - winnerW

				local y = (h - PHUI.FontHeight(20) - PHUI.FontHeight(15) - PHUI.Scale(2)) / 2
				PHUI.Text(PHUI.Truncate(award.name, 20, textW), 20, pad, y, C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
				PHUI.Text(PHUI.Truncate(award.desc, 15, textW), 15, pad, y + PHUI.FontHeight(20) + PHUI.Scale(2), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, true)
				PHUI.Text(PHUI.Truncate(award.winnerName, 22, w * 0.45), 22, w - pad, h / 2, teamCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end

			awards:AddItem(card)
		end
	end

	-- Map vote section
	local votemapPanel = vgui.Create("DPanel", menu)
	votemapPanel:Dock(FILL)
	votemapPanel.Paint = nil

	menu.setVotemapPanelVisibility = function(isVisible)
		votemapPanel:SetVisible(isVisible)
	end

	-- Time left in the vote, at the bottom
	local mapVoteTimeLeft = vgui.Create("DPanel", votemapPanel)
	mapVoteTimeLeft:Dock(BOTTOM)
	mapVoteTimeLeft:SetTall(PHUI.FontHeight(18) + PHUI.Scale(10))
	mapVoteTimeLeft:DockMargin(0, PHUI.Scale(10), 0, 0)

	function mapVoteTimeLeft:Paint(w, h)
		if GAMEMODE:GetGameState() == ROUND_MAPVOTE then
			local voteTime = GAMEMODE.MapVoteTime || 30
			local time = math.max(0, voteTime - GAMEMODE:GetMapVoteRunningTime())
			PHUI.Text("Voting ends in " .. math.ceil(time), 18, w, h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, true)
		end
	end

	local mapList = PHUI.StyleScroll(vgui.Create("DScrollPanel", votemapPanel))
	menu.MapVoteList = mapList
	mapList:Dock(FILL)

	local canvas2 = mapList:GetCanvas()
	function canvas2:OnChildAdded(child)
		child:Dock(TOP)
		child:DockMargin(0, 0, PHUI.Scale(6), PHUI.Scale(8))
	end
end

function GM:EndRoundMenuResults(res)
	self:OpenEndRoundMenu()

	menu.changeTitle("ROUND RESULTS")
	menu.setResultsPanelVisibility(true)
	menu.setVotemapPanelVisibility(false)
	menu.Results = res
	menu.setPlayerAwards(res.playerAwards)
	menu.setWinningTeamText(res.winningTeam)
end

-- Map thumbnail, from the usual places
local function findMapThumbnail(map)
	for _, path in ipairs({"maps/" .. map .. ".png", "maps/thumb/" .. map .. ".png", "materials/maps/" .. map .. ".png"}) do
		if file.Exists(path, "GAME") then
			return Material(path, "smooth")
		end
	end
end

function GM:EndRoundMapVote()
	self:OpenEndRoundMenu()

	menu.changeTitle("MAP VOTE")
	menu.setResultsPanelVisibility(false)
	menu.setVotemapPanelVisibility(true)
	menu.MapVoteList:Clear()

	for _, map in pairs(self.MapList) do
		local but = vgui.Create("DButton")
		but:SetText("")
		but:SetTall(PHUI.Scale(112))

		local png = findMapThumbnail(map)

		-- "ph_hotel_v2" -> "Hotel"
		local dname = map:gsub("^%a%a%a?_", ""):gsub("_?v[%d%.%-]+$", "")
		dname = dname:gsub("[_]", " "):gsub("([%a])([%a]+)", function(a, b) return a:upper() .. b end)

		but.VotesScroll = 0
		but.VotesScrollDir = 1

		function but:Paint(w, h)
			local myVote = GAMEMODE.MapVotes[LocalPlayer()] == map
			PHUI.Box(0, 0, w, h, myVote && ColorAlpha(C.Gold, 45) || (self:IsHovered() && C.Hover || C.Panel), PHUI.Scale(12))

			-- thumbnail
			local pad = PHUI.Scale(10)
			local ts = h - pad * 2
			if png then
				surface.SetMaterial(png)
				surface.SetDrawColor(255, 255, 255, 255)
				surface.DrawTexturedRect(pad, pad, ts, ts)
			else
				PHUI.Box(pad, pad, ts, ts, C.Panel, PHUI.Scale(8))
				PHUI.Text("?", 40, pad + ts / 2, pad + ts / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			local x = pad * 2 + ts
			local votersX = w - PHUI.Scale(16)
			local textW = w * 0.55 - x

			-- name, map file and votes
			local y = pad + PHUI.Scale(6)
			PHUI.Text(PHUI.Truncate(dname, 24, textW), 24, x, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			y = y + PHUI.FontHeight(24) + PHUI.Scale(2)
			PHUI.Text(PHUI.Truncate(map, 15, textW), 15, x, y, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, true)

			local votes = GAMEMODE.MapVotesByMap[map] && #GAMEMODE.MapVotesByMap[map] || 0
			if votes > 0 then
				local vtxt = votes .. (votes > 1 && " votes" || " vote")
				local vw, vh = PHUI.TextSize(vtxt, 16)
				local py = h - pad - vh - PHUI.Scale(10)
				PHUI.Box(x, py, vw + PHUI.Scale(20), vh + PHUI.Scale(8), ColorAlpha(C.Gold, 50), PHUI.Scale(8))
				PHUI.Text(vtxt, 16, x + PHUI.Scale(10), py + PHUI.Scale(4), C.Gold, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP, true)
			end

			-- who voted for this map, scrolling if the list is long
			local fh = PHUI.FontHeight(15)
			local lineH = fh + PHUI.Scale(2)
			local listH = h - pad * 2
			local i = 0
			render.SetScissorRect(0, 0, 0, 0, false)
			local sx, sy = self:LocalToScreen(0, pad)
			render.SetScissorRect(sx, sy, sx + w, sy + listH, true)
			for ply, map2 in pairs(GAMEMODE.MapVotes) do
				if IsValid(ply) && map2 == map then
					PHUI.Text(PHUI.Truncate(ply:Nick(), 15, w * 0.3), 15, votersX, pad + i * lineH - self.VotesScroll, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP, true)
					i = i + 1
				end
			end
			render.SetScissorRect(0, 0, 0, 0, false)

			if i * lineH > listH then
				self.VotesScroll = self.VotesScroll + FrameTime() * 14 * self.VotesScrollDir
				if self.VotesScroll > i * lineH - listH then
					self.VotesScrollDir = -1
				elseif self.VotesScroll < 0 then
					self.VotesScrollDir = 1
				end
			end
		end

		function but:DoClick()
			surface.PlaySound("ui/buttonclick.wav")
			RunConsoleCommand("ph_votemap", map)
		end

		menu.MapVoteList:AddItem(but)
	end
end

function GM:OpenEndRoundMenu()
	if !IsValid(menu) then
		createEndRoundMenu()
	end

	menu.OpenTime = SysTime()
	menu:SetVisible(true)
end

function GM:CloseEndRoundMenu()
	if IsValid(menu) then
		menu:Close()
	end
end

function GM:ToggleEndRoundMenuVisibility()
	if IsValid(menu) && menu:IsVisible() then
		GAMEMODE:CloseEndRoundMenu()
	else
		GAMEMODE:OpenEndRoundMenu()
	end
end
