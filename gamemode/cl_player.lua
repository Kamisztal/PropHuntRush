print("cl_player.lua loaded!")

-- Countdown display when hunter stares at a prop
hook.Add("HUDPaint", "StareCountdown", function()
    draw.SimpleText("HUD WORKS", "DermaLarge", ScrW() / 2, 100, Color(255, 0, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if ply:IsDisguised() then return end -- only hunters

    local stareTime = ply:GetNWFloat("stareTime", 0)
    if stareTime <= 0 then return end

    local remaining = string.format("%.1f", 2.5 - stareTime)
    local x = ScrW() / 2
    local y = ScrH() / 2 + 30

    draw.SimpleText(remaining .. "s", "DermaLarge", x, y, Color(255, 200, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)