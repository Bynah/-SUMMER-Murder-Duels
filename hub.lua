--[[
	Mango — ESP / Aimbot / Nospread
	RightShift — toggle menu

	ESP: Highlight chams through walls
	Aimbot: lock camera to closest head (hold RMB)
	Nospread: zero local spread/recoil values + stabilize camera
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "[Mango] LocalScript only")

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

local C = {
	bg = Color3.fromRGB(16, 14, 12),
	panel = Color3.fromRGB(24, 21, 18),
	line = Color3.fromRGB(48, 38, 28),
	mango = Color3.fromRGB(242, 140, 40),
	ink = Color3.fromRGB(245, 236, 220),
	mute = Color3.fromRGB(140, 124, 108),
	ok = Color3.fromRGB(110, 168, 90),
	track = Color3.fromRGB(40, 34, 28),
	enemyFill = Color3.fromRGB(220, 60, 50),
	enemyOutline = Color3.fromRGB(255, 160, 140),
}

local KEY = Enum.KeyCode.RightShift
local SIZE = UDim2.fromOffset(340, 600)
local AIM_FOV = 320 -- screen pixels from center
local AIM_SMOOTH = 1 -- 1 = hard snap
local AIM_PRED = 0.14 -- seconds of velocity lead
local STICKY_FOV_BONUS = 80 -- keep lock a bit past FOV edge
local MAX_AIM_DIST = 2000
local AUTOSHOOT_FOV = 45 -- only shoot when aim is this close to target (px)
local AUTOSHOOT_INTERVAL = 0.03

local SPREAD_NAMES = {
	Spread = true,
	spread = true,
	GunSpread = true,
	BulletSpread = true,
	Accuracy = true,
	Recoil = true,
	recoil = true,
	RecoilPower = true,
	Bloom = true,
	bloom = true,
	Inaccuracy = true,
	CameraShake = true,
	Shake = true,
	Kick = true,
	ViewKick = true,
}

local function tw(obj, props, t)
	local a = TweenService:Create(obj, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	a:Play()
	return a
end

local function round(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local existing = PlayerGui:FindFirstChild("MangoMenu")
if existing then
	existing:Destroy()
end

local Gui = Instance.new("ScreenGui")
Gui.Name = "MangoMenu"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 120
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Win = Instance.new("Frame")
Win.Name = "Root"
Win.AnchorPoint = Vector2.new(0, 0.5)
Win.Position = UDim2.new(0, 24, 0.5, 0)
Win.Size = SIZE
Win.BackgroundColor3 = C.bg
Win.BorderSizePixel = 0
Win.ClipsDescendants = true
Win.Parent = Gui
round(Win, 12)

local edge = Instance.new("UIStroke")
edge.Color = C.line
edge.Thickness = 1
edge.Parent = Win

local stripe = Instance.new("Frame")
stripe.Size = UDim2.new(0, 3, 1, 0)
stripe.BackgroundColor3 = C.mango
stripe.BorderSizePixel = 0
stripe.Parent = Win

local head = Instance.new("Frame")
head.BackgroundTransparency = 1
head.Size = UDim2.new(1, 0, 0, 58)
head.Parent = Win

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(20, 14)
title.Size = UDim2.new(1, -40, 0, 28)
title.Font = Enum.Font.GothamBlack
title.Text = "Mango"
title.TextSize = 22
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = C.mango
title.Parent = head

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Position = UDim2.fromOffset(20, 38)
sub.Size = UDim2.new(1, -40, 0, 14)
sub.Font = Enum.Font.Gotham
sub.Text = "Combat · Right Shift"
sub.TextSize = 11
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.TextColor3 = C.mute
sub.Parent = head

local rule = Instance.new("Frame")
rule.BackgroundColor3 = C.line
rule.BorderSizePixel = 0
rule.Position = UDim2.fromOffset(20, 58)
rule.Size = UDim2.new(1, -40, 0, 1)
rule.Parent = Win

local body = Instance.new("ScrollingFrame")
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.Position = UDim2.fromOffset(0, 68)
body.Size = UDim2.new(1, 0, 1, -68)
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = C.mango
body.CanvasSize = UDim2.fromOffset(0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.Parent = Win

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 10)
pad.PaddingBottom = UDim.new(0, 12)
pad.PaddingLeft = UDim.new(0, 18)
pad.PaddingRight = UDim.new(0, 18)
pad.Parent = body

local stack = Instance.new("UIListLayout")
stack.Padding = UDim.new(0, 8)
stack.SortOrder = Enum.SortOrder.LayoutOrder
stack.Parent = body

local function makeToggle(label, detail, order)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = C.panel
	frame.BorderSizePixel = 0
	frame.Size = UDim2.new(1, -6, 0, 58)
	frame.LayoutOrder = order
	frame.Parent = body
	round(frame, 8)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.fromOffset(12, 10)
	nameLbl.Size = UDim2.new(1, -70, 0, 18)
	nameLbl.Font = Enum.Font.GothamMedium
	nameLbl.Text = label
	nameLbl.TextSize = 13
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextColor3 = C.ink
	nameLbl.Parent = frame

	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.Position = UDim2.fromOffset(12, 30)
	hint.Size = UDim2.new(1, -70, 0, 16)
	hint.Font = Enum.Font.Gotham
	hint.Text = detail
	hint.TextSize = 11
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextColor3 = C.mute
	hint.Parent = frame

	local sw = Instance.new("TextButton")
	sw.AnchorPoint = Vector2.new(1, 0.5)
	sw.Position = UDim2.new(1, -10, 0.5, 0)
	sw.Size = UDim2.fromOffset(46, 26)
	sw.BackgroundColor3 = C.track
	sw.BorderSizePixel = 0
	sw.Text = ""
	sw.AutoButtonColor = false
	sw.Parent = frame
	round(sw, 13)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(20, 20)
	knob.Position = UDim2.fromOffset(3, 3)
	knob.BackgroundColor3 = C.ink
	knob.BorderSizePixel = 0
	knob.Parent = sw
	round(knob, 10)

	return sw, knob, hint, nameLbl
end

local espSw, espKnob = makeToggle("ESP Chams", "Through-wall player highlights", 1)
local namesSw, namesKnob = makeToggle("Name tags", "Name + distance above head", 2)
local aimSw, aimKnob, aimHint = makeToggle("Aimbot", "Hold bind · sticky head lock", 3)
local stickySw, stickyKnob = makeToggle("Sticky target", "Stay locked until release / death", 4)
local predSw, predKnob = makeToggle("Prediction", "Lead moving targets", 5)
local wallSw, wallKnob = makeToggle("Wall check", "Only aim if visible", 6)
local shootSw, shootKnob = makeToggle("Autoshoot", "Click when aimbot locks on", 7)
local nsSw, nsKnob = makeToggle("Nospread", "Zero local spread / recoil shake", 8)

local bindBtn = Instance.new("TextButton")
bindBtn.BackgroundColor3 = C.panel
bindBtn.BorderSizePixel = 0
bindBtn.Size = UDim2.new(1, -6, 0, 36)
bindBtn.Font = Enum.Font.GothamMedium
bindBtn.Text = "Aimbot bind: RMB  (click to change)"
bindBtn.TextSize = 12
bindBtn.TextColor3 = C.ink
bindBtn.AutoButtonColor = false
bindBtn.LayoutOrder = 9
bindBtn.Parent = body
round(bindBtn, 8)

local fovBtn = Instance.new("TextButton")
fovBtn.BackgroundColor3 = C.panel
fovBtn.BorderSizePixel = 0
fovBtn.Size = UDim2.new(1, -6, 0, 36)
fovBtn.Font = Enum.Font.GothamMedium
fovBtn.Text = "Aim FOV: 320  (click to cycle)"
fovBtn.TextSize = 12
fovBtn.TextColor3 = C.ink
fovBtn.AutoButtonColor = false
fovBtn.LayoutOrder = 10
fovBtn.Parent = body
round(fovBtn, 8)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -6, 0, 44)
status.Font = Enum.Font.Gotham
status.Text = "Aimbot + autoshoot when locked.\nHold bind; autoshoot clicks for you."
status.TextSize = 11
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.TextWrapped = true
status.TextColor3 = C.mute
status.LayoutOrder = 11
status.Parent = body

local function setSwitch(sw, knob, on)
	tw(sw, { BackgroundColor3 = on and C.mango or C.track })
	tw(knob, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) })
