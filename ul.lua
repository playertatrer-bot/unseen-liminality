-- After a server hop the script starts before the game finishes loading.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local EXTRA_ENTITY_NAMES = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local hasVirtualUser, VirtualUser = pcall(function()
	return game:GetService("VirtualUser")
end)

local LocalPlayer = Players.LocalPlayer
local GuiParent = (gethui and gethui()) or game:GetService("CoreGui")
local GlobalEnv = (getgenv and getgenv()) or _G
local setClipboard = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
local WHITE = Color3.new(1, 1, 1)

local RENDER_NAME = "BackroomsEnvironment"
local SWAY_GUARD_NAME = "BackroomsSwayGuard"
local SWAY_FIX_NAME = "BackroomsSwayFix"
local HOLD_NAME = "BackroomsHold"
local RENDER_NAMES = { RENDER_NAME, SWAY_GUARD_NAME, SWAY_FIX_NAME, HOLD_NAME }

local DISCORD_INVITE = "https://discord.gg/cVfEXUwGDT"
local LINK_COLOR = "rgb(88,166,255)"
local SWAY_WORDS = { "sway", "bob", "tilt", "shake" }

local ENTITY_FOLDERS = {
	entities = true, entity = true, monsters = true, monster = true,
	enemies = true, enemy = true, npcs = true, npc = true,
	mobs = true, creatures = true, ai = true,
}

local EntityNames = {}
for _, name in ipairs(EXTRA_ENTITY_NAMES) do
	EntityNames[name] = true
end

-- "reload" tells the old copy that a new copy is taking over, so a running hunt carries on.
if type(GlobalEnv.BackroomsUnload) == "function" then
	pcall(GlobalEnv.BackroomsUnload, "reload")
end

for _, child in ipairs(GuiParent:GetChildren()) do
	if child.Name == "Backrooms" or child.Name == "BackroomsESP" then
		child:Destroy()
	end
end

for _, bindName in ipairs(RENDER_NAMES) do
	pcall(function()
		RunService:UnbindFromRenderStep(bindName)
	end)
end

local State = {
	Fullbright = false,
	NoFog = false,
	CustomFov = false,
	FovValue = 90,
	FirstPerson = false,
	NoSway = false,
	Speed = false,
	SpeedValue = 28,
	Fly = false,
	FlySpeed = 50,
	Noclip = false,
	InfJump = false,
	PlayerESP = false,
	EntityESP = false,
	ItemESP = false, -- all items at once
	TicketESP = false,
	HangerESP = false,
	DiceESP = false,
	VendingESP = false,
	DuckESP = false,
	GiftESP = false,
	OtherItemESP = false,
	DoorESP = false,
	PictureESP = false,
	SwitchESP = false,
	MirrorESP = false,
	PointESP = false, -- points of interest you still need
	PointFoundESP = false,
	EntityAlert = false,
	AlertRange = 60,
	TpDistance = 30,
	PullToCamera = false,
	SafeDistance = 15,
	PhotoWindow = 8,
	AutoShot = true,
	ClearView = true,
	XmasESP = false,
	InstantInteract = false,
	AntiAfk = false,
}

local RANGES = {
	FovValue = { 30, 120, 5 },
	SpeedValue = { 16, 150, 2 },
	FlySpeed = { 10, 300, 5 },
	AlertRange = { 20, 300, 10 },
	TpDistance = { 10, 100, 5 },
	SafeDistance = { 10, 20, 1 },
	PhotoWindow = { 3, 20, 1 },
}

local SAVED_KEYS = {
	"Fullbright", "NoFog", "CustomFov", "FovValue", "FirstPerson", "NoSway",
	"SpeedValue", "FlySpeed", "PlayerESP", "EntityESP", "ItemESP",
	"TicketESP", "HangerESP", "DiceESP", "VendingESP", "DuckESP", "GiftESP", "OtherItemESP",
	"DoorESP", "PictureESP", "SwitchESP", "MirrorESP", "PointESP", "PointFoundESP",
	"EntityAlert", "AlertRange", "TpDistance", "PullToCamera", "SafeDistance", "PhotoWindow", "AutoShot",
	"ClearView", "XmasESP", "InstantInteract", "AntiAfk",
}

local CONFIG_FILE = "Backrooms_config.json"
local FileAccess = typeof(writefile) == "function"
	and typeof(readfile) == "function"
	and typeof(isfile) == "function"

local function loadConfig()
	if not FileAccess then
		return {}
	end
	local ok, data = pcall(function()
		if isfile(CONFIG_FILE) then
			return HttpService:JSONDecode(readfile(CONFIG_FILE))
		end
		return nil
	end)
	if ok and type(data) == "table" then
		return data
	end
	return {}
end

local function saveConfig()
	if not FileAccess then
		return
	end
	local data = {}
	for _, key in ipairs(SAVED_KEYS) do
		data[key] = State[key]
	end
	pcall(function()
		writefile(CONFIG_FILE, HttpService:JSONEncode(data))
	end)
end

local Saved = loadConfig()
for key, range in pairs(RANGES) do
	if type(Saved[key]) == "number" then
		State[key] = math.clamp(math.floor(Saved[key]), range[1], range[2])
	end
end

local THEME = {
	Window = Color3.fromRGB(20, 19, 15),
	WindowLow = Color3.fromRGB(30, 26, 16), -- the bottom of the window
	Surface = Color3.fromRGB(38, 35, 27),
	SurfaceLight = Color3.fromRGB(56, 51, 38),
	Stroke = Color3.fromRGB(104, 94, 62),
	Text = Color3.fromRGB(250, 246, 234),
	SubText = Color3.fromRGB(178, 170, 144),
	Accent = Color3.fromRGB(255, 211, 92),
	AccentLow = Color3.fromRGB(255, 158, 58), -- the far end of every accent gradient
	AccentDark = Color3.fromRGB(42, 29, 6), -- text on the accent
	Track = Color3.fromRGB(66, 60, 45),
	Knob = Color3.fromRGB(255, 252, 244),
	Danger = Color3.fromRGB(216, 60, 62),
	Good = Color3.fromRGB(112, 222, 142),
}

local ESP_COLORS = {
	Player = Color3.fromRGB(80, 170, 255),
	Entity = Color3.fromRGB(255, 70, 70),
	Decoration = Color3.fromRGB(255, 130, 70),
}

local Connections = {}
local Running = true

local function track(conn)
	table.insert(Connections, conn)
	return conn
end

local function loop(interval, fn)
	task.spawn(function()
		while Running do
			local ok, err = pcall(fn)
			if not ok then
				warn("[Backrooms] " .. tostring(err))
			end
			task.wait(interval)
		end
	end)
end

local function getCharacter()
	local char = LocalPlayer.Character
	if not char then
		return nil, nil, nil
	end
	return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function create(className, props)
	local obj = Instance.new(className)
	if obj:IsA("GuiObject") then
		obj.BorderSizePixel = 0
	end
	for key, value in pairs(props) do
		if key ~= "Parent" then
			obj[key] = value
		end
	end
	if props.Parent then
		obj.Parent = props.Parent
	end
	return obj
end

local function corner(obj, radius)
	return create("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
		Parent = obj,
	})
end

local function stroke(obj, color, transparency, thickness)
	return create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = color or THEME.Stroke,
		Transparency = transparency or 0,
		Thickness = thickness or 1,
		Parent = obj,
	})
end

local function pad(obj, left, right, top, bottom)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, left),
		PaddingRight = UDim.new(0, right),
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom),
		Parent = obj,
	})
end

local function tween(obj, goal, duration)
	local info = TweenInfo.new(duration or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local anim = TweenService:Create(obj, info, goal)
	anim:Play()
	return anim
end

local ScreenGui = create("ScreenGui", {
	Name = "Backrooms",
	ResetOnSpawn = false,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = GuiParent,
})

local ESPFolder = create("Folder", {
	Name = "BackroomsESP",
	Parent = GuiParent,
})

local Toast = create("TextLabel", {
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 42),
	Size = UDim2.fromOffset(0, 30),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = THEME.Window,
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = THEME.Text,
	TextTransparency = 1,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	ZIndex = 10,
	Parent = ScreenGui,
})
corner(Toast, 15)
pad(Toast, 16, 16, 0, 0)
local ToastStroke = stroke(Toast, THEME.Stroke, 1)
local toastId = 0

-- sticky keeps the toast up until the next notify replaces it.
local function notify(text, sticky, color)
	toastId += 1
	local id = toastId
	Toast.Text = text
	Toast.TextColor3 = color or THEME.Text
	ToastStroke.Color = color or THEME.Stroke
	tween(Toast, { BackgroundTransparency = 0.05, TextTransparency = 0 })
	tween(ToastStroke, { Transparency = 0 })
	if sticky then
		return
	end
	task.delay(2.5, function()
		if id == toastId and Toast.Parent then
			tween(Toast, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.3)
			tween(ToastStroke, { Transparency = 1 }, 0.3)
		end
	end)
end

local LightBackup = {}
local FogBackup = {}
local AtmosBackup = {}
local CameraBackup = {}
local FovBackup = nil
local PushedMinZoom = nil
local SwayScripts = {}

local function onFullbright(enabled)
	if enabled then
		LightBackup.Brightness = Lighting.Brightness
		LightBackup.ClockTime = Lighting.ClockTime
		LightBackup.GlobalShadows = Lighting.GlobalShadows
		LightBackup.Ambient = Lighting.Ambient
		LightBackup.OutdoorAmbient = Lighting.OutdoorAmbient
	elseif LightBackup.Brightness then
		Lighting.Brightness = LightBackup.Brightness
		Lighting.ClockTime = LightBackup.ClockTime
		Lighting.GlobalShadows = LightBackup.GlobalShadows
		Lighting.Ambient = LightBackup.Ambient
		Lighting.OutdoorAmbient = LightBackup.OutdoorAmbient
		table.clear(LightBackup)
	end
end

local function onNoFog(enabled)
	if enabled then
		FogBackup.FogStart = Lighting.FogStart
		FogBackup.FogEnd = Lighting.FogEnd
		return
	end
	if FogBackup.FogEnd then
		Lighting.FogStart = FogBackup.FogStart
		Lighting.FogEnd = FogBackup.FogEnd
		table.clear(FogBackup)
	end
	for atmos, values in pairs(AtmosBackup) do
		if atmos.Parent then
			atmos.Density = values.Density
			atmos.Haze = values.Haze
		end
	end
	table.clear(AtmosBackup)
end

local function onCustomFov(enabled)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if enabled then
		FovBackup = cam.FieldOfView
	elseif FovBackup then
		cam.FieldOfView = FovBackup
		FovBackup = nil
	end
end

local function onFirstPerson(enabled)
	if enabled then
		local cam = workspace.CurrentCamera
		CameraBackup.Mode = LocalPlayer.CameraMode
		CameraBackup.Min = PushedMinZoom or LocalPlayer.CameraMinZoomDistance
		CameraBackup.Max = LocalPlayer.CameraMaxZoomDistance
		CameraBackup.Zoom = cam and (cam.CFrame.Position - cam.Focus.Position).Magnitude or 0
		PushedMinZoom = nil
		LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 0.5
		return
	end
	if not CameraBackup.Mode then
		return
	end
	local mode = CameraBackup.Mode
	local minZoom = CameraBackup.Min
	local maxZoom = CameraBackup.Max
	local zoom = math.max(minZoom, math.min(CameraBackup.Zoom, maxZoom))
	table.clear(CameraBackup)
	LocalPlayer.CameraMode = mode
	LocalPlayer.CameraMaxZoomDistance = maxZoom
	if mode ~= Enum.CameraMode.LockFirstPerson and zoom > minZoom + 1 then
		PushedMinZoom = minZoom
		LocalPlayer.CameraMinZoomDistance = zoom
		task.delay(0.25, function()
			if PushedMinZoom ~= nil and not State.FirstPerson then
				LocalPlayer.CameraMinZoomDistance = PushedMinZoom
				PushedMinZoom = nil
			end
		end)
	else
		LocalPlayer.CameraMinZoomDistance = minZoom
	end
end

local function isSwayScript(obj)
	if obj.ClassName ~= "LocalScript" then
		return false
	end
	local name = string.lower(obj.Name)
	for _, word in ipairs(SWAY_WORDS) do
		if string.find(name, word, 1, true) then
			return true
		end
	end
	return false
end

local function muteSwayScript(obj)
	if SwayScripts[obj] or not isSwayScript(obj) then
		return
	end
	local readable, enabled = pcall(function()
		return obj.Enabled
	end)
	if readable and enabled and pcall(function()
		obj.Enabled = false
	end) then
		SwayScripts[obj] = true
	end
end

local function scanSwayScripts()
	local roots = {}
	if LocalPlayer.Character then
		table.insert(roots, LocalPlayer.Character)
	end
	for _, className in ipairs({ "PlayerScripts", "PlayerGui", "Backpack" }) do
		local root = LocalPlayer:FindFirstChildOfClass(className)
		if root then
			table.insert(roots, root)
		end
	end
	for _, root in ipairs(roots) do
		for _, obj in ipairs(root:GetDescendants()) do
			muteSwayScript(obj)
		end
	end
end

local function onNoSway(enabled)
	if enabled then
		scanSwayScripts()
		return
	end
	for obj in pairs(SwayScripts) do
		if obj.Parent then
			pcall(function()
				obj.Enabled = true
			end)
		end
	end
	table.clear(SwayScripts)
end

local function guardCameraOffset()
	if not State.NoSway then
		return
	end
	local _, hum = getCharacter()
	if hum then
		local offset = hum.CameraOffset
		if offset.X ~= 0 or offset.Z ~= 0 then
			hum.CameraOffset = Vector3.new(0, offset.Y, 0)
		end
	end
end

local function stabilizeCamera()
	if not State.NoSway then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local cf = cam.CFrame
	local look = cf.LookVector
	if math.abs(look.Y) > 0.98 then
		return
	end
	local position = cf.Position
	if cam.CameraType == Enum.CameraType.Custom then
		local focus = cam.Focus.Position
		local zoom = (focus - position):Dot(look)
		if zoom > 0 then
			local onLine = focus - look * zoom
			if (onLine - position).Magnitude < 4 then
				position = onLine
			end
		end
	end
	cam.CFrame = CFrame.lookAt(position, position + look)
end

local function applyEnvironment()
	if State.Fullbright then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.Ambient = WHITE
		Lighting.OutdoorAmbient = WHITE
	end
	if State.NoFog then
		Lighting.FogStart = 0
		Lighting.FogEnd = 1e6
		for _, obj in ipairs(Lighting:GetChildren()) do
			if obj:IsA("Atmosphere") then
				if not AtmosBackup[obj] then
					AtmosBackup[obj] = { Density = obj.Density, Haze = obj.Haze }
				end
				obj.Density = 0
				obj.Haze = 0
			end
		end
	end
	local cam = workspace.CurrentCamera
	if State.CustomFov and cam then
		cam.FieldOfView = State.FovValue
	end
	if State.FirstPerson then
		if LocalPlayer.CameraMode ~= Enum.CameraMode.LockFirstPerson then
			LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
		end
		if LocalPlayer.CameraMaxZoomDistance > 0.5 then
			LocalPlayer.CameraMinZoomDistance = 0.5
			LocalPlayer.CameraMaxZoomDistance = 0.5
		end
	end
end

local DefaultSpeed = 16
local NoclipParts = {}
local FlyRig = nil
local FlyUp = false
local FlyDown = false

local function flatUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	if flat.Magnitude < 1e-3 then
		return nil
	end
	return flat.Unit
end

local function onSpeed(enabled)
	local _, hum = getCharacter()
	if not hum then
		return
	end
	if enabled then
		DefaultSpeed = hum.WalkSpeed
	else
		hum.WalkSpeed = DefaultSpeed
	end
end

local function onNoclip(enabled)
	if enabled then
		return
	end
	for part in pairs(NoclipParts) do
		if part.Parent then
			part.CanCollide = true
		end
	end
	table.clear(NoclipParts)
end

local function stepNoclip()
	local char = LocalPlayer.Character
	if not char then
		return
	end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
			NoclipParts[part] = true
		end
	end
end

local function destroyFlyRig()
	if not FlyRig then
		return
	end
	FlyRig.Velocity:Destroy()
	FlyRig.Align:Destroy()
	FlyRig.Attachment:Destroy()
	FlyRig = nil
end

local function buildFlyRig(root)
	destroyFlyRig()

	local attachment = create("Attachment", {
		Name = "BackroomsFly",
		Parent = root,
	})

	local velocity = create("LinearVelocity", {
		Name = "BackroomsFly",
		Attachment0 = attachment,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		MaxForce = math.huge,
		VectorVelocity = Vector3.zero,
		Parent = root,
	})

	local align = create("AlignOrientation", {
		Name = "BackroomsFly",
		Mode = Enum.OrientationAlignmentMode.OneAttachment,
		Attachment0 = attachment,
		RigidityEnabled = true,
		CFrame = root.CFrame.Rotation,
		Parent = root,
	})

	FlyRig = {
		Root = root,
		Attachment = attachment,
		Velocity = velocity,
		Align = align,
	}
end

local function stepFly()
	local _, hum, root = getCharacter()
	local cam = workspace.CurrentCamera
	if not hum or not root or not cam or hum.Health <= 0 then
		return
	end
	if not FlyRig or FlyRig.Root ~= root or not FlyRig.Velocity.Parent then
		buildFlyRig(root)
	end
	hum.PlatformStand = true

	local camCF = cam.CFrame
	local flat = flatUnit(camCF.LookVector)
	local move = hum.MoveDirection
	local direction = Vector3.zero

	if move.Magnitude > 0 then
		if flat then
			local yaw = CFrame.lookAt(Vector3.zero, flat)
			direction = camCF:VectorToWorldSpace(yaw:VectorToObjectSpace(move))
		else
			direction = move
		end
	end

	local typing = UserInputService:GetFocusedTextBox() ~= nil
	local vertical = 0
	if FlyUp or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space)) then
		vertical += 1
	end
	if FlyDown or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) then
		vertical -= 1
	end
	direction += Vector3.new(0, vertical, 0)
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end

	FlyRig.Velocity.VectorVelocity = direction * State.FlySpeed
	if flat then
		FlyRig.Align.CFrame = CFrame.lookAt(Vector3.zero, flat)
	end
end

local FlyPad = create("Frame", {
	Name = "FlyPad",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -18, 0.45, 0),
	Size = UDim2.fromOffset(62, 130),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = ScreenGui,
})

local function makeHoldButton(text, yOffset, setter)
	local button = create("TextButton", {
		Position = UDim2.fromOffset(0, yOffset),
		Size = UDim2.fromOffset(62, 60),
		BackgroundColor3 = THEME.Window,
		BackgroundTransparency = 0.1,
		AutoButtonColor = false,
		Text = text,
		TextColor3 = THEME.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		Parent = FlyPad,
	})
	corner(button, 12)
	local outline = stroke(button)

	local function paint(held)
		button.BackgroundColor3 = held and THEME.Accent or THEME.Window
		button.TextColor3 = held and THEME.AccentDark or THEME.Text
		outline.Color = held and THEME.Accent or THEME.Stroke
	end

	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		setter(true)
		paint(true)
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				setter(false)
				paint(false)
				conn:Disconnect()
			end
		end)
	end)
