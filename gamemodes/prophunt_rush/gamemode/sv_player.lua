local PlayerMeta = FindMetaTable("Player")

function GM:PlayerInitialSpawn(ply)
	self:RoundsSetupPlayer(ply)
	ply:SetTeam(team.BestAutoJoinTeam())

	if self:GetGameState() != ROUND_WAIT then
		ply:CSpectate()
		timer.Simple(0, function()
			if IsValid(ply) then
				ply:KillSilent()
			end
		end)
	end

	self.LastPlayerSpawn = CurTime()

	if self:IsMapVoting() then
		self:NetworkMapVoteStart(ply)
	end
end

function GM:PlayerLoadedLocalPlayer(ply)
	self:SetTauntMenuPhrase(self.TauntMenuPhrase:GetString(), ply)
end

net.Receive("clientIPE", function(len, ply)
	if !ply.ClientIPE then
		ply.ClientIPE = true
		hook.Call("PlayerLoadedLocalPlayer", GAMEMODE, ply)
	end
end)

function GM:PlayerDisconnected(ply)
	-- Remove the disguise entity, otherwise it stays on the map as a floating prop.
	local dent = ply:GetNWEntity("disguiseEntity")
	if IsValid(dent) then dent:Remove() end

	-- A leaving player must not count in the round anymore.
	ply:SetNWBool("RoundInGame", false)
	ply:SetTeam(TEAM_SPEC)
end

util.AddNetworkString("hull_set")

function GM:PlayerSpawn(ply)
	ply:UnCSpectate()

	player_manager.OnPlayerSpawn(ply)
	player_manager.RunClass(ply, "Spawn")

	hook.Call("PlayerLoadout", GAMEMODE, ply)
	hook.Call("PlayerSetModel", GAMEMODE, ply)

	ply:UnDisguise()
	ply:CalculateSpeed()

	ply:SetHMaxHealth(100)
	ply:SetHealth(ply:GetHMaxHealth())

	GAMEMODE:PlayerSetNewHull(ply)
	self:PlayerSetupHands(ply)

	local col = team.GetColor(ply:Team())
	local vec = Vector(col.r / 255, col.g / 255, col.b / 255)
	ply:SetPlayerColor(vec)

	ply.LastSpawnTime = CurTime()
end

function GM:PlayerSetupHands(ply)
	local oldhands = ply:GetHands()
	if IsValid(oldhands) then oldhands:Remove() end

	local hands = ents.Create("gmod_hands")
	if IsValid(hands) then
		ply:SetHands(hands)
		hands:SetOwner(ply)

		-- Which hands should we use?
		local cl_playermodel = ply:GetInfo("cl_playermodel")
		local info = player_manager.TranslatePlayerHands(cl_playermodel)
		if info then
			hands:SetModel(info.model)
			hands:SetSkin(info.skin)
			hands:SetBodyGroups(info.body)
		end

		-- Attach them to the viewmodel
		local vm = ply:GetViewModel(0)
		hands:AttachToViewmodel(vm)

		vm:DeleteOnRemove(hands)
		ply:DeleteOnRemove(hands)

		hands:Spawn()
	end
end

function PlayerMeta:CalculateSpeed()
	-- set the defaults
	local settings = {
		walkSpeed = GAMEMODE.WalkSpeed:GetInt(),
		runSpeed = GAMEMODE.RunSpeed:GetInt(),
		jumpPower = GAMEMODE.JumpPower:GetInt(),
		canRun = true,
		canMove = true,
		canJump = true
	}

	-- speed penalty for small objects (popcan, small bottles, mouse, etc)
	if self:IsDisguised() then
		if GAMEMODE.PropsSmallSize:GetFloat() > 0 then
			local mul = math.Clamp(self:GetNWFloat("disguiseVolume", 1) / GAMEMODE.PropsSmallSize:GetFloat(), 0.5, 1)
			settings.walkSpeed = settings.walkSpeed * mul
		end

		if settings.runSpeed > settings.walkSpeed then
			settings.runSpeed = settings.walkSpeed
		end

		settings.jumpPower = settings.jumpPower * GAMEMODE.PropsJumpPower:GetFloat()
	end
	
	-- Undisguised players (hunters and props in human form) all move at the same speed.
	if !self:IsDisguised() then
		settings.walkSpeed = GAMEMODE.UndisguisedSpeed:GetInt()
		settings.runSpeed = settings.walkSpeed
	end

	hook.Run("PlayerCalculateSpeed", self, settings)

	-- set out new speeds
	if settings.canRun then
		self:SetRunSpeed(settings.runSpeed || 1)
	else
		self:SetRunSpeed(settings.walkSpeed || 1)
	end

	if self:GetMoveType() != MOVETYPE_NOCLIP then
		if settings.canMove then
			self:SetMoveType(MOVETYPE_WALK)
		else
			self:SetMoveType(MOVETYPE_NONE)
		end
	end

	self.CanRun = settings.canRun
	self:SetWalkSpeed(settings.walkSpeed || 1)
	self:SetJumpPower(settings.jumpPower || 1)
