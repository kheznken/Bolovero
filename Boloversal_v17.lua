if not game:IsLoaded() then game.Loaded:Wait() end

local Rayfield             = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
local Players              = game:GetService("Players")
local RunService           = game:GetService("RunService")
local UserInputService     = game:GetService("UserInputService")
local TeleportService      = game:GetService("TeleportService")
local VirtualUser          = game:GetService("VirtualUser")
local Lighting             = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService         = game:GetService("TweenService")
local HttpService          = game:GetService("HttpService")

local player = Players.LocalPlayer
local mouse  = player:GetMouse()
local camera = workspace.CurrentCamera

-- ════════════════════════════════════════
-- STATE
-- ════════════════════════════════════════
local customSpeed        = 16
local cframeSpeed        = 16
local customJump         = 50
local bypassJump         = 80
local hitboxSize         = 15
local tpTool             = nil
local glideTool          = nil
local playerPositions    = {}
local xrayParts          = {}
local targetPlayerName   = ""
local fpsStoredMaterials = {}
local persistentTarget   = nil
local targetOrigPos      = nil
local spinAngle          = 0
local flingAngle         = 0
local roomFolder         = nil
local preCloudPos        = nil
local autoHideReturnPos  = nil
local savedPositions     = {}
local posNameInput       = ""
local cframeConn         = nil
local bypassJumping      = false
local bypassJumpConn     = nil

local origLight = {
	Brightness    = Lighting.Brightness,
	ClockTime     = Lighting.ClockTime,
	FogEnd        = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient       = Lighting.Ambient,
}

local toggles = {
	speed=false, cframeSpeed=false, jumpHigh=false, bypassJump=false,
	frozeAll=false, bringAll=false, bringNearby=false,
	hide=false, hitbox=false, noclip=false, xray=false, infjump=false,
	autoHide=false, freezeAura=false, antiAfk=false, tptool=false, glidetool=false,
	fullbright=false, spinbot=false, instantInteract=false, bringTarget=false,
	freezeTarget=false, antifling=false, antisit=false, antistun=false,
	untouchable=false, fpsBoost=false, spectate=false, instantRespawn=false,
	loopTP=false, fling=false, autoExecute=false,
	espEnabled=false, espNames=false, espDistance=false, espHealthbar=false, espTeamCheck=false,
	aimbot=false, fovCircle=false, wallCheck=false, teamCheck=false, deadCheck=false,
}

local espObjects     = {}
local AimbotSettings = { FOVSize=150, Smoothing=1, FOVColor=Color3.fromRGB(255,255,255), CurrentTarget=nil }

-- FOV animation state
local fovAnimTime    = 0
local fovColorMode   = "White"  -- tracks selected color name for animation
local rainbowHue     = 0

local FOV_COLORS = {
	["White"]   = Color3.fromRGB(255,255,255),
	["Red"]     = Color3.fromRGB(255,50,50),
	["Orange"]  = Color3.fromRGB(255,165,0),
	["Yellow"]  = Color3.fromRGB(255,230,0),
	["Lime"]    = Color3.fromRGB(80,255,80),
	["Cyan"]    = Color3.fromRGB(0,220,255),
	["Blue"]    = Color3.fromRGB(0,100,255),
	["Purple"]  = Color3.fromRGB(160,0,255),
	["Pink"]    = Color3.fromRGB(255,100,200),
	["Hot Pink"]= Color3.fromRGB(255,20,147),
}

-- ════════════════════════════════════════
-- HELPERS
-- ════════════════════════════════════════
local function getHRP(c) return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum(c) return c and c:FindFirstChild("Humanoid") end

local function GetPlayer(s)
	if not s or s=="" then return nil end; s=s:lower()
	for _,v in pairs(Players:GetPlayers()) do
		if v.Name:lower():sub(1,#s)==s or v.DisplayName:lower():sub(1,#s)==s then return v end
	end
end

local function getTeamColor(p)
	local ok,tc = pcall(function() if p.Team then return p.TeamColor.Color end end)
	return (ok and tc) or Color3.fromRGB(255,255,255)
end

local function onSameTeam(p)
	if not player.Team or not p.Team then return false end
	return player.Team == p.Team
end

-- ════════════════════════════════════════
-- CFRAME SPEED  (Gemini formula)
-- ════════════════════════════════════════
local function startCFrameSpeed()
	if cframeConn then cframeConn:Disconnect() end
	cframeConn = RunService.Heartbeat:Connect(function(dt)
		if not toggles.cframeSpeed then return end
		local char = player.Character; if not char then return end
		local hrp  = getHRP(char);    local hum = getHum(char)
		if not hrp or not hum then return end
		if hum.MoveDirection.Magnitude > 0 then
			hrp.CFrame = hrp.CFrame + (hum.MoveDirection * (cframeSpeed * dt))
		end
	end)
end

local function stopCFrameSpeed()
	if cframeConn then cframeConn:Disconnect(); cframeConn = nil end
end

-- ════════════════════════════════════════
-- BYPASS JUMP
-- ════════════════════════════════════════
local function doBypassJump()
	local char = player.Character; if not char then return end
	local hrp  = getHRP(char);    local hum = getHum(char)
	if not hrp or not hum then return end
	if bypassJumping then return end
	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = {char}
	rp.FilterType = Enum.RaycastFilterType.Exclude
	if not workspace:Raycast(hrp.Position, Vector3.new(0,-3.2,0), rp) then return end
	bypassJumping = true
	local att = Instance.new("Attachment", hrp)
	local lv  = Instance.new("LinearVelocity", hrp)
	lv.Attachment0            = att
	lv.MaxForce               = math.huge
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity         = Vector3.new(hrp.Velocity.X, bypassJump * 0.5, hrp.Velocity.Z)
	hum.PlatformStand = false
	task.delay(0.07, function()
		if lv  and lv.Parent  then lv:Destroy()  end
		if att and att.Parent then att:Destroy() end
		task.delay(0.35, function() bypassJumping = false end)
	end)
end

-- ════════════════════════════════════════
-- FLY GUI
-- ════════════════════════════════════════
local flyGuiOpen       = false
local LocalFlying      = false
local SPEED_COUNTER    = 1
local SPEED_MULTIPLIER = 70
local NoclipActive     = true
local MotionBlurActive = false
local SitModeActive    = false
local TrailActive      = false
local IsMinimized_fly  = false
local IsExpanded_fly   = false
local LvName           = "BoloverFlyLV"
local AoName           = "BoloverFlyAO"
local CURRENT_BLUR     = 0
local rTime            = 0

local controlModule = nil
pcall(function()
	local PM = require(player.PlayerScripts:WaitForChild("PlayerModule", 5))
	controlModule = PM:GetControls()
end)

local rainbowGradients = {}
local function addNeonOutline(obj, thickness)
	local stroke = Instance.new("UIStroke", obj)
	stroke.Thickness = thickness or 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local grad = Instance.new("UIGradient", stroke)
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.new(1,0,0)),
		ColorSequenceKeypoint.new(0.2, Color3.new(1,1,0)),
		ColorSequenceKeypoint.new(0.4, Color3.new(0,1,0)),
		ColorSequenceKeypoint.new(0.6, Color3.new(0,1,1)),
		ColorSequenceKeypoint.new(0.8, Color3.new(0,0,1)),
		ColorSequenceKeypoint.new(1,   Color3.new(1,0,0)),
	})
	table.insert(rainbowGradients, grad)
	return stroke