end

makeHoldButton("UP", 0, function(held)
	FlyUp = held
end)

makeHoldButton("DOWN", 70, function(held)
	FlyDown = held
end)

local function onFly(enabled)
	FlyPad.Visible = enabled
	if enabled then
		return
	end
	destroyFlyRig()
	FlyUp = false
	FlyDown = false
	local _, hum, root = getCharacter()
	if hum then
		hum.PlatformStand = false
	end
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local ESP = {}
local Entities = {}
-- Auto take picture state in one table to stay under the Luau 200 local limit.
local Bring = {
	Held = nil, -- entity being held, with its saved state
	Hover = nil, -- spot you float at during a picture run
	Running = false, -- a picture run is in progress
	Token = 0, -- bumps on cancel
	Cleared = {}, -- parts hidden on your screen for the shot, with their saved state
}

-- Christmas 2026 Festive Quest, read from the game's own code and timed on a fresh account (Dec 26 2026).
-- Standing in the tree room starts it. Then one decoration at a time is up, at the DecorationSpawns part
-- with its number, and PlayerData.Stats.Winterfest counts the delivered ones. The tree's zone takes it when
-- you step in after carrying it for its MinTime. Stepping in too early does nothing until you step out and
-- in again. That zone only loads near the tree, so nothing here waits for it. Unequipping, dying or
-- ragdolling loses the one you carry, teleporting does not.
local Xmas = {
	Running = false, -- the auto run is going
	Token = 0, -- bumps on Stop
	Total = 21,
	Settle = 0.5, -- seconds next to a decoration before taking it, so the server knows you are there
	Data = nil, -- the game's list of decorations, read once
	Step = nil, -- what the auto is doing right now
	Tool = nil, -- the decoration you carry, and when you took it
	PickedAt = 0,
	Rows = {}, -- checklist rows by number
}
local WatchedFolders = {}
local Prompts = {}
local Clickers = {}
local PromptBackup = {}

local function isPlayerCharacter(obj)
	return Players:GetPlayerFromCharacter(obj) ~= nil
end

local function getRoot(target)
	if target:IsA("BasePart") or target:IsA("Attachment") then
		return target
	end
	if target:IsA("Model") then
		return target.PrimaryPart
			or target:FindFirstChild("HumanoidRootPart")
			or target:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function rootPosition(root)
	if root:IsA("Attachment") then
		return root.WorldPosition
	end
	return root.Position
end

local function myPosition()
	local _, _, root = getCharacter()
	if root then
		return root.Position
	end
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end

local function interactLabel(objectText, holder)
	if objectText ~= "" then
		return objectText
	end
	local base = holder
	if base:IsA("Attachment") and base.Parent then
		base = base.Parent
	end
	local parent = base.Parent
	if parent and parent:IsA("Model") and parent ~= workspace then
		return parent.Name
	end
	return base.Name
end

local function applyInstantPrompt(prompt)
	if prompt.HoldDuration > 0 then
		if PromptBackup[prompt] == nil then
			PromptBackup[prompt] = prompt.HoldDuration
		end
		prompt.HoldDuration = 0
	end
end

local function onInstantInteract(enabled)
	if enabled then
		for prompt in pairs(Prompts) do
			applyInstantPrompt(prompt)
		end
		return
	end
	for prompt, duration in pairs(PromptBackup) do
		if prompt.Parent then
			prompt.HoldDuration = duration
		end
	end
	table.clear(PromptBackup)
end

local function addEntity(obj, source)
	if Entities[obj] == nil then
		Entities[obj] = source
	end
end

local function watchFolder(folder)
	if WatchedFolders[folder] then
		return
	end
	WatchedFolders[folder] = true
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") or child:IsA("BasePart") then
			addEntity(child, "named")
		end
	end
end

local function consider(obj)
	local class = obj.ClassName
	if class == "Humanoid" then
		local model = obj.Parent
		if model and model:IsA("Model") and model ~= workspace then
			-- Some entities wear a second model with its own Humanoid. Only the outer one is the entity.
			local node = model.Parent
			while node and not Entities[node] do
				node = node.Parent
			end
			if not node then
				addEntity(model, "humanoid")
			end
		end
	elseif class == "ProximityPrompt" then
		Prompts[obj] = true
		if State.InstantInteract then
			applyInstantPrompt(obj)
		end
	elseif class == "ClickDetector" then
		Clickers[obj] = true
	elseif class == "LocalScript" then
		if State.NoSway then
			muteSwayScript(obj)
		end
	elseif class == "Folder" then
		if ENTITY_FOLDERS[string.lower(obj.Name)] then
			watchFolder(obj)
		end
	elseif WatchedFolders[obj.Parent] or EntityNames[obj.Name] then
		if obj:IsA("Model") or obj:IsA("BasePart") then
			addEntity(obj, "named")
		end
	end
end

-- Items, doors and everything else you can interact with, one switch per kind.
-- Measured on Dec 26 2026 (PlaceVersion 6412) over all 943 prompts on the map: each has an "Interaction"
-- attribute, the one the game's ProximityPromptHandler picks its handler by. Only the dice has none.
-- The only click detectors found all sit on the Lobby mirror. Doors come from the game's "Door" tag,
-- because locked doors can lack a prompt and the "Hide Locked Door Prompts" setting switches prompts off.
local ItemKinds = {
	-- Interaction value -> how it is shown. Switch is the State key. Fixed things stay in the map while
	-- their prompt is off, the others are gone then. Whole outlines the model around the prompt.
	Info = {
		HotelTicket = { Switch = "TicketESP", Label = "Bellhop ticket", Item = true, Color = Color3.fromRGB(255, 214, 90) },
		-- The game switches a ticket's prompt on only for the player the Bellhop is after.
		LockedTicket = { Switch = "TicketESP", Label = "Ticket (not yours)", Item = true, Color = Color3.fromRGB(150, 130, 70) },
		-- Coat hangers to pick up are parts named Weapon. The parts named Coat Hanger are props.
		ClarkWeapon = { Switch = "HangerESP", Label = "Coat hanger", Item = true, Color = Color3.fromRGB(255, 150, 60) },
		Dice = { Switch = "DiceESP", Label = "Die dice", Item = true, Fixed = true, Whole = true, Color = Color3.fromRGB(255, 120, 200) },
		VendingMachine = { Switch = "VendingESP", Label = "Vending machine", Item = true, Fixed = true, Whole = true, Color = Color3.fromRGB(80, 220, 255) },
		EvilDuck = { Switch = "DuckESP", Label = "Evil duck", Item = true, Whole = true, Color = Color3.fromRGB(190, 255, 80) },
		WinterfestDecoration = { Switch = "GiftESP", Label = "Christmas decoration", Item = true, Whole = true, Color = Color3.fromRGB(90, 230, 130) },
		Other = { Switch = "OtherItemESP", Item = true, Color = Color3.fromRGB(255, 255, 255) },
		Door = { Switch = "DoorESP", Label = "Door", Color = Color3.fromRGB(130, 160, 215) },
		-- Picture spots are invisible parts, so there is nothing to outline.
		PictureSpot = { Switch = "PictureESP", Label = "Picture spot", NoOutline = true, Color = Color3.fromRGB(190, 140, 255) },
		Lightswitch = { Switch = "SwitchESP", Label = "Light switch", Color = Color3.fromRGB(200, 200, 170) },
		Mirror = { Switch = "MirrorESP", Label = "Mirror", Whole = true, Color = Color3.fromRGB(150, 225, 235) },
		-- Points of interest are invisible zones too. Item gives them the bigger label.
		Point = { Switch = "PointESP", Item = true, NoOutline = true, Color = Color3.fromRGB(64, 255, 196) },
		PointFound = { Switch = "PointFoundESP", Item = true, NoOutline = true, Color = Color3.fromRGB(140, 170, 150) },
	},
	ItemSwitches = { "TicketESP", "HangerESP", "DiceESP", "VendingESP", "DuckESP", "GiftESP", "OtherItemESP" },
	Range = 300, -- studs, for everything that is not an item
	-- Roblox's docs give a limit of 31 highlights in one place and 255 in another. Extra ones just
	-- do not show, so items get theirs first.
	MaxOutlines = 20,
}

-- The kind of a prompt or click detector, or nil for doors and for the prompts monsters sense you with.
function ItemKinds.of(thing, holder)
	if thing:IsA("ClickDetector") then
		local parent = holder.Parent
		return parent and string.find(string.lower(parent.Name), "mirror", 1, true) and "Mirror" or "Other"
	end
	if thing.Name == "LineOfSight" or thing.Name == "EntityEncounter" then
		return nil
	end
	if thing.Name == "PictureUI" then
		return "PictureSpot"
	end
	local interaction = thing:GetAttribute("Interaction")
	if interaction == "Door" then
		return nil
	end
	if ItemKinds.Info[interaction] then
		return interaction
	end
	return holder.Name == "Dice" and "Dice" or "Other"
end

-- Adds everything whose switch is on to want.
function ItemKinds.collect(want)
	local origin = myPosition()
	local function offer(kind, root, target, label)
		local info = ItemKinds.Info[kind]
		if State[info.Switch] and not want[target]
			and (info.Item or (rootPosition(root) - origin).Magnitude <= ItemKinds.Range)
		then
			want[target] = { kind, label or info.Label, root }
		end
	end
	local function offerThing(thing, objectText, usable)
		local holder = thing.Parent
		if not holder or not (holder:IsA("BasePart") or holder:IsA("Attachment")) then
			return
		end
		local kind = ItemKinds.of(thing, holder)
		if not kind then
			return
		end
		if not usable and not ItemKinds.Info[kind].Fixed then
			if kind ~= "HotelTicket" or holder.Transparency >= 1 then
				return
			end
			kind = "LockedTicket"
		end
		-- The Christmas tab's own ESP already marks the decoration.
		if kind == "WinterfestDecoration" and State.XmasESP then
			return
		end
		local target = ItemKinds.Info[kind].Whole and holder:FindFirstAncestorOfClass("Model") or holder
		offer(kind, holder, target, kind == "Other" and interactLabel(objectText, holder) or nil)
	end
	for prompt in pairs(Prompts) do
		offerThing(prompt, prompt.ObjectText, prompt.Enabled)
	end
	for clicker in pairs(Clickers) do
		offerThing(clicker, "", true)
	end
	if State.DoorESP then
		for _, door in ipairs(game:GetService("CollectionService"):GetTagged("Door")) do
			local root = door:IsDescendantOf(workspace)
				and (door:FindFirstChild("Main") or door:FindFirstChildWhichIsA("BasePart", true))
			if root then
				offer("Door", root, door)
			end
		end
	end
end

-- Hands out the outlines: items first, then whatever is nearest.
function ItemKinds.outline()
	local origin = myPosition()
	local list = {}
	for target, entry in pairs(ESP) do
		local info = ItemKinds.Info[entry.Kind]
		if info and not info.NoOutline and not target:IsA("Attachment") then
			table.insert(list, {
				Target = target,
				Entry = entry,
				Info = info,
				Distance = (rootPosition(entry.Root) - origin).Magnitude,
			})
		end
	end
	table.sort(list, function(a, b)
		local aItem, bItem = a.Info.Item == true, b.Info.Item == true
		if aItem ~= bItem then
			return aItem
		end
		return a.Distance < b.Distance
	end)
	for rank, mark in ipairs(list) do
		local entry = mark.Entry
		if rank <= ItemKinds.MaxOutlines and not entry.Highlight then
			entry.Highlight = create("Highlight", {
				Adornee = mark.Target,
				FillColor = mark.Info.Color,
				OutlineColor = mark.Info.Color,
				FillTransparency = mark.Info.Item and 0.5 or 0.8,
				OutlineTransparency = 0,
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
				Parent = ESPFolder,
			})
		elseif rank > ItemKinds.MaxOutlines and entry.Highlight then
			entry.Highlight:Destroy()
			entry.Highlight = nil
		end
	end
end