end

function GM:PlayerLoadout(ply)
	if ply:IsHunter() then
		ply:Give("weapon_crowbar")
		ply:Give("weapon_smg1")
		ply:Give("weapon_shotgun")
		ply:Give("weapon_357")

		ply:GiveAmmo(45 * 10, "SMG1")
		ply:GiveAmmo(6 * 10, "buckshot")
		ply:GiveAmmo(6 * 10, "357")
		local amo = self.HunterGrenadeAmount:GetInt()
		if amo > 0 then
			ply:GiveAmmo(amo, "SMG1_Grenade")
		end
	end
end

local playerModels = {}
local function addModel(model, sex, pteam)
	local t = {}
	t.model = model
	t.sex = sex

	if type(pteam) == "string" then
		pteam = pteam:lower()
		if pteam == "prop" || pteam == "props" then
			t.team = TEAM_PROP
		elseif pteam == "hunter" || pteam == "hunters" then
			t.team = TEAM_HUNTER
		else
			t.team = nil
		end
	else
		t.team = nil
	end

	table.insert(playerModels, t)
end

local function removeModel(model)
	for k, p, i in pairs(playerModels) do
		if p.model == model then
			table.remove(playerModels, k)
			break
		end
	end
end

-- local defaultPlayerModels = {"male01", "male02", "male03", "male04", "male05", "male06", "male07", "male08", "male09", "female01", "female02", "female03", "female04", "female05", "female06", "refugee01", "refugee02", "refugee03", "refugee04"}
local function removeBasicDefaultModels()
	-- for k, p in pairs(playerModels) do
	-- 	for r, m in pairs(defaultPlayerModels) do
	-- 		if p.model == m then
	-- 			table.remove(playerModels, k)
	-- 		end
	-- 	end
	-- end

	removeModel("male01")
	removeModel("male02")
	removeModel("male03")
	removeModel("male04")
	removeModel("male05")
	removeModel("male06")
	removeModel("male07")
	removeModel("male08")
	removeModel("male09")
	removeModel("female01")
	removeModel("female02")
	removeModel("female03")
	removeModel("female04")
	removeModel("female05")
	removeModel("female06")
	removeModel("refugee01")
	removeModel("refugee02")
	removeModel("refugee03")
	removeModel("refugee04")
end

local tempG = {}
tempG.addModel = addModel
tempG.removeBasicDefaultModels = removeBasicDefaultModels
tempG.removeModel = removeModel

-- inherit from _G
local meta = {}
meta.__index = _G
meta.__newindex = _G
setmetatable(tempG, meta)

local function loadModels(rootFolder)
	local files = file.Find(rootFolder .. "*.lua", "LUA")
	for k, v in pairs(files) do
		local filePath = rootFolder .. v
		AddCSLuaFile(filePath)

		local f = CompileFile(filePath)
		if !f then
			continue
		end

		setfenv(f, tempG)
		local b, err = pcall(f)

		local s = SERVER && "Server" || "Client"
		local c = SERVER && 90 || 0
		if !b then
			MsgC(Color(255, 50, 50 + c), s .. " loading models failed: " .. filePath .. "\nError: " .. err .. "\n")
		else
			MsgC(Color(50, 255, 50 + c), s .. " loaded models file: " .. filePath .. "\n")
		end
	end
end

function GM:LoadModels()
	loadModels((GM || GAMEMODE).Folder:sub(11) .. "/gamemode/models/")
	-- custom models from servers: lua/prophunt_rush/models/ (and lua/ultimateph/models/, from before the rename)
	loadModels("prophunt_rush/models/")
	loadModels("ultimateph/models/")
end