end

local FlyScreenGui = Instance.new("ScreenGui", player.PlayerGui)
FlyScreenGui.Name = "BoloverFlyGui"; FlyScreenGui.ResetOnSpawn = false
FlyScreenGui.IgnoreGuiInset = true; FlyScreenGui.DisplayOrder = 998
FlyScreenGui.Enabled = false

local function makeObj(class, props, parent)
	local o = Instance.new(class)
	for k,v in pairs(props) do o[k] = v end
	o.Parent = parent; return o
end

local MainFrame = makeObj("Frame", {
	Size=UDim2.new(0,160,0,70), Position=UDim2.new(0.1,0,0.5,0),
	BackgroundColor3=Color3.fromRGB(10,10,10), BackgroundTransparency=0.15,
	BorderSizePixel=0, Active=true, Draggable=true, ClipsDescendants=true
}, FlyScreenGui)
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0,9)
addNeonOutline(MainFrame, 2.5)

local miniBtn = makeObj("TextButton", {
	Text="-", TextColor3=Color3.fromRGB(80,80,255), TextSize=25,
	BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
	Position=UDim2.new(0,8,0,5), Size=UDim2.new(0,25,0,25), Font=Enum.Font.GothamBold
}, MainFrame)
Instance.new("UICorner", miniBtn); addNeonOutline(miniBtn)

local expandBtn = makeObj("TextButton", {
	Text=">", TextColor3=Color3.new(1,1,1), TextSize=18,
	BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
	Position=UDim2.new(0,40,0,5), Size=UDim2.new(0,25,0,25), Font=Enum.Font.GothamBold
}, MainFrame)
Instance.new("UICorner", expandBtn); addNeonOutline(expandBtn)

local flyTitle = makeObj("TextLabel", {
	Text="Fly v1.0", TextSize=15, BackgroundTransparency=1, TextColor3=Color3.new(1,1,1),
	Position=UDim2.new(0,75,0,5), Size=UDim2.new(0,80,0,25),
	Font=Enum.Font.GothamBold, TextXAlignment=Enum.TextXAlignment.Left
}, MainFrame)

local Content = makeObj("Frame", {
	Size=UDim2.new(0,160,0,35), Position=UDim2.new(0,0,0,35), BackgroundTransparency=1
}, MainFrame)

local redX = makeObj("TextButton", {
	Text="x", TextColor3=Color3.fromRGB(255,50,50), TextSize=20,
	BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
	Position=UDim2.new(0,8,0,5), Size=UDim2.new(0,25,0,25), Font=Enum.Font.GothamBold
}, Content)
Instance.new("UICorner", redX); addNeonOutline(redX)

local speedInput = makeObj("TextBox", {
	Text="1", TextColor3=Color3.fromRGB(255,220,100), TextSize=18,
	BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
	Position=UDim2.new(0,40,0,5), Size=UDim2.new(0,70,0,25),
	Font=Enum.Font.GothamBold, ClearTextOnFocus=false
}, Content)
Instance.new("UICorner", speedInput); addNeonOutline(speedInput)

local flyToggleBtn = makeObj("TextButton", {
	Text="fly", TextColor3=Color3.fromRGB(0,255,255), TextSize=12,
	BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
	Position=UDim2.new(0,115,0,5), Size=UDim2.new(0,40,0,25), Font=Enum.Font.GothamBold
}, Content)
Instance.new("UICorner", flyToggleBtn); addNeonOutline(flyToggleBtn)

local ExtraPanel = makeObj("Frame", {
	Size=UDim2.new(0,160,0,130), Position=UDim2.new(0,0,0,70),
	BackgroundTransparency=1, Visible=false
}, MainFrame)

local function createExtraToggle(text, pos, onCb)
	local btn = makeObj("TextButton", {
		Text=text, TextColor3=Color3.new(1,1,1), TextSize=10,
		BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.8,
		Position=pos, Size=UDim2.new(0,144,0,25), Font=Enum.Font.GothamBold
	}, ExtraPanel)
	Instance.new("UICorner", btn); addNeonOutline(btn)
	btn.MouseButton1Click:Connect(function() onCb(btn) end)
	return btn
end

local noclipBtn = createExtraToggle("Noclip: ON", UDim2.new(0,8,0,5), function(b)
	NoclipActive = not NoclipActive
	b.Text = NoclipActive and "Noclip: ON" or "Noclip: OFF"
	b.BackgroundColor3 = NoclipActive and Color3.fromRGB(0,180,0) or Color3.new(0,0,0)
end)
noclipBtn.BackgroundColor3 = Color3.fromRGB(0,180,0)

createExtraToggle("Motion Blur: OFF", UDim2.new(0,8,0,35), function(b)
	MotionBlurActive = not MotionBlurActive
	b.Text = MotionBlurActive and "Motion Blur: ON" or "Motion Blur: OFF"
	b.BackgroundColor3 = MotionBlurActive and Color3.fromRGB(0,180,0) or Color3.new(0,0,0)
end)

createExtraToggle("Sit Fly: OFF", UDim2.new(0,8,0,65), function(b)
	SitModeActive = not SitModeActive
	b.Text = SitModeActive and "Sit Fly: ON" or "Sit Fly: OFF"
	b.BackgroundColor3 = SitModeActive and Color3.fromRGB(0,180,0) or Color3.new(0,0,0)
end)

createExtraToggle("Rainbow Trail: OFF", UDim2.new(0,8,0,95), function(b)
	TrailActive = not TrailActive
	b.Text = TrailActive and "Rainbow Trail: ON" or "Rainbow Trail: OFF"
	b.BackgroundColor3 = TrailActive and Color3.fromRGB(0,180,0) or Color3.new(0,0,0)
end)

local function getTrail(root)
	local t = root:FindFirstChild("FlyTrail")
	if not t then
		local a0 = Instance.new("Attachment", root); a0.Position = Vector3.new(0, 0.5, 0)
		local a1 = Instance.new("Attachment", root); a1.Position = Vector3.new(0,-0.5, 0)
		t = Instance.new("Trail", root); t.Name = "FlyTrail"
		t.Attachment0 = a0; t.Attachment1 = a1; t.Lifetime = 0.5
		t.WidthScale = NumberSequence.new(1, 0)
	end
	return t
end

local function startFly()
	local char = player.Character; if not char then return end
	local root = getHRP(char);     local hum = getHum(char)
	if not root or not hum then return end
	local rootAttach = root:WaitForChild("RootAttachment", 3); if not rootAttach then return end
	local old1 = root:FindFirstChild(LvName); if old1 then old1:Destroy() end
	local old2 = root:FindFirstChild(AoName); if old2 then old2:Destroy() end
	local LV = Instance.new("LinearVelocity", root)
	LV.Name = LvName; LV.MaxForce = math.huge
	LV.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	LV.Attachment0 = rootAttach
	local AO = Instance.new("AlignOrientation", root)
	AO.Name = AoName; AO.MaxTorque = math.huge
	AO.Mode = Enum.OrientationAlignmentMode.OneAttachment
	AO.Attachment0 = rootAttach; AO.Responsiveness = 200
	hum.PlatformStand = true
	LocalFlying = true; flyToggleBtn.Text = "unfly"
end

