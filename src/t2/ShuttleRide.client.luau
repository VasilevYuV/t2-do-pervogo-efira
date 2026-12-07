local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ink = require(ReplicatedStorage:WaitForChild("Communications"):WaitForChild("Ink"))

local player = Players.LocalPlayer
local travel = ReplicatedStorage:WaitForChild("ShuttleRide")
local gui = Instance.new("ScreenGui")
gui.Name = "ShuttleJourney"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local shade = Ink.frame(gui, "Fade", Ink.black)
shade.Size = UDim2.fromScale(1, 1)
shade.ZIndex = 5
local ticket = Ink.frame(gui, "Destination", Ink.dark)
ticket.AnchorPoint = Vector2.new(0.5, 1)
ticket.Position = UDim2.fromScale(0.5, 0.89)
ticket.Size = UDim2.new(0.82, 0, 0, 80)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(390, 80)
limit.Parent = ticket
Ink.stroke(ticket, Ink.paper, 2)
local category = Ink.label(ticket, "Service", "АВТОБУС КОМАНДЫ", Ink.bold, 14, Ink.blush)
category.Position = UDim2.fromOffset(18, 8)
category.Size = UDim2.new(1, -36, 0, 19)
local destination = Ink.label(ticket, "Stop", "", Ink.display, 25, Ink.paper)
destination.Position = UDim2.fromOffset(17, 29)
destination.Size = UDim2.new(1, -34, 0, 37)
local progress = Ink.frame(ticket, "Distance", Ink.rose)
progress.AnchorPoint = Vector2.new(0, 1)
progress.Position = UDim2.fromScale(0, 1)

local current
local function finish(ride)
	if current ~= ride then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep("T2ShuttleShot")
	if ride.clone then
		ride.clone:Destroy()
	end
	for object, previous in ride.hidden do
		if object.Parent then
			if object:IsA("BasePart") then
				object.LocalTransparencyModifier = previous
			else
				object.Enabled = previous
			end
		end
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if ride.camera == camera and ride.cameraType then
		if root and ride.cameraType ~= Enum.CameraType.Scriptable then
			camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(1, 6, 13), root.Position + Vector3.new(0, 2, -3))
			camera.Focus = CFrame.new(root.Position)
		else
			camera.CFrame = ride.cameraFrame
			camera.Focus = ride.cameraFocus
		end
		camera.CameraType = ride.cameraType
	end
	ticket.Visible = false
	shade.BackgroundTransparency = 0
	local fade = TweenService:Create(shade, TweenInfo.new(0.24), { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Once(function()
		if not current then
			gui.Enabled = false
		end
		fade:Destroy()
	end)
end

local function begin(id, source, label, duration)
	if current then
		finish(current)
	end
	local ride = { id = id, hidden = {} }
	current = ride
	destination.Text = label
	progress.Size = UDim2.fromOffset(0, 5)
	shade.BackgroundTransparency = 1
	ticket.Visible = true
	gui.Enabled = true
	local campus = workspace:FindFirstChild("Campus")
	local level = campus and campus:FindFirstChild(source)
	local stop = level and level:FindFirstChild("ShuttleStop")
	local bus = stop and stop:FindFirstChild("Shuttle")
	local door = bus and bus:FindFirstChild("Door")
	local camera = workspace.CurrentCamera
	if door and camera then
		ride.camera = camera
		ride.cameraType = camera.CameraType
		ride.cameraFrame = camera.CFrame
		ride.cameraFocus = camera.Focus
		ride.door = door.Position
		ride.clone = bus:Clone()
		for _, object in ride.clone:GetDescendants() do
			-- The moving bus is scenery; only the parked door is a quest destination.
			if object:HasTag("ShiftWaypoint") then
				object:RemoveTag("ShiftWaypoint")
			end
			if object:IsA("ProximityPrompt") or object:IsA("BillboardGui") then
				object:Destroy()
			elseif object:IsA("BasePart") then
				object.CanCollide = false
				object.CanQuery = false
			end
		end
		ride.clone.Parent = camera
		ride.start = ride.clone:GetPivot()
		for _, object in bus:GetDescendants() do
			if object:IsA("BasePart") then
				ride.hidden[object] = object.LocalTransparencyModifier
				object.LocalTransparencyModifier = 1
			elseif object:IsA("SurfaceGui") or object:IsA("BillboardGui") or object:IsA("ProximityPrompt") then
				ride.hidden[object] = object.Enabled
				object.Enabled = false
			end
		end
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local started = os.clock()
	RunService:BindToRenderStep("T2ShuttleShot", Enum.RenderPriority.Camera.Value + 1, function()
		local t = math.clamp((os.clock() - started) / duration, 0, 1)
		progress.Size = UDim2.new(t, 0, 0, 5)
		shade.BackgroundTransparency = 1 - math.clamp((t - 0.79) / 0.18, 0, 1)
		if ride.clone and camera == workspace.CurrentCamera then
			local distance = 34 * t * t
			ride.clone:PivotTo(ride.start + Vector3.new(distance, 0, 0))
			local eye = ride.door + Vector3.new(30, 9, 35)
			local focus = ride.door + Vector3.new(-3 + distance * 0.53, 1.9, 1.5)
			camera.CFrame = CFrame.lookAt(eye, focus)
			camera.Focus = CFrame.new(focus)
		end
	end)
end

travel.OnClientEvent:Connect(function(action, id, source, label, duration)
	if action == "depart" then
		begin(id, source, label, duration)
	elseif current and current.id == id then
		finish(current)
	end
end)
player.CharacterRemoving:Connect(function()
	if current then
		finish(current)
	end
end)