end

local function setStatus(text, ok)
	status.Text = text
	status.TextColor3 = ok and C.ok or C.mute
end

-- ── ESP / Chams ──────────────────────────────────────────────────────
local espOn = false
local namesOn = false
local tracked = {}

local function clearPlayer(plr)
	local data = tracked[plr]
	if not data then
		return
	end
	if data.highlight then
		data.highlight:Destroy()
	end
	if data.billboard then
		data.billboard:Destroy()
	end
	tracked[plr] = nil
end

local function clearAll()
	for plr in pairs(tracked) do
		clearPlayer(plr)
	end
end

local function makeHighlight(char)
	local old = char:FindFirstChild("MangoChams")
	if old then
		old:Destroy()
	end
	local h = Instance.new("Highlight")
	h.Name = "MangoChams"
	h.Adornee = char
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = C.enemyFill
	h.OutlineColor = C.enemyOutline
	h.FillTransparency = 0.45
	h.OutlineTransparency = 0
	h.Parent = char
	return h
end

local function makeNameTag(char, plr)
	local headPart = char:FindFirstChild("Head") or char:FindFirstChildWhichIsA("BasePart")
	if not headPart then
		return nil
	end
	local old = headPart:FindFirstChild("MangoNameTag")
	if old then
		old:Destroy()
	end

	local bb = Instance.new("BillboardGui")
	bb.Name = "MangoNameTag"
	bb.Adornee = headPart
	bb.Size = UDim2.fromOffset(160, 36)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 2000
	bb.Parent = headPart

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Label"
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextColor3 = C.ink
	lbl.TextStrokeTransparency = 0.4
	lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
	lbl.Text = plr.DisplayName ~= "" and plr.DisplayName or plr.Name
	lbl.Parent = bb

	return bb