-- Points of interest: places the game counts when you walk in. The map only loads around you, so a point
-- is remembered for the session once its zone was loaded.
-- What the game calls those zones is not measured yet, so no path is assumed. Something is a point when the
-- game itself says so, with a tag, folder or part that has "Interest", "POI" or "AOI" in its name. Without
-- any of those, it is a folder of invisible zones where at least half are named like known points. That
-- found all 89 of them in V2.82 (Dec 30 2026).
do
	local Points = {
		Hint = "Places the game counts when you walk in",
		Note = nil, -- the line under the switches
		Button = nil, -- TP
		Total = 89, -- all points in V2.82 (Dec 30 2026), read off the game's card when it shows
		Watching = false, -- a switch is on
		Spots = {}, -- points seen so far: { Key, Name, Position, Marker }
		Seen = {}, -- zones that already went through add
		Folders = {}, -- folders the game calls points of interest
		Zones = {}, -- parts it calls that
		Votes = {}, -- folder -> set of known points it has zones for
		NewVotes = false,
		Voted = nil, -- the folder that won on names
		Merge = 60, -- studs, zones of the same known point this close count as one
		Known = {}, -- key -> name
		Read = {}, -- text -> what it means, so every name is only analyzed once
	}
	ItemKinds.Points = Points

	-- "The Pit", "ThePit" and "the_pit" are the same point.
	function Points.key(name)
		return (string.gsub(string.gsub(string.lower(name), "[^%w]", ""), "^the", ""))
	end

	-- Names from player guides, up to the Christmas update of Dec 24 2026. Only used to recognize the game's
	-- objects. A point that is missing here still shows up, under the name the game gives it.
	for _, name in ipairs({
		-- The Lobby
		"Festive Room", "Pitfalls", "OG Image", "The Neighborhood", "Clarks Kitchen", "The Pit", "Blue House", "TV",
		"Odd Abstract Objects", "Couch Room", "Lawn Grass", "Pots Sign", "Forgotten Livingroom", "Power Poles",
		"Sun Pool Room", "Throne Room", "Laundry Room", "Everything Must Go", "Deltaroom(s)", "Courtroom",
		"Cluttered Equipment", "Misremembered Therapist Room", "Vacation Land",
		-- Red Neighborhood, The End, Cap'n Clark's Unseen Empire
		"Red Neighborhood", "Overgrown Street", "The End", "Backrooms Mural", "Clarks Basement",
		-- The Poolrooms, The Promised Future, Pipedreams
		"Skylight in the Basement", "Beach Room", "Skylight Room", "Spiral Staircase", "Angel Statue", "Big Open Room",
		"Green Neon Pool", "Courtyard Pool", "Ominous Vending Machine", "Big Hallway", "Odd Piperoom", "Concrete Gap",
		-- Liminal Home, Liminal Hotel
		"The Pink Room", "Backyard", "Giant Chair", "Street", "Empty Shelves", "Bedroom", "Familiar Stairway",
		"Gramophone Room", "Hotel Bedroom", "Waiting Room", "The Foyer", "The Lounge", "The Showroom", "Hotel Atrium",
		-- Empty Studio, Dead Mall, Desolate Office, Red City
		"Fake Houses", "Red Windows", "Speaker Room", "Arcade", "Mannequins...", "Cinema", "Playspace", "Theater Exit",
		"Anchor Store", "Amber Light", "Maintenance Junction", "Exterior Pocket", "The Skybridge", "Crossing In Red",
		"Freeway Tunnel",
		-- Dreamcore, The Motion, The Edward
		"A Sunny Day", "Rolling Hills", "Relativity", "The Rabbit Hole", "Motion", "A Perfect Neighborhood",
		"Backyard Party", "Dip",
		-- Festive Rooms
		"Magical Lights", "Festive Home", "Candy Cane Hallway", "Winter Wonderland", "A Christmas Welcoming",
		"A Furniture Spectacle", "Layout Extrapolation",
	}) do
		Points.Known[Points.key(name)] = name
	end

	-- The key of the known point a text stands for, or nil, and whether it says point or area of interest.
	-- SPAWNPOINT and POISON do not say that.
	function Points.read(text)
		local read = Points.Read[text]
		if not read then
			local key, lower = Points.key(text), string.lower(text)
			read = {
				Key = Points.Known[key] and key or nil,
				Says = string.find(lower, "interest", 1, true) ~= nil
					or string.find(lower, "^[pa]ois?$") ~= nil
					or string.find(text, "AOI", 1, true) ~= nil
					or (string.find(text, "POI", 1, true) ~= nil and string.find(text, "POI[NS][TO]") == nil),
			}
			Points.Read[text] = read
		end
		return read.Key, read.Says
	end

	-- The known point an object stands for, by its name or one of its attributes.
	function Points.keyOf(obj)
		local key = Points.read(obj.Name)
		if not key then
			for _, value in pairs(obj:GetAttributes()) do
				key = key or type(value) == "string" and Points.read(value) or nil
			end
		end
		return key
	end

	-- Looks at one object of the map while a switch is on.
	function Points.look(obj)
		local isPart = obj:IsA("BasePart")
		if not isPart and not obj:IsA("Model") and not obj:IsA("Folder") then
			return
		end
		local key, says = Points.read(obj.Name)
		if says then
			local list = isPart and Points.Zones or Points.Folders
			list[obj] = true
		end
		-- Names only count on what can be a zone, a part you neither see nor bump into. Other things called
		-- TV or Street are props.
		if not isPart or obj.CanCollide or obj.Transparency < 1 then
			return
		end
		key = key or Points.keyOf(obj)
		local folder = key and obj.Parent
		while folder and folder:IsDescendantOf(workspace) do
			Points.Votes[folder] = Points.Votes[folder] or {}
			Points.Votes[folder][key] = true
			Points.NewVotes = true
			folder = folder:IsA("Folder") and folder.Parent -- the points can be sorted into a folder per level
		end
	end

	-- Adds the zones in a folder to list. Stops with false when there are more than most.
	function Points.gather(folder, list, most)
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Folder") then
				if not Points.gather(child, list, most) then
					return false
				end
			elseif child:IsA("BasePart") or child:IsA("Model") then
				table.insert(list, child)
				if #list > most then
					return false
				end
			end
		end
		return true
	end

	-- The folder whose zones are named like known points, or nil. It takes two of them, and every other zone
	-- in the folder counts against it.
	function Points.vote()
		local best, most, lead = nil, 0, 0
		for folder, keys in pairs(Points.Votes) do
			local count, zones = 0, {}
			for _ in pairs(keys) do
				count += 1
			end
			if count >= 2 and folder:IsDescendantOf(workspace) and Points.gather(folder, zones, count * 2) then
				local score = count * 2 - #zones
				if not best or score > lead or (score == lead and count > most) then
					best, most, lead = folder, count, score
				end
			end
		end
		return best
	end

	-- Every zone that is loaded right now.
	function Points.loaded()
		local list = {}
		local tags = game:GetService("CollectionService")
		for _, tag in ipairs(tags:GetAllTags()) do
			local _, says = Points.read(tag)
			for _, obj in ipairs(says and tags:GetTagged(tag) or {}) do
				table.insert(list, obj)
			end
		end
		for folder in pairs(Points.Folders) do
			Points.gather(folder, list, math.huge)
		end
		for zone in pairs(Points.Zones) do
			table.insert(list, zone)
		end
		if #list == 0 then
			if Points.NewVotes then
				Points.NewVotes = false
				Points.Voted = Points.vote()
			end
			if Points.Voted then
				Points.gather(Points.Voted, list, math.huge)
			end
		end
		return list
	end

	-- The name to show for a zone, and whether it is a known one.
	function Points.nameOf(zone)
		local key = Points.keyOf(zone) or (zone.Parent:IsA("Model") and Points.keyOf(zone.Parent))
		if key then
			return Points.Known[key], true
		end
		local name = zone.Name
		local _, says = Points.read(name)
		if says then -- all zones share that name, so only an attribute can tell them apart
			name = "Point of interest"
			for _, value in pairs(zone:GetAttributes()) do
				name = type(value) == "string" and value ~= "" and value or name
			end
		end
		return (string.gsub(name, "(%l)(%u)", "%1 %2")), false
	end

	function Points.add(zone)
		if Points.Seen[zone] or not zone:IsDescendantOf(workspace) then
			return
		end
		local position
		if zone:IsA("BasePart") then
			position = zone.Position
		elseif zone:IsA("Model") and zone:FindFirstChildWhichIsA("BasePart", true) then
			position = zone:GetBoundingBox().Position
		else
			return -- its parts are not loaded yet
		end
		Points.Seen[zone] = true
		local name, known = Points.nameOf(zone)
		local key = Points.key(name)
		for _, spot in ipairs(Points.Spots) do
			if spot.Key == key and (spot.Position - position).Magnitude < (known and Points.Merge or 5) then
				return
			end
		end
		table.insert(Points.Spots, { Key = key, Name = name, Position = position })
	end

	-- The points you already have as a set of keys, or nil when the game's list is not recognized. The game
	-- keeps the Album's entities in PlayerData.Stats, one folder per collection and one attribute per name.
	function Points.found()
		local data = LocalPlayer:FindFirstChild("PlayerData")
		local stats = data and data:FindFirstChild("Stats")
		local best, most = nil, 1
		for _, folder in ipairs(stats and stats:GetChildren() or {}) do
			local keys, count = {}, 0
			local function add(name, value)
				if value and value ~= 0 then
					local key = Points.key(name)
					keys[key] = true
					count += Points.Known[key] and 1 or 0
				end
			end
			for name, value in pairs(folder:GetAttributes()) do
				add(name, value)
			end
			for _, child in ipairs(folder:GetChildren()) do
				add(child.Name, not child:IsA("ValueBase") or child.Value)
			end
			local _, says = Points.read(folder.Name)
			if says then
				return keys
			end
			-- Not the picture spots, a few of them share their name with a point.
			if count > most and not string.find(string.lower(folder.Name), "pic", 1, true) then
				best, most = keys, count
			end
		end
		return best
	end

	-- Adds the points whose switch is on to want.
	function Points.collect(want)
		if not Points.Watching then
			return
		end
		for _, zone in ipairs(Points.loaded()) do
			Points.add(zone)
		end
		local found = Points.found()
		local have = 0
		for _, spot in ipairs(Points.Spots) do
			local kind = "Point"
			if found and found[spot.Key] then
				kind = "PointFound"
				have += 1
			end
			if State[ItemKinds.Info[kind].Switch] then
				spot.Marker = spot.Marker or create("Attachment", {
					Name = "BackroomsPoint",
					Position = spot.Position,
					Parent = workspace.Terrain,
				})
				want[spot.Marker] = { kind, spot.Name, spot.Marker }
			end
		end
		if #Points.Spots == 0 then
			Points.Note.Text = "None recognized yet. More of the map loads as you walk"
		elseif found then
			Points.Note.Text = string.format("%d seen so far, you already found %d of them", #Points.Spots, have)
		else
			Points.Note.Text = string.format("%d seen so far. Your progress could not be read, so all count as to find", #Points.Spots)
		end
	end

	-- Starts or stops looking, after one of the switches changed.
	function Points.watch()
		local on = State.PointESP or State.PointFoundESP
		if on == Points.Watching then
			return
		end
		Points.Watching = on
		if on then
			task.spawn(function()
				for index, obj in ipairs(workspace:GetDescendants()) do
					if not Points.Watching then
						return
					end
					Points.look(obj)
					if index % 2000 == 0 then
						task.wait()
					end
				end
			end)
			return
		end
		Points.Note.Text = Points.Hint
		for _, spot in ipairs(Points.Spots) do
			if spot.Marker then
				spot.Marker:Destroy()
				spot.Marker = nil
			end
		end
	end

	track(workspace.DescendantAdded:Connect(function(obj)
		if Points.Watching then
			Points.look(obj)
		end
	end))
end

local function removeESP(target)
	local entry = ESP[target]
	if not entry then
		return
	end
	if entry.Highlight then
		entry.Highlight:Destroy()
	end
	entry.Billboard:Destroy()
	ESP[target] = nil
end

local function addESP(target, kind, name, givenRoot)
	local existing = ESP[target]
	if existing then
		if existing.Kind == kind and existing.Root:IsDescendantOf(workspace) then
			existing.Name = name
			return
		end
		removeESP(target)
	end

	local root = givenRoot or getRoot(target)
	if not root then
		return
	end

	local info = ItemKinds.Info[kind]
	local color = info and info.Color or ESP_COLORS[kind]
	local highlight = nil
	if not info and (target:IsA("Model") or target:IsA("BasePart")) then
		highlight = create("Highlight", {
			Adornee = target,
			FillColor = color,
			OutlineColor = color,
			FillTransparency = 0.65,
			OutlineTransparency = 0,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
			Parent = ESPFolder,
		})
	end

	local billboard = create("BillboardGui", {
		Adornee = root,
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(200, 30),
		StudsOffset = Vector3.new(0, (info or kind == "Decoration") and 1.5 or 3.5, 0),
		MaxDistance = info and math.huge or 2000,
		Parent = ESPFolder,
	})

	local label = create("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = name,
		TextColor3 = color,
		TextStrokeTransparency = 0.3,
		Font = Enum.Font.GothamBold,
		TextSize = info and (info.Item and 14 or 11) or 13,
		Parent = billboard,
	})

	ESP[target] = {
		Kind = kind,
		Name = name,
		Root = root,
		Highlight = highlight,
		Billboard = billboard,
		Label = label,
	}
end

local function collectWanted()
	local want = {}

	if State.PlayerESP then
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			if plr ~= LocalPlayer and char and char:IsDescendantOf(workspace) then
				want[char] = { "Player", plr.DisplayName }
			end
		end
	end

	if State.EntityESP then
		for obj in pairs(Entities) do
			if obj:IsDescendantOf(workspace) and not isPlayerCharacter(obj) then
				want[obj] = { "Entity", obj.Name }
			end
		end
	end

	ItemKinds.collect(want)
	ItemKinds.Points.collect(want)

	if State.XmasESP then
		local prompt = Xmas.prompt()
		local model = prompt and prompt:FindFirstAncestorOfClass("Model")
		if model then
			want[model] = { "Decoration", Xmas.info(Xmas.done() + 1).Title }
		end
		local tree = Xmas.tree()
		if tree then
			want[tree] = { "Decoration", Xmas.started() and "Christmas tree" or "Christmas tree, starts the quest" }
		end
	end

	return want
end

local function syncESP()
	local want = collectWanted()
	for target in pairs(ESP) do
		if not want[target] then
			removeESP(target)
		end
	end
	for target, info in pairs(want) do
		addESP(target, info[1], info[2], info[3])
	end
	ItemKinds.outline()
end

local function maintain()
	for obj, source in pairs(Entities) do
		if not obj:IsDescendantOf(workspace)
			or (source == "humanoid" and not obj:FindFirstChildOfClass("Humanoid"))
		then
			Entities[obj] = nil
		end
	end
	for folder in pairs(WatchedFolders) do
		if not folder:IsDescendantOf(workspace) then
			WatchedFolders[folder] = nil
		end
	end
	for prompt in pairs(Prompts) do
		if not prompt:IsDescendantOf(workspace) then
			Prompts[prompt] = nil
			PromptBackup[prompt] = nil
		elseif State.InstantInteract then
			applyInstantPrompt(prompt)
		end
	end
	for clicker in pairs(Clickers) do
		if not clicker:IsDescendantOf(workspace) then
			Clickers[clicker] = nil
		end
	end
	syncESP()
end

local function updateLabels()
	local origin = myPosition()
	for _, entry in pairs(ESP) do
		if entry.Root.Parent then
			local dist = math.floor((rootPosition(entry.Root) - origin).Magnitude)
			entry.Label.Text = string.format("%s [%dm]", entry.Name, dist)
		end
	end
end

local AlertLabel = create("TextLabel", {
	Name = "EntityAlert",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.fromOffset(0, 28),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = THEME.Window,
	BackgroundTransparency = 0.1,
	Text = "",
	TextColor3 = THEME.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	Visible = false,
	Parent = ScreenGui,
})
corner(AlertLabel, 14)
pad(AlertLabel, 14, 14, 0, 0)
local AlertStroke = stroke(AlertLabel)

local function updateAlert()
	if not State.EntityAlert then
		AlertLabel.Visible = false
		return
	end

	local origin = myPosition()
	local nearestName = nil
	local nearestDist = math.huge
	for obj in pairs(Entities) do
		if obj:IsDescendantOf(workspace) and not isPlayerCharacter(obj) and not (Bring.Held and Bring.Held.Mode == "pull" and Bring.Held.Entity == obj) then
			local root = getRoot(obj)
			if root then
				local dist = (rootPosition(root) - origin).Magnitude
				if dist < nearestDist then
					nearestName = obj.Name
					nearestDist = dist
				end
			end
		end
	end

	AlertLabel.Visible = true
	if not nearestName then
		AlertLabel.Text = "No entities found"
		AlertLabel.BackgroundColor3 = THEME.Window
		AlertStroke.Color = THEME.Stroke
		return
	end
	local danger = nearestDist <= State.AlertRange
	AlertLabel.Text = string.format("Nearest: %s (%dm)", nearestName, math.floor(nearestDist))
	AlertLabel.BackgroundColor3 = danger and THEME.Danger or THEME.Window
	AlertStroke.Color = danger and THEME.Danger or THEME.Stroke
end

for _, obj in ipairs(workspace:GetDescendants()) do
	consider(obj)
end
track(workspace.DescendantAdded:Connect(consider))

local DANGER_WORDS = { "kill", "death", "damage", "hurt", "lava", "acid", "void" }
local TP_ANGLES = { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 }
local TP_SCALES = { 1, 0.75, 0.5 }
local MIN_TP_DISTANCE = 8
local ENTITY_CLEARANCE = 15

local SelectedEntity = nil
local ReturnCFrame = nil
local TeleportBusy = false

local FloorRay = RaycastParams.new()
FloorRay.FilterType = Enum.RaycastFilterType.Exclude
FloorRay.IgnoreWater = true
pcall(function()
	FloorRay.RespectCanCollide = true
end)

local SpaceCheck = OverlapParams.new()
SpaceCheck.FilterType = Enum.RaycastFilterType.Exclude

local Probe = create("Part", {
	Name = "BackroomsProbe",
	Anchored = true,
	CanCollide = false,
	CanTouch = false,
	Transparency = 1,
	Size = Vector3.new(3, 5, 3),
})

local function belongsToEntity(part)
	local node = part
	while node and node ~= workspace do
		if Entities[node] then
			return true
		end
		node = node.Parent
	end
	return false
end

local function isDangerous(part)
	if belongsToEntity(part) then
		return true
	end
	local name = string.lower(part.Name)
	for _, word in ipairs(DANGER_WORDS) do
		if string.find(name, word, 1, true) then
			return true
		end
	end
	return false
end

local function findFloor(origin, depth)
	local hit = workspace:Raycast(origin, Vector3.new(0, -depth, 0), FloorRay)
	if hit and hit.Normal.Y > 0.6 and not isDangerous(hit.Instance) then
		return hit.Position
	end
	return nil
end

local function hasRoom(floor, height)
	Probe.Size = Vector3.new(3, height, 3)
	Probe.CFrame = CFrame.new(floor + Vector3.new(0, 0.4 + height / 2, 0))
	local parts = workspace:GetPartsInPart(Probe, SpaceCheck)
	for _, part in ipairs(parts) do
		if part ~= workspace.Terrain and (part.CanCollide or isDangerous(part)) then
			return false
		end
	end
	return true
end

local function awayFromEntities(spot, target)
	for ent in pairs(Entities) do
		if ent ~= target and ent:IsDescendantOf(workspace) and not isPlayerCharacter(ent) then
			local root = getRoot(ent)
			if root and (rootPosition(root) - spot).Magnitude < ENTITY_CLEARANCE then
				return false
			end
		end
	end
	return true
end

local function hasSight(eye, point)
	return workspace:Raycast(eye, point - eye, FloorRay) == nil
end

-- Returns the first spot with a clear line to the entity, or the first open spot if none has one.
local function findSafeSpot(target, targetRoot, distance, height)
	local center = targetRoot.Position
	local behind = flatUnit(-targetRoot.CFrame.LookVector) or Vector3.new(1, 0, 0)
	local baseFloor = findFloor(center + Vector3.new(0, 1, 0), 40)
	local probeY = baseFloor and baseFloor.Y + 3 or center.Y + 1

	local fallback = nil
	for _, scale in ipairs(TP_SCALES) do
		local radius = math.max(distance * scale, math.min(MIN_TP_DISTANCE, distance))
		for _, angle in ipairs(TP_ANGLES) do
			local direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(behind)
			local probe = Vector3.new(center.X, probeY, center.Z) + direction * radius
			local floor = findFloor(probe, 40)
			if floor
				and (not baseFloor or math.abs(floor.Y - baseFloor.Y) <= 8)
				and hasRoom(floor, height)
				and awayFromEntities(floor, target)
			then
				if hasSight(floor + Vector3.new(0, height, 0), center) then
					return floor
				end
				fallback = fallback or floor
			end
		end
	end
	return fallback
end

local function rootHeight(hum, root)
	if hum.RigType == Enum.HumanoidRigType.R15 then
		return hum.HipHeight + root.Size.Y / 2
	end
	return root.Size.Y / 2 + 2
end

-- Auto take picture holds the entity in one of two modes.
-- lock (default): the entity stays where the server has it and your camera stays on it.
-- pull: pins the entity in front of your camera. Server owned entities get anchored locally,
-- so the photo sees a position the server never had. That gap trips the PS kick.
-- Grouped in one table to stay under the Luau 200 local limit.
local HOLD = {
	Fill = 0.6, -- share of the view height a pulled entity fills
	MinDistance = 6,
	LeashSlack = 15, -- pull mode
	Settle = 0.4, -- seconds for the server to register a teleport
	Grace = 1, -- seconds you stay after a confirmed picture, so the capture finishes
	Confirm = 1.2, -- seconds to wait for the picture to count before the next try
	Blocked = 2, -- seconds to wait for a clear view before shooting anyway
	CameraWords = { "camera", "cam", "photo", "polaroid", "snap" },
}

local HoldRay = RaycastParams.new()
HoldRay.FilterType = Enum.RaycastFilterType.Exclude
HoldRay.IgnoreWater = true
pcall(function()
	HoldRay.RespectCanCollide = true
end)

-- Sight checks count every queryable part, collidable or not, the same as a default raycast.
Bring.SightRay = RaycastParams.new()
Bring.SightRay.FilterType = Enum.RaycastFilterType.Exclude
Bring.SightRay.IgnoreWater = true

-- Clear view hides blocking parts on your screen only and lets raycasts pass through them.
-- Nothing replicates. restoreCleared puts every part back the way it was.
local function restoreCleared()
	for part, saved in pairs(Bring.Cleared) do
		if part.Parent then
			pcall(function()
				-- CanQuery goes first. It must be true before CanCollide turns back on.
				part.CanQuery = saved[2]
				part.CanCollide = saved[1]
				part.LocalTransparencyModifier = saved[3]
				for decal, value in pairs(saved[4]) do
					if decal.Parent then
						decal.LocalTransparencyModifier = value
					end
				end
			end)
		end
	end
	table.clear(Bring.Cleared)
end

-- True when nothing sits between origin and the entity. During a run with Clear view on,
-- each blocker gets cleared and the ray goes again. Terrain stays.
local function hasClearView(entity, origin, center)
	local ignore = { entity }
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(ignore, plr.Character)
		end
	end
	Bring.SightRay.FilterDescendantsInstances = ignore
	local clearing = State.ClearView and Bring.Running
	for _ = 1, 24 do
		local hit = workspace:Raycast(origin, center - origin, Bring.SightRay)
		if not hit then
			return true
		end
		local part = hit.Instance
		if not clearing or part:IsA("Terrain") or Bring.Cleared[part] then
			return false
		end
		local cleared = pcall(function()
			local decals = {}
			for _, child in ipairs(part:GetChildren()) do
				if child:IsA("Decal") then
					decals[child] = child.LocalTransparencyModifier
					child.LocalTransparencyModifier = 1
				end
			end
			Bring.Cleared[part] = { part.CanCollide, part.CanQuery, part.LocalTransparencyModifier, decals }
			part.CanCollide = false
			part.CanQuery = false
			part.LocalTransparencyModifier = 1
		end)
		if not cleared then
			return false
		end
	end
	return false
end

local function yawOf(vector)
	return math.atan2(-vector.X, -vector.Z)
end

local function boundsOf(target)
	if target:IsA("Model") then
		return target:GetBoundingBox()
	end
	return target.CFrame, target.Size
end


local function aimCamera(target)
	local cam = workspace.CurrentCamera
	if not cam or not target:IsDescendantOf(workspace) then
		return
	end
	local box = boundsOf(target)
	cam.CFrame = CFrame.lookAt(cam.CFrame.Position, box.Position)
end

local function releaseHeld()
	local held = Bring.Held
	if not held then
		return nil
	end
	Bring.Held = nil
	local entity = held.Entity
	if held.Origin and not held.Owned and entity:IsDescendantOf(workspace) then
		pcall(function()
			entity:PivotTo(held.Origin)
		end)
	end
	for part, saved in pairs(held.Parts) do
		if part.Parent then
			part.CanCollide = saved[1]
			part.CanTouch = saved[2]
		end
	end
	if held.Anchor and held.Anchor.Parent then
		held.Anchor.Anchored = held.WasAnchored
	end
	return entity
end

-- Lock mode: aim at the real entity and flag blocked views. The hover follows it wherever it walks.
local function lockStep(held)
	local entity = held.Entity
	local center = boundsOf(entity).Position
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	-- The camera sits at your head, the spot the server sees you at.
	local hover = Bring.Hover
	local origin = hover and hover.Eye or cam.CFrame.Position
	local up = Vector3.yAxis
	if hover and math.abs((center - origin).Unit.Y) > 0.97 then
		up = hover.Direction
	end
	cam.CFrame = CFrame.lookAt(origin, center, up)
	local clear = hasClearView(entity, origin, center)
	if clear ~= held.Clear then
		held.Clear = clear
		if clear then
			notify("Ready!", false, THEME.Accent)
		else
			notify("View blocked", true, THEME.Danger)
		end
	end
end

local function pinHeld()
	local held = Bring.Held
	if not held then
		return
	end
	local entity = held.Entity
	if not held.Root:IsDescendantOf(workspace) then
		releaseHeld()
		notify(entity.Name .. " unloaded")
		return
	end
	if held.Mode == "lock" then
		lockStep(held)
		return
	end
	-- The server still sees the entity at RealPosition. Drop the hold before a shot from too far out.
	local _, _, myRoot = getCharacter()
	if myRoot and (myRoot.Position - held.RealPosition).Magnitude > held.Leash then
		releaseHeld()
		notify("You moved away, hold released")
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end

	local camCF = cam.CFrame
	local look = camCF.LookVector
	local minDistance = math.max(held.Radius + 2, HOLD.MinDistance)
	local fit = held.Span / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * HOLD.Fill)
	local distance = math.max(fit, minDistance)

	HoldRay.FilterDescendantsInstances = { entity, LocalPlayer.Character }
	local hit = workspace:Raycast(camCF.Position, look * distance, HoldRay)
	if hit then
		distance = math.max(hit.Distance - held.Radius, minDistance)
	end

	local center = camCF.Position + look * distance
	local facing = flatUnit(camCF.Position - center) or flatUnit(-camCF.UpVector) or Vector3.new(0, 0, 1)
	local rotation = CFrame.Angles(0, yawOf(facing) - held.BaseYaw, 0) * held.BaseRotation
	local rootCF = CFrame.new(center - rotation:VectorToWorldSpace(held.CenterInRoot)) * rotation
	entity:PivotTo(rootCF * held.PivotInRoot)
	held.Anchor.AssemblyLinearVelocity = Vector3.zero
	held.Anchor.AssemblyAngularVelocity = Vector3.zero
