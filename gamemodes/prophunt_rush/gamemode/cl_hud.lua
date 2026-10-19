local function createRoboto(s)
	surface.CreateFont("RobotoHUD-" .. s , {
		font = "Roboto-Bold",
		size = math.Round(ScrW() / 1000 * s),
		weight = 700,
		antialias = true,
		italic = false
	})

	surface.CreateFont("RobotoHUD-L" .. s , {
		font = "Roboto",
		size = math.Round(ScrW() / 1000 * s),
		weight = 500,
		antialias = true,
		italic = false
	})
end

for i = 5, 50, 5 do
	createRoboto(i)
end
createRoboto(8)
createRoboto(12)

function draw.ShadowText(n, f, x, y, c, px, py, shadowColor)
	draw.SimpleText(n, f, x + 1, y + 1, shadowColor || color_black, px, py)
	draw.SimpleText(n, f, x, y, c, px, py)
end

function GM:HUDPaint()
	self:DrawGameHUD()
	self:DrawRoundTimer()

	local ply = LocalPlayer()

	-- Undisguise countdown for props
	if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_PROP then
		local crouchTime = ply:GetNWFloat("crouchTime", 0)
		if crouchTime > 0 then
			local remaining = string.format("%.1f", 3 - crouchTime)
			local x = ScrW() / 2
			local y = ScrH() / 2 + 30
			PHUI.Text(remaining .. "s", 26, x, y, Color(255, 110, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	-- Fake prop placement countdown
	if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_PROP then
		local useTime = ply:GetNWFloat("useHoldTime", 0)
		if useTime > 0 then
			local remaining = string.format("%.1f", 2 - useTime)
			local x = ScrW() / 2
			local y = ScrH() / 2 + 60
			PHUI.Text(remaining .. "s", 26, x, y, PHUI.Colors.Blue, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	-- Abilities and actions, right side a bit below mid height (the ammo HUD is at the bottom).
	-- Yellow = available (with its key), grey = cooldown. {name, networked cooldown end, key binding, held key, color}
	if IsValid(ply) and ply:Alive() and !ply:GetRemoteViewTarget() and (self:GetGameState() == ROUND_HIDE or self:GetGameState() == ROUND_SEEK) then
		local abilities = {}
		if ply:IsHunter() and self:GetGameState() == ROUND_SEEK then
			abilities = {
				{"PING", "pingCooldownEnd", "menu_context", false},
				{"SHOCKWAVE", "shockwaveCooldownEnd", "speed", false}
			}
		elseif ply:IsProp() then
			local disguised = ply:IsDisguised()
			if disguised then
				table.insert(abilities, {"FAKE PROP", "fakePropCooldownEnd", "speed", true})
				table.insert(abilities, {"UNDISGUISE", nil, "duck", true})
			end
			table.insert(abilities, {"REMOVE OBJECT", "removeCooldownEnd", "reload", true})
			if disguised then
				if ply:DisguiseRotationLocked() then
					table.insert(abilities, {"ROTATION LOCKED", nil, "menu_context", false, team.GetColor(TEAM_PROP)})
				else
					table.insert(abilities, {"LOCK ROTATION", nil, "menu_context", false})
				end
			end
			table.insert(abilities, {"TAUNT", nil, "gm_showspare1", false})
			table.insert(abilities, {"WATCH ALLY", nil, "gm_showspare2", false})
		end

		local lineH = PHUI.FontHeight(17) + PHUI.Scale(6)
		for i, ability in ipairs(abilities) do
			local left = ability[2] and ply:GetNWFloat(ability[2], 0) - CurTime() or 0
			local txt, col
			if left > 0 then
				txt, col = ability[1] .. " " .. math.ceil(left) .. "s", PHUI.Colors.Muted
			else
				local key = input.LookupBinding(ability[3])
				key = key and key:upper() or "UNBOUND"
				if ability[4] then key = "HOLD " .. key end
				txt, col = ability[1] .. " [" .. key .. "]", ability[5] or PHUI.Colors.Gold
			end

			PHUI.Text(txt, 17, ScrW() - PHUI.Scale(24), ScrH() * 0.6 + (i - 1) * lineH, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	-- Remove object countdown
	if IsValid(ply) and ply:Alive() and ply:Team() == TEAM_PROP then
		local removeTime = ply:GetNWFloat("removeHoldTime", 0)
		if removeTime > 0 then
			local remaining = string.format("%.1f", 2 - removeTime)
			local x = ScrW() / 2
			local y = ScrH() / 2 + 90
			PHUI.Text(remaining .. "s", 26, x, y, PHUI.Colors.Gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

function GM:DrawGameHUD()
	local ply = LocalPlayer()
	if self:IsCSpectating() && IsValid(self:GetCSpectatee()) && self:GetCSpectatee():IsPlayer() then
		ply = self:GetCSpectatee()
	end

	self:DrawHealth(ply)

	if ply != LocalPlayer() then
		local col = team.GetColor(ply:Team())
		PHUI.Text(ply:Nick(), 40, ScrW() / 2, ScrH() - PHUI.Scale(24), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
	end

	local tr = ply:GetEyeTraceNoCursor()
	local shouldDraw = hook.Run("HUDShouldDraw", "PHRushPlayerNames")
	if shouldDraw != false then
		-- draw names
		if IsValid(tr.Entity) && tr.Entity:IsPlayer() && tr.HitPos:Distance(tr.StartPos) < 500 then
			-- hunters can only see their teams names
			if !ply:IsHunter() || ply:Team() == tr.Entity:Team() then
				self.LastLooked = tr.Entity
				self.LookedFade = CurTime()
			end
		end

		if IsValid(self.LastLooked) && self.LookedFade + 2 > CurTime() then
			local name = self.LastLooked:Nick() || "error"
			local col = table.Copy(team.GetColor(self.LastLooked:Team()))
			col.a = (1 - (CurTime() - self.LookedFade) / 2) * 255
			PHUI.Text(name, 26, ScrW() / 2, ScrH() / 2 + PHUI.Scale(80), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
end

-- Health (bottom left) and ammo (bottom right): just a small label and the number,
-- in the UI kit style. Replaces the default HUD (whose translated labels overflowed).
local LOW_HEALTH = 25
local COLOR_LOW = Color(255, 90, 90)

local VALUE_SIZE, EXTRA_SIZE, LABEL_SIZE = 40, 21, 15

local function drawCorner(label, value, extra, col, x, alignX)
	local C = PHUI.Colors
	local margin = PHUI.Scale(24)
	local y = ScrH() - margin
	local valueH = PHUI.FontHeight(VALUE_SIZE)

	-- value, with the smaller "/ reserve" next to it
	local extraW = 0
	if extra then
		extraW = PHUI.TextSize(extra, EXTRA_SIZE) + PHUI.Scale(8)
		local ex = alignX == TEXT_ALIGN_RIGHT && x || x + PHUI.TextSize(value, VALUE_SIZE) + PHUI.Scale(8)
		PHUI.Text(extra, EXTRA_SIZE, ex, y - PHUI.Scale(3), C.Muted, alignX == TEXT_ALIGN_RIGHT && TEXT_ALIGN_RIGHT || TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	end

	local vx = alignX == TEXT_ALIGN_RIGHT && x - extraW || x
	PHUI.Text(value, VALUE_SIZE, vx, y, col, alignX, TEXT_ALIGN_BOTTOM)
	PHUI.Text(label, LABEL_SIZE, x, y - valueH, C.Muted, alignX, TEXT_ALIGN_BOTTOM)
end

function GM:DrawHealth(ply)
	local margin = PHUI.Scale(24)

	-- health
	local health = math.max(0, math.Round(ply:Health()))
	local col = team.GetColor(ply:Team())
	if health <= LOW_HEALTH then
		-- low health: red, gently pulsing
		col = ColorAlpha(COLOR_LOW, 170 + 85 * math.abs(math.sin(CurTime() * 3)))
	end
	drawCorner("HEALTH", health, nil, col, margin, TEXT_ALIGN_LEFT)

	-- ammo, only for weapons that use some
	local wep = ply:GetActiveWeapon()
	if !IsValid(wep) || !ply:Alive() then return end

	local ammoType = wep:GetPrimaryAmmoType()
	if ammoType < 0 then return end

	local clip = wep:Clip1()
	local reserve = ply:GetAmmoCount(ammoType)
	local x = ScrW() - margin
	if clip >= 0 then
		drawCorner("AMMO", clip, "/ " .. reserve, clip == 0 && COLOR_LOW || PHUI.Colors.Text, x, TEXT_ALIGN_RIGHT)
	else
		-- weapons without a clip (grenades...): just the count
		drawCorner("AMMO", reserve, nil, PHUI.Colors.Text, x, TEXT_ALIGN_RIGHT)
	end

	-- secondary ammo (SMG grenades...), above
	local secType = wep:GetSecondaryAmmoType()
	local sec = secType >= 0 && ply:GetAmmoCount(secType) || 0
	if sec > 0 then
		local y = ScrH() - margin - PHUI.FontHeight(VALUE_SIZE) - PHUI.FontHeight(LABEL_SIZE) - PHUI.Scale(6)
		PHUI.Text("ALT  " .. sec, 17, x, y, PHUI.Colors.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end
end

function GM:HUDShouldDraw(name)
	if name == "CHudHealth" then return false end
	if name == "CHudAmmo" then return false end
	if name == "CHudSecondaryAmmo" then return false end
	if name == "CHudVoiceStatus" then return false end
	if name == "CHudVoiceSelfStatus" then return false end

	return true
end

function GM:DrawRoundTimer()
	if self:GetGameState() == ROUND_WAIT then
		local time = math.ceil(self.StartWaitTime:GetFloat() - self:GetStateRunningTime())
		if time > 0 then
			PHUI.Text("Waiting for players to join", 40, ScrW() / 2, ScrH() / 10, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
			PHUI.Text("Game starts in " .. tostring(time) .. " second" .. (time > 1 && "s" || ""), 24, ScrW() / 2, ScrH() / 10, PHUI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		else
			PHUI.Text("Not enough players to start game", 40, ScrW() / 2, ScrH() / 10, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
			PHUI.Text("Waiting for more players to join", 24, ScrW() / 2, ScrH() / 10, PHUI.Colors.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		end
	elseif self:GetGameState() == ROUND_HIDE then
		local time = math.ceil(self.HidingTime:GetInt() - self:GetStateRunningTime())
		if time > 0 then
			PHUI.Text("Hunters will be released in", 24, ScrW() / 2, ScrH() / 3 - PHUI.FontHeight(64) / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
			PHUI.Text(time, 64, ScrW() / 2, ScrH() / 3, PHUI.Colors.Gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	elseif self:GetGameState() == ROUND_SEEK then
		if self:GetStateRunningTime() < 2 then
			PHUI.Text("GO!", 84, ScrW() / 2, ScrH() / 3, PHUI.Colors.Gold, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local settings = self:GetRoundSettings()
		local roundTime = settings.RoundTime || 5 * 60
		local time = math.max(0, roundTime - self:GetStateRunningTime())
		local m = math.floor(time / 60)
		local s = math.floor(time % 60)
		m = tostring(m)
		s = s < 10 && "0" .. s || tostring(s)
		local top = PHUI.Scale(20)
		PHUI.Text("Props win in", 20, ScrW() / 2, top, PHUI.Colors.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		PHUI.Text(m .. ":" .. s, 36, ScrW() / 2, top + PHUI.FontHeight(20), PHUI.Colors.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end
end

function GM:PreDrawHUD()
	local client = LocalPlayer()
	if self:GetGameState() == ROUND_HIDE then
		if client:IsHunter() then
			surface.SetDrawColor(25, 25, 25, 255)
			surface.DrawRect(-10, -10, ScrW() + 20, ScrH() + 20)
		end
	end
end

hook.Add("HUDPaint", "FakePropIndicator", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if not ply:IsDisguised() then return end

	local useTime = ply:GetNWFloat("useHoldTime", 0)
	if useTime <= 0 then return end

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

	if not traceDown.Hit then return end

	local pos = traceDown.HitPos + Vector(0, 0, 2)
	local screenPos = pos:ToScreen()

	if screenPos.visible then
		draw.SimpleText("+", "DermaLarge", screenPos.x, screenPos.y, Color(100, 255, 100, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)