GM:LoadModels()

local fallbackModel = {model = "kleiner", sex = "male"}

function GM:PlayerSetModel(ply)
	-- Only keep the models allowed for this player's team.
	local candidates = {}
	for _, m in ipairs(playerModels) do
		if m.team == nil || m.team == ply:Team() then
			table.insert(candidates, m)
		end
	end

	-- Fallback if the models files are empty or misconfigured (used to freeze the server).
	local playerModel = #candidates > 0 && candidates[math.random(#candidates)] || fallbackModel

	local modelname = player_manager.TranslatePlayerModel(playerModel.model)
	util.PrecacheModel(modelname)
	ply:SetModel(modelname)
	ply.ModelSex = playerModel.sex

	net.Start("player_model_sex")
	net.WriteString(playerModel.sex || "")
	net.Send(ply)
end

function GM:PlayerDeathSound()
	return true
end

-- This is only a shallow copy.
local function mergeTables(...)
	local args = {...}
	local newTable = {}
	for _, tbl in ipairs(args) do
		for _, value in ipairs(tbl) do
			table.insert(newTable, value)
		end
	end

	return newTable
end

-------------------------------
-------------------------------
-------------------------------

-- The spawnpoint code below (down to the next comment block) is adapted from TTT.
-- It generates extra spawnpoints when a map doesn't have enough of them.

-- Nice Fisher-Yates implementation, from Wikipedia
local rand = math.random
local function shuffleTable(t)
	local n = #t
	while n > 2 do
		-- n is now the last pertinent index
		local k = rand(n) -- 1 <= k <= n
		-- Quick swap
		t[n], t[k] = t[k], t[n]
		n = n - 1
	end

	return t
end

function GM:IsSpawnpointSuitable(ply, spwn, force, rigged)
	if !IsValid(ply) || ply:IsSpectator() then return true end
	if !rigged && (!IsValid(spwn) || !spwn:IsInWorld()) then return false end

	-- spwn is normally an ent, but we sometimes use a vector for jury rigged
	-- positions
	local pos = rigged && spwn || spwn:GetPos()
	if !util.IsInWorld(pos) then return false end

	local blocking = ents.FindInBox(pos + Vector(-32, -32, 0), pos + Vector(32, 32, 64)) -- Changed from (-16, -16, 0) (16, 16, 64)
	for _, blockingEnt in ipairs(blocking) do
		if IsValid(blockingEnt) && blockingEnt:IsPlayer() && !blockingEnt:IsSpectator() && blockingEnt:Alive() then
			if force then
				blockingEnt:Kill()
				blockingEnt:PlayerChatMsg(Color(200, 20, 20), "You were killed because there are not enough spawnpoints.")
				for _, value in ipairs(player.GetAll()) do
					if value:IsAdmin() || value:IsSuperAdmin() then
						value:PlayerChatMsg(Color(200, 20, 20), "Not enough spawnpoints; " .. blockingEnt:Nick() .. " has been killed to spawn " .. ply:Nick() .. ".")
					end
				end
			else
				return false
			end
		end
	end

	return true
end

-- TTT only had a single table for spawnpoints but we're going to use three different ones
-- so that we can try to group teams together.
local propSpawnTypes = {"info_player_terrorist", "info_player_axis",
"info_player_combine", "info_player_pirate", "info_player_viking",
"diprip_start_team_blue", "info_player_blue", "info_player_human"}

local hunterSpawnTypes = {"info_player_counterterrorist",
"info_player_allies", "info_player_rebel", "info_player_knight",
"diprip_start_team_red", "info_player_red", "info_player_zombie"}

-- These spawn types should ideally only be used for spectators. Hunters/props spawning here
-- will probably fall out of the world.
local spectatorSpawnTypes = {"info_player_start", "gmod_player_start",
"info_player_teamspawn", "ins_spawnpoint", "aoc_spawnpoint",
"dys_spawn_point", "info_player_coop", "info_player_deathmatch"}