end

local function safePin()
	if not Bring.Held then
		return
	end
	local ok, err = pcall(pinHeld)
	if not ok then
		pcall(releaseHeld)
		warn("[Backrooms] " .. tostring(err))
		notify("Hold dropped")
	end
end

local function grabEntity(entity, mode)
	local root = getRoot(entity)
	if not root or not root:IsA("BasePart") then
		notify(entity.Name .. " has no body to hold")
		return false
	end

	if mode == "lock" then
		Bring.Held = {
			Entity = entity,
			Root = root,
			Mode = "lock",
			Parts = {},
			Clear = nil,
		}
		pinHeld()
		return true
	end

	local anchor = root.AssemblyRootPart or root
	-- isnetworkowner says whether your client simulates the entity. Unknown counts as not owned.
	local owned = false
	if typeof(isnetworkowner) == "function" then
		local checked, result = pcall(isnetworkowner, anchor)
		owned = checked and result == true
	end
	local rootCF = root.CFrame
	local pivot = entity:GetPivot()
	local box, size = boundsOf(entity)

	local parts = {}
	local list = entity:GetDescendants()
	if entity:IsA("BasePart") then
		table.insert(list, entity)
	end
	for _, part in ipairs(list) do
		if part:IsA("BasePart") then
			parts[part] = { part.CanCollide, part.CanTouch }
			part.CanCollide = false
			part.CanTouch = false
		end
	end

	local wasAnchored = anchor.Anchored
	if not owned then
		anchor.Anchored = true
	end

	local _, _, myRoot = getCharacter()
	local start = root.Position
	local reach = myRoot and (myRoot.Position - start).Magnitude or 0

	Bring.Held = {
		Entity = entity,
		Root = root,
		Mode = "pull",
		RealPosition = start,
		Leash = reach + HOLD.LeashSlack,
		Anchor = anchor,
		WasAnchored = wasAnchored,
		Owned = owned,
		Parts = parts,
		Origin = pivot,
		PivotInRoot = rootCF:ToObjectSpace(pivot),
		CenterInRoot = rootCF:PointToObjectSpace(box.Position),
		BaseRotation = rootCF.Rotation,
		BaseYaw = yawOf(flatUnit(rootCF.LookVector) or Vector3.new(0, 0, -1)),
		Span = math.max(size.X, size.Y, size.Z),
		Radius = size.Magnitude / 2,
	}
	pinHeld()
	return true
end

-- Asks Roblox to load the area around a spot. That call can hang for good, past its own timeout, so
-- this stops waiting for it.
local function loadArea(position, seconds)
	local loaded = false
	task.spawn(function()
		pcall(function()
			LocalPlayer:RequestStreamAroundAsync(position, seconds)
		end)
		loaded = true
	end)
	local limit = os.clock() + seconds
	while not loaded and os.clock() < limit do
		task.wait()
	end
end

-- Streams the entity in and returns its root, or nil and a reason.
local function resolveTarget(target)
	if not target or not target:IsDescendantOf(workspace) then
		return nil, "Pick an entity from the list"
	end
	local targetRoot = getRoot(target)
	if workspace.StreamingEnabled and targetRoot then
		loadArea(rootPosition(targetRoot), 3)
		if not target:IsDescendantOf(workspace) then
			return nil, "The entity left before the teleport"
		end
		targetRoot = getRoot(target)
	end
	if not targetRoot or not targetRoot:IsA("BasePart") then
		return nil, target.Name .. " has no body to aim at"
	end
	return targetRoot
end

-- extra is the target, so the floor search never lands on top of it.
local function prepareSearch(extra)
	local players = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(players, plr.Character)
		end
	end
	local ignore = table.clone(players)
	for ent in pairs(Entities) do
		table.insert(ignore, ent)
	end
	table.insert(ignore, Probe)
	if extra then
		table.insert(ignore, extra)
	end
	local spaceIgnore = table.clone(players)
	table.insert(spaceIgnore, Probe)
	FloorRay.FilterDescendantsInstances = ignore
	SpaceCheck.FilterDescendantsInstances = spaceIgnore
end

-- Moves you to a safe spot near the target and remembers where you were for Return.
local function landNear(target, distance)
	local targetRoot, reason = resolveTarget(target)
	if not targetRoot then
		return false, reason
	end

	local char, hum, root = getCharacter()
	if not char or not hum or not root or hum.Health <= 0 then
		return false, "Your character is not ready"
	end

	prepareSearch(target)

	local height = math.clamp(char:GetExtentsSize().Y - 0.5, 3, 7)
	Probe.Parent = workspace.CurrentCamera or workspace
	local searched, floor = pcall(findSafeSpot, target, targetRoot, distance, height)
	Probe.Parent = nil
	if not searched then
		error(floor, 0)
	end
	if not floor then
		return false, "No safe spot near " .. target.Name
	end

	local standPos = floor + Vector3.new(0, rootHeight(hum, root) + 0.25, 0)
	local focus = Vector3.new(targetRoot.Position.X, standPos.Y, targetRoot.Position.Z)
	ReturnCFrame = root.CFrame
	root.CFrame = CFrame.lookAt(standPos, focus)
	root.AssemblyLinearVelocity = Vector3.zero
	return true, string.format("Landed %dm from %s", math.floor((focus - standPos).Magnitude), target.Name)
end

-- Hover: you float Safe distance studs from the entity and follow it for the whole run.
-- Noclip is on, so walls and ceilings do not stop you.
-- With Hide on (it follows Clear view) you float above the ceiling, feet clear of it, so the
-- entity has no line of sight to you. Entities like the BellHop lunge at anything they see.
-- Clear view hides the ceiling on your screen only, so your camera still sees the entity.
local function hoverPose(hover)
	local box, size = boundsOf(hover.Target)
	local center = box.Position
	local rise = math.clamp(size.Y / 2 + 2, 3, 8)
	if hover.Hide then
		-- Clear view takes that ceiling out of raycasts, and the next ray would lift you above the one
		-- after it. So the height stays as it is once something is cleared.
		if next(Bring.Cleared) == nil then
			local top = center.Y + size.Y / 2
			local up = workspace:Raycast(Vector3.new(center.X, top + 0.5, center.Z), Vector3.new(0, 40, 0), FloorRay)
			hover.Rise = up and up.Position.Y - center.Y + 7 or 0
		end
		rise = math.max(rise, hover.Rise)
	end
	local reach = State.SafeDistance
	local flat = math.sqrt(math.max(reach * reach - rise * rise, 4))
	local eye = center + hover.Direction * flat + Vector3.new(0, rise, 0)
	local rootPos = eye - Vector3.new(0, 1.5, 0)
	return CFrame.lookAt(rootPos, Vector3.new(center.X, rootPos.Y, center.Z)), eye, center
end

local function stepHover()
	local hover = Bring.Hover
	if not hover or not hover.Target:IsDescendantOf(workspace) then
		return
	end
	local char, hum, root = getCharacter()
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local ok, cf, eye = pcall(hoverPose, hover)
	if not ok then
		return
	end
	hover.Eye = eye
	hum.PlatformStand = true
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	-- No-touch always. With Clear view on, your own body is hidden on your screen so it stays out of the shot.
	for _, obj in ipairs(char:GetDescendants()) do
		local isPart = obj:IsA("BasePart")
		if isPart and obj.CanTouch then
			obj.CanTouch = false
			hover.Touch[obj] = true
		end
		if State.ClearView and (isPart or obj:IsA("Decal")) then
			if hover.Hidden[obj] == nil then
				hover.Hidden[obj] = obj.LocalTransparencyModifier
			end
			obj.LocalTransparencyModifier = 1
		end
	end
end

local function stopHover()
	local hover = Bring.Hover
	if not hover then
		return
	end
	Bring.Hover = nil
	for part in pairs(hover.Touch) do
		if part.Parent then
			part.CanTouch = true
		end
	end
	for obj, value in pairs(hover.Hidden) do
		if obj.Parent then
			obj.LocalTransparencyModifier = value
		end
	end
	if not State.Noclip then
		onNoclip(false)
	end
	local _, hum, root = getCharacter()
	if hum and not State.Fly then
		hum.PlatformStand = hover.Stand
	end
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

-- Starts the hover at a safe distance from the entity. Returns true, or false with a reason.
local function floatAbove(target)
	local targetRoot, reason = resolveTarget(target)
	if not targetRoot then
		return false, reason
	end
	local char, hum, root = getCharacter()
	if not char or not hum or not root or hum.Health <= 0 then
		return false, "Your character is not ready"
	end

	prepareSearch()
	local base = flatUnit(-targetRoot.CFrame.LookVector) or Vector3.new(1, 0, 0)
	local hover = {
		Target = target,
		Direction = base,
		Hide = State.ClearView,
		Rise = 0,
		Stand = hum.PlatformStand,
		Touch = {},
		Hidden = {},
		Eye = nil,
	}
	-- With Hide, prefer a side where walls or the ceiling block the entity's view of your head and body.
	-- Without it, prefer a side with a clear view. If no side fits, the spot behind it is used.
	for _, angle in ipairs(TP_ANGLES) do
		hover.Direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(base)
		local _, eye, center = hoverPose(hover)
		local seen = hasSight(eye, center) or hasSight(eye - Vector3.new(0, 3, 0), center)
		if (hover.Hide and not seen) or (not hover.Hide and seen) then
			break
		end
		hover.Direction = base
	end

	Bring.Hover = hover
	stepNoclip()
	stepHover()
	return true
end

local function onTeleportPressed()
	if TeleportBusy or Bring.Running then
		return
	end
	if Xmas.Running then
		notify("Stop the Christmas auto first")
		return
	end
	local target = SelectedEntity
	if not target then
		notify("Pick an entity from the list")
		return
	end
	TeleportBusy = true
	local ok, err = pcall(function()
		releaseHeld()
		notify("Teleporting to " .. target.Name, true)
		local landed, message = landNear(target, State.TpDistance)
		if landed then
			task.spawn(function()
				RunService.RenderStepped:Wait()
				pcall(aimCamera, target)
			end)
		end
		notify(message)
	end)
	TeleportBusy = false
	if not ok then
		warn("[Backrooms] " .. tostring(err))
		notify("Teleport failed")
	end
end

local function onReturnPressed()
	if Bring.Running then
		Bring.Token += 1
		return
	end
	if not ReturnCFrame then
		notify("No saved spot yet")
		return
	end
	local _, hum, root = getCharacter()
	if not hum or not root or hum.Health <= 0 then
		notify("Your character is not ready")
		return
	end
	pcall(releaseHeld)
	root.CFrame = ReturnCFrame
	root.AssemblyLinearVelocity = Vector3.zero
	ReturnCFrame = nil
	notify("Back at your saved spot")
end

-- Drawn for a phone in landscape (832x440), and scaled to other screens from there.
local WINDOW_WIDTH, WINDOW_HEIGHT = 580, 344
local SIDEBAR_WIDTH = 164
local TITLE_HEIGHT = 54
local FOOTER_HEIGHT = 26

local Window = create("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT),
	BackgroundColor3 = WHITE,
	Active = true,
	Parent = ScreenGui,
})
corner(Window, 18)
create("UIGradient", { Color = ColorSequence.new(THEME.Window, THEME.WindowLow), Rotation = 90, Parent = Window })
create("UIGradient", {
	Color = ColorSequence.new(THEME.Accent, THEME.AccentLow),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 0.05),
	}),
	Rotation = 35,
	Parent = stroke(Window, WHITE, 0, 1.5),
})

-- Building blocks of the window. One table to stay under the Luau 200 local limit.
local UI = {
	Scale = create("UIScale", { Parent = Window }),
	Subtitle = nil, -- the line under the title
	Marker = nil, -- the pill behind the open tab
	TabStep = 36,
	-- Sidebar order, icon, the line under the title while the tab is open, and a badge.
	TabInfo = {
		{ "ESP", "👁️", "See entities, items and doors through walls" },
		{ "Entity achievements", "📸", "Get every entity into your Album" },
		{ "Christmas 2026", "🎄", "The Festive Quest, done for you", "NEW" },
		{ "Server hop finder", "🌐", "Search other servers for an entity" },
		{ "Movement", "🏃", "Speed, flight and walls" },
		{ "Visuals", "💡", "Light and camera" },
		{ "Misc", "⚙️", "Small helpers and the off switch" },
	},
}

function UI.fit()
	local cam = workspace.CurrentCamera
	local view = cam and cam.ViewportSize or Vector2.new(832, 440)
	return math.clamp(math.min(view.X / 832, view.Y / 440), 0.6, 1.4)
end
UI.Scale.Scale = UI.fit()
if workspace.CurrentCamera then
	track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		UI.Scale.Scale = UI.fit()
	end))
end

function UI.gradient(parent, rotation)
	return create("UIGradient", {
		Color = ColorSequence.new(THEME.Accent, THEME.AccentLow),
		Rotation = rotation or 0,
		Parent = parent,
	})
end

function UI.isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Gives a little under the finger.
function UI.press(button)
	local scale = create("UIScale", { Parent = button })
	button.InputBegan:Connect(function(input)
		if UI.isPress(input) then
			tween(scale, { Scale = 0.97 }, 0.08)
		end
	end)
	button.InputEnded:Connect(function(input)
		if UI.isPress(input) then
			tween(scale, { Scale = 1 }, 0.15)
		end
	end)
end

function UI.card(parent, order, height, className)
	local card = create(className or "Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = THEME.Surface,
		BackgroundTransparency = 0.2,
		LayoutOrder = order,
		Parent = parent,
	})
	corner(card, 12)
	stroke(card, THEME.Stroke, 0.55)
	if className == "TextButton" then
		card.AutoButtonColor = false
		card.Text = ""
		UI.press(card)
	end
	return card
end

function UI.label(parent, props)
	local label = create("TextLabel", {
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = THEME.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for key, value in pairs(props) do
		label[key] = value
	end
	label.Parent = parent
	return label
end

function UI.page(parent, scrolling)
	local page = create(scrolling and "ScrollingFrame" or "Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	if scrolling then
		page.ScrollBarThickness = 3
		page.ScrollBarImageColor3 = THEME.Accent
		page.ScrollBarImageTransparency = 0.4
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.CanvasSize = UDim2.new()
	end
	pad(page, 2, scrolling and 9 or 2, 2, 6)
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})
	return page
end

-- Faint wallpaper, and a tube light under the title that flickers now and then.
do
	local paper = create("Frame", {
		Name = "Wallpaper",
		Position = UDim2.fromOffset(0, TITLE_HEIGHT),
		Size = UDim2.new(1, 0, 1, -(TITLE_HEIGHT + 18)),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = Window,
	})
	for x = 14, WINDOW_WIDTH, 44 do
		create("Frame", {
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.new(0, 20, 1, 0),
			BackgroundColor3 = THEME.Accent,
			BackgroundTransparency = 0.975,
			Parent = paper,
		})
	end
	local glow = create("Frame", {
		Name = "Glow",
		Position = UDim2.fromOffset(0, TITLE_HEIGHT),
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = THEME.Accent,
		Parent = Window,
	})
	create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.88, 1), Parent = glow })
	local tube = create("Frame", {
		Name = "Tube",
		Position = UDim2.fromOffset(20, TITLE_HEIGHT - 1),
		Size = UDim2.new(1, -40, 0, 2),
		BackgroundColor3 = WHITE,
		Parent = Window,
	})
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, THEME.Accent), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 250, 228)),
			ColorSequenceKeypoint.new(1, THEME.Accent),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = tube,
	})
	task.spawn(function()
		while Running do
			task.wait(math.random(8, 18))
			for _, dim in ipairs(Window.Visible and { 0.75, 0.15, 0.6, 0 } or {}) do
				tube.BackgroundTransparency = dim
				glow.BackgroundTransparency = dim
				task.wait(0.06)
			end
		end
	end)
end

local TitleBar = create("Frame", {
	Name = "TitleBar",
	Size = UDim2.new(1, 0, 0, TITLE_HEIGHT),
	BackgroundTransparency = 1,
	Active = true,
	Parent = Window,
})
do
	local logo = create("Frame", {
		Name = "Logo",
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = WHITE,
		Parent = TitleBar,
	})
	corner(logo, 11)
	UI.gradient(logo, 45)
	UI.label(logo, { Size = UDim2.fromScale(1, 1), Text = "👻", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })
	-- As wide as its text, so the gradient runs over the letters.
	local title = UI.label(TitleBar, {
		Name = "Title",
		Position = UDim2.fromOffset(58, 9),
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "Phantom Hub - Backrooms",
		TextColor3 = WHITE,
		Font = Enum.Font.GothamBlack,
		TextSize = 17,
	})
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 240, 200)),
			ColorSequenceKeypoint.new(1, THEME.Accent),
		}),
		Parent = title,
	})
	UI.Subtitle = UI.label(TitleBar, {
		Name = "Subtitle",
		Position = UDim2.fromOffset(58, 29),
		Size = UDim2.new(1, -110, 0, 14),
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
	})
end

