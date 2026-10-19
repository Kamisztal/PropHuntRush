-- Remote view rules, on the server so a modified client can't watch the hunters.

local PlayerMeta = FindMetaTable("Player")

local function remoteViewAllowed(ply)
	local state = GAMEMODE:GetGameState()
	return ply:Alive() && ply:IsProp() && (state == ROUND_HIDE || state == ROUND_SEEK)
end

local function canWatch(ply, target)
	return IsValid(target) && target:IsPlayer() && target != ply && target:Alive() && target:IsProp()
end

-- target = nil comes back to the player's own view (reason is shown if given)
function PlayerMeta:SetRemoteView(target, reason)
	if !IsValid(target) then target = nil end
	self:SetNWEntity("RemoteViewTarget", target || NULL)

	if !target && reason then
		self:PHNotify(reason, NOTIFY_ERROR, 3)
	end
end

-- Teammates the player can watch, closest first
local function watchableTeammates(ply)
	local list = {}
	for _, other in ipairs(player.GetAll()) do
		if canWatch(ply, other) then
			table.insert(list, other)
		end
	end

	local pos = ply:GetPos()
	table.sort(list, function(a, b)
		return a:GetPos():DistToSqr(pos) < b:GetPos():DistToSqr(pos)
	end)

	return list
end

-- F4: closest teammate, then the next one, then back to yourself
function GM:ShowSpare2(ply)
	if !remoteViewAllowed(ply) then return end

	local list = watchableTeammates(ply)
	local current = ply:GetRemoteViewTarget()
	local index = current && table.KeyFromValue(list, current) || 0
	local nextTarget = list[index + 1]

	if !current && !nextTarget then
		ply:PHNotify("No teammate to watch", NOTIFY_GENERIC, 3)
		return
	end

	ply:SetRemoteView(nextTarget)
end

-- Comes back automatically when the player or the watched teammate can't go on
hook.Add("Think", "PHRemoteViewCheck", function()
	for _, ply in ipairs(player.GetAll()) do
		local target = ply:GetRemoteViewTarget()
		if !target then continue end

		if !remoteViewAllowed(ply) then
			ply:SetRemoteView(nil)
		elseif !canWatch(ply, target) then
			ply:SetRemoteView(nil, target:Nick() .. " can't be watched anymore")
		end
	end
end)

-- The slightest damage brings the player back to its own view
hook.Add("PlayerHurt", "PHRemoteViewDamage", function(ply)
	if ply:GetRemoteViewTarget() then
		ply:SetRemoteView(nil, "You took damage!")
	end
end)

-- The server only sends what is around the player: also send what is around the watched teammate
hook.Add("SetupPlayerVisibility", "PHRemoteViewPVS", function(ply)
	local target = ply:GetRemoteViewTarget()
	if target then
		AddOriginToPVS(target:EyePos())
	end
end)
