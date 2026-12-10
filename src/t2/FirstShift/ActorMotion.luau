-- Shared locomotion for the campus R6 rigs. All route positions are root positions.
local Paths = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")

local Motion = {}
local up = Vector3.yAxis
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
function Motion.face(position, direction)
	local aim = flat(direction)
	return if aim.Magnitude > 0.001 then CFrame.lookAt(position, position + aim) else CFrame.new(position)
end

function Motion.stand(rig)
	for _, joint in rig.Torso:GetChildren() do
		if joint:IsA("Motor6D") and (joint.Name:find("Hip") or joint.Name:find("Shoulder")) then
			joint.C0 = CFrame.new(joint.C0.Position) * joint.C1.Rotation
		end
	end
end

-- Construct transforms in torso space. The left and right R6 joint bases are mirrored.
function Motion.animator(rig)
	local torso, root = rig.Torso, rig.HumanoidRootPart
	local joints = {
		torso["Left Hip"],
		torso["Right Hip"],
		torso["Left Shoulder"],
		torso["Right Shoulder"],
		root.RootJoint,
		torso.Neck,
	}
	local bases = {}
	for i, joint in joints do
		bases[i] = joint.C0.Rotation
	end
	local previous, phase, weight = root.Position, 0, 0
	local seat, lean, carry, reach, gaze = 0, 0, 0, 0, 0
	local film = 0
	local function pose(i, frame)
		joints[i].Transform = bases[i]:Inverse() * frame * bases[i]
	end
	return function(dt, mode, toward)
		local point = root.Position
		local movement = flat(point - previous)
		local delta = movement.Magnitude
		previous = point
		delta = math.min(delta, 20 * dt)
		local blend = 1 - math.exp(-10 * dt)
		weight += (math.min(delta / math.max(dt * 4, 0.001), 1) - weight) * blend
		seat += ((if mode == "Sit" then 1 else 0) - seat) * blend
		lean += ((if mode == "Lean" then 1 else 0) - lean) * blend
		carry += ((if mode == "Carry" or mode == "Tired" then 1 else 0) - carry) * blend
		reach += ((if mode == "Reach" then 1 else 0) - reach) * blend
		local shot = time() + (rig:GetAttribute("AudienceSlot") or 0) * 2.37
		local recording = mode == "Film" and shot % 17 < 12.5
		film += ((if recording then 1 else 0) - film) * (1 - math.exp(-3.2 * dt))
		local yaw = 0
		if toward then
			local aim = root.CFrame:PointToObjectSpace(toward)
			yaw = math.clamp(-math.atan2(aim.X, -aim.Z), -1.08, 1.08)
		end
		gaze += (yaw - gaze) * blend
		phase += delta * (if movement:Dot(root.CFrame.LookVector) < 0 then -1.38 else 1.38)
		local swing = math.sin(phase) * weight * (1 - seat)
		local sway = math.cos(phase) * weight * (1 - seat)
		local tired = if mode == "Tired" then 0.20 + 0.055 * math.sin(time() * 4.8) else 0
		local breath = math.sin(time() * 1.8 + #rig.Name) * 0.015
		pose(1, CFrame.Angles(1.48 * seat + 0.53 * swing, 0, -0.035 * weight))
		pose(2, CFrame.Angles(1.48 * seat - 0.53 * swing, 0, 0.035 * weight))
		pose(3, CFrame.Angles(-0.49 * swing + 0.18 * seat + 1.34 * lean + 0.49 * reach + breath, 0, -0.045))
		pose(
			4,
			CFrame.Angles(
				0.49 * swing * (1 - carry)
					+ 0.18 * seat
					+ 1.34 * lean
					+ 0.80 * reach
					+ 0.10 * carry
					- breath
					+ film * 2.28,
				film * (0.18 + 0.12 * math.sin(shot * 0.67)),
				0.055 + 0.12 * carry - film * 0.22
			)
		)
		pose(
			5,
			CFrame.new(0, -0.09 * math.abs(sway) - 0.07 * lean, -0.34 * lean)
				* CFrame.Angles(-0.17 * lean - 0.09 * reach - 0.055 * weight - tired, -0.045 * swing, 0.029 * sway)
		)
		pose(6, CFrame.Angles(-0.13 * lean + breath - tired * 0.45, 0.045 * swing + gaze, -0.018 * sway))
	end
end

function Motion.turn(root, direction, seconds, active)
	local start = root.CFrame
	local finish = Motion.face(root.Position, direction)
	local t = 0
	while t < 1 and active() do
		t = math.min(1, t + RunService.Heartbeat:Wait() / seconds)
		if active() then
			root.CFrame = start:Lerp(finish, t * t * (3 - 2 * t))
		end
	end
end

function Motion.clear(from, to, ignore)
	local delta = to - from
	if delta.Magnitude < 0.05 then
		return true
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = ignore
	return workspace:Blockcast(CFrame.new(from), Vector3.new(2.4, 3.8, 2.4), delta, params) == nil
end

function Motion.route(from, to, ignore)
	if math.abs(to.Y - from.Y) < 0.8 and Motion.clear(from, to, ignore) then
		return { to }
	end
	local path = Paths:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
	local ok = pcall(path.ComputeAsync, path, from, to)
	local points = {}
	if ok and path.Status == Enum.PathStatus.Success then
		local surface = RaycastParams.new()
		surface.RespectCanCollide = true
		surface.FilterDescendantsInstances = ignore
		local waypoints = path:GetWaypoints()
		path:Destroy()
		for i, waypoint in waypoints do
			if i > 1 then
				local hit = workspace:Raycast(waypoint.Position + up * 2.15, -up * 5, surface)
				table.insert(points, (if hit then hit.Position else waypoint.Position) + up * 3)
			end
		end
		-- The navigation mesh can snap a goal across a thin partition. Never append a blocked tail.
		local last = points[#points] or from
		if (last - to).Magnitude > 4 or not Motion.clear(last, to, ignore) then
			return nil
		end
		table.insert(points, to)
		return points
	end
	path:Destroy()
	return nil
end

function Motion.walk(root, points, speed, active, facing)
	if not points then
		return false
	end
	for _, target in points do
		while active() do
			local dt = RunService.Heartbeat:Wait()
			if not active() then
				return false
			end
			local cf = root.CFrame
			local offset = target - cf.Position
			if offset.Magnitude < 0.08 then
				break
			end
			local step = math.min(speed * math.min(dt, 0.12), offset.Magnitude)
			local pos = cf.Position + offset.Unit * step
			local rot = if flat(offset).Magnitude > 0.12
				then Motion.face(pos, facing or offset).Rotation
				else cf.Rotation
			root.CFrame = CFrame.new(pos) * cf.Rotation:Lerp(rot, 1 - math.exp(-14 * dt))
		end
		if not active() then
			return false
		end
	end
	return true
end
return Motion
