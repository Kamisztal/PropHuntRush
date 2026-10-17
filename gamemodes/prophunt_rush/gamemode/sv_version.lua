-- Prints the gamemode version (ph_version).
-- Updates are handled by the Steam Workshop, no online version check.
concommand.Add("ph_version", function(ply)
	local color = Color(255, 149, 129)
	local msg = (GAMEMODE.Name || "") .. " " .. tostring(GAMEMODE.Version || "error")

	if IsValid(ply) then
		ply:PlayerChatMsg(color, msg)
	else
		MsgC(color, msg, "\n") -- Print to the server console
	end
end)
