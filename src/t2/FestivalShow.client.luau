local Tags = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local flags, speakers = {}, {}
-- Each strip carries a cut of the original T2 relief and the diagonal ribbons.
local printTemplate = script:WaitForChild("FlagPrint")
local stripCount = #printTemplate:GetChildren()
local clothDepth = 0.035

local function addFlag(model)
	if flags[model] then
		return
	end
	local banner = model:FindFirstChild("Banner")
	local printGui = banner and banner:FindFirstChild("Print")
	local mark = banner and banner:FindFirstChild("T2Mark")
	if not printGui or not mark then
		return
	end
	local width = banner.Size.X / stripCount
	local flag = {
		banner = banner,
		strips = {},
		width = width,
		hinge = banner.CFrame * CFrame.new(-banner.Size.X / 2, 0, 0),
		phase = banner.Position.X * 0.37 + banner.Position.Z * 0.16,
	}
	for i = 1, stripCount do
		local section = Instance.new("Model")
		section.Name = "Cloth" .. i
		local cloth = Instance.new("Part")
		cloth.Name = "Fabric"
		cloth.Size = Vector3.new(width, banner.Size.Y, clothDepth)
		cloth.Color, cloth.Material = banner.Color, banner.Material
		cloth.Anchored, cloth.CanCollide, cloth.CanQuery, cloth.CanTouch = true, false, false, false
		cloth.Parent = section
		section.PrimaryPart = cloth
		for side = 1, 2 do
			local slice = if side == 1 then i else stripCount + 1 - i
			local print = printTemplate[tostring(slice)]:Clone()
			print.Name = if side == 1 then "FrontPrint" else "BackPrint"
			local outward = if side == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0)
			for _, ink in print:GetChildren() do
				ink.CFrame = outward * CFrame.new(0, 0, clothDepth / 2 + 0.013) * ink.CFrame
			end
			print.Parent = section
		end
		section:PivotTo(flag.hinge * CFrame.new(width * (i - 0.5), 0, 0))
		section.Parent = banner
		flag.strips[i] = section
	end
	for _, piece in mark:GetChildren() do
		if piece:IsA("BasePart") then
			piece.LocalTransparencyModifier = 1
		end
	end
	banner.LocalTransparencyModifier, printGui.Enabled = 1, false
	flags[model] = flag
end

local function removeFlag(model)
	local flag = flags[model]
	if not flag then
		return
	end
	flags[model] = nil
	for _, strip in flag.strips do
		strip:Destroy()
	end
	local banner = flag.banner
	banner.LocalTransparencyModifier = 0
	local printGui = banner:FindFirstChild("Print")
	if printGui then
		printGui.Enabled = true
	end
	local mark = banner:FindFirstChild("T2Mark")
	if mark then
		for _, piece in mark:GetChildren() do
			if piece:IsA("BasePart") then
				piece.LocalTransparencyModifier = 0
			end
		end
	end
end

local function addSpeaker(model)
	if speakers[model] then
		return
	end
	local cones = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and (part.Name == "Cone" or part.Name == "DustCap") then
			cones[part] = part.CFrame
		end
	end
	local cabinet = model.Cabinet
	local emitter = Instance.new("Attachment")
	emitter.Name = "StagePA"
	emitter.Position = Vector3.new(0, 0, cabinet.Size.Z / 2)
	local track = Instance.new("Sound")
	track.Name = "WarmNight"
	track.SoundId = "rbxassetid://9043199273"
	track.Looped, track.Volume = true, 0.105
	track.RollOffMode = Enum.RollOffMode.InverseTapered
	track.RollOffMinDistance, track.RollOffMaxDistance = 23, 100
	track.Parent, emitter.Parent = emitter, cabinet
	speakers[model] = { cones = cones, emitter = emitter, track = track, excursion = 0 }
	local function start()
		if track.Parent and track.TimeLength > 0 then
			track:Play()
			track.TimePosition = workspace:GetServerTimeNow() % track.TimeLength
		end
	end
	if track.IsLoaded then
		start()
	else
		track.Loaded:Once(start)
	end
end

local function watch(tag, add, remove)
	Tags:GetInstanceAddedSignal(tag):Connect(add)
	Tags:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, model in Tags:GetTagged(tag) do
		add(model)
	end
end
watch("FestivalFlag", addFlag, removeFlag)
watch("FestivalSpeaker", addSpeaker, function(model)
	local speaker = speakers[model]
	if speaker then
		speaker.emitter:Destroy()
		for part, base in speaker.cones do
			if part.Parent then
				part.CFrame = base
			end
		end
	end
	speakers[model] = nil
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 30 or not workspace.CurrentCamera then
		return
	end
	local delta = elapsed
	elapsed = 0
	local t = time()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, flag in flags do
		if (flag.hinge.Position - eye).Magnitude > 190 then
			continue
		end
		local hinge = flag.hinge
		for i, strip in flag.strips do
			local wave = t * 3.2 + flag.phase - i * 0.66
			local yaw = 0.13 * math.sin(t * 1.55 + flag.phase)
				+ i * (0.046 * math.sin(wave) + 0.018 * math.sin(1.7 * wave))
			local axis = CFrame.new(hinge.Position) * flag.hinge.Rotation * CFrame.Angles(0, yaw, 0)
			strip:PivotTo(axis * CFrame.new(flag.width / 2, 0, 0))
			hinge = axis * CFrame.new(flag.width, 0, 0)
		end
	end
	for _, speaker in speakers do
		local track = speaker.track
		if not track.IsPlaying or (speaker.emitter.WorldPosition - eye).Magnitude > 110 then
			continue
		end
		local amplitude = math.clamp(track.PlaybackLoudness / 430, 0, 1)
		local vibration = math.sin(track.TimePosition * math.pi * 9)
		local target = amplitude * (0.055 + 0.045 * vibration)
		speaker.excursion += (target - speaker.excursion) * (1 - math.exp(
			-delta * (if target > speaker.excursion then 30 else 12)
		))
		for part, base in speaker.cones do
			part.CFrame = base * CFrame.new(speaker.excursion, 0, 0)
		end
	end
end)
