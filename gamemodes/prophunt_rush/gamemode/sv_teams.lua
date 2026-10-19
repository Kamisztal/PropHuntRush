concommand.Add("ph_jointeam", function(ply, com, args)
	if !IsValid(ply) then return end

	local newTeam = tonumber(args[1]) || TEAM_SPEC -- Default to spectators if there's a problem
	if newTeam != TEAM_SPEC && newTeam != TEAM_HUNTER && newTeam != TEAM_PROP then return end
	if ply:Team() == newTeam then return end

	-- Always able to join spectator team
	-- Can join team hunter or team prop if team sizes are equal
	-- Otherwise, can only join the smaller team
	if newTeam == TEAM_SPEC || team.NumPlayers(TEAM_HUNTER) - team.NumPlayers(TEAM_PROP) == 0 || newTeam == team.BestAutoJoinTeam() then
		if ply:Alive() then ply:Kill() end
		ply:SetTeam(newTeam)
		GlobalChatMsg(ply:Nick(), " changed team to ", team.GetColor(newTeam), team.GetName(newTeam))
	else
		ply:PlayerChatMsg("Team full, you cannot join")
	end
end)

-- Number of hunters wanted for a given number of players.
-- Auto balance on: half of the players. Off: ph_nb_hunter. Always at least one hunter and one prop.
function GM:GetHunterTarget(numPlayers)
	if numPlayers <= 1 then return 0 end

	local target
	if self.AutoTeamBalance:GetBool() then
		target = math.floor(numPlayers / 2)
	else
		target = self.NumberHunter:GetInt()
	end

	return math.Clamp(target, 1, numPlayers - 1)
end

-- Every player that isn't a spectator.
local function getTeamPlayers()
	local players = {}
	for _, ply in ipairs(player.GetAll()) do
		if !ply:IsSpectator() then
			ply.HunterCount = ply.HunterCount || 0
			table.insert(players, ply)
		end
	end

	return players
end

-- Sorts players so the ones who have been hunter the least come first,
-- in a random order among players with the same count.
-- (table.sort can't be used with a random comparator: Lua errors with "invalid order function")
local function sortByHunterCount(players)
	for i = #players, 2, -1 do
		local j = math.random(i)
		players[i], players[j] = players[j], players[i]
	end

	-- insertion sort is stable, so the random order is kept between equal counts
	for i = 2, #players do
		local ply = players[i]
		local j = i - 1
		while j >= 1 && players[j].HunterCount > ply.HunterCount do
			players[j + 1] = players[j]
			j = j - 1
		end
		players[j + 1] = ply
	end

	return players
end

local function makeHunter(ply)
	ply:SetTeam(TEAM_HUNTER)
	ply.HunterCount = ply.HunterCount + 1
end

-- Fair hunter rotation between rounds: the players who have been hunter
-- the least times become hunters, everybody else becomes a prop.
function GM:SwapTeams()
	local players = sortByHunterCount(getTeamPlayers())
	if #players == 0 then return end

	local target = self:GetHunterTarget(#players)
	local names = {}
	for i, ply in ipairs(players) do
		if i <= target then
			makeHunter(ply)
			table.insert(names, ply:Nick())
		else
			ply:SetTeam(TEAM_PROP)
		end
	end

	GlobalChatMsg(Color(50, 220, 150), "Teams rotated! Hunters: ", team.GetColor(TEAM_HUNTER), table.concat(names, ", "))
end

-- Fixes the number of hunters right before a round starts
-- (players joined or left, settings changed, props stayed props after a win...).
function GM:BalanceTeams()
	local players = getTeamPlayers()
	local target = self:GetHunterTarget(#players)

	local hunters, others = {}, {}
	for _, ply in ipairs(players) do
		if ply:IsHunter() then
			table.insert(hunters, ply)
		else
			table.insert(others, ply)
		end
	end

	-- too many hunters: the ones who have been hunter the most go back to props
	sortByHunterCount(hunters)
	while #hunters > target do
		local ply = table.remove(hunters)
		ply:SetTeam(TEAM_PROP)
		GlobalChatMsg(ply:Nick(), " team balanced to ", team.GetColor(TEAM_PROP), team.GetName(TEAM_PROP))
	end

	-- not enough hunters: the ones who have been hunter the least become hunters
	sortByHunterCount(others)
	while #hunters < target && #others > 0 do
		local ply = table.remove(others, 1)
		makeHunter(ply)
		table.insert(hunters, ply)
		GlobalChatMsg(ply:Nick(), " team balanced to ", team.GetColor(TEAM_HUNTER), team.GetName(TEAM_HUNTER))
	end

	-- players without a team yet (just connected) become props
	for _, ply in ipairs(others) do
		if !ply:IsProp() then ply:SetTeam(TEAM_PROP) end
	end
end