local function getSpawnEnts(plyTeam, force_all)
	local tblToUse
	if plyTeam == TEAM_PROP then
		tblToUse = propSpawnTypes
	elseif plyTeam == TEAM_HUNTER then
		tblToUse = hunterSpawnTypes
	else
		tblToUse = spectatorSpawnTypes
	end

	local tbl = {}
	for _, classname in ipairs(tblToUse) do
		for _, e in ipairs(ents.FindByClass(classname)) do
			if IsValid(e) && !e.BeingRemoved then
				table.insert(tbl, e)
			end
		end
	end

	-- If necessary, ignore the plyTeam restriction and use ALL spawnpoints.
	if force_all || #tbl == 0 then
		local allSpawnTypes = mergeTables(propSpawnTypes, hunterSpawnTypes, spectatorSpawnTypes)
		for _, classname in ipairs(allSpawnTypes) do
			for _, e in ipairs(ents.FindByClass(classname)) do
				if IsValid(e) && !e.BeingRemoved then
					table.insert(tbl, e)
				end
			end
		end
	end

	shuffleTable(tbl)
	return tbl
end

-- Generate points next to and above the spawn that we can test for suitability (a "3x3 grid")
local function pointsAroundSpawn(spwn)
	if !IsValid(spwn) then return {} end

	local pos = spwn:GetPos()
	local w, _ = 50, 72 -- Increased from the TTT default (36, 72), works better for prop hunt.

	-- all rigged positions
	-- could be done without typing them out, but would take about as much time
	return {
		pos + Vector(w,  0,  0),
		pos + Vector(0,  w,  0),
		pos + Vector(w,  w,  0),
		pos + Vector(-w,  0,  0),
		pos + Vector(0, -w,  0),
		pos + Vector(-w, -w,  0),
		pos + Vector(-w,  w,  0),
		pos + Vector(w, -w,  0)
	}
end

function GM:PlayerSelectSpawn(ply)
	local plyTeam = ply:Team()

	-- Should be true when the first player joins the game
	if !self.SpawnPoints then
		self.SpawnPoints = {}
	end

	-- Should be true for each first player on a team
	if !self.SpawnPoints[plyTeam] || table.IsEmpty(self.SpawnPoints[plyTeam]) || !IsTableOfEntitiesValid(self.SpawnPoints[plyTeam]) then
		self.SpawnPoints[plyTeam] = getSpawnEnts(plyTeam, false)
		-- One might think that we have to regenerate our spawnpoint
		-- cache. Otherwise, any rigged spawn entities would not get reused, and
		-- MORE new entities would be made instead. In reality, the map cleanup at
		-- round start will remove our rigged spawns, and we'll have to create new
		-- ones anyway.
	end

	if table.IsEmpty(self.SpawnPoints[plyTeam]) then
		Error("No spawn entity found!\n")
		return
	end

	-- Just always shuffle, it's not that costly and should help spawn
	-- randomness.
	shuffleTable(self.SpawnPoints[plyTeam])

	-- Optimistic attempt: assume there are sufficient spawns for all and one is
	-- free
	for _, spwn in pairs(self.SpawnPoints[plyTeam]) do
		if self:IsSpawnpointSuitable(ply, spwn, false) then
			return spwn
		end
	end

	-- That did not work, so now look around spawns
	local picked = nil
	for _, spwn in pairs(self.SpawnPoints[plyTeam]) do
		picked = spwn -- just to have something if all else fails

		-- See if we can jury rig a spawn near this one
		local rigged = pointsAroundSpawn(spwn)
		for _, rig in pairs(rigged) do
			if self:IsSpawnpointSuitable(ply, rig, false, true) then
				local spawnType
				if ply:IsProp() then
					spawnType = "info_player_terrorist"
				elseif ply:IsHunter() then
					spawnType = "info_player_counterterrorist"
				else
					spawnType = "info_player_start"
				end

				local rigSpwn = ents.Create(spawnType)
				if IsValid(rigSpwn) then
					rigSpwn:SetPos(rig)
					rigSpwn:Spawn()

					ErrorNoHalt("PH RUSH WARNING: Map has too few spawn points, using a rigged spawn for " .. tostring(ply:Nick()) .. "\n")

					self.HaveRiggedSpawn = true
					return rigSpwn
				end
			end
		end
	end

	-- Last attempt, force one (this could kill other players)
	for _, spwn in pairs(self.SpawnPoints[plyTeam]) do
		if self:IsSpawnpointSuitable(ply, spwn, true) then
			return spwn
		end
	end

	return picked
end

-- TTT code ends here.

-----------------------------------
-----------------------------------
-----------------------------------

function GM:PlayerDeathThink(ply)
	if self:CanRespawn(ply) then
		ply:UnCSpectate()
		ply:Spawn()
	else
		self:ChooseSpectatee(ply)
	end