end

local function applyToCharacter(plr, char)
	if plr == LocalPlayer then
		return
	end
	clearPlayer(plr)
	local data = {}
	tracked[plr] = data
	if espOn then
		data.highlight = makeHighlight(char)
	end
	if namesOn then
		data.billboard = makeNameTag(char, plr)
	end
end

local function refreshPlayer(plr)
	if plr == LocalPlayer then
		return
	end
	if not espOn and not namesOn then
		clearPlayer(plr)
		return
	end
	if plr.Character then
		applyToCharacter(plr, plr.Character)
	end
end

local function refreshAll()
	for _, plr in ipairs(Players:GetPlayers()) do
		refreshPlayer(plr)
	end
end

local function hookPlayer(plr)
	if plr == LocalPlayer then
		return
	end
	plr.CharacterAdded:Connect(function(char)
		task.wait(0.15)
		if espOn or namesOn then
			applyToCharacter(plr, char)
		end
	end)
	plr.CharacterRemoving:Connect(function()
		clearPlayer(plr)
	end)
	if plr.Character and (espOn or namesOn) then
		applyToCharacter(plr, plr.Character)
	end
end

for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayer(plr)
end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(clearPlayer)

-- ── Aimbot ───────────────────────────────────────────────────────────
local aimOn = false
local stickyOn = true
local predOn = true
local wallCheckOn = false
local autoshootOn = false
local holdingAim = false
local lockedPlayer = nil
local listeningBind = false
local fovRing = nil
local lastAutoshoot = 0
local shootHeld = false

local VIM = nil
pcall(function()
	VIM = game:GetService("VirtualInputManager")
end)

local mouse1clickFn, mouse1pressFn, mouse1releaseFn
pcall(function()
	mouse1clickFn = mouse1click
end)
pcall(function()
	mouse1pressFn = mouse1press
end)
pcall(function()
	mouse1releaseFn = mouse1release
end)

local aimBindKind = "Mouse"
local aimBindMouse = Enum.UserInputType.MouseButton2
local aimBindKey = Enum.KeyCode.E

local FOV_STEPS = { 160, 240, 320, 420, 600 }
local fovStepIndex = 3

local function prettyBind()
	if aimBindKind == "Key" then
		return aimBindKey.Name
	end
	if aimBindMouse == Enum.UserInputType.MouseButton1 then
		return "LMB"
	elseif aimBindMouse == Enum.UserInputType.MouseButton2 then
		return "RMB"
	elseif aimBindMouse == Enum.UserInputType.MouseButton3 then
		return "MMB"
	elseif aimBindMouse == Enum.UserInputType.MouseButton4 then
		return "Mouse4"
	elseif aimBindMouse == Enum.UserInputType.MouseButton5 then
		return "Mouse5"
	end
	return string.gsub(tostring(aimBindMouse), "Enum.UserInputType.", "")
