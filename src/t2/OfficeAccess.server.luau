local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local signal = game:GetService("ReplicatedStorage"):WaitForChild("OfficeAccess")
local lobby = script.Parent.OfficeLevel.Office.Lobby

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

	local function use(player, root)
		if root.Position.Z >= center.Z and not player:GetAttribute("OfficePass") then
			signal:FireClient(player, "needPass")
			return
		end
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
						then Color3.fromRGB(145, 217, 185)
						else Color3.fromRGB(205, 43, 126)
				end
			until amount == 0
			moving = false
		end)
	end
	interact(lane.Reader, use)
	interact(lane.Exit, use)
	lane.Exit.Ride.Enabled = false
	local previous = {}
	table.insert(sensors, function(players)
		local present = {}
		for _, player in players do
			local rc = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if rc then
				local offset = rc.Position - center
				local inLane = math.abs(offset.X) < 2.55 and math.abs(offset.Y) < 4.5 and math.abs(offset.Z) < 4.8
				if inLane then
					present[player] = player:GetAttribute("OfficePass") == true
					if previous[player] ~= present[player] then
						use(player, rc)
					end
					if present[player] and offset.Z < -1 and lane:GetAttribute("Open") then
						player:SetAttribute("OfficeGateUsed", true)
					end
				end
			end
		end
		previous = present
	end)
end

while lobby.Parent do
	local players = Players:GetPlayers()
	for _, sensor in sensors do
		sensor(players)
	end
	task.wait(0.12)
end
