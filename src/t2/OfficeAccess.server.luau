local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Physics = game:GetService("PhysicsService")
local Tags = game:GetService("CollectionService")
local signal = game:GetService("ReplicatedStorage"):WaitForChild("OfficeAccess")
local lobby = script.Parent.OfficeLevel.Office.Lobby
local entrance = lobby.Parent.BusinessPark.Entrance

-- One physical entrance, with permission to cross granted separately to each trainee.
local doorGroup, clearedGroup = "ShiftEntrance", "ShiftBriefed"
for _, group in { doorGroup, clearedGroup } do
	if not Physics:IsCollisionGroupRegistered(group) then
		Physics:RegisterCollisionGroup(group)
	end
end
Physics:CollisionGroupSetCollidable(doorGroup, clearedGroup, false)
local transom = entrance.Transom
local height = transom.Position.Y - transom.Size.Y / 2 - script.Parent.Route.OfficeEntry.Position.Y
local door = Instance.new("Part")
door.Name = "BriefingDoor"
door.Anchored = true
door.Size = Vector3.new(transom.Size.X, height, 0.3)
door.CFrame = transom.CFrame * CFrame.new(0, -(height + transom.Size.Y) / 2, 0)
door.Color = Color3.fromRGB(142, 155, 169)
door.Material = Enum.Material.Glass
door.Transparency = 0.35
door.CollisionGroup = doorGroup
door.Parent = entrance
local passage = Instance.new("PathfindingModifier")
passage.PassThrough = true
passage.Parent = door
Tags:AddTag(door, "ShiftEntrance")

local function authorize(player)
	local function apply(part)
		if part:IsA("BasePart") and part.CollisionGroup == "Default" and player:GetAttribute("ShiftBriefed") then
			part.CollisionGroup = clearedGroup
		end
	end
	local function applyToCharacter(character)
		for _, part in character:GetDescendants() do
			apply(part)
		end
	end
	local function equip(character)
		character.DescendantAdded:Connect(apply)
		applyToCharacter(character)
	end
	player.CharacterAdded:Connect(equip)
	if player.Character then
		equip(player.Character)
	end
	player:GetAttributeChangedSignal("ShiftBriefed"):Connect(function()
		if player.Character and player:GetAttribute("ShiftBriefed") then
			applyToCharacter(player.Character)
		end
	end)
end
Players.PlayerAdded:Connect(authorize)
for _, player in Players:GetPlayers() do
	authorize(player)
end

local function interact(button, callback)
	local function activate(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - button.Position).Magnitude <= button.Ride.MaxActivationDistance + 1 then
			callback(player, root)
		end
	end
	button.Ride.Triggered:Connect(activate)
	button.Click.MouseClick:Connect(activate)
end

interact(lobby.Reception.Pass, function(player)
	if player:GetAttribute("OfficePass") then
		return
	end
	if not player:GetAttribute("ShiftBriefed") or player:GetAttribute("ShiftStep") ~= "pass" then
		signal:FireClient(player, "needCall")
		return
	end
	player:SetAttribute("OfficePass", true)
	signal:FireClient(player, "pass")
end)

local sensors = {}
for _, lane in lobby.Turnstiles:GetChildren() do
	if not lane:IsA("Model") then
		continue
	end
	local left, right = lane.Left, lane.Right
	local center = (left.Position + right.Position) * 0.5
	local mounts =
		{ left.CFrame * CFrame.new(-left.Size.X / 2, 0, 0), right.CFrame * CFrame.new(right.Size.X / 2, 0, 0) }
	local holdUntil = 0
	local amount = 0
	local moving = false
	local admitted = {}
	lane:SetAttribute("Open", false)

	local function occupied()
		for _, player in Players:GetPlayers() do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local p = root.Position - center
				if math.abs(p.X) < 3 and math.abs(p.Z) < 4.3 and math.abs(p.Y) < 6 then
					return true
				end
			end
		end
		return false
	end

	local function use(player)
		if not player:GetAttribute("OfficePass") then
			signal:FireClient(player, "needPass")
			return
		end
		admitted[player] = true
		player:SetAttribute("ShiftScannedLane", lane.Name)
		holdUntil = os.clock() + 3.5
		if moving then
			return
		end
		moving = true
		task.spawn(function()
			repeat
				local dt = RunService.Heartbeat:Wait()
				local opening = os.clock() < holdUntil or (amount > 0 and occupied())
				amount = math.clamp(amount + dt * (if opening then 2.8 else -1.8), 0, 1)
				local angle = math.rad(87) * amount
				left.CFrame = mounts[1] * CFrame.Angles(0, angle, 0) * CFrame.new(left.Size.X / 2, 0, 0)
				right.CFrame = mounts[2] * CFrame.Angles(0, -angle, 0) * CFrame.new(-right.Size.X / 2, 0, 0)
				lane.AccessBarrier.CanCollide = amount < 0.73
				if lane:GetAttribute("Open") ~= (amount >= 0.73) then
					lane:SetAttribute("Open", amount >= 0.73)
					lane.Reader.Print.Status.BackgroundColor3 = if amount >= 0.73
						then Color3.fromRGB(255, 247, 251)
						else Color3.fromRGB(205, 43, 126)
				end
			until amount == 0
			for user in admitted do
				if user.Parent and user:GetAttribute("ShiftScannedLane") == lane.Name then
					user:SetAttribute("ShiftScannedLane", nil)
				end
			end
			table.clear(admitted)
			moving = false
		end)
	end
	interact(lane.Reader, use)
	interact(lane.Exit, use)
	lane.Exit.Ride.ActionText = "Приложить пропуск"
	lane.Exit.Ride.Enabled = true
	table.insert(sensors, function(players)
		for _, player in players do
			local rc = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if rc then
				local offset = rc.Position - center
				local inLane = math.abs(offset.X) < 2.55 and math.abs(offset.Y) < 4.5 and math.abs(offset.Z) < 4.8
				if inLane and admitted[player] and offset.Z < -1 and lane:GetAttribute("Open") then
					player:SetAttribute("OfficeGateUsed", true)
				end
			end
		end
	end)
end

while lobby.Parent do
	local players = Players:GetPlayers()
	for _, sensor in sensors do
		sensor(players)
	end
	task.wait(0.12)
end