end

local function refreshBindUI()
	local name = prettyBind()
	bindBtn.Text = "Aimbot bind: " .. name .. "  (click to change)"
	aimHint.Text = "Hold " .. name .. " · sticky head lock"
end

local function refreshFovUI()
	fovBtn.Text = "Aim FOV: " .. tostring(AIM_FOV) .. "  (click to cycle)"
	if fovRing then
		fovRing.Size = UDim2.fromOffset(AIM_FOV * 2, AIM_FOV * 2)
	end
end

local function matchesAimBind(input)
	if aimBindKind == "Key" then
		return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == aimBindKey
	end
	return input.UserInputType == aimBindMouse
end

local function isAimHeld()
	if aimBindKind == "Key" then
		return UserInputService:IsKeyDown(aimBindKey)
	end
	return UserInputService:IsMouseButtonPressed(aimBindMouse)
end

local function doAutoshootClick()
	local ok = false
	if mouse1clickFn then
		pcall(mouse1clickFn)
		ok = true
	elseif mouse1pressFn and mouse1releaseFn then
		pcall(mouse1pressFn)
		task.defer(function()
			pcall(mouse1releaseFn)
		end)
		ok = true
	end

	if not ok and VIM then
		local vp = Camera and Camera.ViewportSize or Vector2.new(0, 0)
		local x, y = vp.X / 2, vp.Y / 2
		pcall(function()
			VIM:SendMouseButtonEvent(x, y, 0, true, Gui, 1)
			VIM:SendMouseButtonEvent(x, y, 0, false, Gui, 1)
		end)
		ok = true
	end

	local char = LocalPlayer.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function()
			tool:Activate()
		end)
		ok = true
	end

	return ok
end

local function releaseAutoshootHold()
	if not shootHeld then
		return
	end
	shootHeld = false
	if mouse1releaseFn then
		pcall(mouse1releaseFn)
	elseif VIM and Camera then
		local vp = Camera.ViewportSize
		pcall(function()
			VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, Gui, 1)
		end)
	end
end

local function tryAutoshoot(hit)
	if not autoshootOn or not hit then
		releaseAutoshootHold()
		return
	end
	if hit.screenDist > AUTOSHOOT_FOV then
		releaseAutoshootHold()
		return
	end

	local now = os.clock()
	if now - lastAutoshoot < AUTOSHOOT_INTERVAL then
		return
	end
	lastAutoshoot = now

	if mouse1pressFn then
		if not shootHeld then
			pcall(mouse1pressFn)
			shootHeld = true
		end
		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			pcall(function()
				tool:Activate()
			end)
		end
		return
	end

	doAutoshootClick()
end

local function isAlive(plr)
	local char = plr.Character
	if not char then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and hum:GetState() ~= Enum.HumanoidStateType.Dead
end

local function sameTeam(plr)
	if LocalPlayer.Team and plr.Team and LocalPlayer.Team == plr.Team then
		return true
	end
	return false
end

local function getAimPart(char)
	return char:FindFirstChild("Head")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChildWhichIsA("BasePart")
end

local function aimPoint(part)
	-- slightly above center of head for better hitreg on R15
	if part.Name == "Head" then
		return part.Position + Vector3.new(0, part.Size.Y * 0.15, 0)
	end
	return part.Position
end

local function predictedPoint(part)
	local pos = aimPoint(part)
	if not predOn then
		return pos
	end
	local vel = Vector3.zero
	pcall(function()
		vel = part.AssemblyLinearVelocity
	end)
	if vel.Magnitude < 0.5 then
		local root = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
		if root then
			pcall(function()
				vel = root.AssemblyLinearVelocity
			end)
		end
	end
	return pos + vel * AIM_PRED
end

local function hasLineOfSight(fromPos, toPos, targetChar)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { LocalPlayer.Character }
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	local dir = toPos - fromPos
	local result = Workspace:Raycast(fromPos, dir, params)
	if not result then
		return true
	end
	return result.Instance:IsDescendantOf(targetChar)
end

