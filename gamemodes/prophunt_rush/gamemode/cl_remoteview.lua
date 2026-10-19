-- Remote view on the client: mouse lock, hiding the watched teammate in first person, HUD banner.
-- The camera itself is in GM:CalcView (cl_init.lua).

local C = PHUI.Colors

-- the own body must not turn while watching (it would give the prop away)
hook.Add("InputMouseApply", "PHRemoteViewMouse", function(cmd, x, y, ang)
	if LocalPlayer():GetRemoteViewTarget() then
		return true
	end
end)

-- in first person, don't draw the watched teammate's own body in front of the camera
hook.Add("PrePlayerDraw", "PHRemoteViewHideTarget", function(ply)
	if ply == LocalPlayer():GetRemoteViewTarget() && !ply:IsDisguised() && !GetConVar("ph_props_undisguised_thirdperson"):GetBool() then
		return true
	end
end)

local function keyName(bind, fallback)
	local key = input.LookupBinding(bind)
	return key && key:upper() || fallback
end

hook.Add("HUDPaint", "PHRemoteViewBanner", function()
	local target = LocalPlayer():GetRemoteViewTarget()
	if !target then return end

	local x = ScrW() / 2
	local y = ScrH() - PHUI.Scale(24)
	local hint = "[" .. keyName("gm_showspare2", "F4") .. "] next     [" .. keyName("jump", "SPACE") .. "] back"
	PHUI.Text(hint, 15, x, y, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)

	y = y - PHUI.FontHeight(15) - PHUI.Scale(2)
	local label = "WATCHING  "
	local lw = PHUI.TextSize(label, 26)
	local nw = PHUI.TextSize(target:Nick(), 26)
	local startX = x - (lw + nw) / 2
	PHUI.Text(label, 26, startX, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	PHUI.Text(target:Nick(), 26, startX + lw, y, team.GetColor(TEAM_PROP), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end)