end

local defaultDeathsound = Sound("ambient/voices/f_scream1.wav")
local deathsoundsFile = file.Read(GM.Folder .. "/ph_deathsounds.txt", "GAME") || ""
local deathsounds = util.KeyValuesToTable(deathsoundsFile, true, true)

for _, v in pairs(deathsounds) do
	if type(v) == "string" then
		resource.AddFile(Sound(v))
		continue
	end

	for _, s in ipairs(v) do
		resource.AddFile(Sound(s))
	end
end

local function chooseDeathsound(key)
	local ds = deathsounds[key]
	if !ds then return nil end
	if type(ds) == "string" then return ds end
	if #ds == 0 then return nil end
	return table.Random(ds)
end

local function randomDeathsound(ply)
	return chooseDeathsound(ply:SteamID()) || chooseDeathsound("default") || defaultDeathsound
end

function GM:DoPlayerDeath(ply, attacker, dmginfo)
	if ply:IsDisguised() && ply:IsProp() then
		ply:EmitSound(randomDeathsound(ply))
	end

	if ply.TauntsUsed then
		for k, v in pairs(ply.TauntsUsed) do
			ply:StopSound(k)
		end
	end

	ply.TauntsUsed = {}
	ply.TauntEnd = nil
	ply.AutoTauntDeadline = nil

	-- are they a prop
	if ply:IsProp() then
		-- set the last death award
		self.LastPropDeath = ply
	end

	ply:UnDisguise()
	ply:Freeze(false) -- why?, *sigh*
	ply:CreateRagdoll()

	local ent = ply:GetNWEntity("DeathRagdoll")
	if IsValid(ent) then
		ply:CSpectate(OBS_MODE_CHASE, ent)
	end

	ply:AddDeaths(1)

	if IsValid(attacker) && attacker:IsPlayer() then
		if attacker == ply then
			attacker:AddFrags(-1)
		else
			attacker:AddFrags(1)

			-- did a hunter kill a prop
			if attacker:IsHunter() && ply:IsProp() then
				-- increase their round kills
				attacker.HunterKills = (attacker.HunterKills || 0) + 1

				-- set the first hunter kill award
				if self.FirstHunterKill == nil then
					self.FirstHunterKill = attacker
				end
			end
		end
	end

	self:AddKillFeed(ply, attacker, dmginfo)
end

function GM:PlayerDeath(ply, inflictor, attacker)
	ply.NextSpawnTime = CurTime() + 1
	ply.DeathTime = CurTime()

	-- time until player can spectate another player
	ply.SpectateTime = CurTime() + 2
end

function GM:KeyPress(ply, key)
	if ply:Alive() then
		if key == IN_ATTACK then
			self:PlayerDisguise(ply)
		end
	end
end

function GM:PlayerSwitchFlashlight(ply)
	if ply:IsDisguised() then
		return false
	end

	return true
end

function GM:PlayerShouldTaunt(ply, actid)
	return false
end

function GM:PlayerCanSeePlayersChat(text, teamOnly, listener, speaker)
	if !IsValid(speaker) then return false end
	local canhear = self:PlayerCanHearChatVoice(listener, speaker, "chat", teamOnly)
	return canhear
end

function GM:StartCommand(ply, cmd)
	if ply:IsBot() && self.FreezeBots:GetBool() then
		cmd:SetForwardMove(0)
		cmd:SetSideMove(0)
		cmd:SetViewAngles(Angle(0, 0, 0))
	end
end

local sv_alltalk = GetConVar("sv_alltalk")
function GM:PlayerCanHearPlayersVoice(listener, talker)
	if !IsValid(talker) then return false end
	return self:PlayerCanHearChatVoice(listener, talker, "voice")
end

function GM:PlayerCanHearChatVoice(listener, talker, typ, teamOnly)
	if typ == "chat" && teamOnly then
		if listener:Team() != talker:Team() then
			return false
		end
	end

	if sv_alltalk:GetBool() then
		return true
	end

	if self:GetGameState() == ROUND_POST || self:GetGameState() == ROUND_WAIT then
		return true
	end

	-- spectators and dead players can hear everyone
	if listener:IsSpectator() || !listener:Alive() then
		return true
	end

	-- alive players hear dead players and spectators only if ph_voice_heardead is on (voice only)
	if !talker:Alive() || talker:IsSpectator() then
		return typ == "voice" && self.VoiceHearDead:GetBool()
	end

	-- voice of the other team (ph_voice_hearotherteam)
	if typ == "voice" && listener:Team() != talker:Team() then
		return self.VoiceHearTeam:GetBool()
	end

	return true