local function scoreTarget(plr, center, fovLimit)
	if plr == LocalPlayer or not isAlive(plr) or sameTeam(plr) then
		return nil
	end
	local char = plr.Character
	local part = getAimPart(char)
	if not part then
		return nil
	end
	local world = predictedPoint(part)
	local screen, onScreen = Camera:WorldToViewportPoint(world)
	if screen.Z <= 0 then
		return nil
	end
	local dist3d = (Camera.CFrame.Position - world).Magnitude
	if dist3d > MAX_AIM_DIST then
		return nil
	end
	local screenDist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
	if screenDist > fovLimit then
		return nil
	end
	if wallCheckOn and not hasLineOfSight(Camera.CFrame.Position, world, char) then
		return nil
	end
	-- prefer closer to crosshair, slight bias to nearer enemies
	local score = screenDist + dist3d * 0.02
	return {
		plr = plr,
		part = part,
		world = world,
		score = score,
		screenDist = screenDist,
	}
end

local function getBestTarget(fovLimit)
	Camera = Workspace.CurrentCamera
	if not Camera then
		return nil
	end
	local viewport = Camera.ViewportSize
	local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
	local best = nil

	for _, plr in ipairs(Players:GetPlayers()) do
		local hit = scoreTarget(plr, center, fovLimit)
		if hit and (not best or hit.score < best.score) then
			best = hit
		end
	end
	return best
end

local function resolveAimTarget()
	-- sticky: keep same player while held
	if stickyOn and lockedPlayer then
		if isAlive(lockedPlayer) and not sameTeam(lockedPlayer) then
			local viewport = Camera.ViewportSize
			local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
			local stuck = scoreTarget(lockedPlayer, center, AIM_FOV + STICKY_FOV_BONUS)
			if stuck then
				return stuck
			end
		end
		lockedPlayer = nil
	end

	local best = getBestTarget(AIM_FOV)
	if best then
		lockedPlayer = best.plr
	end
	return best
end

bindBtn.MouseButton1Click:Connect(function()
	listeningBind = true
	holdingAim = false
	lockedPlayer = nil
	bindBtn.Text = "Press any key / mouse button…"
	bindBtn.TextColor3 = C.mango
	setStatus("Listening for aimbot bind…", true)
end)

fovBtn.MouseButton1Click:Connect(function()
	fovStepIndex = (fovStepIndex % #FOV_STEPS) + 1
	AIM_FOV = FOV_STEPS[fovStepIndex]
	refreshFovUI()
	setStatus("Aim FOV set to " .. tostring(AIM_FOV), true)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if listeningBind then
		if input.KeyCode == KEY then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
			aimBindKind = "Key"
			aimBindKey = input.KeyCode
			listeningBind = false
			bindBtn.TextColor3 = C.ink
			refreshBindUI()
			setStatus("Aimbot bind set to " .. prettyBind(), true)
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseButton2
			or input.UserInputType == Enum.UserInputType.MouseButton3
			or input.UserInputType == Enum.UserInputType.MouseButton4
			or input.UserInputType == Enum.UserInputType.MouseButton5
		then
			aimBindKind = "Mouse"
			aimBindMouse = input.UserInputType
			listeningBind = false
			bindBtn.TextColor3 = C.ink
			refreshBindUI()
			setStatus("Aimbot bind set to " .. prettyBind(), true)
			return
		end
		return
	end

	if processed then
		return
	end
	if matchesAimBind(input) then
		holdingAim = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if matchesAimBind(input) then
		holdingAim = false
		lockedPlayer = nil
	end
end)

refreshBindUI()

-- ── Nospread ─────────────────────────────────────────────────────────
local nospreadOn = false
local spreadConns = {}

local function zeroValue(obj)
	if not obj then
		return
	end
	if obj:IsA("NumberValue") or obj:IsA("IntValue") then
		pcall(function()
			obj.Value = 0
		end)
	end
end

local function zeroSpreadOn(inst)
	if not inst then
		return
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if SPREAD_NAMES[d.Name] then
			zeroValue(d)
		end
	end
	for name in pairs(SPREAD_NAMES) do
		pcall(function()
			if inst:GetAttribute(name) ~= nil then
				inst:SetAttribute(name, 0)
			end
		end)
		for _, child in ipairs(inst:GetChildren()) do
			if child.Name == name then
				zeroValue(child)
			end
		end
	end
end

local function scrubCharacterSpread(char)
	if not char then
		return
	end
	zeroSpreadOn(char)
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		zeroSpreadOn(tool)
	end
	for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
		if tool:IsA("Tool") then
			zeroSpreadOn(tool)
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset = Vector3.zero
	end
end

local function disconnectSpread()
	for _, c in ipairs(spreadConns) do
		c:Disconnect()
	end
	spreadConns = {}
end

local function hookNospread()
	disconnectSpread()
	local char = LocalPlayer.Character
	if char then
		scrubCharacterSpread(char)
		table.insert(
			spreadConns,
			char.DescendantAdded:Connect(function(d)
				if nospreadOn and SPREAD_NAMES[d.Name] then
					task.defer(function()
						zeroValue(d)
					end)
				end
			end)
		)
		table.insert(
			spreadConns,
			char.ChildAdded:Connect(function(child)
				if nospreadOn and child:IsA("Tool") then
					task.defer(function()
						zeroSpreadOn(child)
					end)
				end
			end)
		)
	end
	table.insert(
		spreadConns,
		LocalPlayer.Backpack.ChildAdded:Connect(function(child)
			if nospreadOn and child:IsA("Tool") then
				task.defer(function()
					zeroSpreadOn(child)
				end)
			end
		end)
	)
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.2)
	if nospreadOn then
		hookNospread()
	end
