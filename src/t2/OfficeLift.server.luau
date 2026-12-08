local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local bank = script.Parent.OfficeLevel.Office.Lifts
local remote = ReplicatedStorage:WaitForChild("OfficeLift")

local function startCar(shaft)
	local car = shaft.Cabin
	local deck = car.Deck
	local floors = shaft.Landings:GetChildren()
	local startFrame = deck.CFrame
	local cabDoors = { car.Left.CFrame, car.Right.CFrame }
	local landingDoors = {}
	local queue = {}
	local current = 1
	local open = false
	local processing = false
	local holdUntil = 0
	local departRequested = false
	local requestTimes = {}
	local dwellTime = 4
	car.PrimaryPart = deck

	local function floorY(floor)
		return shaft.Landings["Floor" .. floor].DoorTrack.Position.Y - shaft.Landings.Floor1.DoorTrack.Position.Y
	end

	local function animate(seconds, step)
		local elapsed = 0
		step(0)
		while elapsed < seconds do
			elapsed += RunService.Heartbeat:Wait()
			local t = math.min(1, elapsed / seconds)
			step(t * t * (3 - 2 * t))
		end
	end

	local function passenger(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			return nil
		end
		local p = deck.CFrame:PointToObjectSpace(root.Position)
		if math.abs(p.X) <= 7.38 and p.Z >= -6.85 and p.Z <= 6.47 and p.Y >= 0 and p.Y < 9.25 then
			return root
		end
		return nil
	end

	local function doorwayOccupied()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local p = deck.CFrame:PointToObjectSpace(root.Position)
				if math.abs(p.X) < 4.75 and p.Z > 5.45 and p.Z < 9.28 and p.Y > 0 and p.Y < 9 then
					return true
				end
			end
		end
		return false
	end

	local function setDoors(amount)
		local landing = shaft.Landings["Floor" .. current]
		local dy = deck.Position.Y - startFrame.Position.Y
		local pair = landingDoors[current]
		for i, name in { "Left", "Right" } do
			local slide = startFrame.RightVector * (if i == 1 then -4.28 else 4.28) * amount
			car[name].CFrame = cabDoors[i] + Vector3.yAxis * dy + slide
			landing[name].CFrame = pair[i] + slide
		end
	end

	local function showFloor(n, direction)
		local text = tostring(n) .. (direction or "")
		car.Indicator.Print.Number.Text = text
		for _, landing in floors do
			landing.Indicator.Print.Number.Text = text
		end
	end

	local function doorsOpen()
		if not open then
			shaft:SetAttribute("State", "Opening")
			animate(0.65, setDoors)
			open = true
		end
		holdUntil = os.clock() + (if departRequested then 0.15 else dwellTime)
		shaft:SetAttribute("State", "Open")
		car.Console.Ride.Enabled = true
	end

	local function doorsClose()
		shaft:SetAttribute("State", "Closing")
		local amount = 1
		while amount > 0 do
			local dt = RunService.Heartbeat:Wait()
			if doorwayOccupied() then
				amount = math.min(1, amount + dt * 2.5)
				holdUntil = math.max(holdUntil, os.clock() + 0.6)
			elseif os.clock() >= holdUntil then
				amount = math.max(0, amount - dt / 0.65)
			end
			setDoors(amount)
		end
		open = false
		shaft:SetAttribute("State", "Closed")
	end

	local function moveTo(target)
		departRequested = false
		local riders = {}
		for _, player in Players:GetPlayers() do
			local root = passenger(player)
			if root and not root.Anchored then
				riders[root] = deck.CFrame:ToObjectSpace(root.CFrame)
				root:SetAttribute("RidingLift", shaft.Name)
				root.Anchored = true
			end
		end
		local from = deck.CFrame
		local to = startFrame + Vector3.yAxis * floorY(target)
		local direction = if target > current then " ↑" else " ↓"
		local shown = current
		showFloor(current, direction)
		car.Console.Ride.Enabled = false
		shaft:SetAttribute("State", "Moving")
		animate(0.85 + math.abs(target - current) * 1.03, function(t)
			local pose = from:Lerp(to, t)
			car:PivotTo(pose)
			for root, offset in riders do
				if root.Parent then
					root.CFrame = pose * offset
				end
			end
			local passed = math.clamp(1 + math.round((pose.Y - startFrame.Y) / floorY(2)), 1, #floors)
			if passed ~= shown then
				shown = passed
				showFloor(passed, direction)
			end
		end)
		for root in riders do
			if root.Parent then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				root.Anchored = false
				root:SetAttribute("RidingLift", nil)
			end
		end
		current = target
		shaft:SetAttribute("Floor", current)
		showFloor(current)
	end

	local function request(floor)
		if floor == current and open and shaft:GetAttribute("State") == "Open" then
			holdUntil = math.max(holdUntil, os.clock() + dwellTime)
			return
		end
		if not table.find(queue, floor) and shaft:GetAttribute("Destination") ~= floor then
			table.insert(queue, floor)
		end
		if processing then
			return
		end
		processing = true
		task.spawn(function()
			while #queue > 0 or open do
				if #queue > 0 then
					local target = table.remove(queue, 1)
					shaft:SetAttribute("Destination", target)
					if current ~= target then
						if open then
							doorsClose()
						end
						moveTo(target)
					end
					doorsOpen()
					shaft:SetAttribute("Destination", nil)
				else
					-- A passenger can take their time choosing a floor or leaving on arrival.
					if os.clock() >= holdUntil then
						local boarded = false
						for _, player in Players:GetPlayers() do
							if passenger(player) then
								boarded = true
								break
							end
						end
						if not boarded then
							doorsClose()
						end
					end
					task.wait(0.12)
				end
			end
			processing = false
		end)
	end

	local function selectFloor(player, floor)
		if typeof(floor) ~= "number" or floor % 1 ~= 0 or floor < 1 or floor > #floors then
			return
		end
		local root = passenger(player)
		if not root or shaft:GetAttribute("State") == "Moving" then
			remote:FireClient(player, "dismiss", shaft.Name)
			return
		end
		local now = os.clock()
		if now - (requestTimes[player] or -1) < 0.35 then
			remote:FireClient(player, "choose", shaft.Name, current)
			return
		end
		requestTimes[player] = now
		-- Clear the threshold if the player stepped forward while the picker was open.
		local offset = deck.CFrame:ToObjectSpace(root.CFrame)
		if floor ~= current and offset.Z > 4.7 then
			root.CFrame = deck.CFrame * (offset + Vector3.new(0, 0, 4.5 - offset.Z))
		end
		if floor ~= current then
			departRequested = true
			holdUntil = now + 0.15
		end
		remote:FireClient(player, "accepted", shaft.Name, floor)
		request(floor)
	end

	for floor = 1, #floors do
		local landing = shaft.Landings["Floor" .. floor]
		landingDoors[floor] = { landing.Left.CFrame, landing.Right.CFrame }
		local function call(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if
				root
				and (root.Position - landing.Call.Position).Magnitude <= landing.Call.Ride.MaxActivationDistance + 1
			then
				request(floor)
			end
		end
		landing.Call.Ride.Triggered:Connect(call)
		landing.Call.Click.MouseClick:Connect(call)
		car["Button" .. floor].Choose.MouseClick:Connect(function(player)
			selectFloor(player, floor)
		end)
	end
	local function showPicker(player)
		if passenger(player) and shaft:GetAttribute("State") ~= "Moving" then
			remote:FireClient(player, "choose", shaft.Name, current)
		end
	end
	car.Console.Ride.Triggered:Connect(showPicker)
	car.Console.Click.MouseClick:Connect(showPicker)
	car.Console.Ride.Enabled = true
	shaft:SetAttribute("Floor", 1)
	shaft:SetAttribute("State", "Closed")
	showFloor(1)

	local inside = {}
	local function updateEntrance(players)
		for _, player in players do
			local root = passenger(player)
			if root and deck.CFrame:PointToObjectSpace(root.Position).Z < 4.9 then
				if not inside[player] and shaft:GetAttribute("State") ~= "Moving" then
					inside[player] = true
					showPicker(player)
				end
			else
				inside[player] = nil
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		inside[player] = nil
		requestTimes[player] = nil
	end)
	return { selectFloor = selectFloor, updateEntrance = updateEntrance }
end

local cars = {}
for _, unit in bank:GetChildren() do
	cars[unit.Name] = startCar(unit)
end
remote.OnServerEvent:Connect(function(player, id, floor)
	if typeof(id) == "string" and cars[id] then
		cars[id].selectFloor(player, floor)
	end
end)
while bank.Parent do
	local players = Players:GetPlayers()
	for _, car in cars do
		car.updateEntrance(players)
	end
	task.wait(0.16)
end