local function stopFly()
	LocalFlying = false; flyToggleBtn.Text = "fly"
	local char = player.Character; if not char then return end
	local root = getHRP(char);     local hum = getHum(char)
	if root then
		local lv = root:FindFirstChild(LvName); if lv then lv:Destroy() end
		local ao = root:FindFirstChild(AoName); if ao then ao:Destroy() end
		local tr = root:FindFirstChild("FlyTrail"); if tr then tr.Enabled = false end
	end
	local blur = Lighting:FindFirstChild("FlyBlur"); if blur then blur.Size=0; blur.Enabled=false end
	if hum then hum.PlatformStand = false end
end

flyToggleBtn.MouseButton1Click:Connect(function()
	if LocalFlying then stopFly() else startFly() end
end)

miniBtn.MouseButton1Click:Connect(function()
	IsMinimized_fly = not IsMinimized_fly
	miniBtn.Text = IsMinimized_fly and "+" or "-"
	Content.Visible = not IsMinimized_fly
	ExtraPanel.Visible = not IsMinimized_fly and IsExpanded_fly
	local sz = IsMinimized_fly and UDim2.new(0,160,0,35)
		or (IsExpanded_fly and UDim2.new(0,160,0,205) or UDim2.new(0,160,0,70))
	TweenService:Create(MainFrame, TweenInfo.new(0.3), {Size=sz}):Play()
end)

expandBtn.MouseButton1Click:Connect(function()
	if IsMinimized_fly then return end
	IsExpanded_fly = not IsExpanded_fly
	expandBtn.Text = IsExpanded_fly and "<" or ">"
	ExtraPanel.Visible = IsExpanded_fly
	TweenService:Create(MainFrame, TweenInfo.new(0.3), {
		Size = IsExpanded_fly and UDim2.new(0,160,0,205) or UDim2.new(0,160,0,70)
	}):Play()
end)

redX.MouseButton1Click:Connect(function()
	stopFly(); FlyScreenGui.Enabled = false; flyGuiOpen = false
end)

speedInput.FocusLost:Connect(function()
	SPEED_COUNTER = tonumber(speedInput.Text) or 1
end)

RunService.Heartbeat:Connect(function(dt)
	rTime = rTime + dt
	local rainbowOffset = (rTime * 1.5) % 1
	local breathe = (math.sin(rTime * 4) + 1) / 2
	for _,g in pairs(rainbowGradients) do g.Offset = Vector2.new(rainbowOffset, 0) end
	flyTitle.TextColor3     = Color3.fromHSV(rTime * 0.4 % 1, 0.7, 1)
	redX.TextColor3         = Color3.fromRGB(150,0,0):Lerp(Color3.fromRGB(255,50,50), breathe)
	miniBtn.TextColor3      = Color3.fromRGB(20,20,100):Lerp(Color3.fromRGB(80,80,255), breathe)
	speedInput.TextColor3   = Color3.fromRGB(150,120,0):Lerp(Color3.fromRGB(255,220,100), breathe)
	flyToggleBtn.TextColor3 = Color3.fromRGB(0,80,150):Lerp(Color3.fromRGB(0,255,255), breathe)

	if not LocalFlying then
		local r = getHRP(player.Character)
		local tr = r and r:FindFirstChild("FlyTrail"); if tr then tr.Enabled = false end
		local blur = Lighting:FindFirstChild("FlyBlur"); if blur then blur.Size = 0 end
		return
	end
	local char = player.Character; if not char then return end
	local root = getHRP(char); local hum = getHum(char)
	if not root or not hum then return end
	if NoclipActive then
		for _,p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
	end
	if SitModeActive and not hum.Sit then hum.Sit = true end
	local tr = getTrail(root); tr.Enabled = TrailActive
	if TrailActive then tr.Color = ColorSequence.new(Color3.fromHSV(rTime % 1, 1, 1)) end
	local LV = root:FindFirstChild(LvName); local AO = root:FindFirstChild(AoName)
	if LV and AO then
		local moveVec = Vector3.new(0,0,0)
		if controlModule then pcall(function() moveVec = camera.CFrame:VectorToWorldSpace(controlModule:GetMoveVector()) end) end
		local vel = moveVec * (SPEED_COUNTER * SPEED_MULTIPLIER)
		LV.VectorVelocity = vel; AO.CFrame = camera.CFrame
		local blur = Lighting:FindFirstChild("FlyBlur") or Instance.new("BlurEffect", Lighting)
		blur.Name = "FlyBlur"; blur.Enabled = MotionBlurActive
		local tBlur = MotionBlurActive and math.clamp(vel.Magnitude / 15, 0, 20) or 0
		CURRENT_BLUR = CURRENT_BLUR + (tBlur - CURRENT_BLUR) * 0.05; blur.Size = CURRENT_BLUR
	else
		startFly()
	end
end)