end

function GM:PlayerCanPickupWeapon(ply, wep)
	if IsValid(wep) then
		if ply:IsProp() then
			return false
		end
	end

	return true
end


-- Back to human form: a disguised prop holds crouch for 3s
hook.Add("Think", "CrouchUndisguise", function()
	for _, ply in ipairs(player.GetAll()) do
		if not ply:IsValid() or not ply:Alive() then continue end
		if not ply:IsDisguised() then continue end -- disguised props only

		if ply:KeyDown(IN_DUCK) then
			ply.crouchTime = (ply.crouchTime or 0) + FrameTime()
			ply:SetNWFloat("crouchTime", ply.crouchTime)
			if ply.crouchTime >= 3 then
				ply.crouchTime = 0
				ply:SetNWFloat("crouchTime", 0)
				local hullxy, hullz = 16, 72
				if ply:CanFitHull(hullxy, hullxy, hullz) then
					ply:UnDisguise()
					ply:SetHMaxHealth(100)
					ply:SetHealth(100)
				else
					ply:PHNotify("Not enough room to undisguise!", NOTIFY_ERROR, 3)
				end
			end
		else
			ply.crouchTime = 0
			ply:SetNWFloat("crouchTime", 0)
		end
	end
end)


-- Fake prop (decoy): a disguised prop holds sprint for 2s to place a copy of its prop
hook.Add("Think", "FakePropPlace", function()
	for _, ply in ipairs(player.GetAll()) do
		if not ply:IsValid() or not ply:Alive() then continue end
		if not ply:IsDisguised() then continue end -- only disguised props

		if ply:KeyDown(IN_SPEED) then
			ply.useHoldTime = (ply.useHoldTime or 0) + FrameTime()
			ply:SetNWFloat("useHoldTime", ply.useHoldTime)
			if ply.useHoldTime >= 2 then
				ply.useHoldTime = 0
				ply:SetNWFloat("useHoldTime", 0)

				-- check cooldown
				if ply.fakePropCooldown and ply.fakePropCooldown > CurTime() then
					local remaining = math.ceil(ply.fakePropCooldown - CurTime())
					ply:PHNotify("Fake prop on cooldown: " .. remaining .. "s", NOTIFY_ERROR, 3)
					continue
				end

				-- find the ground 75 units in front of the prop
				local ang = ply:EyeAngles()
				local forward = ang:Forward()
				forward.z = 0
				forward:Normalize()
				local spawnPos = ply:GetPos() + forward * 75
				local traceDown = util.TraceLine({
					start = spawnPos + Vector(0, 0, 50),
					endpos = spawnPos + Vector(0, 0, -200),
					filter = ply
				})
				if traceDown.Hit then
					local disguiseMaxs = ply:GetNWVector("disguiseMaxs")
					local disguiseMins = ply:GetNWVector("disguiseMins")
					local halfHeight = (disguiseMaxs.z - disguiseMins.z) / 2
					spawnPos = traceDown.HitPos + Vector(0, 0, halfHeight)
				end
				if !util.IsInWorld(spawnPos) then
					ply:PHNotify("Can't place a fake prop here", NOTIFY_ERROR, 3)
					continue
				end

				local fake = ents.Create("prop_physics")
				fake:SetModel(ply:GetNWString("disguiseModel"))
				fake:SetSkin(ply:GetNWInt("disguiseSkin", 0))
				fake:SetPos(spawnPos)
				fake:SetAngles(ply:GetAngles())
				fake:Spawn()
				local phys = fake:GetPhysicsObject()
				if IsValid(phys) then phys:EnableMotion(false) end
				fake.IsFakeProp = true
				fake.FakePropOwner = ply

				ply.fakePropCooldown = CurTime() + 40
				ply:SetNWFloat("fakePropCooldownEnd", ply.fakePropCooldown)
				ply:PHNotify("Fake prop placed :)", NOTIFY_HINT, 3)
			end
		else
			ply.useHoldTime = 0
			ply:SetNWFloat("useHoldTime", 0)
		end
	end
end)

