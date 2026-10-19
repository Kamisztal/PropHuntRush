-- Remote view: an alive prop can watch a teammate's point of view (F4) while its own
-- body stays still where it hides. SPACE (or F4 after the last teammate) comes back.
-- See sv_remoteview.lua (rules) and cl_remoteview.lua (camera and HUD).

local PlayerMeta = FindMetaTable("Player")

function PlayerMeta:GetRemoteViewTarget()
	local target = self:GetNWEntity("RemoteViewTarget")
	if IsValid(target) && target:IsPlayer() then return target end
end

-- While watching, the player's own body doesn't move or act (abilities, disguise...).
-- Its rotation is locked on the client by blocking the mouse (cl_remoteview.lua).
hook.Add("StartCommand", "PHRemoteViewFreeze", function(ply, cmd)
	-- SPACE was used to come back: don't jump until it is released
	if SERVER && ply.RemoteViewHoldJump then
		if cmd:KeyDown(IN_JUMP) then
			cmd:RemoveKey(IN_JUMP)
		else
			ply.RemoteViewHoldJump = nil
		end
	end

	if !ply:GetRemoteViewTarget() then return end

	local jump = cmd:KeyDown(IN_JUMP)
	cmd:ClearMovement()
	cmd:ClearButtons()
	cmd:SetMouseX(0)
	cmd:SetMouseY(0)

	if SERVER && jump then
		ply:SetRemoteView(nil)
		ply.RemoteViewHoldJump = true
	end
end)
