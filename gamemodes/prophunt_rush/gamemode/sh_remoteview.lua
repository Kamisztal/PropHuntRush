-- Remote view: an alive prop can watch a teammate's point of view (F4) while its own
-- body stays still where it hides. F4 after the last teammate (or any damage) comes back.
-- See sv_remoteview.lua (rules) and cl_remoteview.lua (camera and HUD).

local PlayerMeta = FindMetaTable("Player")

function PlayerMeta:GetRemoteViewTarget()
	local target = self:GetNWEntity("RemoteViewTarget")
	if IsValid(target) && target:IsPlayer() then return target end
end

-- While watching, the player's own body doesn't move or act (abilities, disguise...).
-- Its rotation is locked on the client by blocking the mouse (cl_remoteview.lua).
hook.Add("StartCommand", "PHRemoteViewFreeze", function(ply, cmd)
	if !ply:GetRemoteViewTarget() then return end

	cmd:ClearMovement()
	cmd:ClearButtons()
	cmd:SetMouseX(0)
	cmd:SetMouseY(0)
end)
