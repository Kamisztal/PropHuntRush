local PlayerMeta = FindMetaTable("Player")
local tabFile = file.Read(GM.Folder .. "/prophunt_rush.txt", "GAME") || ""
local tab = util.KeyValuesToTable(tabFile)

-- Credits for the gamemodes Prop Hunt RUSH is based on: see README.md
GM.Name 	= tab["title"] || "Prop Hunt RUSH"
GM.Author 	= "Gribouillage"
GM.Email 	= ""
GM.Website 	= "https://steamcommunity.com/sharedfiles/filedetails/?id=3725319521"
GM.Version  = tab["version"] || "unknown"

ROUND_WAIT = 1
ROUND_HIDE = 2
ROUND_SEEK = 3
ROUND_POST = 4
ROUND_MAPVOTE = 5

TEAM_SPEC = 1
TEAM_HUNTER = 2
TEAM_PROP = 3

WIN_NONE = TEAM_SPEC
WIN_HUNTER = TEAM_HUNTER
WIN_PROP = TEAM_PROP

function PlayerMeta:IsSpectator() return self:Team() == TEAM_SPEC end
function PlayerMeta:IsHunter() return self:Team() == TEAM_HUNTER end
function PlayerMeta:IsProp() return self:Team() == TEAM_PROP end

GM.GameState = GAMEMODE && GAMEMODE.GameState || ROUND_WAIT

team.SetUp(TEAM_SPEC, "Spectators", Color(120, 120, 120), false) -- Setting Joinable to false allows us to use team.BestAutoJoinTeam and have it only include the Hunters/Props teams.
team.SetUp(TEAM_HUNTER, "Hunters", Color(255, 201, 40)) -- gold, from the logo
team.SetUp(TEAM_PROP, "Props", Color(127, 211, 255)) -- light blue, from the logo

function GM:GetGameState()
	return self.GameState
end

function GM:PlayerSetNewHull(ply, s, hullz, duckz)
	self:PlayerSetHull(ply, s, s, hullz, duckz)
end

function GM:PlayerSetHull(ply, hullx, hully, hullz, duckz)
	hullx = hullx || 16
	hully = hully || 16
	hullz = hullz || 72
	duckz = duckz || hullz / 2
	ply:SetHull(Vector(-hullx, -hully, 0), Vector(hullx, hully, hullz))
	ply:SetHullDuck(Vector(-hullx, -hully, 0), Vector(hullx, hully, duckz))

	if SERVER then
		net.Start("hull_set")
		net.WriteEntity(ply)
		net.WriteFloat(hullx)
		net.WriteFloat(hully)
		net.WriteFloat(hullz)
		net.WriteFloat(duckz)
		net.Broadcast()
		-- TODO send on player spawn
	end
end

-- Deaf hunters during the hiding phase (ph_hunter_deaf_onhiding).
-- The old version returned false on the server, which muted every sound for every player.
function GM:EntityEmitSound(t)
	if self:GetGameState() != ROUND_HIDE || !GetConVar("ph_hunter_deaf_onhiding"):GetBool() then return end

	if CLIENT then
		-- hunters hear nothing that is played on their side (footsteps...)
		local ply = LocalPlayer()
		if IsValid(ply) && ply:IsHunter() then return false end
	else
		-- Sounds played by the server can't be muted for hunters only, so mute the
		-- ones made by props (disguise sound, taunts) so they don't give positions away.
		local ent = t.Entity
		if IsValid(ent) && ent:IsPlayer() && ent:IsProp() then return false end
	end
end

function GM:PlayerFootstep( ply, pos, foot, sound, volume, filter )
	if GetConVar("ph_props_silent_footsteps"):GetBool() then
		if ply:IsProp() then
			return true
		end
	end
end

hook.Add('CalcMainActivity', 'PropTpose', function(ply)
	if GetConVar("ph_props_tpose"):GetBool() then
		if ply:IsProp() then
			return ACT_INVALID
		end
	end
end)
