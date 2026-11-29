--!strict

--[[
	Twilight ink-mountain ambience: warm lantern light, parchment haze, restrained bloom,
	and a sparse drift of qi motes and plum petals around the local player.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local TRANSITION = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local player = Players.LocalPlayer

local function findOrCreate(className: string, preferredName: string): Instance
	local named = Lighting:FindFirstChild(preferredName)
	if named and named:IsA(className) then
		return named
	end
	for _, child in Lighting:GetChildren() do
		if child:IsA(className) then
			child.Name = preferredName
			return child
		end
	end
	local created = Instance.new(className)
	created.Name = preferredName
	created.Parent = Lighting
	return created
end

local function ease(instance: Instance, goals: { [string]: any })
	TweenService:Create(instance, TRANSITION, goals):Play()
end

local function configureLighting()
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.6
	Lighting.GeographicLatitude = 32
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.3

	ease(Lighting, {
		ClockTime = 17.8,
		Brightness = 1.6,
		ExposureCompensation = -0.1,
		Ambient = Color3.fromRGB(58, 54, 66),
		OutdoorAmbient = Color3.fromRGB(104, 96, 108),
		ColorShift_Top = Color3.fromRGB(255, 212, 168),
		ColorShift_Bottom = Color3.fromRGB(64, 72, 96),
	})

	local atmosphere = findOrCreate("Atmosphere", "MurimHaze") :: Atmosphere
	ease(atmosphere, {
		Density = 0.36,
		Offset = 0.2,
		Color = Color3.fromRGB(198, 186, 172),
		Decay = Color3.fromRGB(88, 100, 118),
		Glare = 0.12,
		Haze = 1.6,
	})

	local bloom = findOrCreate("BloomEffect", "MurimBloom") :: BloomEffect
	bloom.Enabled = true
	ease(bloom, { Intensity = 0.35, Size = 22, Threshold = 1.6 })

	local colorCorrection = findOrCreate("ColorCorrectionEffect", "MurimGrade") :: ColorCorrectionEffect
	colorCorrection.Enabled = true
	ease(colorCorrection, {
		Brightness = 0.02,
		Contrast = 0.06,
		Saturation = -0.12,
		TintColor = Color3.fromRGB(255, 246, 232),
	})

	local sunRays = findOrCreate("SunRaysEffect", "MurimSunRays") :: SunRaysEffect
	sunRays.Enabled = true
	ease(sunRays, { Intensity = 0.04, Spread = 0.6 })
end

local function makeAnchor(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = parent
	return part
end

local function fadeSequence(peak: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, peak),
		NumberSequenceKeypoint.new(0.75, peak),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function createAmbience(): (Part, Part)
	local folder = Instance.new("Folder")
	folder.Name = "MurimAmbience"
	folder.Parent = Workspace

	local qiAnchor = makeAnchor("QiMotes", Vector3.new(36, 10, 36), folder)
	local qi = Instance.new("ParticleEmitter")
	qi.Name = "SpiritQi"
	qi.Texture = "rbxasset://textures/particles/smoke_main.dds"
	qi.Shape = Enum.ParticleEmitterShape.Box
	qi.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	qi.EmissionDirection = Enum.NormalId.Top
	qi.Rate = 4
	qi.Lifetime = NumberRange.new(6, 9)
	qi.Speed = NumberRange.new(0.15, 0.4)
	qi.SpreadAngle = Vector2.new(25, 25)
	qi.Acceleration = Vector3.new(0, 0.12, 0)
	qi.Drag = 0.6
	qi.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, 0.14),
		NumberSequenceKeypoint.new(0.8, 0.12),
		NumberSequenceKeypoint.new(1, 0),
	})
	qi.Transparency = fadeSequence(0.55)
	qi.Color = ColorSequence.new(Color3.fromRGB(150, 206, 178), Color3.fromRGB(236, 224, 196))
	qi.LightEmission = 0.35
	qi.LightInfluence = 0.5
	qi.Parent = qiAnchor

	local lantern = Instance.new("PointLight")
	lantern.Name = "LanternGlow"
	lantern.Color = Color3.fromRGB(255, 192, 136)
	lantern.Brightness = 0.55
	lantern.Range = 16
	lantern.Shadows = false
	lantern.Parent = qiAnchor

	local petalAnchor = makeAnchor("PlumPetals", Vector3.new(44, 2, 44), folder)
	local petals = Instance.new("ParticleEmitter")
	petals.Name = "PlumPetals"
	petals.Texture = "rbxasset://textures/particles/smoke_main.dds"
	petals.Shape = Enum.ParticleEmitterShape.Box
	petals.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	petals.EmissionDirection = Enum.NormalId.Bottom
	petals.Rate = 1.2
	petals.Lifetime = NumberRange.new(10, 14)
	petals.Speed = NumberRange.new(0.2, 0.5)
	petals.SpreadAngle = Vector2.new(30, 30)
	petals.Acceleration = Vector3.new(0, -0.35, 0)
	petals.Drag = 0.4
	petals.Rotation = NumberRange.new(0, 360)
	petals.RotSpeed = NumberRange.new(-30, 30)
	petals.Size = NumberSequence.new(0.24)
	petals.Squash = NumberSequence.new(0.6)
	petals.Transparency = fadeSequence(0.35)
	petals.Color = ColorSequence.new(Color3.fromRGB(214, 176, 180), Color3.fromRGB(232, 214, 200))
	petals.LightEmission = 0.1
	petals.LightInfluence = 0.8
	petals.Parent = petalAnchor

	return qiAnchor, petalAnchor
end

local function followPlayer(qiAnchor: Part, petalAnchor: Part)
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
		if not root then
			return
		end
		local position = root.Position
		qiAnchor.CFrame = CFrame.new(position + Vector3.new(0, 2, 0))
		petalAnchor.CFrame = CFrame.new(position + Vector3.new(0, 16, 0))
	end)
end

configureLighting()
followPlayer(createAmbience())
