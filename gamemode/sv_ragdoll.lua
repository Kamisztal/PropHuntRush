local PlayerMeta = FindMetaTable("Player")
local EntityMeta = FindMetaTable("Entity")

local dtypes = {}
dtypes[DMG_GENERIC] = ""
dtypes[DMG_CRUSH] = "Blunt Force"
dtypes[DMG_BULLET] = "Bullet"
dtypes[DMG_SLASH] = "Laceration"
dtypes[DMG_BURN] = "Fire"
dtypes[DMG_VEHICLE] = "Blunt Force"
dtypes[DMG_FALL] = "Fall force"
dtypes[DMG_BLAST] = "Explosion"
dtypes[DMG_CLUB] = "Blunt Force"
dtypes[DMG_SHOCK] = "Shock"
dtypes[DMG_SONIC] = "Sonic"
dtypes[DMG_ENERGYBEAM] = "Enery"
dtypes[DMG_DROWN] = "Hydration"
dtypes[DMG_PARALYZE] = "Paralyzation"
dtypes[DMG_NERVEGAS] = "Nervegas"
dtypes[DMG_POISON] = "Poison"
dtypes[DMG_RADIATION] = "Radiation"
dtypes[DMG_DROWNRECOVER] = ""
dtypes[DMG_ACID] = "Acid"
dtypes[DMG_PLASMA] = "Plasma"
dtypes[DMG_AIRBOAT] = "Energy"
dtypes[DMG_DISSOLVE] = "Energy"
dtypes[DMG_BLAST_SURFACE] = ""
dtypes[DMG_DIRECT] = "Fire"
dtypes[DMG_BUCKSHOT] = "Bullet"

local DeathRagdollsPerPlayer = 3
local DeathRagdollsPerServer = 22

-- Drops invalid ragdolls, then removes the oldest ones so a new one fits under the limit.
local function pruneRagdolls(list, limit)
	if limit < 0 then return end

	for i = #list, 1, -1 do
		if !IsValid(list[i]) then table.remove(list, i) end
	end

	while #list > 0 && #list >= limit do
		list[1]:Remove()
		table.remove(list, 1)
	end
end

if !PlayerMeta.CreateRagdollOld then
	PlayerMeta.CreateRagdollOld = PlayerMeta.CreateRagdoll
end

function PlayerMeta:CreateRagdoll(attacker, dmginfo)
	if !self.DeathRagdolls then self.DeathRagdolls = {} end

	-- remove old ragdolls (per player, then for the whole server)
	pruneRagdolls(self.DeathRagdolls, DeathRagdollsPerPlayer)
	pruneRagdolls(GAMEMODE.DeathRagdolls, DeathRagdollsPerServer)

	local Data = duplicator.CopyEntTable(self)
	if !util.IsValidRagdoll(Data.Model) then
		return
	end

	local ent = ents.Create("prop_ragdoll")
	duplicator.DoGeneric(ent, Data)
	ent:Spawn()
	ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	ent:Fire("kill", "", 60 * 8)
	if ent.SetPlayerColor then
		ent:SetPlayerColor(self:GetPlayerColor())
	end

	ent:SetNWEntity("RagdollOwner", self)

	ent.Corpse = {}
	ent.Corpse.Name = self:Nick()
	ent.Corpse.CauseDeath = ""
	ent.Corpse.Attacker = ""
	if IsValid(attacker) && attacker:IsPlayer() then
		if attacker == self then
			if ent.Corpse.CauseDeath == "" then
				ent.Corpse.CauseDeath = "Suicide"
			end
		else
			ent.Corpse.Attacker = attacker:Nick()
		end
		-- inflicter doesn't work, do on GM:PlayerDeath
	end

	-- set velocities
	local Vel = self:GetVelocity()
	local iNumPhysObjects = ent:GetPhysicsObjectCount()
	for Bone = 0, iNumPhysObjects-1 do
		local PhysObj = ent:GetPhysicsObjectNum(Bone)
		if IsValid(PhysObj) then
			local Pos, Ang = self:GetBonePosition(ent:TranslatePhysBoneToBone(Bone))
			PhysObj:SetPos(Pos)
			PhysObj:SetAngles(Ang)
			PhysObj:AddVelocity(Vel)
		end
	end

	-- finish up
	self:SetNWEntity("DeathRagdoll", ent)
	table.insert(self.DeathRagdolls, ent)
	table.insert(GAMEMODE.DeathRagdolls, ent)
end

if !PlayerMeta.GetRagdollEntityOld then
	PlayerMeta.GetRagdollEntityOld = PlayerMeta.GetRagdollEntity
end

function PlayerMeta:GetRagdollEntity()
	local ent = self:GetNWEntity("DeathRagdoll")
	if IsValid(ent) then
		return ent
	end

	return self:GetRagdollEntityOld()
end

if !EntityMeta.GetRagdollOwnerOld then
	EntityMeta.GetRagdollOwnerOld = EntityMeta.GetRagdollOwner
end

function EntityMeta:GetRagdollOwner()
	local ent = self:GetNWEntity("RagdollOwner")
	if IsValid(ent) then
		return ent
	end

	return self:GetRagdollOwnerOld()
end
