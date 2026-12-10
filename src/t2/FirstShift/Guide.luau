local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Tags = game:GetService("CollectionService")
local Motion = require(script.Parent.ActorMotion)
local Laptop = require(script.Parent.GuideLaptop)

local Guide = {}
local gap = 3.6
local grip = CFrame.new(0.52, -0.75, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)
local up = Vector3.yAxis
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- Each trainee sees one continuous shift, even when other players are at different checkpoints.
function Guide.mount(findStation, getRoute, onCatchUp)
	local player = Players.LocalPlayer
	local actor, original, laptop, animate, lookingAt
	local scene, mode, pose, token = nil, "Idle", nil, 0
	local joined, field, stepId = false, false, nil
	local farSince, tiredUntil = nil, 0
	local computer, angle, size, carried = nil, 0, 1, false
	local officeHome, officeTable, fieldHome, fieldTable
	local template = Storage:WaitForChild("ShiftGuideRig")
	local function root()
		return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	end
	local function setMode(value)
		mode = value
		if actor then
			actor:SetAttribute("GuideState", value)
		end
	end
	local function setComputer(cf, a, scale)
		scale = scale or 1
		if laptop and (computer ~= cf or angle ~= a or size ~= scale) then
			computer, angle, size = cf, a, scale
			laptop.set(cf, a, scale)
		end
	end
	local function hand()
		return actor["Right Arm"].CFrame * grip
	end
	local function hold()
		laptop.hold(actor["Right Arm"], grip)
		carried, size, angle, pose = true, 0.7, 0, "Carry"
	end
	local function hide(worker, hidden)
		for _, p in worker:GetDescendants() do
			if p:IsA("BasePart") or p:IsA("Decal") then
				p.LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
		if worker.Head:FindFirstChild("Speak") then
			worker.Head.Speak.Enabled = not hidden and stepId ~= "invite" and stepId ~= "meetYura"
		end
	end
	local function reset()
		lookingAt, farSince, tiredUntil = nil, nil, 0
		token += 1
		if actor then
			actor:Destroy()
		end
		if laptop then
			laptop.destroy()
		end
		if original and original.Parent then
			hide(original, false)
		end
		actor, original, laptop, animate, computer, carried = nil, nil, nil, nil, nil, false
		setMode("Idle")
	end
	local function clone(cf)
		actor = template:Clone()
		actor.Name = "YuraOnShift"
		Motion.stand(actor)
		actor:PivotTo(cf)
		actor.Parent = workspace
		for _, p in actor:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			end
		end
		animate = Motion.animator(actor)
		if not laptop then
			laptop = Laptop.new()
		end
	end
	local function current(id)
		return token == id and actor and actor.Parent ~= nil
	end
	local function travel(to, speed, id)
		if not current(id) then
			return false
		end
		local r = actor.PrimaryPart
		local path = Motion.route(r.Position, to, { actor, player.Character })
		return current(id) and Motion.walk(r, path, speed, function()
			return current(id)
		end)
	end
	local function turn(direction, id, seconds)
		Motion.turn(actor.PrimaryPart, direction, seconds or 0.4, function()
			return current(id)
		end)
	end
	local function moveLaptop(target, targetAngle, duration, id, targetSize)
		local start, a, startSize = computer, angle, size
		local t = 0
		while t < 1 and current(id) do
			t = math.min(1, t + RunService.Heartbeat:Wait() / duration)
			if not current(id) then
				return
			end
			local blend = t * t * (3 - 2 * t)
			setComputer(
				start:Lerp(target(), blend) + up * (math.sin(t * math.pi) * 0.18),
				a + (targetAngle - a) * blend,
				startSize + ((targetSize or 1) - startSize) * blend
			)
		end
	end
	local function atTable(id)
		pose = if carried then "Carry" else nil
		if not travel(fieldHome.Position, 11, id) then
			return false
		end
		turn(fieldHome.LookVector, id)
		if not current(id) then
			return false
		end
		if carried then
			computer = laptop.release()
			carried = false
			pose = "Reach"
			moveLaptop(function()
				return fieldTable
			end, 0, 0.65, id)
			moveLaptop(function()
				return fieldTable
			end, 106, 0.58, id)
		end
		if not current(id) then
			return false
		end
		pose = "Lean"
		setMode("AtTable")
		return true
	end

	local function catchUpSpot(owner)
		local ignore = { actor, owner.Parent }
		local ray = RaycastParams.new()
		ray.FilterDescendantsInstances, ray.RespectCanCollide = ignore, true
		local room = OverlapParams.new()
		room.FilterDescendantsInstances, room.RespectCanCollide = ignore, true
		local floor = workspace:Raycast(owner.Position, -up * 9, ray)
		if not floor then
			return nil
		end
		for _, degrees in { 0, 55, -55, 100, -100, 145, -145, 180 } do
			local offset = (owner.CFrame.Rotation * CFrame.Angles(0, math.rad(degrees), 0)).ZVector * gap
			local surface = workspace:Raycast(floor.Position + flat(offset) + up * 3, -up * 5, ray)
			if surface and surface.Normal.Y > 0.8 and math.abs(surface.Position.Y - floor.Position.Y) < 1.6 then
				local center = surface.Position + up * 3
				if
					#workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(2.8, 4.9, 2.8), room) == 0
					and Motion.clear(floor.Position + up * 3, center, ignore)
				then
					return Motion.face(center, owner.Position - center)
				end
			end
		end
		return nil
	end
	local function checkSeparation(owner)
		if
			not (owner and joined and not field and actor and carried)
			or (mode ~= "Following" and mode ~= "CatchUp" and mode ~= "Joining")
			or owner.Anchored
			or owner:GetAttribute("RidingLift")
			or (actor.PrimaryPart.Position - owner.Position).Magnitude <= 32
		then
			farSince = nil
			return
		end
		local now = time()
		farSince = farSince or now
		if now - farSince < 5 then
			return
		end
		local spot = catchUpSpot(owner)
		if spot then
			token += 1
			actor.PrimaryPart.CFrame = spot
			farSince, tiredUntil = nil, now + 5
			setMode("CatchUp")
			onCatchUp()
		end
	end

	local function follow(id)
		local r = actor.PrimaryPart
		local owner = root()
		if not owner then
			return
		end
		local function feetOf(target)
			local hum = target.Parent:FindFirstChildOfClass("Humanoid")
			local sole = if hum and hum.RigType == Enum.HumanoidRigType.R15
				then hum.HipHeight + target.Size.Y / 2
				else 3
			return target.Position + up * (3 - sole)
		end
		local last = feetOf(owner)
		local trail = { last }
		local length = 0
		local heading = flat(owner.CFrame.LookVector).Unit
		local ignore = { actor, owner.Parent }
		local detourSide, path, nextPlan = 0, nil, 0
		local lift, cabinOffset
		setMode("Following")
		while current(id) and not field and root() == owner do
			local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
			if not current(id) then
				return
			end
			local here = feetOf(owner)
			local liftName = owner:GetAttribute("RidingLift")
			if liftName then
				if not lift or not lift:IsDescendantOf(workspace) or lift.Parent.Parent.Name ~= liftName then
					local campus = workspace:FindFirstChild("Campus")
					local bank = campus and campus:FindFirstChild("Lifts", true)
					local shaft = bank and bank:FindFirstChild(liftName)
					local cabin = shaft and shaft:FindFirstChild("Cabin")
					lift = cabin and cabin:FindFirstChild("Deck")
					if lift then
						local rider = lift.CFrame:PointToObjectSpace(here)
						local companion = lift.CFrame:PointToObjectSpace(r.Position)
						local left = companion.X < rider.X
						if rider.X - gap < -5.8 then
							left = false
						elseif rider.X + gap > 5.8 then
							left = true
						end
						cabinOffset = CFrame.new(
							rider.X + (if left then -gap else gap),
							rider.Y,
							math.clamp(rider.Z, -5, 4)
						) * lift.CFrame:ToObjectSpace(r.CFrame).Rotation
					end
				end
				if lift then
					r.CFrame = lift.CFrame * cabinOffset
				end
				last = here
				continue
			elseif lift then
				lift, path, nextPlan = nil, nil, 0
				trail, length, last = { here }, 0, here
				heading = flat(here - r.Position)
				heading = if heading.Magnitude > 0.01 then heading.Unit else flat(owner.CFrame.LookVector).Unit
			end
			local delta = here - last
			if delta.Magnitude > 15 then
				break
			end
			if delta.Magnitude >= 0.14 then
				if flat(delta).Magnitude > 0.08 then
					heading = flat(delta).Unit
				end
				table.insert(trail, here)
				length += delta.Magnitude
				last = here
				while #trail > 1 and length - (trail[2] - trail[1]).Magnitude >= gap do
					local first = table.remove(trail, 1)
					length -= (trail[1] - first).Magnitude
				end
			end
			local target = trail[1]
			if #trail > 1 and length > gap then
				target = target + (trail[2] - target).Unit * (length - gap)
			elseif length < gap then
				target -= heading * (gap - length)
			end
			-- A folded trail can end on top of its owner after a U-turn.
			local radial = flat(target - here)
			if radial.Magnitude < gap - 0.02 and math.abs(target.Y - here.Y) < 2 then
				local outward = if radial.Magnitude > 0.3 then radial.Unit else -heading
				target = Vector3.new(here.X, target.Y, here.Z) + outward * gap
			end
			local position = r.Position
			if (target - position).Magnitude < 0.14 then
				continue
			end
			if not Motion.clear(position, target, ignore) then
				if time() >= nextPlan then
					nextPlan = time() + 0.65
					path = Motion.route(position, target, ignore)
					if not current(id) or root() ~= owner then
						return
					end
				end
				while path and path[1] and (path[1] - position).Magnitude < 0.35 do
					table.remove(path, 1)
				end
				if not path or not path[1] then
					continue
				end
				target = path[1]
			else
				path = nil
			end
			local leg = target - position
			local stride = math.min(leg.Magnitude, (owner.Parent.Humanoid.WalkSpeed + 3) * dt)
			local step = leg.Unit * stride
			local away = flat(position - here)
			local planar = flat(leg)
			local along = if planar.Magnitude > 0.001
				then math.clamp(-away:Dot(planar.Unit), 0, planar.Magnitude)
				else 0
			local near = if planar.Magnitude > 0.001 then away + planar.Unit * along else away
			if math.abs(position.Y - here.Y) < 3 and near.Magnitude < 2.85 and away.Magnitude < 5.2 then
				local normal = if away.Magnitude > 0.01 then away.Unit else -heading
				local tangent = Vector3.new(-normal.Z, 0, normal.X)
				if detourSide == 0 then
					detourSide = if tangent:Dot(planar) < 0 then -1 else 1
				end
				local outward = math.clamp((3.35 - away.Magnitude) * 1.8, 0, 2.5)
				local function around(side)
					return (tangent * side + normal * outward).Unit
				end
				local direction = around(detourSide)
				if not Motion.clear(position, position + direction * 1.4, ignore) then
					direction = around(-detourSide)
					if not Motion.clear(position, position + direction * 1.4, ignore) then
						continue
					end
					detourSide = -detourSide
				end
				step = direction * stride
			else
				detourSide = 0
			end
			if Motion.clear(position, position + step, ignore) then
				local rot = if flat(step).Magnitude > 0.001
					then Motion.face(position, step).Rotation
					else r.CFrame.Rotation
				r.CFrame = CFrame.new(position + step) * r.CFrame.Rotation:Lerp(rot, 1 - math.exp(-14 * dt))
			end
		end
		if current(id) then
			setMode("CatchUp")
		end
	end

	local function departOffice(id)
		pose = "Reach"
		moveLaptop(function()
			return officeTable
		end, 0, 0.36, id)
		moveLaptop(hand, 0, 0.58, id, 0.7)
		if not current(id) then
			return
		end
		hold()
		local aisle = officeHome.Position - officeHome.LookVector * 3
		-- Back out of his own chair before joining the walking aisle.
		Motion.walk(actor.PrimaryPart, { aisle }, 6, function()
			return current(id)
		end, officeHome.LookVector)
		if current(id) then
			follow(id)
		end
	end
	local function returnFromTalk()
		if mode ~= "Talking" and mode ~= "Approaching" then
			return
		end
		token += 1
		local id = token
		lookingAt = nil
		setMode("Returning")
		task.spawn(function()
			if scene == "Field" then
				pose = nil
				if not atTable(id) and current(id) then
					setMode("ReturnPending")
				end
			else
				if officeHome and current(id) then
					pose = nil
					local aisle = officeHome.Position - officeHome.LookVector * 3
					if travel(aisle, 11, id) then
						Motion.walk(actor.PrimaryPart, { officeHome.Position }, 5, function()
							return current(id)
						end)
					end
				end
				if current(id) then
					actor:Destroy()
					actor, animate = nil, nil
					if original and original.Parent then
						hide(original, false)
					end
					setMode("Idle")
				end
			end
		end)
	end
	local function approach(key, arrived)
		local bench = key ~= "desk"
		if (bench and mode ~= "AtTable") or (not bench and (not original or mode ~= "Idle")) then
			return false
		end
		if not actor then
			hide(original, true)
			clone(officeHome)
		end
		token += 1
		local id = token
		setMode("Approaching")
		task.spawn(function()
			local owner = root()
			if not owner then
				returnFromTalk()
				arrived(false)
				return
			end
			lookingAt = owner
			task.wait(0.35)
			if not current(id) then
				return
			end
			pose = nil
			local start = if bench then fieldHome else officeHome
			local ok = Motion.walk(
				actor.PrimaryPart,
				{ start.Position - start.LookVector * (if bench then 1.65 else 3) },
				5,
				function()
					return current(id)
				end,
				start.LookVector
			)
			if not current(id) then
				return
			end
			turn(owner.Position - actor.PrimaryPart.Position, id, 0.32)
			for _ = 1, 3 do
				if not ok or not current(id) or root() ~= owner or (owner.Position - start.Position).Magnitude > 85 then
					break
				end
				local offset = flat(actor.PrimaryPart.Position - owner.Position)
				local dir = if offset.Magnitude > 0.1 then offset.Unit else Vector3.zAxis
				if offset.Magnitude <= 4.2 and math.abs(actor.PrimaryPart.Position.Y - owner.Position.Y) < 3 then
					break
				end
				local reached = false
				for _, side in { dir, Vector3.new(-dir.Z, 0, dir.X), Vector3.new(dir.Z, 0, -dir.X), -dir } do
					local dest = Vector3.new(owner.Position.X, start.Position.Y, owner.Position.Z) + side * 3.5
					if travel(dest, 12, id) then
						reached = true
						break
					end
					if not current(id) then
						return
					end
				end
				if not reached then
					break
				end
			end
			if not current(id) then
				return
			end
			if root() ~= owner or (actor.PrimaryPart.Position - owner.Position).Magnitude > 6 then
				returnFromTalk()
				arrived(false)
				return
			end
			turn(owner.Position - actor.PrimaryPart.Position, id, 0.28)
			if current(id) then
				setMode("Talking")
				arrived(true)
			end
		end)
		return true
	end

	RunService.PreSimulation:Connect(function(dt)
		if actor and animate then
			local tired = carried and time() < tiredUntil
			local gaze = if tired then root() else lookingAt
			animate(dt, if tired then "Tired" else pose, gaze and gaze.Parent and gaze.Position)
		end
	end)
	task.spawn(function()
		while task.wait(0.17) do
			local wanted = if field then "Field" else "Office"
			if scene ~= wanted then
				reset()
				scene = wanted
			end
			local owner = root()
			checkSeparation(owner)
			if not owner then
				continue
			end
			if field then
				local bench = findStation("bench")
				if not bench then
					continue
				end
				fieldTable = bench.CFrame * CFrame.new(0, bench.Size.Y / 2 + 0.065, 0.55)
				local pos = bench.Position + Vector3.new(0, 0.38, 3.55)
				fieldHome = Motion.face(pos, -bench.CFrame.ZVector)
				if not actor then
					local map = getRoute()
					if not map then
						continue
					end
					local point = map.FestivalArrival + Vector3.new(-2, 3, 0)
					clone(Motion.face(point, fieldHome.Position - point))
					hold()
					setMode("Arriving")
				end
				if mode == "Arriving" or mode == "ReturnPending" then
					token += 1
					local id = token
					local arrival = mode == "Arriving"
					setMode("WalkingToTable")
					task.spawn(function()
						local entered = not arrival or travel(fieldHome.Position + Vector3.zAxis * 10, 12, id)
						if entered and atTable(id) then
							return
						end
						task.wait(0.4)
						if current(id) then
							setMode(if arrival then "Arriving" else "ReturnPending")
						end
					end)
				end
			else
				if not original or not original.Parent then
					for _, worker in Tags:GetTagged("OfficeWorker") do
						if worker.Name == "Yura" and worker.PrimaryPart and worker:FindFirstChild("Head") then
							original = worker
							officeHome = worker.PrimaryPart.CFrame
							officeTable = officeHome * CFrame.new(-1.85, -0.095, -2.1)
							hide(worker, actor ~= nil)
							break
						end
					end
				end
				if original and original.Parent and original.Head:FindFirstChild("Speak") then
					original.Head.Speak.Enabled = not actor and stepId ~= "invite" and stepId ~= "meetYura"
				end
				if not laptop and officeTable then
					laptop = Laptop.new()
					setComputer(officeTable, 101)
				end
				if joined and mode == "Idle" and not actor then
					local take = original and original.Parent and (owner.Position - officeHome.Position).Magnitude < 70
					if original and original.Parent then
						hide(original, true)
					end
					local frame = if take then officeHome else owner.CFrame * CFrame.new(0, 0, gap)
					clone(frame)
					setMode("PickingUp")
					token += 1
					local id = token
					if take then
						task.spawn(departOffice, id)
					else
						hold()
						setMode("CatchUp")
					end
				elseif joined and mode == "CatchUp" then
					setMode("Joining")
					task.spawn(follow, token)
				end
			end
		end
	end)
	player.CharacterAdded:Connect(function()
		if scene == "Office" and joined then
			reset()
		end
	end)
	return {
		sync = function(atFestival, invited, id)
			field, joined, stepId = atFestival, invited, id
		end,
		approach = approach,
		release = returnFromTalk,
	}
end
return Guide
