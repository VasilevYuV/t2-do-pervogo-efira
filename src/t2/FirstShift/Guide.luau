local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Paths = game:GetService("PathfindingService")
local Tags = game:GetService("CollectionService")

local Guide = {}

-- The accompanying engineer is local to this player's shift. Other trainees keep their own guide.
function Guide.mount(findStation)
	local player = Players.LocalPlayer
	local actor, original, atFestival, walking
	local trip = 0

	local function hideOriginal(on)
		if not original or not original.Parent then
			return
		end
		for _, part in original:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") then
				part.LocalTransparencyModifier = if on then 1 else 0
			end
		end
		original.Head.Speak.Enabled = not on
	end

	local function remove()
		trip += 1
		walking = false
		if actor then
			actor:Destroy()
			actor = nil
		end
		hideOriginal(false)
		original = nil
	end

	local function standing()
		local rig = Storage:WaitForChild("ShiftGuideRig"):Clone()
		for _, node in rig:GetDescendants() do
			if node:IsA("Motor6D") and (node.Name:find("Hip") or node.Name:find("Shoulder")) then
				node.C0 = CFrame.new(node.C0.Position) * node.C1.Rotation
			end
		end
		rig.Name = "YuraOnShift"
		rig.Parent = workspace
		return rig
	end

	local function fieldHome()
		local bench = findStation("bench")
		if bench then
			return bench.Position + Vector3.new(-9, 0.39, 5.4)
		end
	end

	local function face(point, toward)
		local aim = Vector3.new(toward.X, point.Y, toward.Z)
		return if (aim - point).Magnitude > 0.02 then CFrame.lookAt(point, aim) else CFrame.new(point)
	end

	local function setField(value)
		if atFestival ~= value then
			remove()
			atFestival = value
		end
		if value and not actor then
			local home = fieldHome()
			if home then
				actor = standing()
				actor:PivotTo(face(home, home + Vector3.zAxis))
			end
		end
	end

	local function approach(key, arrived)
		if walking then
			return
		end
		local field = key ~= "desk"
		setField(field)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			arrived(false)
			return
		end
		if not field then
			for _, worker in Tags:GetTagged("OfficeWorker") do
				if worker.Name == "Yura" then
					original = worker
					break
				end
			end
			if not original or not original.PrimaryPart then
				arrived(false)
				return
			end
			hideOriginal(true)
			actor = standing()
			actor:PivotTo(original:GetPivot())
		end
		if not actor then
			arrived(false)
			return
		end
		walking = true
		trip += 1
		local id, guide = trip, actor
		local home = guide:GetPivot()
		local rig = guide.Torso
		local left, right = rig["Left Hip"], rig["Right Hip"]
		local leftArm, rightArm = rig["Left Shoulder"], rig["Right Shoulder"]
		local elapsed = 0
		local function walkTo(finish)
			local pos = guide:GetPivot().Position
			finish = Vector3.new(finish.X, pos.Y, finish.Z)
			local start = pos
			local distance = (finish - start).Magnitude
			local traveled = 0
			while traveled < distance and id == trip do
				local dt = RunService.Heartbeat:Wait()
				if id ~= trip then
					return
				end
				traveled = math.min(distance, traveled + 9 * dt)
				elapsed += dt
				local pulse = math.sin(elapsed * 11) * 0.46
				left.Transform, right.Transform = CFrame.Angles(0, 0, pulse), CFrame.Angles(0, 0, pulse)
				leftArm.Transform, rightArm.Transform = CFrame.Angles(0, 0, -pulse), CFrame.Angles(0, 0, -pulse)
				pos = start:Lerp(finish, traveled / distance)
				guide:PivotTo(face(pos, finish + (finish - start).Unit))
			end
		end
		task.spawn(function()
			local base = home.Position
			local aisle = if field then base else base + Vector3.new(0, -0.26, 3.8)
			walkTo(aisle)
			if id ~= trip then
				return
			end
			local station = findStation(key)
			if not station then
				remove()
				arrived(false)
				return
			end
			-- Points terminate in the aisle on the player's side, beside the instrument.
			local offset = Vector3.new(root.Position.X - station.Position.X, 0, root.Position.Z - station.Position.Z)
			local target = station.Position
				+ (if offset.Magnitude > 0.1 then offset.Unit else Vector3.zAxis)
					* (if key == "bench" then 6.4 else 6)
			target = Vector3.new(target.X, aisle.Y, target.Z)
			local path =
				Paths:CreatePath({ AgentRadius = 1.4, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 5 })
			local ok = pcall(path.ComputeAsync, path, aisle, target)
			if id ~= trip then
				return
			end
			local track = { aisle }
			if ok and path.Status == Enum.PathStatus.Success then
				for _, waypoint in path:GetWaypoints() do
					table.insert(track, waypoint.Position)
				end
			end
			for _, point in track do
				if id ~= trip then
					return
				end
				walkTo(point)
			end
			if id ~= trip then
				return
			end
			for _, joint in { left, right, leftArm, rightArm } do
				joint.Transform = CFrame.identity
			end
			guide:PivotTo(face(guide:GetPivot().Position, root.Position))
			arrived(ok and path.Status == Enum.PathStatus.Success)
			task.wait(4)
			for i = #track, 1, -1 do
				if id ~= trip then
					return
				end
				walkTo(track[i])
			end
			if id ~= trip then
				return
			end
			if field then
				guide:PivotTo(home)
				for _, joint in { left, right, leftArm, rightArm } do
					joint.Transform = CFrame.identity
				end
				walking = false
			else
				walkTo(home.Position)
				if id == trip then
					remove()
				end
			end
		end)
	end

	return { setField = setField, approach = approach }
end

return Guide