local HideButton = create("TextButton", {
	Name = "Hide",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 12),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = THEME.SurfaceLight,
	AutoButtonColor = false,
	Modal = true,
	Text = "–",
	TextColor3 = THEME.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	Parent = TitleBar,
})
corner(HideButton, 10)
stroke(HideButton, THEME.Stroke, 0.4)
UI.press(HideButton)

do
	local LINK_TEXT = 'Join the Discord: <font color="' .. LINK_COLOR .. '"><u>' .. DISCORD_INVITE .. "</u></font>"
	local Footer = create("TextButton", {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		RichText = true,
		Text = LINK_TEXT,
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		Parent = Window,
	})
	local footerId = 0
	Footer.MouseButton1Click:Connect(function()
		local copied = setClipboard ~= nil and pcall(setClipboard, DISCORD_INVITE)
		footerId += 1
		local id = footerId
		Footer.Text = copied and "Discord link copied" or "Copy failed"
		task.delay(2, function()
			if id == footerId and Footer.Parent then
				Footer.Text = LINK_TEXT
			end
		end)
	end)
end

-- Scrolls when the tabs outgrow a short screen.
local Sidebar = create("ScrollingFrame", {
	Name = "Sidebar",
	Position = UDim2.fromOffset(10, TITLE_HEIGHT + 10),
	Size = UDim2.new(0, SIDEBAR_WIDTH - 10, 1, -(TITLE_HEIGHT + FOOTER_HEIGHT + 12)),
	BackgroundTransparency = 1,
	ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.fromOffset(0, #UI.TabInfo * UI.TabStep - 4),
	Parent = Window,
})
UI.Marker = create("Frame", {
	Name = "Marker",
	Size = UDim2.new(1, 0, 0, UI.TabStep - 4),
	BackgroundColor3 = WHITE,
	Parent = Sidebar,
})
corner(UI.Marker, 11)
UI.gradient(UI.Marker, 15)

local PageHolder = create("Frame", {
	Name = "Pages",
	Position = UDim2.fromOffset(SIDEBAR_WIDTH + 10, TITLE_HEIGHT + 8),
	Size = UDim2.new(1, -(SIDEBAR_WIDTH + 18), 1, -(TITLE_HEIGHT + FOOTER_HEIGHT + 8)),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Parent = Window,
})

local Tabs = {}
local ActiveTab = nil

local function selectTab(name)
	ActiveTab = name
	for tabName, tab in pairs(Tabs) do
		local active = tabName == name
		tab.Page.Visible = active
		tween(tab.Label, { TextColor3 = active and THEME.AccentDark or THEME.SubText })
	end
	local tab = Tabs[name]
	UI.Subtitle.Text = tab.Hint
	tween(UI.Marker, { Position = UDim2.fromOffset(0, tab.Top) }, 0.2)
	tab.Page.Position = UDim2.fromOffset(0, 12)
	tween(tab.Page, { Position = UDim2.new() }, 0.2)
	if tab.OnOpen then
		task.spawn(tab.OnOpen)
	end
end

local function makeTab(name, scrolling)
	local index, info
	for i, entry in ipairs(UI.TabInfo) do
		if entry[1] == name then
			index, info = i, entry
		end
	end
	local top = (index - 1) * UI.TabStep
	local button = create("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 0, UI.TabStep - 4),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 2,
		Parent = Sidebar,
	})
	UI.label(button, { Position = UDim2.fromOffset(9, 0), Size = UDim2.new(0, 20, 1, 0), Text = info[2], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center })
	local label = UI.label(button, {
		Name = "Title",
		Position = UDim2.fromOffset(35, 0),
		Size = UDim2.new(1, -37, 1, 0),
		Text = name,
		TextColor3 = THEME.SubText,
		TextSize = 11,
	})
	if info[4] then
		local badge = create("Frame", {
			Name = "Badge",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			Size = UDim2.fromOffset(25, 13),
			BackgroundColor3 = THEME.Danger,
			Parent = button,
		})
		corner(badge, 6)
		UI.label(badge, { Size = UDim2.fromScale(1, 1), Text = info[4], TextColor3 = WHITE, TextSize = 8, TextXAlignment = Enum.TextXAlignment.Center })
	end

	local page = UI.page(PageHolder, scrolling)
	page.Visible = false
	local tab = {
		Label = label,
		Page = page,
		Scroller = scrolling and page or nil,
		Hint = info[3],
		Top = top,
		Order = 0,
		OnOpen = nil,
	}
	Tabs[name] = tab
	button.MouseButton1Click:Connect(function()
		selectTab(name)
	end)
	return tab
end

-- Two halves of one tab with a switch between them. Each half works like a tab of its own.
function UI.split(tab, ...)
	local bar = UI.card(tab.Page, 0, 32)
	local pill = create("Frame", { Size = UDim2.new(0.5, -6, 1, -6), BackgroundColor3 = WHITE, Parent = bar })
	corner(pill, 9)
	UI.gradient(pill, 15)
	local area = create("Frame", { Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, LayoutOrder = 1, Parent = tab.Page })
	local halves = {}
	local function show(index)
		tween(pill, { Position = UDim2.new((index - 1) / 2, 3, 0, 3) }, 0.2)
		for i, half in ipairs(halves) do
			half.Page.Visible = i == index
			tween(half.Label, { TextColor3 = i == index and THEME.AccentDark or THEME.SubText })
		end
	end
	for index, name in ipairs({ ... }) do
		local button = create("TextButton", {
			Name = name,
			Position = UDim2.fromScale((index - 1) / 2, 0),
			Size = UDim2.fromScale(0.5, 1),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = name,
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			ZIndex = 2,
			Parent = bar,
		})
		local scrolling = index == 2
		local page = UI.page(area, scrolling)
		halves[index] = { Label = button, Page = page, Scroller = scrolling and page or nil, Order = 0 }
		button.MouseButton1Click:Connect(function()
			show(index)
		end)
	end
	show(1)
	return halves[1], halves[2]
end

local Handlers = {}
local Refreshers = {}

local function setToggle(key, value)
	if State[key] == value then
		return
	end
	State[key] = value
	local handler = Handlers[key]
	if handler then
		local ok, err = pcall(handler, value)
		if not ok then
			warn("[Backrooms] " .. tostring(err))
		end
	end
	local refresh = Refreshers[key]
	if refresh then
		refresh()
	end
	saveConfig()
end

local function addSection(tab, text)
	tab.Order += 1
	return UI.label(tab.Page, {
		Size = UDim2.new(1, 0, 0, 18),
		Text = string.upper(text),
		TextColor3 = THEME.Accent,
		Font = Enum.Font.GothamBlack,
		TextSize = 10,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		LayoutOrder = tab.Order,
	})
end

local function addNote(tab, text)
	tab.Order += 1
	return UI.label(tab.Page, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextWrapped = true,
		LayoutOrder = tab.Order,
	})
end

-- hint is a second, smaller line that says what the switch does.
local function addToggle(tab, text, key, handler, hint)
	tab.Order += 1
	local row = UI.card(tab.Page, tab.Order, hint and 46 or 38, "TextButton")
	row.Name = key
	UI.label(row, {
		Name = "Title",
		Position = UDim2.fromOffset(14, hint and 7 or 0),
		Size = UDim2.new(1, -78, 0, hint and 17 or 38),
		Text = text,
	})
	if hint then
		UI.label(row, {
			Name = "Hint",
			Position = UDim2.fromOffset(14, 24),
			Size = UDim2.new(1, -78, 0, 14),
			Text = hint,
			TextColor3 = THEME.SubText,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end

	local switch = create("Frame", {
		Name = "Switch",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -13, 0.5, 0),
		Size = UDim2.fromOffset(42, 23),
		BackgroundColor3 = THEME.Track,
		Parent = row,
	})
	corner(switch, 12)
	local fill = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = switch })
	corner(fill, 12)
	UI.gradient(fill)
	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(17, 17),
		BackgroundColor3 = THEME.Knob,
		ZIndex = 2,
		Parent = switch,
	})
	corner(knob, 9)

	Handlers[key] = handler
	Refreshers[key] = function()
		local on = State[key]
		tween(fill, { BackgroundTransparency = on and 0 or 1 })
		tween(knob, { Position = UDim2.new(0, on and 30 or 12, 0.5, 0) })
	end
	Refreshers[key]()
	row.MouseButton1Click:Connect(function()
		setToggle(key, not State[key])
	end)
end

-- Small switches, two per line: { text, key, handler, color }. The dot shows the color used on the map.
function UI.chips(tab, chips)
	tab.Order += 1
	local lines = math.ceil(#chips / 2)
	local grid = create("Frame", {
		Size = UDim2.new(1, 0, 0, lines * 40 - 6),
		BackgroundTransparency = 1,
		LayoutOrder = tab.Order,
		Parent = tab.Page,
	})
	create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -3, 0, 34),
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for index, chip in ipairs(chips) do
		local text, key, handler, color = table.unpack(chip)
		local button = UI.card(grid, index, 34, "TextButton")
		button.Name = key
		local outline = button:FindFirstChildOfClass("UIStroke")
		local dot = create("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(9, 9),
			BackgroundColor3 = color,
			Parent = button,
		})
		corner(dot, 5)
		local label = UI.label(button, {
			Name = "Title",
			Position = UDim2.fromOffset(30, 0),
			Size = UDim2.new(1, -36, 1, 0),
			Text = text,
			TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Handlers[key] = handler
		Refreshers[key] = function()
			local on = State[key]
			tween(button, { BackgroundColor3 = on and THEME.SurfaceLight or THEME.Surface })
			tween(outline, { Color = on and color or THEME.Stroke, Transparency = on and 0.1 or 0.55 })
			tween(dot, { BackgroundTransparency = on and 0 or 0.6 })
			tween(label, { TextColor3 = on and THEME.Text or THEME.SubText })
		end
		Refreshers[key]()
		button.MouseButton1Click:Connect(function()
			setToggle(key, not State[key])
		end)
	end
	return grid
end

local function addSlider(tab, text, key, suffix)
	local range = RANGES[key]
	tab.Order += 1
	local row = UI.card(tab.Page, tab.Order, 50)
	row.Name = key
	UI.label(row, { Name = "Title", Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -110, 0, 16), Text = text })
	local valueLabel = UI.label(row, {
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 7),
		Size = UDim2.fromOffset(80, 16),
		TextColor3 = THEME.Accent,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local bar = create("Frame", {
		Position = UDim2.fromOffset(16, 33),
		Size = UDim2.new(1, -32, 0, 6),
		BackgroundColor3 = THEME.Track,
		Parent = row,
	})
	corner(bar, 3)
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, Parent = bar })
	corner(fill, 3)
	UI.gradient(fill)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = THEME.Knob,
		ZIndex = 2,
		Parent = bar,
	})
	corner(knob, 8)
	local hitbox = create("TextButton", {
		Position = UDim2.fromOffset(0, 20),
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 3,
		Parent = row,
	})

	local function render()
		local alpha = (State[key] - range[1]) / (range[2] - range[1])
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.fromScale(alpha, 0.5)
		valueLabel.Text = tostring(State[key]) .. suffix
	end

	local function setFromX(x)
		local width = bar.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local alpha = math.clamp((x - bar.AbsolutePosition.X) / width, 0, 1)
		local steps = math.floor(alpha * (range[2] - range[1]) / range[3] + 0.5)
		local value = math.clamp(range[1] + steps * range[3], range[1], range[2])
		if value ~= State[key] then
			State[key] = value
			render()
		end
	end

	local dragging = false
	local dragInput = nil
	hitbox.InputBegan:Connect(function(input)
		if not UI.isPress(input) then
			return
		end
		dragging = true
		dragInput = input.UserInputType == Enum.UserInputType.Touch and input or nil
		if tab.Scroller then
			tab.Scroller.ScrollingEnabled = false
		end
		tween(knob, { Size = UDim2.fromOffset(20, 20) })
		setFromX(input.Position.X)
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				if tab.Scroller then
					tab.Scroller.ScrollingEnabled = true
				end
				tween(knob, { Size = UDim2.fromOffset(16, 16) })
				conn:Disconnect()
				saveConfig()
			end
		end)
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local valid = (dragInput ~= nil and input == dragInput)
			or (dragInput == nil and input.UserInputType == Enum.UserInputType.MouseMovement)
		if valid then
			setFromX(input.Position.X)
		end
	end))
	render()
end

-- Left color, right color, text color.
local BUTTON_STYLES = {
	accent = { THEME.Accent, THEME.AccentLow, THEME.AccentDark },
	danger = { Color3.fromRGB(242, 88, 82), Color3.fromRGB(196, 44, 62), WHITE },
	plain = { THEME.SurfaceLight, THEME.SurfaceLight, THEME.Text },
}

function UI.paint(button, style, text)
	local colors = BUTTON_STYLES[style]
	button.Fill.UIGradient.Color = ColorSequence.new(colors[1], colors[2])
	button.Title.TextColor3 = colors[3]
	button.Title.Text = text
end

-- The text is a child, because a gradient colors its own object's text too.
local function styledButton(style, text, parent)
	local button = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = parent,
	})
	local fill = create("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = button })
	corner(fill, 12)
	create("UIGradient", { Rotation = 15, Parent = fill })
	if style == "plain" then
		stroke(fill, THEME.Stroke, 0.3)
	end
	UI.label(button, {
		Name = "Title",
		Size = UDim2.fromScale(1, 1),
		Font = style == "plain" and Enum.Font.GothamBold or Enum.Font.GothamBlack,
		TextSize = style == "plain" and 12 or 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	UI.press(button)
	UI.paint(button, style, text)
	return button
end

local function addButton(tab, text, style)
	tab.Order += 1
	local button = styledButton(style, text, tab.Page)
	button.LayoutOrder = tab.Order
	return button
end

-- specs are { text, style, share of the width }.
local function addButtonRow(tab, specs)
	tab.Order += 1
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		LayoutOrder = tab.Order,
		Parent = tab.Page,
	})
	local total = 0
	for _, spec in ipairs(specs) do
		total += spec[3]
	end
	local gaps, left = 6 * (#specs - 1), 0
	local buttons = {}
	for index, spec in ipairs(specs) do
		local share = spec[3] / total
		local button = styledButton(spec[2], spec[1], row)
		button.Size = UDim2.new(share, -gaps * share, 1, 0)
		button.Position = UDim2.new(left, 6 * (index - 1) - gaps * left, 0, 0)
		left += share
		buttons[index] = button
	end
	return table.unpack(buttons)
end

-- A list that fills the rest of its page, with the line it shows while it is empty.
function UI.list(tab, used, emptyText)
	tab.Order += 1
	local list = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -used),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.Accent,
		ScrollBarImageTransparency = 0.4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		LayoutOrder = tab.Order,
		Parent = tab.Page,
	})
	pad(list, 1, 8, 1, 2)
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local empty = UI.label(list, {
		Size = UDim2.new(1, 0, 0, 34),
		Text = emptyText,
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = -1,
	})
	return list, empty
end