end)

-- FOV ring
fovRing = Instance.new("Frame")
fovRing.Name = "AimFov"
fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
fovRing.Position = UDim2.fromScale(0.5, 0.5)
fovRing.Size = UDim2.fromOffset(AIM_FOV * 2, AIM_FOV * 2)
fovRing.BackgroundTransparency = 1
fovRing.Visible = false
fovRing.Parent = Gui

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = C.mango
fovStroke.Thickness = 1
fovStroke.Transparency = 0.55
fovStroke.Parent = fovRing

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovRing

local lockDot = Instance.new("Frame")
lockDot.Name = "AimLock"
lockDot.AnchorPoint = Vector2.new(0.5, 0.5)
lockDot.Size = UDim2.fromOffset(8, 8)
lockDot.BackgroundColor3 = C.mango
lockDot.BorderSizePixel = 0
lockDot.Visible = false
lockDot.Parent = Gui
round(lockDot, 4)

refreshFovUI()

-- ── Main loops ───────────────────────────────────────────────────────
RunService.RenderStepped:Connect(function()
	Camera = Workspace.CurrentCamera

	if namesOn then
		local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if myRoot then
			for plr, data in pairs(tracked) do
				if data.billboard and data.billboard.Parent then
					local lbl = data.billboard:FindFirstChild("Label")
					local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					if lbl and theirRoot then
						local dist = math.floor((myRoot.Position - theirRoot.Position).Magnitude)
						local name = plr.DisplayName ~= "" and plr.DisplayName or plr.Name
						lbl.Text = name .. " [" .. tostring(dist) .. "m]"
					end
				end
			end
		end
	end

	if nospreadOn and LocalPlayer.Character then
		local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.CameraOffset = Vector3.zero
		end
		if Camera then
			pcall(function()
				if Camera:FindFirstChild("Recoil") then
					Camera.Recoil.Value = 0
				end
			end)
		end
		local tool = LocalPlayer.Character:FindFirstChildOfClass("Tool")
		if tool then
			zeroSpreadOn(tool)
		end
	end
end)

-- Aim last so game camera scripts don't override
RunService:BindToRenderStep("MangoAimbot", Enum.RenderPriority.Camera.Value + 3, function()
	Camera = Workspace.CurrentCamera
	if not (aimOn and Camera) then
		lockDot.Visible = false
		return
	end

	-- reliable hold (InputBegan can miss when UI eats it)
	holdingAim = isAimHeld()
	if not holdingAim then
		lockedPlayer = nil
		lockDot.Visible = false
		releaseAutoshootHold()
		return
	end

	local hit = resolveAimTarget()
	if not hit then
		lockDot.Visible = false
		releaseAutoshootHold()
		return
	end

	local origin = Camera.CFrame.Position
	local goal = CFrame.new(origin, hit.world)
	if AIM_SMOOTH >= 1 then
		Camera.CFrame = goal
	else
		Camera.CFrame = Camera.CFrame:Lerp(goal, AIM_SMOOTH)
	end
	Camera.Focus = CFrame.new(hit.world)

	local sp, onScreen = Camera:WorldToViewportPoint(hit.world)
	if onScreen then
		lockDot.Position = UDim2.fromOffset(sp.X, sp.Y)
		lockDot.Visible = true
	else
		lockDot.Visible = false
	end

	tryAutoshoot(hit)
end)
-- ── Toggles ──────────────────────────────────────────────────────────
espSw.MouseButton1Click:Connect(function()
	espOn = not espOn
	setSwitch(espSw, espKnob, espOn)
	if espOn then
		refreshAll()
		setStatus("Chams on", true)
	else
		for plr, data in pairs(tracked) do
			if data.highlight then
				data.highlight:Destroy()
				data.highlight = nil
			end
			if not namesOn then
				clearPlayer(plr)
			end
		end
		setStatus("Chams off", false)
	end
end)

