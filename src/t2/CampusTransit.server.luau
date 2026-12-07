local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local campus = script.Parent
local route = campus:WaitForChild("Route")
local officeLevel = campus:WaitForChild("OfficeLevel")
local festivalLevel = campus:WaitForChild("FestivalLevel")
local travel = ReplicatedStorage:WaitForChild("ShuttleRide")
local busy = {}
local rideNumber = 0
local travelTime = 2.4

local function arrive(character, humanoid, root, destination)
	local leg = if humanoid.RigType == Enum.HumanoidRigType.R6 then character:FindFirstChild("Left Leg") else nil
	local height = root.Size.Y / 2 + humanoid.HipHeight + (if leg then leg.Size.Y else 0)
	local target = destination.CFrame + Vector3.new(0, height + 0.15, 0)
	character:PivotTo(target * root.CFrame:ToObjectSpace(character:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function connect(button, destination, originLevel, destinationName)
	local prompt = button:WaitForChild("Ride")
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if busy[player] or not humanoid or humanoid.Health <= 0 or not root or root.Anchored then
			return
		end
		if (root.Position - button.Position).Magnitude > prompt.MaxActivationDistance + 1 then
			return
		end
		if originLevel == officeLevel and not player:GetAttribute("ShiftYuraInvited") then
			ReplicatedStorage.ShiftEvent:FireClient(
				player,
				"notice",
				"Автобус команды",
				if player:GetAttribute("ShiftHasKit")
					then "Юра тоже едет на фестиваль. Позови его за рабочим столом в диспетчерской."
					else "Открой заявку за своим рабочим столом, возьми комплект у макета сцены и позови Юру."
			)
			return
		end
		rideNumber += 1
		local ticket = rideNumber
		busy[player] = ticket
		root.Anchored = true
		travel:FireClient(player, "depart", ticket, originLevel.Name, destinationName, travelTime)
		local started = os.clock()
		if workspace.StreamingEnabled then
			pcall(player.RequestStreamAroundAsync, player, destination.Position, 3)
		end
		task.wait(math.max(0, travelTime - (os.clock() - started)))
		if player.Character == character and root.Parent == character and humanoid.Health > 0 then
			arrive(character, humanoid, root, destination)
			player:SetAttribute("ShiftAtFestival", originLevel == officeLevel)
		end
		if root.Parent then
			root.Anchored = false
		end
		if player.Parent == Players then
			travel:FireClient(player, "arrive", ticket)
		end
		task.delay(0.65, function()
			if busy[player] == ticket then
				busy[player] = nil
			end
		end)
	end)
end

connect(officeLevel.ShuttleStop.Shuttle.Door, route.FestivalArrival, officeLevel, "Медиафест")
connect(festivalLevel.ShuttleStop.Shuttle.Door, route.OfficeArrival, festivalLevel, "Инженерный центр")

Players.PlayerRemoving:Connect(function(player)
	busy[player] = nil
end)