-- ════════════════════════════════════════
-- GLIDE TOOL
-- ════════════════════════════════════════
local function createGlideTool()
	local tool = Instance.new("Tool"); tool.Name = "Glide Tool"; tool.RequiresHandle = true
	local handle = Instance.new("Part", tool); handle.Name = "Handle"
	handle.Size = Vector3.new(2,2,1); handle.CanCollide = false
	local mesh = Instance.new("SpecialMesh", handle)
	mesh.MeshId = "rbxassetid://68203112"; mesh.TextureId = "rbxassetid://68203091"
	mesh.Scale = Vector3.new(1.5,1.5,1.5)
	local a0 = Instance.new("Attachment",handle); a0.Position = Vector3.new(0,0.5,0)
	local a1 = Instance.new("Attachment",handle); a1.Position = Vector3.new(0,-0.5,0)
	local tr = Instance.new("Trail",handle); tr.Attachment0=a0; tr.Attachment1=a1
	tr.Color = ColorSequence.new(Color3.new(0,1,1)); tr.Enabled = false
	local gliding = false
	tool.Activated:Connect(function()
		if gliding then return end
		local hrp = getHRP(player.Character); if not hrp then return end
		gliding = true; tr.Enabled = true
		local target = mouse.Hit.Position
		local nc = RunService.Stepped:Connect(function()
			if player.Character then
				for _,v in pairs(player.Character:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide=false end end
			end
		end)
		local bv = Instance.new("BodyVelocity",hrp); bv.MaxForce = Vector3.new(1e6,1e6,1e6)
		bv.Velocity = (target-hrp.Position).Unit * 120
		local bg = Instance.new("BodyGyro",hrp); bg.MaxTorque = Vector3.new(1e6,1e6,1e6)
		bg.CFrame = CFrame.new(hrp.Position, target)
		task.wait((target-hrp.Position).Magnitude/120)
		nc:Disconnect(); bv:Destroy(); bg:Destroy(); tr.Enabled=false; gliding=false
		if player.Character then
			for _,v in pairs(player.Character:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide=true end end
		end
	end)
	return tool
end

-- ════════════════════════════════════════
-- RAYFIELD WINDOW
-- ════════════════════════════════════════
local Window = Rayfield:CreateWindow({
	Name               = "Boloversal Hub",
	LoadingTitle       = "Boloversal Hub",
	LoadingSubtitle    = "by @khezn21",
	Theme              = "Serenity",
	ConfigurationSaving= {Enabled=false},
	Discord            = {Enabled=false},
	KeySystem          = false,
})

local TabMain     = Window:CreateTab("Main",      "flame")
local TabCombat   = Window:CreateTab("Combat",    "swords")
local TabTarget   = Window:CreateTab("Target",    "crosshair")
local TabAimbot   = Window:CreateTab("Aimbot",    "target")
local TabESP      = Window:CreateTab("ESP",       "scan-face")
local TabVisuals  = Window:CreateTab("Visuals",   "sun-moon")
local TabPos      = Window:CreateTab("Positions", "map-pin")
local TabItems    = Window:CreateTab("Items",     "backpack")
local TabUtil     = Window:CreateTab("Utility",   "hammer")
local TabSettings = Window:CreateTab("Settings",  "settings-2")

-- ════════════════════════════════════════
-- MAIN TAB
-- ════════════════════════════════════════
TabMain:CreateSection("Movement")
TabMain:CreateSlider({Name="Walkspeed",Range={16,500},Increment=1,Suffix=" ws",CurrentValue=16,Callback=function(V) customSpeed=V end})
TabMain:CreateToggle({Name="Enable Walkspeed",CurrentValue=false,Callback=function(V) toggles.speed=V end})

TabMain:CreateSlider({Name="CFrame Speed",Range={16,500},Increment=1,Suffix=" ws",CurrentValue=16,Callback=function(V) cframeSpeed=V end})
TabMain:CreateToggle({Name="Enable CFrame Speed",CurrentValue=false,Callback=function(V)
	toggles.cframeSpeed=V
	if V then startCFrameSpeed() else stopCFrameSpeed() end
end})

TabMain:CreateSlider({Name="Jump Power",Range={50,500},Increment=1,Suffix=" jp",CurrentValue=50,Callback=function(V) customJump=V end})
TabMain:CreateToggle({Name="Enable Jump Power",CurrentValue=false,Callback=function(V)
	toggles.jumpHigh=V
	if not V then local h=getHum(player.Character) if h then h.JumpPower=50 end end
end})

TabMain:CreateSlider({Name="Bypass Jump Height",Range={50,1000},Increment=10,Suffix=" bj",CurrentValue=80,Callback=function(V) bypassJump=V end})
TabMain:CreateToggle({Name="Enable Bypass Jump",CurrentValue=false,Callback=function(V)
	toggles.bypassJump=V
	if bypassJumpConn then bypassJumpConn:Disconnect(); bypassJumpConn=nil end
	if V then bypassJumpConn = UserInputService.JumpRequest:Connect(doBypassJump) end
end})

TabMain:CreateToggle({Name="Infinite Jump",CurrentValue=false,Callback=function(V) toggles.infjump=V end})
TabMain:CreateToggle({Name="Noclip",CurrentValue=false,Callback=function(V) toggles.noclip=V end})
TabMain:CreateToggle({Name="Spinbot",CurrentValue=false,Callback=function(V) toggles.spinbot=V end})

TabMain:CreateSection("Player")
TabMain:CreateToggle({Name="God Mode",CurrentValue=false,Callback=function(V) toggles.untouchable=V end})
TabMain:CreateToggle({Name="FPS Booster",CurrentValue=false,Callback=function(V)
	toggles.fpsBoost=V
	if V then
		for _,v in pairs(workspace:GetDescendants()) do
			if v:IsA("BasePart") then fpsStoredMaterials[v]=v.Material; v.Material=Enum.Material.SmoothPlastic end
		end
	else
		for p,m in pairs(fpsStoredMaterials) do if p and p.Parent then p.Material=m end end
		fpsStoredMaterials={}
	end
end})
TabMain:CreateToggle({Name="Instant Respawn",CurrentValue=false,Callback=function(V) toggles.instantRespawn=V end})

TabMain:CreateSection("Chaos")
TabMain:CreateToggle({Name="Fling",CurrentValue=false,Callback=function(V)
	toggles.fling=V
	if not V then
		local hrp=getHRP(player.Character)
		if hrp then local fg=hrp:FindFirstChild("FlingBG") if fg then fg:Destroy() end end
	end
end})

TabMain:CreateSection("Fly")
TabMain:CreateButton({Name="Open Fly GUI",Callback=function()
	flyGuiOpen = not flyGuiOpen
	FlyScreenGui.Enabled = flyGuiOpen
end})

-- ════════════════════════════════════════
-- COMBAT TAB
-- ════════════════════════════════════════
TabCombat:CreateSection("Hitbox")
TabCombat:CreateToggle({Name="Hitbox Expander",CurrentValue=false,Callback=function(V) toggles.hitbox=V end})
TabCombat:CreateSlider({Name="Hitbox Size",Range={2,100},Increment=1,CurrentValue=15,Callback=function(V) hitboxSize=V end})
TabCombat:CreateSection("Players")
TabCombat:CreateToggle({Name="Freeze All",CurrentValue=false,Callback=function(V) toggles.frozeAll=V end})
TabCombat:CreateToggle({Name="Freeze Aura (35 studs)",CurrentValue=false,Callback=function(V) toggles.freezeAura=V end})
TabCombat:CreateToggle({Name="Bring All",CurrentValue=false,Callback=function(V) toggles.bringAll=V end})
TabCombat:CreateToggle({Name="Bring Nearby (70 studs)",CurrentValue=false,Callback=function(V) toggles.bringNearby=V end})

-- ════════════════════════════════════════
-- TARGET TAB
-- ════════════════════════════════════════
TabTarget:CreateSection("Target")
TabTarget:CreateInput({Name="Player Name",PlaceholderText="Enter username...",RemoveTextAfterFocusLost=false,Callback=function(T) targetPlayerName=T end})
TabTarget:CreateToggle({Name="Spectate",CurrentValue=false,Callback=function(V)
	toggles.spectate=V
	if V then task.spawn(function()
		while toggles.spectate do
			local t=GetPlayer(targetPlayerName)
			if t and t.Character and getHum(t.Character) then workspace.CurrentCamera.CameraSubject=t.Character.Humanoid
			elseif player.Character then workspace.CurrentCamera.CameraSubject=player.Character:FindFirstChild("Humanoid") end
			task.wait(0.1)
		end
	end) elseif player.Character then workspace.CurrentCamera.CameraSubject=player.Character:FindFirstChild("Humanoid") end
end})
TabTarget:CreateToggle({Name="Bring Target",CurrentValue=false,Callback=function(V)
	toggles.bringTarget=V
	if V then
		local t=GetPlayer(targetPlayerName)
		if t and t.Character and getHRP(t.Character) then persistentTarget=t; targetOrigPos=getHRP(t.Character).CFrame end
	else
		if persistentTarget and persistentTarget.Character and getHRP(persistentTarget.Character) and targetOrigPos then
			getHRP(persistentTarget.Character).CFrame=targetOrigPos
		end
		persistentTarget=nil; targetOrigPos=nil
	end
end})
TabTarget:CreateToggle({Name="Freeze Target",CurrentValue=false,Callback=function(V)
	toggles.freezeTarget=V
	local t=GetPlayer(targetPlayerName)
	if t and t.Character and getHRP(t.Character) then getHRP(t.Character).Anchored=V end
end})
TabTarget:CreateToggle({Name="Loop Teleport to Target",CurrentValue=false,Callback=function(V)
	toggles.loopTP=V
	if V then task.spawn(function()
		while toggles.loopTP do
			local t=GetPlayer(targetPlayerName); local hrp=getHRP(player.Character)
			if t and t.Character and getHRP(t.Character) and hrp then hrp.CFrame=getHRP(t.Character).CFrame*CFrame.new(0,0,3) end
			task.wait(0.1)
		end
	end) end
end})
TabTarget:CreateButton({Name="Fling Target",Callback=function()
	local t=GetPlayer(targetPlayerName); if not t or not t.Character then return end
	local myHRP=getHRP(player.Character); if not myHRP then return end
	local origCF=myHRP.CFrame
	task.spawn(function()
		local myHum=getHum(player.Character)
		if myHum then myHum.PlatformStand=true end
		local ang=0
		local bg=Instance.new("BodyGyro",myHRP)
		bg.MaxTorque=Vector3.new(0,1e9,0); bg.P=1e9; bg.D=0
		local spinConn=RunService.Heartbeat:Connect(function()
			ang=(ang+30)%360
			bg.CFrame=CFrame.new(myHRP.Position)*CFrame.Angles(0,math.rad(ang),0)
			myHRP.RotVelocity=Vector3.new(0,500,0)
		end)
		task.wait(0.5)
		spinConn:Disconnect(); bg:Destroy()
		local tHRP=getHRP(t.Character)
		if tHRP then
			myHRP.CFrame=tHRP.CFrame*CFrame.new(0,0,-1)
			local bv=Instance.new("BodyVelocity",tHRP)
			bv.MaxForce=Vector3.new(1e9,1e9,1e9)
			bv.Velocity=Vector3.new(math.random(-200,200),1200,math.random(-200,200))
			game:GetService("Debris"):AddItem(bv,0.1)
		end
		task.wait(0.2)
		myHRP.CFrame=origCF
		if myHum then myHum.PlatformStand=false end
		Rayfield:Notify({Title="Fling Target",Content="Done!",Duration=2})
	end)
end})

-- ════════════════════════════════════════
-- AIMBOT TAB
-- ════════════════════════════════════════
TabAimbot:CreateSection("Aimbot")
TabAimbot:CreateToggle({Name="Enable Aimbot",CurrentValue=false,Callback=function(V)
	toggles.aimbot=V; if not V then AimbotSettings.CurrentTarget=nil end
end})
TabAimbot:CreateSection("FOV Circle")
TabAimbot:CreateToggle({Name="Enable FOV Circle",CurrentValue=false,Callback=function(V) toggles.fovCircle=V end})
TabAimbot:CreateInput({Name="FOV Size",PlaceholderText="Default: 150  (10-800)",RemoveTextAfterFocusLost=false,Callback=function(V)
	local n=tonumber(V); if n then AimbotSettings.FOVSize=math.clamp(n,10,800) end
end})
TabAimbot:CreateSection("FOV Color & Animation")
TabAimbot:CreateDropdown({
	Name="FOV Circle Color",
	Options={"White","Red","Orange","Yellow","Lime","Cyan","Blue","Purple","Pink","Hot Pink","Rainbow"},
	CurrentOption={"White"}, MultipleOptions=false,
	Callback=function(sel)
		local opt = type(sel)=="table" and sel[1] or sel
		fovColorMode = opt
		if opt ~= "Rainbow" then
			local c = FOV_COLORS[opt]; if c then AimbotSettings.FOVColor=c end
		end
	end
})
TabAimbot:CreateSection("Checks")
TabAimbot:CreateToggle({Name="Wall Check",CurrentValue=false,Callback=function(V) toggles.wallCheck=V end})
TabAimbot:CreateToggle({Name="Team Check",CurrentValue=false,Callback=function(V) toggles.teamCheck=V; AimbotSettings.CurrentTarget=nil end})
TabAimbot:CreateToggle({Name="Dead Check",CurrentValue=false,Callback=function(V) toggles.deadCheck=V end})
TabAimbot:CreateSection("Smoothing")
TabAimbot:CreateSlider({Name="Aim Smoothing",Range={1,100},Increment=1,Suffix="%",CurrentValue=100,Callback=function(V) AimbotSettings.Smoothing=V/100 end})

-- ════════════════════════════════════════
-- ESP TAB  (all in one section, no random splits)
-- ════════════════════════════════════════
TabESP:CreateSection("ESP Features")
TabESP:CreateToggle({Name="ESP On/Off",CurrentValue=false,Callback=function(V)
	toggles.espEnabled=V
	if V then for _,p in pairs(Players:GetPlayers()) do if p~=player then task.spawn(buildESP,p) end end
	else for p,_ in pairs(espObjects) do removeESP(p) end end
end})
TabESP:CreateToggle({Name="Name ESP",CurrentValue=false,Callback=function(V) toggles.espNames=V end})
TabESP:CreateToggle({Name="Distance ESP",CurrentValue=false,Callback=function(V) toggles.espDistance=V end})
TabESP:CreateToggle({Name="Healthbar ESP",CurrentValue=false,Callback=function(V) toggles.espHealthbar=V end})
TabESP:CreateToggle({Name="Team Check",CurrentValue=false,Callback=function(V)
	toggles.espTeamCheck=V
	if V then for p,_ in pairs(espObjects) do if onSameTeam(p) then removeESP(p) end end end
end})

-- ════════════════════════════════════════
-- VISUALS TAB
-- ════════════════════════════════════════
TabVisuals:CreateSection("World")
TabVisuals:CreateToggle({Name="Xray Vision",CurrentValue=false,Callback=function(V)
	toggles.xray=V
	for _,v in pairs(workspace:GetDescendants()) do
		if v:IsA("BasePart") and not v:IsDescendantOf(player.Character) then
			if V then if not xrayParts[v] then xrayParts[v]=v.Transparency end; v.Transparency=0.6
			else if xrayParts[v]~=nil then v.Transparency=xrayParts[v]; xrayParts[v]=nil end end
		end
	end
end})
TabVisuals:CreateToggle({Name="Fullbright",CurrentValue=false,Callback=function(V)
	if V then Lighting.Brightness=2;Lighting.ClockTime=12;Lighting.GlobalShadows=false;Lighting.Ambient=Color3.new(1,1,1)
	else Lighting.Brightness=origLight.Brightness;Lighting.ClockTime=origLight.ClockTime;Lighting.GlobalShadows=origLight.GlobalShadows;Lighting.Ambient=origLight.Ambient end
end})
TabVisuals:CreateToggle({Name="Night Mode",CurrentValue=false,Callback=function(V)
	if V then Lighting.ClockTime=0;Lighting.Brightness=0.2
	else Lighting.ClockTime=origLight.ClockTime;Lighting.Brightness=origLight.Brightness end
end})
TabVisuals:CreateToggle({Name="No Fog",CurrentValue=false,Callback=function(V) Lighting.FogEnd=V and 1e6 or origLight.FogEnd end})

-- ════════════════════════════════════════
-- POSITIONS TAB
-- ════════════════════════════════════════
TabPos:CreateSection("Save Position")
TabPos:CreateInput({Name="Position Name",PlaceholderText="Enter name...",RemoveTextAfterFocusLost=false,Callback=function(V) posNameInput=V end})
TabPos:CreateButton({Name="Save Current Position",Callback=function()
	local hrp=getHRP(player.Character)
	if not hrp then Rayfield:Notify({Title="Error",Content="No character!",Duration=3}); return end
	local name=posNameInput~="" and posNameInput or ("Position "..tostring(#savedPositions+1))
	local cf=hrp.CFrame; table.insert(savedPositions,{name=name,cf=cf})
	TabPos:CreateButton({Name="Teleport: "..name,Callback=function()
		local h2=getHRP(player.Character)
		if h2 then h2.CFrame=cf; Rayfield:Notify({Title="Teleported",Content=name,Duration=2}) end
	end})
	Rayfield:Notify({Title="Saved",Content=name.." saved.",Duration=3}); posNameInput=""
end})
TabPos:CreateSection("Saved Positions")

-- ════════════════════════════════════════
-- ITEMS TAB
-- ════════════════════════════════════════
TabItems:CreateSection("Tools")
TabItems:CreateToggle({Name="TP Tool",CurrentValue=false,Callback=function(V)
	toggles.tptool=V
	if V then
		tpTool=Instance.new("Tool"); tpTool.Name="Click TP"; tpTool.RequiresHandle=false; tpTool.Parent=player.Backpack
		tpTool.Activated:Connect(function() local hrp=getHRP(player.Character) if hrp then hrp.CFrame=mouse.Hit*CFrame.new(0,3,0) end end)
	else if tpTool then tpTool:Destroy(); tpTool=nil end end
end})
TabItems:CreateToggle({Name="Glide Tool",CurrentValue=false,Callback=function(V)
	toggles.glidetool=V
	if V then glideTool=createGlideTool(); glideTool.Parent=player.Backpack
	else if glideTool then glideTool:Destroy(); glideTool=nil end end
end})

-- ════════════════════════════════════════
-- UTILITY TAB
-- ════════════════════════════════════════
TabUtil:CreateSection("Hiding")
TabUtil:CreateToggle({Name="Hide Room",CurrentValue=false,Callback=function(V)
	toggles.hide=V; local hrp=getHRP(player.Character); if not hrp then return end
	if V then
		preCloudPos=hrp.CFrame
		if roomFolder then roomFolder:Destroy(); roomFolder=nil end
		roomFolder=Instance.new("Folder",workspace); roomFolder.Name="BoloverRoom"
		local cf=CFrame.new(math.random(-9e4,9e4),4e4,math.random(-9e4,9e4))
		local p=Instance.new("Part",roomFolder); p.Size=Vector3.new(80,1,80); p.CFrame=cf
		p.Anchored=true; p.Color=Color3.new(1,1,1); p.Material=Enum.Material.SmoothPlastic
		hrp.CFrame=cf*CFrame.new(0,5,0)
	else
		if roomFolder then roomFolder:Destroy(); roomFolder=nil end
		if preCloudPos then hrp.CFrame=preCloudPos end
	end
end})
TabUtil:CreateToggle({Name="Auto Hide (< 30% HP)",CurrentValue=false,Callback=function(V) toggles.autoHide=V end})
TabUtil:CreateSection("Misc")
TabUtil:CreateToggle({Name="Instant Interact",CurrentValue=false,Callback=function(V) toggles.instantInteract=V end})

-- ════════════════════════════════════════
-- SETTINGS TAB
-- ════════════════════════════════════════
TabSettings:CreateSection("Anti")
TabSettings:CreateToggle({Name="Anti AFK",  CurrentValue=false,Callback=function(V) toggles.antiAfk=V end})
TabSettings:CreateToggle({Name="Anti Fling",CurrentValue=false,Callback=function(V) toggles.antifling=V end})
TabSettings:CreateToggle({Name="Anti Sit",  CurrentValue=false,Callback=function(V) toggles.antisit=V end})
TabSettings:CreateToggle({Name="Anti Stun", CurrentValue=false,Callback=function(V) toggles.antistun=V end})
TabSettings:CreateSection("Servers")
TabSettings:CreateButton({Name="Smallest Server",Callback=function()
	local ok,res=pcall(function() return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100")) end)
	if not ok then return end
	for _,v in pairs(res.data) do if v.playing<v.maxPlayers and v.id~=game.JobId then TeleportService:TeleportToPlaceInstance(game.PlaceId,v.id); break end end
end})
TabSettings:CreateButton({Name="Biggest Server",Callback=function()
	local ok,res=pcall(function() return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Desc&limit=100")) end)
	if not ok then return end
	for _,v in pairs(res.data) do if v.playing<v.maxPlayers and v.id~=game.JobId then TeleportService:TeleportToPlaceInstance(game.PlaceId,v.id); break end end
end})
TabSettings:CreateButton({Name="Rejoin",Callback=function() TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId) end})
TabSettings:CreateSection("Auto Execute")
TabSettings:CreateToggle({Name="Auto Execute on Join",CurrentValue=false,Callback=function(V)
	toggles.autoExecute=V
	if V then
		pcall(function()
			local ae=Instance.new("StringValue"); ae.Name="BoloverAutoExec"; ae.Value="true"
			ae.Parent=game:GetService("ReplicatedStorage")
		end)
		Rayfield:Notify({Title="Auto Execute",Content="Host your script via loadstring for cross-join.",Duration=5})
	else
		pcall(function()
			local ae=game:GetService("ReplicatedStorage"):FindFirstChild("BoloverAutoExec")
			if ae then ae:Destroy() end
		end)
	end
end})

-- ════════════════════════════════════════
-- ESP SYSTEM
-- ════════════════════════════════════════
function removeESP(p)
	if not espObjects[p] then return end
	pcall(function()
		if espObjects[p].hl and espObjects[p].hl.Parent then espObjects[p].hl:Destroy() end
		if espObjects[p].bb and espObjects[p].bb.Parent then espObjects[p].bb:Destroy() end
	end)
	espObjects[p]=nil
end

function buildESP(p)
	if p==player then return end
	if toggles.espTeamCheck and onSameTeam(p) then return end
	removeESP(p)
	if not p.Character then return end
	local hrp=getHRP(p.Character); if not hrp then return end
	local col=getTeamColor(p); local d={}
	local hl=Instance.new("Highlight"); hl.Name="BESP"
	hl.FillColor=col; hl.OutlineColor=col; hl.FillTransparency=0.5; hl.OutlineTransparency=0
	hl.Adornee=p.Character; hl.Enabled=toggles.espEnabled; hl.Parent=p.Character; d.hl=hl
	local bb=Instance.new("BillboardGui"); bb.Name="BESP_BB"
	bb.Size=UDim2.new(0,120,0,60); bb.StudsOffset=Vector3.new(0,3.5,0)
	bb.AlwaysOnTop=true; bb.Adornee=hrp; bb.Enabled=toggles.espEnabled; bb.Parent=hrp
	local nL=Instance.new("TextLabel",bb); nL.Size=UDim2.new(1,0,0,18)
	nL.BackgroundTransparency=1; nL.Text=p.DisplayName; nL.TextColor3=col
	nL.TextScaled=true; nL.Font=Enum.Font.GothamBold; nL.TextStrokeTransparency=0.5; nL.Visible=toggles.espNames; d.nL=nL
	local dL=Instance.new("TextLabel",bb); dL.Size=UDim2.new(1,0,0,14); dL.Position=UDim2.new(0,0,0,20)
	dL.BackgroundTransparency=1; dL.Text="0m"; dL.TextColor3=Color3.fromRGB(200,200,200)
	dL.TextScaled=true; dL.Font=Enum.Font.Gotham; dL.Visible=toggles.espDistance; d.dL=dL
	local hbBG=Instance.new("Frame",bb); hbBG.Size=UDim2.new(1,0,0,6); hbBG.Position=UDim2.new(0,0,0,36)
	hbBG.BackgroundColor3=Color3.fromRGB(40,40,40); hbBG.BorderSizePixel=0; hbBG.Visible=toggles.espHealthbar
	Instance.new("UICorner",hbBG).CornerRadius=UDim.new(0,3); d.hbBG=hbBG
	local hbF=Instance.new("Frame",hbBG); hbF.Size=UDim2.new(1,0,1,0)
	hbF.BackgroundColor3=Color3.fromRGB(80,220,80); hbF.BorderSizePixel=0
	Instance.new("UICorner",hbF).CornerRadius=UDim.new(0,3); d.hbF=hbF
	d.bb=bb; espObjects[p]=d
end

RunService.Heartbeat:Connect(function()
	if not toggles.espEnabled then return end
	local myHRP=getHRP(player.Character)
	for _,p in pairs(Players:GetPlayers()) do
		if p==player then continue end
		if toggles.espTeamCheck and onSameTeam(p) then if espObjects[p] then removeESP(p) end; continue end
		if not p.Character then continue end
		local hrp=getHRP(p.Character); if not hrp then continue end
		if not espObjects[p] or not espObjects[p].hl or not espObjects[p].hl.Parent then buildESP(p); continue end
		local d=espObjects[p]; local col=getTeamColor(p)
		if d.hl  then d.hl.FillColor=col; d.hl.OutlineColor=col; d.hl.Enabled=true end
		if d.nL  then d.nL.TextColor3=col; d.nL.Text=p.DisplayName; d.nL.Visible=toggles.espNames end
		if d.dL  then d.dL.Visible=toggles.espDistance
			if toggles.espDistance and myHRP then d.dL.Text=math.floor((hrp.Position-myHRP.Position).Magnitude).."m" end end
		if d.hbBG then d.hbBG.Visible=toggles.espHealthbar end
		if d.hbF  then
			local h=getHum(p.Character)
			if h and toggles.espHealthbar then
				local pct=h.Health/math.max(h.MaxHealth,1)
				d.hbF.Size=UDim2.new(math.clamp(pct,0,1),0,1,0)
				d.hbF.BackgroundColor3=Color3.fromRGB((1-pct)*220,pct*220,40)
			end
		end
		if d.bb then d.bb.Enabled=toggles.espNames or toggles.espDistance or toggles.espHealthbar end
	end
end)

local function hookESP(p)
	if p==player then return end
	p.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart",10); task.wait(0.3)
		if toggles.espEnabled then buildESP(p) end
	end)
end
Players.PlayerAdded:Connect(hookESP)
Players.PlayerRemoving:Connect(function(p) removeESP(p) end)
for _,p in pairs(Players:GetPlayers()) do hookESP(p) end

-- ════════════════════════════════════════
-- FOV CIRCLE + AIMBOT
-- Animated per color:
--   Rainbow  → full hue cycle
--   Red      → pulse dark-red ↔ bright-red
--   Orange   → pulse dim ↔ vivid
--   Yellow   → flicker fast brightness
--   Lime     → slow hue drift green±30
--   Cyan     → wave transparency on stroke thickness
--   Blue     → slow hue drift blue range
--   Purple   → hue drift purple±20
--   Pink     → hue drift pink±15
--   Hot Pink → fast pulse size
--   White    → slow glow pulse (thickness 1→3)
-- ════════════════════════════════════════
local aimSG = Instance.new("ScreenGui", player.PlayerGui)
aimSG.Name = "BoloverAim"; aimSG.ResetOnSpawn = false
aimSG.IgnoreGuiInset = true; aimSG.DisplayOrder = 997

local fovF = Instance.new("Frame", aimSG)
fovF.AnchorPoint = Vector2.new(0.5, 0.5)
fovF.BackgroundTransparency = 1
fovF.BorderSizePixel = 0
fovF.Visible = false
-- CRITICAL: UICorner with UDim(1,0) makes it a perfect circle
local fovCorner = Instance.new("UICorner", fovF)
fovCorner.CornerRadius = UDim.new(1, 0)

local fovSt = Instance.new("UIStroke", fovF)
fovSt.Thickness = 1.5
fovSt.Color = Color3.fromRGB(255,255,255)

local function aimValid(p)
	if not p or not p.Character then return false end
	local h=getHum(p.Character)
	if toggles.deadCheck and h and h.Health<=0 then return false end
	if toggles.teamCheck and onSameTeam(p) then return false end
	if toggles.wallCheck then
		local hrp=getHRP(p.Character); if hrp then
			local rp=RaycastParams.new(); rp.FilterDescendantsInstances={player.Character}; rp.FilterType=Enum.RaycastFilterType.Exclude
			local res=workspace:Raycast(camera.CFrame.Position,hrp.Position-camera.CFrame.Position,rp)
			if res and not res.Instance:IsDescendantOf(p.Character) then return false end
		end
	end
	return true
end

local function getAimTarget()
	local best,bestD=nil,AimbotSettings.FOVSize
	local ctr=Vector2.new(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
	for _,p in pairs(Players:GetPlayers()) do
		if p~=player and aimValid(p) then
			local hrp=getHRP(p.Character); if hrp then
				local sp,os=camera:WorldToViewportPoint(hrp.Position)
				if os then local d=(Vector2.new(sp.X,sp.Y)-ctr).Magnitude; if d<bestD then bestD=d; best=p end end
			end
		end
	end
	return best
end

RunService.RenderStepped:Connect(function(dt)
	fovAnimTime = fovAnimTime + dt
	local t = fovAnimTime
	local ctr = Vector2.new(camera.ViewportSize.X/2, camera.ViewportSize.Y/2)

	fovF.Size = UDim2.new(0, AimbotSettings.FOVSize*2, 0, AimbotSettings.FOVSize*2)
	fovF.Position = UDim2.new(0, ctr.X, 0, ctr.Y)
	fovF.Visible = toggles.fovCircle

	-- Per-color animation
	local mode = fovColorMode
	if mode == "Rainbow" then
		-- full hue rotation
		rainbowHue = (rainbowHue + 0.005) % 1
		fovSt.Color = Color3.fromHSV(rainbowHue, 1, 1)
		fovSt.Thickness = 1.5

	elseif mode == "Red" then
		-- pulse dark ↔ bright red
		local pulse = (math.sin(t * 6) + 1) / 2
		fovSt.Color = Color3.fromRGB(120 + pulse*135, 0, 0)
		fovSt.Thickness = 1.5 + pulse * 1.5

	elseif mode == "Orange" then
		-- intensity pulse
		local pulse = (math.sin(t * 4) + 1) / 2
		fovSt.Color = Color3.fromRGB(255, math.floor(80 + pulse*85), 0)
		fovSt.Thickness = 1.5

	elseif mode == "Yellow" then
		-- fast flicker brightness
		local flicker = (math.sin(t * 20) + 1) / 2
		fovSt.Color = Color3.fromRGB(255, 200 + math.floor(flicker*55), 0)
		fovSt.Thickness = 1 + flicker

	elseif mode == "Lime" then
		-- hue drift in green range  (hue ~0.33 ± 0.05)
		local drift = math.sin(t * 2) * 0.05
		fovSt.Color = Color3.fromHSV(0.33 + drift, 1, 1)
		fovSt.Thickness = 1.5

	elseif mode == "Cyan" then
		-- thickness wave 1 ↔ 3
		local wave = (math.sin(t * 5) + 1) / 2
		fovSt.Color = Color3.fromRGB(0, 220, 255)
		fovSt.Thickness = 1 + wave * 2

	elseif mode == "Blue" then
		-- hue drift in blue range (hue ~0.60 ± 0.05)
		local drift = math.sin(t * 1.5) * 0.05
		fovSt.Color = Color3.fromHSV(0.62 + drift, 1, 1)
		fovSt.Thickness = 1.5

	elseif mode == "Purple" then
		-- hue drift purple range (hue ~0.77 ± 0.04)
		local drift = math.sin(t * 3) * 0.04
		fovSt.Color = Color3.fromHSV(0.77 + drift, 1, 1)
		fovSt.Thickness = 1.5

	elseif mode == "Pink" then
		-- hue drift pink range (hue ~0.88 ± 0.03)
		local drift = math.sin(t * 3.5) * 0.03
		fovSt.Color = Color3.fromHSV(0.88 + drift, 0.6, 1)
		fovSt.Thickness = 1.5

	elseif mode == "Hot Pink" then
		-- fast size pulse on the stroke thickness
		local pulse = (math.sin(t * 10) + 1) / 2
		fovSt.Color = Color3.fromRGB(255, 20, 147)
		fovSt.Thickness = 1 + pulse * 3

	elseif mode == "White" then
		-- slow glow: thickness pulses 1 ↔ 2.5
		local glow = (math.sin(t * 2) + 1) / 2
		fovSt.Color = Color3.fromRGB(255,255,255)
		fovSt.Thickness = 1 + glow * 1.5
	end

	-- Aimbot
	if not toggles.aimbot then AimbotSettings.CurrentTarget=nil; return end
	if AimbotSettings.CurrentTarget then
		local hrp=getHRP(AimbotSettings.CurrentTarget.Character)
		if not hrp or not aimValid(AimbotSettings.CurrentTarget) then AimbotSettings.CurrentTarget=nil end
	end
	if not AimbotSettings.CurrentTarget then AimbotSettings.CurrentTarget=getAimTarget() end
	if AimbotSettings.CurrentTarget then
		local hrp=getHRP(AimbotSettings.CurrentTarget.Character); if hrp then
			local sp,os=camera:WorldToViewportPoint(hrp.Position)
			if not os or (Vector2.new(sp.X,sp.Y)-ctr).Magnitude>AimbotSettings.FOVSize*1.5 then AimbotSettings.CurrentTarget=nil; return end
			camera.CFrame=camera.CFrame:Lerp(CFrame.new(camera.CFrame.Position,hrp.Position),math.clamp(AimbotSettings.Smoothing,0.01,1))
		end
	end
end)

-- ════════════════════════════════════════
-- RESPAWN HANDLER
-- ════════════════════════════════════════
player.CharacterAdded:Connect(function(char)
	task.wait(0.5)
	if LocalFlying then LocalFlying=false; startFly() end
	if toggles.cframeSpeed then startCFrameSpeed() end
	if toggles.bypassJump then
		if bypassJumpConn then bypassJumpConn:Disconnect() end
		bypassJumpConn = UserInputService.JumpRequest:Connect(doBypassJump)
	end
	if toggles.instantRespawn then
		local h=char:WaitForChild("Humanoid",5)
		if h then h.Died:Connect(function() task.wait(0.05); player:LoadCharacter() end) end
	end
	if toggles.espEnabled then
		task.wait(0.5)
		for _,p in pairs(Players:GetPlayers()) do if p~=player then buildESP(p) end end
	end
end)

-- ════════════════════════════════════════
-- CORE LOOP
-- ════════════════════════════════════════
RunService.Heartbeat:Connect(function()
	local char=player.Character; if not char then return end
	local hrp,hum=getHRP(char),getHum(char); if not hrp or not hum then return end

	if toggles.speed and hum.MoveDirection.Magnitude>0 then
		hrp.Velocity=Vector3.new(hum.MoveDirection.X*customSpeed,hrp.Velocity.Y,hum.MoveDirection.Z*customSpeed)
	end
	if toggles.jumpHigh then hum.JumpPower=customJump end
	if toggles.spinbot and not toggles.fling then
		spinAngle=(spinAngle+4)%360; hrp.CFrame=CFrame.new(hrp.Position)*CFrame.Angles(0,math.rad(spinAngle),0)
	end
	if toggles.fling then
		flingAngle=(flingAngle+60)%360
		local flingBG=hrp:FindFirstChild("FlingBG")
		if not flingBG then flingBG=Instance.new("BodyGyro",hrp); flingBG.Name="FlingBG"; flingBG.MaxTorque=Vector3.new(0,1e9,0); flingBG.P=1e9; flingBG.D=0 end
		flingBG.CFrame=CFrame.new(hrp.Position)*CFrame.Angles(0,math.rad(flingAngle),0)
		hrp.RotVelocity=Vector3.new(0,math.rad(flingAngle)*80,0)
	else local fg=hrp:FindFirstChild("FlingBG"); if fg then fg:Destroy() end end
	if toggles.antisit  then hum.Sit=false end
	if toggles.antistun then hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false) end
	if not toggles.fling and toggles.antifling then hrp.RotVelocity=Vector3.new(0,0,0) end
	if toggles.untouchable then
		for _,v in pairs(char:GetDescendants()) do if v:IsA("BasePart") then v.CanTouch=false end end
	else
		for _,v in pairs(char:GetDescendants()) do if v:IsA("BasePart") then v.CanTouch=true end end
	end
	if toggles.bringTarget and persistentTarget and persistentTarget.Character then
		local th=getHRP(persistentTarget.Character); if th then th.CFrame=hrp.CFrame*CFrame.new(0,0,-3) end
	end
	if toggles.autoHide then
		local hp=(hum.Health/math.max(hum.MaxHealth,1))*100
		if hp<30 and not toggles.hide then
			autoHideReturnPos=hrp.CFrame
			if roomFolder then roomFolder:Destroy(); roomFolder=nil end
			roomFolder=Instance.new("Folder",workspace); roomFolder.Name="BoloverRoom"
			local cf=CFrame.new(math.random(-9e4,9e4),4e4,math.random(-9e4,9e4))
			hrp.CFrame=cf*CFrame.new(0,5,0); toggles.hide=true
		elseif hp>=50 and toggles.hide and autoHideReturnPos then
			hrp.CFrame=autoHideReturnPos; autoHideReturnPos=nil; toggles.hide=false
			if roomFolder then roomFolder:Destroy(); roomFolder=nil end
		end
	end
	for _,p in pairs(Players:GetPlayers()) do
		if p~=player and p.Character then
			local ph=getHRP(p.Character); if not ph then continue end
			local dist=(ph.Position-hrp.Position).Magnitude
			local doBring=toggles.bringAll or (toggles.bringNearby and dist<70)
			local doFreeze=toggles.frozeAll or (toggles.freezeAura and dist<35)
			if doBring or doFreeze then
				if not playerPositions[p.UserId] then playerPositions[p.UserId]=ph.CFrame end
				ph.Anchored=true; if doBring then ph.CFrame=hrp.CFrame*CFrame.new(0,0,-5) end
			else
				if playerPositions[p.UserId] then ph.Anchored=false; ph.CFrame=playerPositions[p.UserId]; playerPositions[p.UserId]=nil end
			end
			if toggles.hitbox then ph.Size=Vector3.new(hitboxSize,hitboxSize,hitboxSize); ph.Transparency=0.6
			else ph.Size=Vector3.new(2,2,1); ph.Transparency=0 end
		end
	end
end)

RunService.Stepped:Connect(function()
	if toggles.noclip and player.Character then
		for _,v in pairs(player.Character:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide=false end end
	end
end)

player.Idled:Connect(function()
	if toggles.antiAfk then VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end
end)

UserInputService.JumpRequest:Connect(function()
	if toggles.infjump then local h=getHum(player.Character) if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if toggles.instantInteract then pcall(function() fireproximityprompt(prompt) end) end
end)