-- A hunter shooting a decoy destroys it
hook.Add("EntityTakeDamage", "FakePropDetect", function(ent, dmginfo)
	if not ent.IsFakeProp then return end
	local attacker = dmginfo:GetAttacker()
	if IsValid(attacker) and attacker:IsPlayer() and attacker:IsHunter() then
		attacker:PHNotify("It was a decoy!", NOTIFY_HINT, 3)
		ent:Remove()
	end
end)

-- Remove object: a prop holds reload for 2s while looking at an object to make it disappear
-- (props have no weapon, so reload is free). The map cleanup brings it back next round.
local REMOVE_HOLD_TIME = 2
local REMOVE_MAX_DISTANCE = 200
local removableClasses = {
	prop_physics = true,
	prop_physics_multiplayer = true,
	prop_dynamic = true
}

local function resetRemoveHold(ply)
	if ply.removeHoldTime then
		ply.removeHoldTime = nil
		ply.removeTarget = nil
		ply:SetNWFloat("removeHoldTime", 0)
	end
end

hook.Add("Think", "PropRemoveObject", function()
	local state = GAMEMODE:GetGameState()

	for _, ply in ipairs(player.GetAll()) do
		if !ply:Alive() || !ply:IsProp() || (state != ROUND_HIDE && state != ROUND_SEEK) then
			resetRemoveHold(ply)
			continue
		end

		-- on cooldown: tell the player once when the key is pressed
		if ply.removeCooldown && ply.removeCooldown > CurTime() then
			if ply:KeyPressed(IN_RELOAD) then
				local remaining = math.ceil(ply.removeCooldown - CurTime())
				ply:PHNotify("Remove on cooldown: " .. remaining .. "s", NOTIFY_ERROR, 3)
			end
			resetRemoveHold(ply)
			continue
		end

		local tr = ply:GetPropEyeTrace()
		local ent = tr.Entity
		local valid = ply:KeyDown(IN_RELOAD) && IsValid(ent) && removableClasses[ent:GetClass()]
			&& tr.StartPos:Distance(tr.HitPos) <= REMOVE_MAX_DISTANCE

		if !valid then
			resetRemoveHold(ply)
			continue
		end

		-- looking at another object restarts the countdown
		if ply.removeTarget != ent then
			ply.removeTarget = ent
			ply.removeHoldTime = 0
		end

		ply.removeHoldTime = ply.removeHoldTime + FrameTime()
		ply:SetNWFloat("removeHoldTime", ply.removeHoldTime)

		if ply.removeHoldTime >= REMOVE_HOLD_TIME then
			resetRemoveHold(ply)

			local eff = EffectData()
			eff:SetOrigin(ent:GetPos())
			eff:SetScale(math.max(ent:OBBMaxs().x - ent:OBBMins().x, ent:OBBMaxs().y - ent:OBBMins().y) / 2)
			eff:SetMagnitude(ent:OBBMaxs().z - ent:OBBMins().z)
			util.Effect("ph_disguise", eff, true, true)

			ent:Remove()
			ply.removeCooldown = CurTime() + GAMEMODE.PropRemoveCooldown:GetInt()
			ply:SetNWFloat("removeCooldownEnd", ply.removeCooldown)
			ply:PHNotify("Object removed", NOTIFY_HINT, 3)
		end
	end
end)

-- Hunter ping: the closest alive prop plays a random sound (context menu key, C by default).
local pingSounds = {
	"ambient/voices/cough1.wav",
	"ambient/voices/cough2.wav",
	"ambient/creatures/rats1.wav",
	"ambient/creatures/pigeon_idle1.wav",
	"ambient/materials/dinnerplates1.wav",
	"npc/zombie/zombie_voice_idle1.wav"
}

