local Paths = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)

local Trail = {}
local player = Players.LocalPlayer
local up = Vector3.yAxis

local spacing, horizon = 4.25, 46

local function bulb(parent, name, size, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * size
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = parent
	return part
end

-- Carry the spacing across waypoint boundaries, including the rounded corners.
local function drawLights(folder, lights, path, ray)
	local points = { path[1] }
	for i = 2, #path - 1 do
		local a, b, c = path[i - 1], path[i], path[i + 1]
		local incoming, outgoing = b - a, c - b
		if incoming.Magnitude > 0.1 and outgoing.Magnitude > 0.1 then
			local radius = math.min(1.1, incoming.Magnitude / 3, outgoing.Magnitude / 3)
			local enter, leave = b - incoming.Unit * radius, b + outgoing.Unit * radius
			table.insert(points, enter)
			table.insert(points, (enter + b * 2 + leave) / 4)
			table.insert(points, leave)
		end
	end
	table.insert(points, path[#path])
	local length = 0
	for i = 2, #points do
		length += (points[i] - points[i - 1]).Magnitude
	end
	-- Reference the destination so lights stay put as the player walks towards them.
	local nextLight = 2 + (length - 2) % spacing
	local distance, used = 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local delta = b - a
		local edge = distance + delta.Magnitude
		while nextLight <= math.min(edge, horizon) and edge > distance do
			local base = a:Lerp(b, (nextLight - distance) / (edge - distance))
			local ground = workspace:Raycast(base + up * 2.3, -up * 6, ray)
			if ground and ground.Normal.Y >= 0.55 then
				used += 1
				local glow = lights[used]
				if not glow then
					glow = bulb(folder, "Glow", 0.84, Ink.rose)
					bulb(glow, "Core", 0.39, Ink.blush)
					lights[used] = glow
				end
				local point = ground.Position + ground.Normal * 0.28
				glow.Position, glow.Core.Position = point, point
				glow.Transparency = 0.62 + nextLight / horizon * 0.15
				glow.Core.Transparency = 0.03 + nextLight / horizon * 0.22
			end
			nextLight += spacing
		end
		distance = edge
		if nextLight > horizon then
			break
		end
	end
	for i = used + 1, #lights do
		lights[i].Transparency, lights[i].Core.Transparency = 1, 1
	end
end

local function routeGoal(step, state, map, root, bank)
	local pos = root.Position
	local id = step.id
	if id == "intro" or id == "call" or id == "done" or id == "career" then
		return nil
	end
	if player:GetAttribute("ShiftAtFestival") then
		if step.survey then
			local done = state.samples[id]
			if done.gateMeter then
				return map.StageMeasure
			end
			if done.stageMeter then
				return map.GateMeasure
			end
			return if (pos - map.GateMeasure).Magnitude <= (pos - map.StageMeasure).Magnitude
				then map.GateMeasure
				else map.StageMeasure
		end
		if id == "close" then
			return map.CameraAisle
		end
		return map.FieldBench
	end

	local height = (map.LiftUpper.Y - map.LiftLobby.Y) / 4
	local level = math.clamp(math.round((pos.Y - 3 - map.LiftLobby.Y) / height) + 1, 1, 5)
	local upper = id == "floor" or id == "meetYura" or id == "ticket" or id == "kit" or id == "invite"
	if upper and level == 1 and pos.Z > map.Turnstile.Z - 5 and not player:GetAttribute("ShiftScannedLane") then
		return map.Turnstile
	end
	if level ~= (if upper then 5 else 1) then
		if bank then
			for _, shaft in bank:GetChildren() do
				local deck = shaft:FindFirstChild("Cabin") and shaft.Cabin:FindFirstChild("Deck")
				if not deck then
					continue
				end
				local relative = deck.CFrame:PointToObjectSpace(pos)
				if math.abs(relative.X) < 7.5 and math.abs(relative.Z) < 7 and relative.Y > 0 and relative.Y < 9 then
					return nil
				end
				if
					shaft:GetAttribute("Floor") == level
					and shaft:GetAttribute("State") == "Open"
					and relative.Z > 6
					and relative.Z < 19
					and math.abs(relative.X) < 9
				then
					return deck.Position + up * 0.4
				end
			end
		end
		return map.LiftLobby + up * (level - 1) * height
	end
	if id == "pass" then
		return map.Reception
	end
	local lane = player:GetAttribute("ShiftScannedLane")
	local offset = if lane == "Lane2" then 7 elseif lane == "Lane3" then 14 else 0
	if id == "gate" then
		return if lane then map.SecureSide + Vector3.xAxis * offset else map.Turnstile
	end
	if id == "ticket" then
		return map.DispatchDesk
	end
	if id == "meetYura" or id == "invite" then
		return map.YuraDesk
	end
	if id == "kit" then
		return map.LabBench
	end
	if pos.Z < map.Turnstile.Z - 5 and not lane then
		return map.SecureSide:Lerp(map.Turnstile, 0.18)
	end
	if lane and pos.Z < map.Turnstile.Z then
		return map.Turnstile + Vector3.xAxis * offset
	end
	return map.OfficeBoarding
end

function Trail.mount(context)
	local anchor = Instance.new("Folder")
	anchor.Name = "ObjectiveTrail"
	anchor.Parent = workspace
	local lights = {}
	local enabled = true
	local generation = 0
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.RespectCanCollide = true
	local lastGoal, lastStart, drawn, nextUpdate
	local function clear()
		if lastGoal then
			anchor:ClearAllChildren()
			table.clear(lights)
		end
		lastGoal, lastStart, drawn = nil, nil, nil
	end
	task.spawn(function()
		while anchor.Parent do
			task.wait(0.24)
			local step, state, map = context()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local campus = workspace:FindFirstChild("Campus")
			local office = campus
				and campus:FindFirstChild("OfficeLevel")
				and campus.OfficeLevel:FindFirstChild("Office")
			local goal = if enabled
					and root
					and step
					and map
				then routeGoal(step, state, map, root, office and office:FindFirstChild("Lifts"))
				else nil
			if not goal or (root.Position - goal).Magnitude < 4.4 then
				clear()
				continue
			end
			if lastGoal == goal and (lastStart - root.Position).Magnitude < 3.2 and os.clock() < nextUpdate then
				continue
			end
			local start = root.Position
			if lastGoal ~= goal then
				clear()
			end
			lastGoal, lastStart = goal, start
			local attempt = generation
			ray.FilterDescendantsInstances = { player.Character, anchor }
			ray.CollisionGroup = root.CollisionGroup
			local nav =
				Paths:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
			local ok = pcall(nav.ComputeAsync, nav, start, goal + up * 1.6)
			local positions = {}
			if ok and nav.Status == Enum.PathStatus.Success then
				for _, waypoint in nav:GetWaypoints() do
					table.insert(positions, waypoint.Position)
				end
			elseif math.abs(start.Y - goal.Y) < 5 and (start - goal).Magnitude < 60 then
				-- On small ramps the navmesh can end early. Only show a direct stretch if an avatar fits.
				local finish = Vector3.new(goal.X, start.Y, goal.Z)
				if
					(finish - start).Magnitude > 0.1
					and not workspace:Blockcast(CFrame.new(start), Vector3.new(2.4, 3.2, 2.4), finish - start, ray)
				then
					positions = { start - up * 2.5, goal }
				end
			end
			nav:Destroy()
			local active, latest, latestMap = context()
			if
				not enabled
				or attempt ~= generation
				or active ~= step
				or not latest
				or latest.revision ~= state.revision
				or map ~= latestMap
				or not root.Parent
			then
				clear()
			elseif #positions >= 2 then
				drawLights(anchor, lights, positions, ray)
				drawn = true
			elseif drawn then
				for _, light in lights do
					light.Transparency, light.Core.Transparency = 1, 1
				end
				drawn = false
			end
			nextUpdate = os.clock() + (if drawn then 3 else 0.8)
		end
	end)
	return function(on)
		enabled = on
		generation += 1
		clear()
	end
end

return Trail