-- One line of a list you pick from.
function UI.row(list, text, onPick)
	local button = UI.card(list, 0, 34, "TextButton")
	local dot = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 13, 0.5, 0),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = THEME.Track,
		Parent = button,
	})
	corner(dot, 4)
	local row = {
		Button = button,
		Outline = button:FindFirstChildOfClass("UIStroke"),
		Dot = dot,
		Name = UI.label(button, {
			Name = "Title",
			Position = UDim2.fromOffset(30, 0),
			Size = UDim2.new(1, -160, 1, 0),
			Text = text,
			TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
		Status = UI.label(button, {
			Name = "Status",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -13, 0, 0),
			Size = UDim2.new(0, 120, 1, 0),
			RichText = true,
			TextColor3 = THEME.SubText,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),
	}
	button.MouseButton1Click:Connect(onPick)
	return row
end

function UI.pick(row, picked)
	row.Outline.Color = picked and THEME.Accent or THEME.Stroke
	row.Outline.Transparency = picked and 0 or 0.55
	row.Name.TextColor3 = picked and THEME.Accent or THEME.Text
end

local VisualsTab = makeTab("Visuals", true)
addSection(VisualsTab, "Lighting")
addToggle(VisualsTab, "Fullbright", "Fullbright", onFullbright, "Daylight in every room")
addToggle(VisualsTab, "No Fog", "NoFog", onNoFog, "Clears the haze in the distance")
addSection(VisualsTab, "Camera")
addToggle(VisualsTab, "Custom FOV", "CustomFov", onCustomFov, "Uses the field of view below")
addSlider(VisualsTab, "Field of view", "FovValue", "")
addToggle(VisualsTab, "First Person", "FirstPerson", onFirstPerson, "Locks the camera to your eyes")
addToggle(VisualsTab, "No Camera Sway", "NoSway", onNoSway, "Keeps the view steady while you walk")

local MovementTab = makeTab("Movement", true)
addSection(MovementTab, "Walking")
addToggle(MovementTab, "Speed", "Speed", onSpeed, "Uses the walk speed below")
addSlider(MovementTab, "Walk speed", "SpeedValue", "")
addToggle(MovementTab, "Infinite Jump", "InfJump", nil, "Jump again while you are in the air")
addSection(MovementTab, "Flight")
addToggle(MovementTab, "Fly", "Fly", onFly, "UP and DOWN on screen, or Space and Ctrl")
addSlider(MovementTab, "Fly speed", "FlySpeed", "")
addToggle(MovementTab, "Noclip", "Noclip", onNoclip, "Walk through walls")

local EspTab = makeTab("ESP", true)
do
	addSection(EspTab, "Show on the map")
	UI.chips(EspTab, {
		{ "Players", "PlayerESP", syncESP, ESP_COLORS.Player },
		{ "Entities", "EntityESP", syncESP, ESP_COLORS.Entity },
		{ "All items", "ItemESP", function(on)
			for _, key in ipairs(ItemKinds.ItemSwitches) do
				State[key] = on
				Refreshers[key]()
			end
			syncESP()
		end, THEME.Accent },
		{ "Doors", "DoorESP", syncESP, ItemKinds.Info.Door.Color },
	})
	-- "All items" and the single switches keep each other in step.
	local function onItemSwitch()
		State.ItemESP = true
		for _, key in ipairs(ItemKinds.ItemSwitches) do
			State.ItemESP = State.ItemESP and State[key]
		end
		Refreshers.ItemESP()
		syncESP()
	end
	addSection(EspTab, "Points of interest")
	local function onPoints()
		ItemKinds.Points.watch()
		syncESP()
	end
	local switches = UI.chips(EspTab, {
		{ "Still to find", "PointESP", onPoints, ItemKinds.Info.Point.Color },
		{ "Already found", "PointFoundESP", onPoints, ItemKinds.Info.PointFound.Color },
	})
	-- TP shares their line.
	local line = create("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		LayoutOrder = switches.LayoutOrder,
		Parent = EspTab.Page,
	})
	switches.Size = UDim2.new(1, -70, 1, 0)
	switches.Parent = line
	local tp = styledButton("accent", "TP", line)
	tp.Position = UDim2.new(1, -64, 0, 0)
	tp.Size = UDim2.fromOffset(64, 34)
	ItemKinds.Points.Button = tp
	ItemKinds.Points.Note = addNote(EspTab, ItemKinds.Points.Hint)
	addSection(EspTab, "One item at a time")
	local items = {}
	for _, kind in ipairs({ "HotelTicket", "ClarkWeapon", "Dice", "VendingMachine", "EvilDuck", "WinterfestDecoration", "Other" }) do
		local info = ItemKinds.Info[kind]
		table.insert(items, { info.Label or "Other items", info.Switch, onItemSwitch, info.Color })
	end
	UI.chips(EspTab, items)
	addSection(EspTab, "Rest of the map")
	UI.chips(EspTab, {
		{ "Picture spots", "PictureESP", syncESP, ItemKinds.Info.PictureSpot.Color },
		{ "Light switches", "SwitchESP", syncESP, ItemKinds.Info.Lightswitch.Color },
		{ "Mirror", "MirrorESP", syncESP, ItemKinds.Info.Mirror.Color },
	})
	addSection(EspTab, "Warning")
	addToggle(EspTab, "Entity Alert", "EntityAlert", updateAlert, "Shows the nearest entity at the top")
	addSlider(EspTab, "Alert range", "AlertRange", "m")
end

local EntitiesTab = makeTab("Entity achievements", false)
local PictureButton, EntityCount, EntityList, EntityEmpty
do
	local entities, settings = UI.split(EntitiesTab, "Entities", "Picture settings")
	local teleport, back
	PictureButton, teleport, back = addButtonRow(entities, {
		{ "Auto take picture", "accent", 2 },
		{ "Teleport", "plain", 1 },
		{ "Return", "plain", 1 },
	})
	teleport.MouseButton1Click:Connect(onTeleportPressed)
	back.MouseButton1Click:Connect(onReturnPressed)
	EntityCount = addSection(entities, "Entities")
	EntityList, EntityEmpty = UI.list(entities, 66, "No entities found yet")

	addToggle(settings, "Auto shutter", "AutoShot", nil, "Takes the shot for you")
	addToggle(settings, "Clear view", "ClearView", nil, "Hides walls on your screen during the shot")
	addSlider(settings, "Safe distance", "SafeDistance", "m")
	addSlider(settings, "Photo window", "PhotoWindow", "s")
	addSlider(settings, "Teleport distance", "TpDistance", "m")
	addToggle(settings, "Pull to camera", "PullToCamera", nil, "Risky, this one can get you kicked")
end

Xmas.Tab = makeTab("Christmas 2026", true)
do
	Xmas.Tab.Order += 1
	local card = UI.card(Xmas.Tab.Page, Xmas.Tab.Order, 82)
	Xmas.Count = UI.label(card, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -150, 0, 18), Font = Enum.Font.GothamBlack, TextSize = 14 })
	Xmas.Reward = UI.label(card, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 10),
		Size = UDim2.fromOffset(130, 18),
		TextColor3 = THEME.Accent,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local bar = create("Frame", {
		Position = UDim2.fromOffset(14, 34),
		Size = UDim2.new(1, -28, 0, 8),
		BackgroundColor3 = THEME.Track,
		Parent = card,
	})
	corner(bar, 4)
	Xmas.Bar = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, Parent = bar })
	corner(Xmas.Bar, 4)
	UI.gradient(Xmas.Bar)
	Xmas.Status = UI.label(card, {
		Position = UDim2.fromOffset(14, 50),
		Size = UDim2.new(1, -28, 0, 30),
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	Xmas.Button, Xmas.GoTreeButton, Xmas.GoDecoButton = addButtonRow(Xmas.Tab, {
		{ "Auto do event", "accent", 3 },
		{ "Go to tree", "plain", 2 },
		{ "Go to decoration", "plain", 2.6 },
	})
	addToggle(Xmas.Tab, "Decoration ESP", "XmasESP", syncESP, "Marks the next decoration and the tree")
	addSection(Xmas.Tab, "All " .. Xmas.Total .. " decorations")
end

-- Server hop finder: hops public servers of this game until the chosen entity shows up.
-- Before each hop the script queues itself with queue_on_teleport, so it starts on its own
-- in the next server and keeps looking. The hunt is also saved to a file, so an autoexec copy
-- of the script picks it up too.
local Hunt = {
	-- The same URL as the README's loadstring, so a hop reloads this script and not an older copy.
	ScriptUrl = "https://raw.githubusercontent.com/playertatrer-bot/unseen-liminality/main/ul.lua",
	StateFile = "Backrooms_hunt.json",
	KnownFile = "Backrooms_npcs.json",
	ScanTime = 12, -- seconds to look around each server before hopping on
	Fresh = 180, -- seconds a saved hunt stays resumable, so an old one never restarts by surprise
	State = nil, -- { Target, Match, Loose, Key, Id, Active, Visited = { job ids }, Hops, Updated }
	Known = {}, -- every entity name seen in any server, saved to KnownFile
	Rows = {},
	Busy = false, -- a hop is in progress
	Failed = false, -- the last teleport failed
	Queued = false, -- this server already queued the script for the next one
	AliasMap = {}, -- normalized name -> wiki name, built from Seeds

	-- Every entity on the Unseen Liminality wiki: 15 in the game, then the upcoming
	-- and private server ones. Seen is the model name your game uses, from your clip.
	-- Also holds other likely model names. Names learned in new servers get added on top.
	Seeds = {
		{ Name = "Archibald Leland Sutter Still Life", Seen = "LampMan", Also = { "Archibald", "LampStillLife" } },
		{ Name = "The Misremembered", Seen = "Misremembered", Also = {} },
		{ Name = "The Misprint", Also = { "Misprint", "MisPaint" } },
		{ Name = "Still Life", Seen = "StillLife", Also = {} },
		{ Name = "The Caroler", Also = { "Caroler", "Carolers" } },
		{ Name = "The Mimic", Also = { "Mimic", "FakePlayer" } },
		{ Name = "Cap'n Clark", Seen = "Pirate", Also = { "CapnClark", "CaptainClark", "TheCaptain" } },
		{ Name = "The Bellhop", Also = { "Bellhop" } },
		{ Name = "Headhunter", Also = {} },
		{ Name = "The Rolling Giant", Also = { "RollingGiant" } },
		{ Name = "SpongeBob Balloon", Seen = "Bob", Also = { "SpongeBob", "SpongeBobBalloon" } },
		{ Name = "Die Dice", Also = { "DieDice" } },
		{ Name = "Looker", Also = {} },
		{ Name = "The Following Chair", Also = { "FollowingChair" } },
		{ Name = "The Moving Mannequins", Also = { "Mannequin", "Mannequins", "MovingMannequin", "MovingMannequins" } },
		{ Name = "Furniture Crabs", Also = { "FurnitureCrab" } },
		{ Name = "Captain Huss", Also = { "CaptainHuss", "Huss" } },
		{ Name = "Evil SpongeBob Balloon", Also = { "EvilBob", "EvilSpongeBob" } },
		{ Name = "Gubbys", Also = { "Gubby" } },
		{ Name = "Nutcracker", Also = {} },
	},
}

Hunt.Tab = makeTab("Server hop finder", false)
do
	Hunt.Tab.Order += 1
	local line = create("Frame", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		LayoutOrder = Hunt.Tab.Order,
		Parent = Hunt.Tab.Page,
	})
	Hunt.Box = create("TextBox", {
		Size = UDim2.new(0.56, -3, 1, 0),
		BackgroundColor3 = THEME.Surface,
		BackgroundTransparency = 0.2,
		ClearTextOnFocus = false,
		PlaceholderText = "Type or pick an entity",
		PlaceholderColor3 = THEME.SubText,
		Text = "",
		TextColor3 = THEME.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = line,
	})
	corner(Hunt.Box, 12)
	stroke(Hunt.Box, THEME.Stroke, 0.55)
	pad(Hunt.Box, 14, 10, 0, 0)
	Hunt.Button = styledButton("accent", "Server hop to find", line)
	Hunt.Button.Size = UDim2.new(0.44, -3, 1, 0)
	Hunt.Button.Position = UDim2.new(0.56, 3, 0, 0)
	Hunt.Count = addSection(Hunt.Tab, "Entities")
	Hunt.List, Hunt.Empty = UI.list(Hunt.Tab, 66, "No entities seen yet")
end

-- Names match without case, spaces or symbols, so "Lamp Man" finds "LampMan" and "capn clark" finds "Cap'n Clark".
function Hunt.norm(name)
	return string.lower((string.gsub(name, "[^%w]", "")))
end

for _, seed in ipairs(Hunt.Seeds) do
	local key = Hunt.norm(seed.Name)
	Hunt.AliasMap[key] = seed.Name
	Hunt.AliasMap[(string.gsub(key, "^the", ""))] = seed.Name
	if seed.Seen then
		Hunt.AliasMap[Hunt.norm(seed.Seen)] = seed.Name
	end
	for _, alias in ipairs(seed.Also) do
		Hunt.AliasMap[Hunt.norm(alias)] = seed.Name
	end
end

-- Every normalized name that counts as the target. Wiki names bring all their aliases.
-- A typed name that is not on the wiki list matches loosely, by containment.
function Hunt.matchSet(target)
	local key = Hunt.norm(target)
	local owner = Hunt.AliasMap[key]
	if not owner then
		return { [key] = true }, true
	end
	local set = {}
	for alias, name in pairs(Hunt.AliasMap) do
		if name == owner then
			set[alias] = true
		end
	end
	return set, false
end

function Hunt.read(path)
	if not FileAccess then
		return nil
	end
	local ok, data = pcall(function()
		if isfile(path) then
			return HttpService:JSONDecode(readfile(path))
		end
		return nil
	end)
	return ok and data or nil
end

function Hunt.write(path, data)
	if FileAccess then
		pcall(function()
			writefile(path, HttpService:JSONEncode(data))
		end)
	end
end

for _, name in ipairs(Hunt.read(Hunt.KnownFile) or {}) do
	if type(name) == "string" then
		Hunt.Known[name] = true
	end
end

-- Remembers every entity name seen, so the list grows with each server you visit.
function Hunt.learn()
	local added = false
	for obj, source in pairs(Entities) do
		if source == "named" and obj:IsDescendantOf(workspace) and not isPlayerCharacter(obj) and not Hunt.Known[obj.Name] then
			Hunt.Known[obj.Name] = true
			added = true
		end
	end
	if added then
		local names = {}
		for name in pairs(Hunt.Known) do
			table.insert(names, name)
		end
		Hunt.write(Hunt.KnownFile, names)
	end
end

-- The hunted entity in this server, or nil. deep also checks every model in the map by name.
function Hunt.findHere(state, deep)
	local function fits(name)
		local key = Hunt.norm(name)
		if state.Match[key] then
			return true
		end
		return state.Loose and #state.Key >= 4 and string.find(key, state.Key, 1, true) ~= nil
	end
	for obj in pairs(Entities) do
		if obj:IsDescendantOf(workspace) and not isPlayerCharacter(obj) and fits(obj.Name) then
			return obj
		end
	end
	if deep then
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("Model") and fits(obj.Name) and not isPlayerCharacter(obj) then
				return obj
			end
		end
	end
	return nil
end

function Hunt.paint()
	local active = Hunt.State ~= nil and Hunt.State.Active
	UI.paint(Hunt.Button, active and "danger" or "accent", active and "Stop finding" or "Server hop to find")
end

function Hunt.save()
	local state = Hunt.State
	if state then
		state.Updated = os.time()
		Hunt.write(Hunt.StateFile, state)
	end
end

function Hunt.stop(message)
	if Hunt.State then
		Hunt.State.Active = false
		Hunt.save()
	end
	Hunt.State = nil
	GlobalEnv.BackroomsHunt = nil
	Hunt.paint()
	if message then
		notify(message)
	end
end

-- Picks a random public server of this place that has room and was not visited yet.
-- Fails with "error" when the server list does not load, or "full" when every server was visited.
function Hunt.pickServer()
	local visited = { [game.JobId] = true }
	for _, id in ipairs(Hunt.State.Visited) do
		visited[id] = true
	end
	local cursor = nil
	for _ = 1, 5 do
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100%s",
			game.PlaceId,
			cursor and ("&cursor=" .. HttpService:UrlEncode(cursor)) or ""
		)
		local fetched, page = pcall(function()
			return HttpService:JSONDecode(game:HttpGet(url))
		end)
		if not fetched or type(page) ~= "table" or type(page.data) ~= "table" then
			return nil, "error"
		end
		local open = {}
		for _, server in ipairs(page.data) do
			if type(server) == "table" and type(server.id) == "string" and not visited[server.id]
				and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or 0)
			then
				table.insert(open, server.id)
			end
		end
		if #open > 0 then
			return open[math.random(1, #open)]
		end
		if type(page.nextPageCursor) ~= "string" then
			break
		end
		cursor = page.nextPageCursor
	end
	return nil, "full"
end

-- Queues the script for the next server, then teleports. It never gives up on its own:
-- a busy server list gets retried, a failed teleport moves to another server, and once
-- every server was checked it starts over. Only Stop finding ends it.
function Hunt.hop()
	local state = Hunt.State
	if not state or not state.Active or Hunt.Busy then
		return
	end
	Hunt.Busy = true
	table.insert(state.Visited, game.JobId)
	while #state.Visited > 300 do
		table.remove(state.Visited, 1)
	end

	local failures = 0
	while Hunt.State == state and state.Active and Running do
		local serverId, reason = Hunt.pickServer()
		if not serverId then
			failures += 1
			if reason == "full" then
				notify("Checked every server, starting over", true, THEME.Accent)
				table.clear(state.Visited)
				table.insert(state.Visited, game.JobId)
			else
				notify("Server list busy, retrying", true, THEME.Accent)
			end
			task.wait(math.min(3 + failures * 2, 15))
		else
			state.Hops += 1
			Hunt.save()

			if not Hunt.Queued then
				local queue = queue_on_teleport or queueonteleport
					or (syn and syn.queue_on_teleport)
					or (fluxus and fluxus.queue_on_teleport)
				if typeof(queue) == "function" then
					local code = string.format(
						'getgenv().BackroomsHunt = game:GetService("HttpService"):JSONDecode([==[%s]==])\nloadstring(game:HttpGet("%s"))()',
						HttpService:JSONEncode(state),
						Hunt.ScriptUrl
					)
					Hunt.Queued = pcall(queue, code)
				end
				if not Hunt.Queued then
					notify("No queue_on_teleport here, add the script to autoexec", true, THEME.Danger)
					task.wait(3)
				end
			end

			Hunt.Failed = false
			local sent = pcall(function()
				game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, serverId, LocalPlayer)
			end)
			table.insert(state.Visited, serverId)
			local waited = 0
			while sent and waited < 30 and not Hunt.Failed and Hunt.State == state and state.Active and Running do
				task.wait(0.5)
				waited += 0.5
			end
			if Hunt.State == state and state.Active and Running then
				failures += 1
				notify("Teleport failed, trying another server", true, THEME.Accent)
				task.wait(math.min(2 + failures, 10))
			end
		end
	end
	Hunt.Busy = false
end

track(game:GetService("TeleportService").TeleportInitFailed:Connect(function(player)
	if player == LocalPlayer then
		Hunt.Failed = true
	end
end))

-- Looks around this server for ScanTime seconds, then hops on if the entity is not here.
function Hunt.run()
	local state = Hunt.State
	if not state or not state.Active then
		return
	end
	Hunt.paint()
	notify("Finding " .. state.Target, true, THEME.Accent)

	local started = os.clock()
	local nextDeep = started + 3
	local found = nil
	while Running and Hunt.State == state and state.Active and os.clock() - started < Hunt.ScanTime do
		local deep = os.clock() >= nextDeep
		if deep then
			nextDeep = os.clock() + 4
		end
		found = Hunt.findHere(state, deep)
		if found then
			break
		end
		task.wait(0.5)
	end
	if not Running or Hunt.State ~= state or not state.Active then
		return
	end

	if found then
		addEntity(found, "named")
		SelectedEntity = found
		if not State.EntityESP then
			setToggle("EntityESP", true)
		end
		Hunt.stop(nil)
		notify("FOUND!", true, THEME.Accent)
		return
	end
	notify("Not found, server hopping", true, THEME.Accent)
	task.wait(1)
	Hunt.hop()
end

function Hunt.start()
	local target = string.match(Hunt.Box.Text, "^%s*(.-)%s*$") or ""
	if target == "" then
		notify("Pick or type an entity first")
		return
	end
	local match, loose = Hunt.matchSet(target)
	Hunt.State = {
		Target = Hunt.AliasMap[Hunt.norm(target)] or target,
		Match = match,
		Loose = loose,
		Key = Hunt.norm(target),
		Id = HttpService:GenerateGUID(false),
		Active = true,
		Visited = {},
		Hops = 0,
	}
	Hunt.save()
	GlobalEnv.BackroomsHunt = Hunt.State
	task.spawn(Hunt.run)
end

-- Runs on load. Picks up a hunt from the last server, or from the copy this one replaced.
-- carried comes from queue_on_teleport, or from getgenv when the script reloads in the same server.
-- saved is the file. When both hold the same hunt, the file decides, since it records a Stop.
function Hunt.resume()
	local carried = GlobalEnv.BackroomsHunt
	local saved = Hunt.read(Hunt.StateFile)
	local state = nil
	if type(carried) == "table" and type(saved) == "table" and carried.Id == saved.Id then
		if saved.Active == true then
			state = saved
		end
	elseif type(carried) == "table" then
		if carried.Active == true then
			state = carried
		end
	elseif type(saved) == "table" and saved.Active == true
		and type(saved.Updated) == "number" and os.time() - saved.Updated <= Hunt.Fresh
	then
		state = saved -- autoexec copy with nothing carried over
	end
	if not state or type(state.Target) ~= "string" then
		GlobalEnv.BackroomsHunt = nil
		return
	end
	state.Visited = type(state.Visited) == "table" and state.Visited or {}
	state.Hops = tonumber(state.Hops) or 0
	if type(state.Match) ~= "table" or next(state.Match) == nil then
		state.Match, state.Loose = Hunt.matchSet(state.Target)
	end
	state.Key = type(state.Key) == "string" and state.Key or Hunt.norm(state.Target)
	Hunt.State = state
	GlobalEnv.BackroomsHunt = state
	Hunt.Box.Text = state.Target
	-- Starts looking right away. The scan does not need your character, and entities
	-- that load in during the scan still count.
	Hunt.run()
end

function Hunt.refresh()
	if Tabs[ActiveTab] ~= Hunt.Tab or not Window.Visible then
		return
	end
	-- Entities loaded in this server, by wiki name when one matches.
	local here = {}
	local origin = myPosition()
	for obj in pairs(Entities) do
		if obj:IsDescendantOf(workspace) and not isPlayerCharacter(obj) then
			local name = Hunt.AliasMap[Hunt.norm(obj.Name)] or obj.Name
			local root = getRoot(obj)
			local dist = root and (rootPosition(root) - origin).Magnitude or math.huge
			if not here[name] or dist < here[name] then
				here[name] = dist
			end
		end
	end

	-- Every wiki entity, plus learned names that match none of them. Ones in this server go first.
	local names, listed, labels = {}, {}, {}
	for _, seed in ipairs(Hunt.Seeds) do
		listed[seed.Name] = true
		table.insert(names, seed.Name)
		if seed.Seen and Hunt.norm(seed.Seen) ~= string.gsub(Hunt.norm(seed.Name), "^the", "") then
			labels[seed.Name] = seed.Name .. " (" .. seed.Seen .. ")"
		end
	end
	for name in pairs(Hunt.Known) do
		local display = Hunt.AliasMap[Hunt.norm(name)] or name
		if not listed[display] then
			listed[display] = true
			table.insert(names, display)
		end
	end
	table.sort(names, function(a, b)
		local da, db = here[a], here[b]
		if da and db then
			return da < db
		end
		if da or db then
			return da ~= nil
		end
		return string.lower(a) < string.lower(b)
	end)

	local chosenKey = Hunt.norm(Hunt.Box.Text)
	local chosen = Hunt.AliasMap[chosenKey]
	for index, name in ipairs(names) do
		local row = Hunt.Rows[name]
		if not row then
			row = UI.row(Hunt.List, labels[name] or name, function()
				Hunt.Box.Text = name
				Hunt.refresh()
			end)
			Hunt.Rows[name] = row
		end
		local picked = (chosen ~= nil and chosen == name) or Hunt.norm(name) == chosenKey
		row.Button.LayoutOrder = index
		UI.pick(row, picked)
		local dist = here[name]
		row.Status.Text = dist and string.format("here %dm", math.floor(dist)) or ""
		row.Dot.BackgroundColor3 = dist and THEME.Good or THEME.Track
	end
	Hunt.Empty.Visible = #names == 0
	Hunt.Count.Text = string.format("ENTITIES (%d)", #names)
end

Hunt.Tab.OnOpen = Hunt.refresh

Hunt.Button.MouseButton1Click:Connect(function()
	if Hunt.State and Hunt.State.Active then
		Hunt.stop("Stopped finding")
	else
		Hunt.start()
	end
end)

local MiscTab = makeTab("Misc", true)
addSection(MiscTab, "Utility")
addToggle(MiscTab, "Instant Interact", "InstantInteract", onInstantInteract, "No holding down on prompts")
addToggle(MiscTab, "Anti AFK", "AntiAfk", nil, "Stops the kick for standing still")
addSection(MiscTab, "Script")
addNote(MiscTab, "Tap the ghost or press RightShift to show or hide this menu. Settings save on their own.")
local UnloadButton = addButton(MiscTab, "Unload script", "danger")

-- Where the game keeps which entities are in your Album: one attribute per name.
function Bring.album()
	local data = LocalPlayer:FindFirstChild("PlayerData")
	local stats = data and data:FindFirstChild("Stats")
	return stats and stats:FindFirstChild("Entities")
end

local EntityRows = {}

local function paintSelection()
	for ent, row in pairs(EntityRows) do
		UI.pick(row, ent == SelectedEntity)
	end
end

local function refreshEntityList()
	if Tabs[ActiveTab] ~= EntitiesTab or not Window.Visible then
		return
	end

	local origin = myPosition()
	local entries = {}
	local count = 0
	for ent, source in pairs(Entities) do
		if source == "named" and ent:IsDescendantOf(workspace) and not isPlayerCharacter(ent) then
			local root = getRoot(ent)
			if root then
				count += 1
				entries[count] = { Entity = ent, Distance = (rootPosition(root) - origin).Magnitude }
			end
		end
	end
	table.sort(entries, function(a, b)
		return a.Distance < b.Distance
	end)

	local album = Bring.album()
	local seen = {}
	for index, entry in ipairs(entries) do
		local ent = entry.Entity
		seen[ent] = true
		local row = EntityRows[ent]
		if not row then
			row = UI.row(EntityList, ent.Name, function()
				SelectedEntity = SelectedEntity ~= ent and ent or nil
				paintSelection()
			end)
			EntityRows[ent] = row
		end
		row.Button.LayoutOrder = index
		local holding = Bring.Held and Bring.Held.Entity == ent
		local where = holding and (Bring.Held.Mode == "lock" and "locked" or "held")
			or string.format("%dm", math.floor(entry.Distance))
		local known = album and album:GetAttribute(ent.Name) == true
		row.Status.Text = known and '<font color="#70DE8E">in Album</font>   ' .. where or where
		row.Dot.BackgroundColor3 = known and THEME.Good or ESP_COLORS.Entity
	end
	for ent, row in pairs(EntityRows) do
		if not seen[ent] then
			row.Button:Destroy()
			EntityRows[ent] = nil
		end
	end
	if SelectedEntity and not seen[SelectedEntity] then
		SelectedEntity = nil
	end

	EntityEmpty.Visible = count == 0
	local owned = 0
	for _ in pairs(album and album:GetAttributes() or {}) do
		owned += 1
	end
	EntityCount.Text = string.format("ENTITIES HERE  %d     IN YOUR ALBUM  %d", count, owned)
	paintSelection()
end

EntitiesTab.OnOpen = refreshEntityList

-- One picture of one entity: float above it, lock on, shoot until the game counts it, clean up.
-- The game counts an entity that is on your screen and within 75 studs when the shutter fires, through
-- walls too, unless your Album has it already (its own Camera tool, read on Dec 26 2026). The server
-- answers by setting an attribute with the entity's name on PlayerData.Stats.Entities.
-- Returns a message when something went wrong.
local function shootTarget(target, token)
	local function findCamera(holder)
		if not holder then
			return nil
		end
		for _, child in ipairs(holder:GetChildren()) do
			if child:IsA("Tool") then
				local name = string.lower(child.Name)
				for _, word in ipairs(HOLD.CameraWords) do
					if string.find(name, word, 1, true) then
						return child
					end
				end
			end
		end
		return nil
	end

	local camera = findCamera(LocalPlayer.Character) or findCamera(LocalPlayer:FindFirstChildOfClass("Backpack"))
	if not camera then
		return "You need the game's camera for this"
	end

	-- Equips the camera if needed. True when it is ready to shoot.
	local function cameraReady()
		local char, hum = getCharacter()
		if not char or not hum then
			return false
		end
		if camera.Parent ~= char then
			hum:EquipTool(camera)
			task.wait(0.35)
		end
		return camera.Parent == char and camera.Enabled
	end

	local album = Bring.album()
	local known = album ~= nil and album:GetAttribute(target.Name) == true
	-- The camera's only sound is its shutter. Your own taps go through here too.
	local shutter = false
	local flash = camera:FindFirstChildWhichIsA("Sound", true)
	local watcher = flash and flash.Played:Connect(function()
		shutter = true
	end)

	-- A picture of something the Album already has changes nothing there, so then the shutter is the proof.
	local function counted()
		if album and not known then
			return album:GetAttribute(target.Name) == true
		end
		return shutter
	end

	local message = nil
	local ok, err = pcall(function()
		if releaseHeld() then
			task.wait(0.15)
		end

		local moved, reason = floatAbove(target)
		if not moved then
			message = reason
			return
		end

		task.wait(HOLD.Settle)
		if not Running or token ~= Bring.Token then
			message = "Cancelled"
			return
		end
		local _, hum = getCharacter()
		if not hum or hum.Health <= 0 then
			message = "You died before the shot"
			return
		end
		if not target:IsDescendantOf(workspace) then
			message = target.Name .. " unloaded"
			return
		end

		aimCamera(target)
		if not grabEntity(target, State.PullToCamera and "pull" or "lock") then
			message = target.Name .. " has no body to aim at"
			return
		end
		if State.PullToCamera then
			notify("Ready!", false, THEME.Accent)
		end

		local started = os.clock()
		local nextTry = started
		shutter = false
		while Running and token == Bring.Token and os.clock() - started < State.PhotoWindow do
			local _, alive = getCharacter()
			if not alive or alive.Health <= 0 then
				message = "You died before the shot"
				return
			end
			if counted() then
				notify(known and "Picture taken, your Album already had it" or "Picture taken!", false, THEME.Accent)
				task.wait(HOLD.Grace)
				return
			end
			local held = Bring.Held
			if not held then
				message = target.Name .. " got away"
				return
			end

			-- Auto shutter. The game counts pictures through walls, so a blocked view only delays it.
			local clear = held.Mode == "pull" or held.Clear or os.clock() - started > HOLD.Blocked
			if State.AutoShot and clear and os.clock() >= nextTry then
				if cameraReady() then
					camera:Activate()
					nextTry = os.clock() + HOLD.Confirm
				else
					nextTry = os.clock() + 0.2
				end
			end
			task.wait()
		end
		if token ~= Bring.Token then
			message = "Cancelled"
		else
			message = shutter and "The game did not count the picture" or "No shot taken"
		end
	end)

	if watcher then
		watcher:Disconnect()
	end
	pcall(releaseHeld)
	pcall(stopHover)
	pcall(restoreCleared)
	if not ok then
		warn("[Backrooms] " .. tostring(err))
		message = "Picture failed"
	end
	return message
end

-- Takes a picture of the entity, then sends you back to where you stood.
local function runPicture(target)
	-- While a run is active the button turns into Cancel.
	local function paintButton(running)
		UI.paint(PictureButton, running and "danger" or "accent", running and "Cancel" or "Auto take picture")
	end

	Bring.Running = true
	Bring.Token += 1
	paintButton(true)

	local _, _, startRoot = getCharacter()
	local home = startRoot and startRoot.CFrame
	local message = "Your character is not ready"
	if home then
		notify("Teleporting you to bypass kicks", true, THEME.Accent)
		message = shootTarget(target, Bring.Token)
	end

	Bring.Running = false
	if not Running then
		return
	end
	paintButton(false)

	local _, hum, root = getCharacter()
	if home and hum and root and hum.Health > 0 then
		root.CFrame = home
		root.AssemblyLinearVelocity = Vector3.zero
		message = message and (message .. ", back at your spot") or "Back at your spot"
	end
	notify(message or "Stopped")
	task.spawn(refreshEntityList)
end

PictureButton.MouseButton1Click:Connect(function()
	if Bring.Running then
		Bring.Token += 1
		return
	end
	if TeleportBusy then
		return
	end
	if Xmas.Running then
		notify("Stop the Christmas auto first")
		return
	end
	if not SelectedEntity then
		notify("Pick an entity from the list")
		return
	end
	task.spawn(runPicture, SelectedEntity)
end)

function Xmas.folder()
	return workspace:FindFirstChild("Winterfest")
end

function Xmas.quest()
	local data = LocalPlayer:FindFirstChild("PlayerData")
	local stats = data and data:FindFirstChild("Stats")
	return stats and stats:FindFirstChild("Winterfest")
end

-- How many are delivered, or nil when the event is not in this server.
function Xmas.done()
	local quest = Xmas.quest()
	return quest and Xmas.folder() and (quest:GetAttribute("Decorations") or 0) or nil
end

function Xmas.started()
	local quest = Xmas.quest()
	return quest ~= nil and quest:GetAttribute("QuestStarted") == true
end

-- Title, Description and MinTime of a decoration, from the game's own list. Without the list the longest
-- carry time counts, so a delivery is never too early.
function Xmas.info(index)
	if not Xmas.Data then
		local ok, data = pcall(function()
			return require(game:GetService("ReplicatedStorage").Data.WinterfestDecorations)
		end)
		Xmas.Data = ok and type(data) == "table" and data or {}
	end
	return Xmas.Data[index] or { Title = "Decoration " .. index, Description = "", MinTime = 60 }
end

function Xmas.spawnOf(index)
	local folder = Xmas.folder()
	local spawns = folder and folder:FindFirstChild("DecorationSpawns")
	local part = spawns and spawns:FindFirstChild(tostring(index))
	return part and part:GetPivot().Position
end

-- The prompt of the decoration that is up right now, or nil.
function Xmas.prompt()
	local folder = Xmas.folder()
	local holder = folder and folder:FindFirstChild("Decoration")
	return holder and holder:FindFirstChildWhichIsA("ProximityPrompt", true)
end

-- The decoration you carry, or nil.
function Xmas.held()
	local char = LocalPlayer.Character
	local bag = LocalPlayer:FindFirstChildOfClass("Backpack")
	return char and char:FindFirstChild("Decoration") or bag and bag:FindFirstChild("Decoration")
end

function Xmas.tree()
	local folder = Xmas.folder()
	return folder and folder:FindFirstChild("WinterFestTree")
end

-- The floor in front of the tree, where the game's own path ends, and the way out from the tree there.
function Xmas.front()
	local folder = Xmas.folder()
	local path = folder and folder:FindFirstChild("PathfindPart", true)
	local tree = Xmas.tree()
	if not path or not tree then
		return nil
	end
	return path.Position, flatUnit(path.Position - tree:GetPivot().Position) or Vector3.new(-1, 0, 0)
end

-- Where the carry time is waited out: in the empty space above the tree room's ceiling. In the room another
-- player can knock you over, and that drops the decoration. Needs the room to be loaded.
function Xmas.hideout(floor, out)
	local objects = workspace:FindFirstChild("GameObjects")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { objects and objects:FindFirstChild("Map") or workspace }
	local spot = floor + out * 10 + Vector3.new(0, 4, 0)
	local ceiling = workspace:Raycast(spot, Vector3.new(0, 80, 0), params)
	return ceiling and ceiling.Position + Vector3.new(0, 10, 0) or spot + Vector3.new(0, 18, 0)
end

-- Keeps you at a spot until stop() is true or the time is up. False when you are dead or respawning.
function Xmas.stay(position, seconds, stop)
	local limit = os.clock() + seconds
	repeat
		RunService.Heartbeat:Wait()
		local _, hum, root = getCharacter()
		if not hum or not root or hum.Health <= 0 then
			return false
		end
		root.CFrame = CFrame.new(position) * root.CFrame.Rotation
		root.AssemblyLinearVelocity = Vector3.zero
	until os.clock() >= limit or stop()
	return true
end

function Xmas.say(text)
	Xmas.Step = text
	notify(text, true, THEME.Accent)
end

function Xmas.fire(prompt)
	if typeof(fireproximityprompt) == "function" and pcall(fireproximityprompt, prompt) then
		return
	end
	pcall(function()
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.1)
		prompt:InputHoldEnd()
	end)
end

-- Goes to the decoration that is up and takes it. True once you carry it.
function Xmas.pickup(index, live)
	-- The game puts the next one up a moment after a delivery.
	local limit = os.clock() + 5
	while live() and not Xmas.prompt() and os.clock() < limit do
		task.wait(0.1)
	end
	local prompt = Xmas.prompt()
	if not prompt then
		return false
	end
	Xmas.say(string.format("Getting %s (%d/%d)", Xmas.info(index).Title, index, Xmas.Total))
	local position = rootPosition(prompt.Parent) + Vector3.new(0, 4, 0)
	local function stop()
		return not live() or Xmas.held() ~= nil
	end
	loadArea(position, 3)
	Xmas.stay(position, Xmas.Settle, stop)
	-- The game ignores a prompt it has not drawn yet, so a miss is tried again right away.
	for _ = 1, 6 do
		if stop() then
			break
		end
		if prompt:IsDescendantOf(workspace) then
			task.spawn(Xmas.fire, prompt)
		end
		Xmas.stay(position, 0.7, stop)
	end
	Xmas.Tool, Xmas.PickedAt = Xmas.held(), os.clock()
	return Xmas.Tool ~= nil
end

-- Waits the carry time out in hiding, then steps into the zone. True once the game counted it.
function Xmas.deliver(index, live)
	local floor, out = Xmas.front()
	if not floor then
		return false
	end
	local info = Xmas.info(index)
	local function counted()
		return (Xmas.done() or 0) >= index
	end
	local function stop()
		return not live() or counted() or not Xmas.held()
	end
	-- One you picked up yourself: when is unknown, so the time starts now.
	if Xmas.held() ~= Xmas.Tool then
		Xmas.Tool, Xmas.PickedAt = Xmas.held(), os.clock()
	end
	loadArea(floor, 3)
	local hidden = Xmas.hideout(floor, out)
	local readyAt = Xmas.PickedAt + info.MinTime + 1
	while not stop() and os.clock() < readyAt do
		Xmas.say(string.format("Carrying %s, %ds left (%d/%d)", info.Title, math.ceil(readyAt - os.clock()), index, Xmas.Total))
		Xmas.stay(hidden, math.min(0.5, readyAt - os.clock()), stop)
	end
	-- Every retry steps a little deeper into the zone.
	for try = 0, 4 do
		if stop() then
			break
		end
		Xmas.stay(floor - out * try * 2 + Vector3.new(0, 3, 0), 2.5, stop)
		if not stop() then
			Xmas.stay(hidden, 1, stop)
		end
	end
	local limit = os.clock() + 1
	while not counted() and os.clock() < limit do
		task.wait()
	end
	return counted()
end

-- The whole quest. Returns the message to show at the end.
function Xmas.deliverAll(live)
	local failures = 0 -- in a row
	while live() do
		local done = Xmas.done()
		local floor, out = Xmas.front()
		if not done or not floor then
			return "The Christmas event is not in this server"
		end
		if done >= Xmas.Total then
			return "All " .. Xmas.Total .. " decorations delivered"
		end
		if failures >= 3 then
			return string.format("Decoration %d failed 3 times, try again in another server", done + 1)
		end
		local limit = os.clock() + 20
		repeat
			task.wait()
			local _, hum, root = getCharacter()
			local ready = hum and root and hum.Health > 0
			if not ready and os.clock() > limit then
				return "Your character did not come back"
			end
		until ready or not live()

		local good
		if not Xmas.started() then
			Xmas.say("Starting the quest in the tree room")
			loadArea(floor, 3)
			Xmas.stay(floor + out * 10 + Vector3.new(0, 4, 0), 6, function()
				return not live() or Xmas.started()
			end)
			good = Xmas.started()
		else
			local index = done + 1
			good = (Xmas.held() ~= nil or Xmas.pickup(index, live)) and Xmas.deliver(index, live)
		end
		failures = good and 0 or failures + 1
	end
	return "Stopped"
end

function Xmas.run()
	Xmas.Running = true
	Xmas.Token += 1
	local token = Xmas.Token
	Xmas.paint()
	-- Fly holds you in PlatformStand, and a ragdoll loses the decoration.
	if State.Fly then
		setToggle("Fly", false)
	end
	local before = Xmas.done() or 0
	local _, _, startRoot = getCharacter()
	local home = startRoot and startRoot.CFrame

	local ok, message = pcall(Xmas.deliverAll, function()
		return Running and token == Xmas.Token
	end)
	if not ok then
		warn("[Backrooms] " .. tostring(message))
		message = "Christmas auto failed"
	end

	Xmas.Running = false
	Xmas.Step = nil
	if not Running then
		return
	end
	Xmas.paint()
	local _, hum, root = getCharacter()
	if home and hum and root and hum.Health > 0 then
		root.CFrame = home
		root.AssemblyLinearVelocity = Vector3.zero
	end
	notify(string.format("%s, %d delivered this run", message, (Xmas.done() or before) - before))
end

-- The two manual buttons share one guard, so nothing moves you twice at once.
function Xmas.go(action)
	if Xmas.Running or Bring.Running or TeleportBusy then
		notify("Wait for the current run to finish")
		return
	end
	if not Xmas.done() or not Xmas.front() then
		notify("The Christmas event is not in this server")
		return
	end
	TeleportBusy = true
	local ok, err = pcall(action)
	TeleportBusy = false
	if not ok then
		warn("[Backrooms] " .. tostring(err))
		notify("Teleport failed")
	end
end

function Xmas.goTree()
	notify("Teleporting to the tree", true)
	local floor, out = Xmas.front()
	loadArea(floor, 3)
	local _, hum, root = getCharacter()
	if not hum or not root or hum.Health <= 0 then
		notify("Your character is not ready")
		return
	end
	ReturnCFrame = root.CFrame
	local stand = floor + out * 6 + Vector3.new(0, rootHeight(hum, root) + 0.25, 0)
	root.CFrame = CFrame.lookAt(stand, stand - out)
	root.AssemblyLinearVelocity = Vector3.zero
	notify(Xmas.started() and "At the tree" or "At the tree, this starts the quest", false, THEME.Accent)
end

function Xmas.goDecoration()
	local prompt = Xmas.prompt()
	if Xmas.held() then
		notify("You already carry one, bring it to the tree")
	elseif not Xmas.started() then
		notify("Tap Go to tree first, that starts the quest")
	elseif not prompt then
		notify("No decoration is up right now")
	else
		notify("Teleporting to the decoration", true)
		local target = prompt:FindFirstAncestorOfClass("Model")
		local landed, message = landNear(target, 4)
		if landed then
			pcall(aimCamera, target)
			message = "Pick it up, then bring it to the tree"
		end
		notify(message, false, THEME.Accent)
	end
end

function Xmas.paint()
	UI.paint(Xmas.Button, Xmas.Running and "danger" or "accent", Xmas.Running and "Stop" or "Auto do event")
end

-- One line of the checklist, with the title, hint and carry time from the game's own list.
function Xmas.makeRow(index)
	local info = Xmas.info(index)
	local card = UI.card(Xmas.Tab.Page, 0, 56)
	local badge = create("Frame", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(24, 24), Parent = card })
	corner(badge, 12)
	UI.label(card, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -13, 0, 9),
		Size = UDim2.fromOffset(70, 15),
		Text = string.format("carry %ds", info.MinTime),
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	UI.label(card, {
		Position = UDim2.fromOffset(46, 25),
		Size = UDim2.new(1, -58, 0, 26),
		Text = info.Description,
		TextColor3 = THEME.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	return {
		Card = card,
		Badge = badge,
		Outline = card:FindFirstChildOfClass("UIStroke"),
		Number = UI.label(badge, { Size = UDim2.fromScale(1, 1), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center }),
		Title = UI.label(card, { Position = UDim2.fromOffset(46, 9), Size = UDim2.new(1, -135, 0, 15), Text = info.Title, TextSize = 12 }),
	}
end

function Xmas.refresh()
	if Tabs[ActiveTab] ~= Xmas.Tab or not Window.Visible then
		return
	end
	local here = Xmas.done()
	local done = here or 0
	Xmas.Count.Text = string.format("%d of %d delivered", done, Xmas.Total)
	Xmas.Reward.Text = here and done < Xmas.Total and string.format("reward in %d more", 3 - done % 3) or ""
	tween(Xmas.Bar, { Size = UDim2.fromScale(done / Xmas.Total, 1) })

	local text = Xmas.Step
	if not here then
		text = "The Christmas event is not in this server."
	elseif done >= Xmas.Total then
		text = "The tree is complete, every reward is yours."
	elseif not text and not Xmas.started() then
		text = "Not started yet. Both Auto do event and Go to tree start it."
	elseif not text then
		local spot = Xmas.spawnOf(done + 1)
		text = "Next: " .. Xmas.info(done + 1).Title
			.. (spot and string.format(", %dm away", math.floor((spot - myPosition()).Magnitude)) or "")
	end
	Xmas.Status.Text = text

	for index = 1, Xmas.Total do
		local row = Xmas.Rows[index]
		if not row then
			row = Xmas.makeRow(index)
			Xmas.Rows[index] = row
		end
		-- Delivered ones move to the end, so the next one is always on top.
		local delivered, up = index <= done, index == done + 1
		row.Card.LayoutOrder = Xmas.Tab.Order + index + (delivered and Xmas.Total or 0)
		row.Badge.BackgroundColor3 = delivered and THEME.Good or up and THEME.Accent or THEME.Track
		row.Number.Text = delivered and "✓" or tostring(index)
		row.Number.TextColor3 = (delivered or up) and THEME.AccentDark or THEME.Text
		row.Title.TextColor3 = delivered and THEME.SubText or up and THEME.Accent or THEME.Text
		row.Outline.Color = up and THEME.Accent or THEME.Stroke
		row.Outline.Transparency = up and 0.1 or 0.55
	end
end

Xmas.Button.MouseButton1Click:Connect(function()
	if Xmas.Running then
		Xmas.Token += 1
		return
	end
	if Bring.Running or TeleportBusy then
		notify("Wait for the current run to finish")
		return
	end
	task.spawn(Xmas.run)
end)
Xmas.GoTreeButton.MouseButton1Click:Connect(function()
	task.spawn(Xmas.go, Xmas.goTree)
end)
Xmas.GoDecoButton.MouseButton1Click:Connect(function()
	task.spawn(Xmas.go, Xmas.goDecoration)
end)
Xmas.Tab.OnOpen = Xmas.refresh

-- TP for points of interest: goes to every one you still need, the nearest first, and stays in it until the
-- game counts it. Done on a new account on Dec 30 2026 (V2.82): all 89 points and the Explorer badge.
do
	local Points = ItemKinds.Points
	local Tour = {
		Running = false,
		Search = 60, -- seconds to look for more points on the map after the last one
		-- Loading the map: every part that is there leads to the piece of map around it.
		Cell = 128, -- studs
		Reached = {},
		Queue = {},
		Index = 0,
		Started = false,
	}

	local function alive()
		local _, hum, root = getCharacter()
		return hum ~= nil and root ~= nil and hum.Health > 0
	end

	function Tour.reach(part)
		local cell = part.Position / Tour.Cell
		local key = string.format("%.0f,%.0f,%.0f", cell.X, cell.Y, cell.Z)
		if not Tour.Reached[key] then
			Tour.Reached[key] = true
			table.insert(Tour.Queue, part.Position)
		end
	end

	function Tour.startMap()
		if Tour.Started then
			return
		end
		Tour.Started = true
		track(workspace.DescendantAdded:Connect(function(obj)
			if obj:IsA("BasePart") then
				Tour.reach(obj)
			end
		end))
		for index, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") then
				Tour.reach(obj)
			end
			if index % 2000 == 0 then
				task.wait()
			end
		end
	end

	-- Loads the next piece. False when there is none left.
	function Tour.loadNext()
		local position = Tour.Queue[Tour.Index + 1]
		if not position then
			return false
		end
		Tour.Index += 1
		loadArea(position, 2)
		return true
	end

	-- How many entries your progress has. The game adds one for every point it counts. Entities, picture
	-- spots and the event have their own, which say nothing about points.
	function Tour.entries()
		local count = 0
		local function add(holder)
			for _, value in pairs(holder:GetAttributes()) do
				count += value and 1 or 0
			end
			for _, child in ipairs(holder:GetChildren()) do
				if child.Name ~= "Entities" and child.Name ~= "Winterfest" and not string.find(child.Name, "Pic", 1, true) then
					count += child:IsA("BoolValue") and not child.Value and 0 or 1
					add(child)
				end
			end
		end
		local data = LocalPlayer:FindFirstChild("PlayerData")
		if data then
			add(data)
		end
		return count
	end

	-- The total is on the card the game shows for a new point, like 30/89 under "Points Of Interest". The
	-- first number is no use: the cards come one after another, so it lags far behind.
	function Tour.readTotal()
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, label in ipairs(gui and gui:GetDescendants() or {}) do
			local shown, total
			if label:IsA("TextLabel") then
				shown, total = string.match(label.Text, "^%s*(%d+)%s*/%s*(%d+)%s*$")
			end
			if total and tonumber(shown) > 0 then -- 0 is what an unused card can say
				for _, near in ipairs(label.Parent:GetDescendants()) do
					if near:IsA("TextLabel") and string.find(string.lower(near.Text), "points of interest", 1, true) then
						Points.Total = tonumber(total)
						return
					end
				end
			end
		end
	end

	-- Returns the message for the end.
	function Tour.run(token)
		local tried, deaths, missed = {}, {}, {}
		local counted = 0
		local stand = nil -- where you are held, nil lets you go
		local _, _, startRoot = getCharacter()
		if not startRoot or not alive() then
			return "Your character is not ready"
		end
		local home = startRoot.CFrame

		local function live()
			return Running and token == Bring.Token
		end

		-- How many points you have. The game's list also knows the ones from before.
		local function have()
			local count = 0
			for _ in pairs(Points.found() or {}) do
				count += 1
			end
			return math.max(count, counted)
		end

		-- Holds you at a spot until stop() is true or the time is up. False when you died.
		local function hold(position, seconds, stop)
			stand = position
			local limit = os.clock() + seconds
			repeat
				RunService.Heartbeat:Wait()
				if not alive() then
					stand = nil
					return false
				end
			until os.clock() >= limit or stop()
			return true
		end

		-- Stands in a point until it counts, stepping out and back in between tries. Nil when you died there.
		local function visit(point)
			local center = point.Position
			loadArea(center, 3)
			prepareSearch()
			local floor = findFloor(center, 60)
			local before = Tour.entries()
			local function stop()
				return not live() or Tour.entries() > before
			end
			for try, inside in ipairs({ center, floor and floor + Vector3.new(0, 3, 0) or center, center }) do
				if try > 1 and not hold(center + Vector3.new(0, 60, 0), 0.4, stop) then
					return nil
				end
				if not hold(inside, 2, stop) then
					return nil
				end
				if stop() then
					break
				end
			end
			local ok = Tour.entries() > before
			hold(stand, 0.4, function() -- a short break before the next teleport
				return not live()
			end)
			return ok
		end

		-- The nearest point you still need, or nil when none is known right now.
		local function nextPoint()
			local found = Points.found() or {}
			local best, nearest = nil, math.huge
			for _, point in ipairs(Points.Spots) do
				local distance = (point.Position - myPosition()).Magnitude
				if not tried[point] and not found[point.Key] and distance < nearest then
					best, nearest = point, distance
				end
			end
			return best
		end

		local function tour()
			Tour.startMap()
			local lastFound = os.clock()
			while live() do
				if not alive() then
					notify("You died, waiting for the respawn", true, THEME.Danger)
					local limit = os.clock() + 25
					while live() and not alive() and os.clock() < limit do
						task.wait(0.2)
					end
					if live() and not alive() then
						return "You did not respawn. Tap TP again when you are back"
					end
					task.wait(1)
				end
				syncESP()
				local point = nextPoint()
				if point then
					notify(string.format("%s  ·  %d of %d", point.Name, have(), Points.Total), true, THEME.Accent)
					local ok = visit(point)
					if ok == nil then
						deaths[point] = (deaths[point] or 0) + 1
					end
					tried[point] = ok ~= nil or deaths[point] >= 2
					if ok then
						counted += 1
					elseif tried[point] and live() then
						table.insert(missed, point.Name)
					end
					lastFound = os.clock()
					if ok == false and have() >= Points.Total then
						break -- you have them all, so this one is not a real point
					end
				else
					Tour.readTotal()
					local left = math.ceil(lastFound + Tour.Search - os.clock())
					if have() >= Points.Total or left <= 0 then
						break
					end
					notify(string.format("%d of %d  ·  looking for the rest, %ds left", have(), Points.Total, left), true, THEME.Accent)
					if stand then
						stand = home.Position + Vector3.new(0, 3, 0)
					end
					if not Tour.loadNext() then
						break
					end
				end
			end
			if not live() then
				return string.format("Stopped at %d of %d points", have(), Points.Total)
			elseif have() >= Points.Total then
				return string.format("All %d points found", have())
			end
			local why = "the rest did not show up on the map"
			if #missed > 0 then
				why = table.concat(missed, ", ", 1, math.min(#missed, 3)) .. (#missed > 3 and " and more" or "") .. " did not count"
			end
			return string.format("%d of %d points found, %s", have(), Points.Total, why)
		end

		local pin = track(RunService.Heartbeat:Connect(function()
			local _, _, root = getCharacter()
			if stand and root then
				root.CFrame = CFrame.new(stand) * root.CFrame.Rotation
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end))
		local ghost = track(RunService.Stepped:Connect(stepNoclip))
		local ok, message = pcall(tour)
		if not ok then
			warn("[Backrooms] " .. tostring(message))
			message = "TP failed"
		end
		if Running and stand then
			loadArea(home.Position, 3)
		end
		local moved = stand ~= nil
		stand = nil
		pin:Disconnect()
		ghost:Disconnect()
		if not State.Noclip then
			onNoclip(false)
		end
		local _, _, root = getCharacter()
		if moved and root and alive() then
			root.CFrame = home
			root.AssemblyLinearVelocity = Vector3.zero
		end
		return message
	end

	Points.Button.MouseButton1Click:Connect(function()
		if Tour.Running then
			Bring.Token += 1
			return
		end
		if Bring.Running or TeleportBusy or Xmas.Running then
			notify("Wait for the current run to finish")
			return
		end
		Tour.Running, Bring.Running = true, true
		Bring.Token += 1
		UI.paint(Points.Button, "danger", "Stop")
		setToggle("PointESP", true) -- the points are only looked for while a switch is on
		local message = Tour.run(Bring.Token)
		Tour.Running, Bring.Running = false, false
		if Running then
			UI.paint(Points.Button, "accent", "TP")
			notify(message, false, THEME.Accent)
		end
	end)
end

local function toggleWindow()
	Window.Visible = not Window.Visible
	if Window.Visible then
		UI.Scale.Scale = UI.fit() * 0.92
		tween(UI.Scale, { Scale = UI.fit() }, 0.18)
		task.spawn(refreshEntityList)
	end
end

local function makeDraggable(handle, frame)
	local dragging = false
	local moved = false
	local dragInput = nil
	local startInput, startPos

	handle.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		dragging = true
		moved = false
		dragInput = kind == Enum.UserInputType.Touch and input or nil
		startInput = input.Position
		startPos = frame.Position
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				conn:Disconnect()
			end
		end)
	end)

	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		local valid = (dragInput ~= nil and input == dragInput)
			or (dragInput == nil and input.UserInputType == Enum.UserInputType.MouseMovement)
		if not valid then
			return
		end
		local delta = input.Position - startInput
		if delta.Magnitude > 6 then
			moved = true
		end
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end))

	return function()
		return moved
	end