concommand.Add("ph_hunter_ping", function(ply)
	if !IsValid(ply) || !ply:Alive() || !ply:IsHunter() then return end
	if GAMEMODE:GetGameState() != ROUND_SEEK then return end

	if ply.pingCooldown && ply.pingCooldown > CurTime() then
		local remaining = math.ceil(ply.pingCooldown - CurTime())
		ply:PHNotify("Ping on cooldown: " .. remaining .. "s", NOTIFY_ERROR, 3)
		return
	end

	local closest, closestDist
	for _, prop in ipairs(player.GetAll()) do
		if prop:Alive() && prop:IsProp() then
			local dist = prop:GetPos():DistToSqr(ply:GetPos())
			if !closestDist || dist < closestDist then
				closest, closestDist = prop, dist
			end
		end
	end

	if !closest then return end

	closest:EmitSound(pingSounds[math.random(#pingSounds)], 80)

	ply.pingCooldown = CurTime() + GAMEMODE.HunterPingCooldown:GetInt()
	ply:SetNWFloat("pingCooldownEnd", ply.pingCooldown)
	ply:PHNotify("The closest prop made a noise!", NOTIFY_HINT, 3)
	closest:PHNotify("A hunter made you ring!", NOTIFY_ERROR, 3)
end)

-- Hunter shockwave: pressing sprint pushes the physics objects in front of the hunter.
-- Real objects fly around, disguised props (players) and decoys (frozen) don't move:
-- the hunter has to spot the object that didn't react.
local SHOCKWAVE_RANGE = 400
local SHOCKWAVE_CONE = math.cos(math.rad(35)) -- 35 degrees on each side of the crosshair
local SHOCKWAVE_SPEED = 250
local SHOCKWAVE_NO_DAMAGE_TIME = 3 -- pushed objects can't hurt anyone for this long

local pushableClasses = {
	prop_physics = true,
	prop_physics_multiplayer = true
}

hook.Add("KeyPress", "HunterShockwave", function(ply, key)
	if key != IN_SPEED || !ply:Alive() || !ply:IsHunter() then return end
	if GAMEMODE:GetGameState() != ROUND_SEEK then return end

	if ply.shockwaveCooldown && ply.shockwaveCooldown > CurTime() then
		local remaining = math.ceil(ply.shockwaveCooldown - CurTime())
		ply:PHNotify("Shockwave on cooldown: " .. remaining .. "s", NOTIFY_ERROR, 3)
		return
	end

	-- costs health, so it can't be used without thinking (and can't kill the hunter)
	local cost = GAMEMODE.HunterShockwaveCost:GetInt()
	if ply:Health() <= cost then
		ply:PHNotify("Not enough health for a shockwave", NOTIFY_ERROR, 3)
		return
	end
	ply:SetHealth(ply:Health() - cost)

	local eye, aim = ply:EyePos(), ply:GetAimVector()
	for _, ent in ipairs(ents.FindInSphere(eye, SHOCKWAVE_RANGE)) do
		if !pushableClasses[ent:GetClass()] then continue end

		local phys = ent:GetPhysicsObject()
		if !IsValid(phys) || !phys:IsMotionEnabled() then continue end

		local center = ent:WorldSpaceCenter()
		local toEnt = center - eye
		local dist = toEnt:Length()
		local dir = toEnt:GetNormalized()
		if aim:Dot(dir) < SHOCKWAVE_CONE then continue end

		-- doesn't go through walls
		local tr = util.TraceLine({start = eye, endpos = center, mask = MASK_SOLID_BRUSHONLY})
		if tr.Hit then continue end

		local strength = 1 - 0.6 * dist / SHOCKWAVE_RANGE -- closer objects are pushed harder
		phys:Wake()
		phys:AddVelocity((dir + Vector(0, 0, 0.4)) * SHOCKWAVE_SPEED * strength)
		ent.ShockwaveTime = CurTime()
	end

	ply:EmitSound("weapons/physcannon/superphys_launch1.wav", 75)
	util.ScreenShake(eye, 3, 5, 0.4, SHOCKWAVE_RANGE)

	ply.shockwaveCooldown = CurTime() + GAMEMODE.HunterShockwaveCooldown:GetInt()
	ply:SetNWFloat("shockwaveCooldownEnd", ply.shockwaveCooldown)
end)

-- Objects thrown by a shockwave don't hurt players (and don't break)
hook.Add("EntityTakeDamage", "ShockwaveNoDamage", function(ent, dmginfo)
	local inflictor = dmginfo:GetInflictor()
	if IsValid(inflictor) && inflictor.ShockwaveTime && inflictor.ShockwaveTime + SHOCKWAVE_NO_DAMAGE_TIME > CurTime() then
		return true
	end

	if ent.ShockwaveTime && ent.ShockwaveTime + SHOCKWAVE_NO_DAMAGE_TIME > CurTime() && dmginfo:IsDamageType(DMG_CRUSH) then
		return true
	end
end)
