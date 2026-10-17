-- minimum velocity to trigger function is 530
function GM:GetFallDamage(ply, vel)
	if vel > 530 then
		local minvel = vel - 530
		local dmg = math.ceil(minvel / 278 * GAMEMODE.FallDMGMult:GetInt())
		if GAMEMODE.FallDMGNonLethal:GetBool() && ply:Health() <= dmg then dmg = ply:Health() - 1 end
		return dmg
	end
end