namesSw.MouseButton1Click:Connect(function()
	namesOn = not namesOn
	setSwitch(namesSw, namesKnob, namesOn)
	if namesOn then
		refreshAll()
		setStatus("Name tags on", true)
	else
		for plr, data in pairs(tracked) do
			if data.billboard then
				data.billboard:Destroy()
				data.billboard = nil
			end
			if not espOn then
				clearPlayer(plr)
			end
		end
		setStatus("Name tags off", false)
	end
end)

aimSw.MouseButton1Click:Connect(function()
	aimOn = not aimOn
	setSwitch(aimSw, aimKnob, aimOn)
	if fovRing then
		fovRing.Visible = aimOn
	end
	if aimOn then
		setStatus("Aimbot on · hold " .. prettyBind(), true)
	else
		lockedPlayer = nil
		holdingAim = false
		lockDot.Visible = false
		releaseAutoshootHold()
		setStatus("Aimbot off", false)
	end
end)

stickySw.MouseButton1Click:Connect(function()
	stickyOn = not stickyOn
	setSwitch(stickySw, stickyKnob, stickyOn)
	if not stickyOn then
		lockedPlayer = nil
	end
	setStatus(stickyOn and "Sticky on" or "Sticky off", stickyOn)
end)

predSw.MouseButton1Click:Connect(function()
	predOn = not predOn
	setSwitch(predSw, predKnob, predOn)
	setStatus(predOn and "Prediction on" or "Prediction off", predOn)
end)

wallSw.MouseButton1Click:Connect(function()
	wallCheckOn = not wallCheckOn
	setSwitch(wallSw, wallKnob, wallCheckOn)
	setStatus(wallCheckOn and "Wall check on" or "Wall check off", wallCheckOn)
end)

shootSw.MouseButton1Click:Connect(function()
	autoshootOn = not autoshootOn
	setSwitch(shootSw, shootKnob, autoshootOn)
	if not autoshootOn then
		releaseAutoshootHold()
	end
	setStatus(autoshootOn and "Autoshoot on · fires on lock" or "Autoshoot off", autoshootOn)
end)

nsSw.MouseButton1Click:Connect(function()
	nospreadOn = not nospreadOn
	setSwitch(nsSw, nsKnob, nospreadOn)
	if nospreadOn then
		hookNospread()
		setStatus("Nospread on · scrubbing gun values", true)
	else
		disconnectSpread()
		setStatus("Nospread off", false)
	end
end)

-- defaults already on
setSwitch(stickySw, stickyKnob, true)
setSwitch(predSw, predKnob, true)

local open = true

local function setOpen(state)
	open = state
	if state then
		Win.Visible = true
		Win.Size = UDim2.fromOffset(SIZE.X.Offset * 0.96, SIZE.Y.Offset * 0.96)
		tw(Win, { Size = SIZE }, 0.2)
	else
		local a = tw(Win, {
			Size = UDim2.fromOffset(SIZE.X.Offset * 0.96, SIZE.Y.Offset * 0.96),
		}, 0.12)
		a.Completed:Wait()
		if not open then
			Win.Visible = false
		end
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == KEY then
		setOpen(not open)
	end
end)

local drag = false
local drag0 = Vector3.zero
local pos0 = Win.Position

head.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		drag = true
		drag0 = input.Position
		pos0 = Win.Position
		local ended
		ended = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				drag = false
				ended:Disconnect()
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not drag then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local d = input.Position - drag0
		Win.Position = UDim2.new(pos0.X.Scale, pos0.X.Offset + d.X, pos0.Y.Scale, pos0.Y.Offset + d.Y)
	end
end)

Gui.Destroying:Connect(function()
	pcall(function()
		RunService:UnbindFromRenderStep("MangoAimbot")
	end)
	releaseAutoshootHold()
	clearAll()
	disconnectSpread()
end)
