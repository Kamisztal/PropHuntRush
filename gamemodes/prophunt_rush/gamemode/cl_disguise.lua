include("sh_disguise.lua")

local PlayerMeta = FindMetaTable("Player")

function PlayerMeta:IsDisguised()
	return self:GetNWBool("disguised", false)
end

local function renderDis(self)
	for k, ply in pairs(player.GetAll()) do
		if ply:Alive() && ply:IsDisguised() then
			local model = ply:GetNWString("disguiseModel")
			if model && model != "" then
				local ent = ply:GetNWEntity("disguiseEntity")
				if IsValid(ent) then
					if ply != LocalPlayer() then
						ply:SetNoDraw(true)
					end
					local mins = ply:GetNWVector("disguiseMins")
					local maxs = ply:GetNWVector("disguiseMaxs")
					local ang = ply:EyeAngles()
					ang.p = 0
					ang.r = 0
					if ply:DisguiseRotationLocked() then
						ang.y = ply:GetNWFloat("disguiseRotationLockYaw")
					end
					local pos = ply:GetPos() + Vector(0, 0, -mins.z)
					local center = (maxs + mins) / 2
					center.z = 0
					center:Rotate(ang)
					ent:SetPos(pos - center)
					ent:SetAngles(ang)
					ent:SetSkin(ply:GetNWInt("disguiseSkin", 1))
				end
			end
		else
			-- reset NoDraw when not disguised
			if ply != LocalPlayer() then
				ply:SetNoDraw(false)
			end
		end
	end
end

function GM:RenderDisguises()
	cam.Start3D(EyePos(), EyeAngles())
	local b, err = pcall(renderDis, self)
	cam.End3D()
	if !b then
		MsgC(Color(255, 0, 0), err .. "\n")
	end
end

function GM:RenderDisguiseHalo()
	local client = LocalPlayer()
	if client:IsProp() then
		local canDisguise, target = self:PlayerCanDisguiseCurrentTarget(client)
		if canDisguise then
			local col = Color(50, 220, 50)
			local hullxy, hullz = target:GetPropSize()
			if !client:CanFitHull(hullxy, hullxy, hullz) then
				col = Color(220, 50, 50)
			end
			halo.Add({target}, col, 2, 2, 2, true, true)
		end

		if client:GetNWFloat("removeHoldTime", 0) > 0 then
			local target = client:GetPropEyeTrace().Entity
			if IsValid(target) then
				halo.Add({target}, Color(255, 160, 60), 3, 3, 2, true, true)
			end
		end
	end
end

-- Props see their teammates outlined, through walls if ph_see_teammates is on.
-- (Not for hunters: the outlines get in the way when they watch a spot.)
function GM:RenderTeammateHalos()
	local client = LocalPlayer()
	if !client:Alive() || !client:IsProp() then return end

	local tab = {}
	for _, ply in ipairs(player.GetAll()) do
		if ply == client || !ply:Alive() || ply:Team() != client:Team() then continue end

		-- a disguised prop is drawn through its disguise entity
		local ent = ply
		if ply:IsDisguised() then
			ent = ply:GetNWEntity("disguiseEntity")
		end

		if IsValid(ent) then
			table.insert(tab, ent)
		end
	end

	halo.Add(tab, team.GetColor(TEAM_PROP), 2, 2, 2, true, GetConVar("ph_see_teammates"):GetBool())
end