end

makeDraggable(TitleBar, Window)
HideButton.MouseButton1Click:Connect(toggleWindow)

do
	local OpenButton = create("TextButton", {
		Name = "Open",
		Position = UDim2.new(0, 12, 0.25, 0),
		Size = UDim2.fromOffset(48, 48),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = ScreenGui,
	})
	local face = create("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = OpenButton })
	corner(face, 24)
	UI.gradient(face, 45)
	stroke(face, THEME.Window, 0.2, 2)
	UI.label(OpenButton, {
		Size = UDim2.fromScale(1, 1),
		Text = "👻",
		TextSize = 25,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	UI.press(OpenButton)

	local openWasDragged = makeDraggable(OpenButton, OpenButton)
	OpenButton.MouseButton1Click:Connect(function()
		if not openWasDragged() then
			toggleWindow()
		end
	end)
end

track(UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		toggleWindow()
	end
end))

RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Last.Value, applyEnvironment)
RunService:BindToRenderStep(SWAY_GUARD_NAME, Enum.RenderPriority.Camera.Value - 1, guardCameraOffset)
RunService:BindToRenderStep(SWAY_FIX_NAME, Enum.RenderPriority.Last.Value + 1000, stabilizeCamera)
RunService:BindToRenderStep(HOLD_NAME, Enum.RenderPriority.Camera.Value + 1, safePin)

track(RunService.RenderStepped:Connect(function()
	if State.NoSway then
		task.defer(stabilizeCamera)
	end
end))

track(LocalPlayer.DescendantAdded:Connect(function(obj)
	if State.NoSway and obj.ClassName == "LocalScript" then
		muteSwayScript(obj)
	end
end))

track(RunService.Heartbeat:Connect(function()
	if State.Speed then
		local _, hum = getCharacter()
		if hum then
			hum.WalkSpeed = State.SpeedValue
		end
	end
	if State.Fly then
		stepFly()
	end
	stepHover()
	safePin()
end))

track(RunService.Stepped:Connect(function()
	if State.Noclip or Bring.Hover then
		stepNoclip()
	end
	stepHover()
	safePin()
end))

track(UserInputService.JumpRequest:Connect(function()
	if State.InfJump and not State.Fly then
		local _, hum = getCharacter()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

track(LocalPlayer.Idled:Connect(function()
	if State.AntiAfk and hasVirtualUser then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.zero)
		end)
	end
end))

loop(0.5, maintain)
loop(0.5, refreshEntityList)
loop(0.5, Xmas.refresh)
loop(3, Hunt.learn)
loop(1, Hunt.refresh)
loop(0.15, function()
	updateLabels()
	updateAlert()
end)

-- reason is "reload" when a new copy of the script replaces this one. The hunt then stays
-- saved for the new copy. The Unload button passes nothing, which ends the hunt.
local function unload(reason)
	if not Running then
		return
	end
	Running = false
	Xmas.Token += 1
	pcall(releaseHeld)
	pcall(stopHover)
	pcall(restoreCleared)
	if Hunt.State and reason ~= "reload" then
		pcall(Hunt.stop, nil)
	end
	for key, handler in pairs(Handlers) do
		if State[key] then
			State[key] = false
			pcall(handler, false)
		end
	end
	for _, conn in ipairs(Connections) do
		conn:Disconnect()
	end
	for _, bindName in ipairs(RENDER_NAMES) do
		pcall(function()
			RunService:UnbindFromRenderStep(bindName)
		end)
	end
	for target in pairs(ESP) do
		removeESP(target)
	end
	Probe:Destroy()
	ESPFolder:Destroy()
	ScreenGui:Destroy()
	if GlobalEnv.BackroomsUnload == unload then
		GlobalEnv.BackroomsUnload = nil
	end
end

UnloadButton.MouseButton1Click:Connect(unload)
GlobalEnv.BackroomsUnload = unload

selectTab("ESP")

for _, key in ipairs(SAVED_KEYS) do
	local value = Saved[key]
	if type(value) == "boolean" and type(State[key]) == "boolean" and value ~= State[key] then
		setToggle(key, value)
	end
end

notify("Phantom Hub - Backrooms loaded")
task.spawn(Hunt.resume)
