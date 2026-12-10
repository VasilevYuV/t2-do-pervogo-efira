-- Run on the Studio server. One walking route before the shuttle and a separate circuit after it.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local pathfinding = game:GetService("PathfindingService")
local campus = workspace:WaitForChild("Campus")
local route = campus.Route
local officeLevel = campus.OfficeLevel
local festivalLevel = campus.FestivalLevel
local office = officeLevel.Office
local spawn = officeLevel.OfficeStreet.Spawn
assert(spawn:IsA("SpawnLocation") and spawn.Enabled, "The office approach needs an active spawn")
assert(campus.CampusTransit:IsA("Script"), "Missing transit controller")
assert((route.LiftUpper.Position - route.LiftLobby.Position).Y >= 50, "The lift must reach the fifth floor")
local stops = {
	{ officeLevel.ShuttleStop.Shuttle.Door, route.OfficeBoarding },
	{ festivalLevel.ShuttleStop.Shuttle.Door, route.FestivalBoarding },
}
local bank = office.Lifts
assert(#bank:GetChildren() == 6, "There must be three facing pairs of lifts")
for _, lift in bank:GetChildren() do
	assert(lift.Cabin.Deck.CanCollide and #lift.Landings:GetChildren() == 5, "Incomplete cabin " .. lift.Name)
	for n = 1, 5 do
		local l = lift.Landings["Floor" .. n]
		assert(
			l.Call.Ride.ClickablePrompt
				and l.Call.CanQuery
				and l.Call.Click
				and l.Left.CanCollide
				and l.Right.CanCollide
		)
		assert(math.abs(l.DoorTrack.Position.Y - ((n - 1) * 21 + 0.025)) < 0.02, "Threshold height")
	end
end
local staff = game.CollectionService:GetTagged("OfficeWorker")
assert(#staff >= 15 and table.find(staff, office.Lobby.Reception.Secretary))
for _, npc in staff do
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	assert(humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 and npc:FindFirstChildOfClass("Accessory"))
	assert(npc.Torso.Neck.Part1 == npc.Head and npc.HumanoidRootPart.RootJoint.Part1 == npc.Torso)
end
local officePeople = office:WaitForChild("AmbientPeople", 5)
local festivalPeople = festivalLevel.FestivalGrounds:WaitForChild("AmbientPeople", 5)
assert(officePeople and #officePeople:GetChildren() >= 10, "Missing office colleagues and visitors")
assert(festivalPeople and #festivalPeople:GetChildren() >= 13, "Missing performers, crew or audience")
local slots, outfits, guests, initialStage, initialCircles = {}, {}, 0, 0, 0
local stageGeometry = OverlapParams.new()
stageGeometry.RespectCanCollide = true
stageGeometry.FilterType = Enum.RaycastFilterType.Include
stageGeometry.FilterDescendantsInstances = { festivalLevel.FestivalGrounds }
for _, actor in festivalPeople:GetChildren() do
	local slot = actor:GetAttribute("AudienceSlot")
	if slot and slot <= 26 then
		if actor:GetAttribute("StageGuest") then
			initialStage += 1
		else
			initialCircles += 1
		end
	end
	if actor:GetAttribute("StageGuest") then
		assert(slot and slot >= 1 and slot <= 70 and not slots[slot], "Duplicate audience spot")
		slots[slot] = true
		if actor:GetAttribute("WatchingStage") then
			local hits =
				workspace:GetPartBoundsInBox(actor.PrimaryPart.CFrame, Vector3.new(3.55, 4.35, 1.9), stageGeometry)
			assert(#hits == 0, "Audience spot intersects scenery: " .. slot)
		end
		guests += 1
		local look = actor.Shirt.ShirtTemplate
			.. actor.Shirt.Color3:ToHex()
			.. actor.Pants.PantsTemplate
			.. actor.Pants.Color3:ToHex()
		outfits[look] = (outfits[look] or 0) + 1
		assert(outfits[look] <= 3, "Repeated festival outfit")
	end
end
assert(initialStage == 14 and initialCircles == 12, "Start with 14 at the stage and four other trios")
assert(guests >= 14 and guests <= 46, "Audience outside the planned range")
local visitor = officePeople:WaitForChild("Посетитель Никита")
local deadline = time() + 35
while not visitor:GetAttribute("SeatedAtSofa") and time() < deadline do
	task.wait(0.25)
end
assert(visitor:GetAttribute("Pose") == "Sit" and visitor:GetAttribute("SeatedAtSofa"), "Visitor did not reach a sofa")
local closest = math.huge
for _, part in office.Lobby:GetDescendants() do
	if part.Name == "SeatCushion" then
		closest = math.min(closest, (part.Position - visitor.PrimaryPart.Position).Magnitude)
	end
end
assert(closest < 1.6, "Visitor is sitting off the cushion")

for _, group in { officePeople, festivalPeople } do
	for _, actor in group:GetChildren() do
		assert(actor.Humanoid.RigType == Enum.HumanoidRigType.R6 and actor.Shirt and actor.Pants)
		assert(actor.Head:FindFirstChild("Speak") == nil, "Background actor offers a copied quest")
		for _, part in actor:GetDescendants() do
			assert(not part:IsA("BasePart") or not part.CanCollide, "Actor blocks the route: " .. actor.Name)
		end
	end
end
for _, member in officePeople:GetChildren() do
	if not member:HasTag("OfficeWorker") then
		continue
	end
	for _, other in staff do
		if member ~= other then
			assert((member.HumanoidRootPart.Position - other.HumanoidRootPart.Position).Magnitude > 3, "Shared chair")
		end
	end
end
local function solid(from, delta)
	local p = RaycastParams.new()
	p.RespectCanCollide = true
	local hit = workspace:Raycast(from, delta, p)
	assert(hit and hit.Instance.Transparency == 0, "Open service wall at " .. tostring(from))
end
for n = 2, 3 do
	local y = 21 * (n - 1)
	for _, dy in { 2, 8, 15 } do
		solid(Vector3.new(22, y + dy, -27), Vector3.new(12, 0, 0))
		solid(Vector3.new(-59, y + dy, 2), Vector3.new(0, 0, 15))
	end
end
for _, pair in stops do
	local button, anchor = pair[1], pair[2]
	assert(button.Ride:IsA("ProximityPrompt") and button.Ride.Enabled, "Missing ride prompt")
	assert(
		(button.Position - anchor.Position - Vector3.new(0, 3, 0)).Magnitude < button.Ride.MaxActivationDistance,
		"No boarding prompt within reach of " .. anchor.Name
	)
end
local gap = (route.FestivalBoarding.Position - route.OfficeBoarding.Position).Magnitude
assert(gap > game:GetService("Lighting").FogEnd, "Both levels should have independent horizons")
local spawns = 0
for _, object in campus:GetDescendants() do
	if object:IsA("TextLabel") then
		assert(object.TextWrapped and object.TextScaled, "Unreadable printed sign: " .. object:GetFullName())
	elseif object:IsA("SpawnLocation") and object.Enabled then
		spawns += 1
	end
end
assert(spawns == 1, "New players must always start on the office street")

local walks = {
	{ spawn, route.OfficeEntry },
	{ route.OfficeEntry, route.Reception },
	{ route.Reception, route.Turnstile },
	{ route.SecureSide, route.LiftLobby },
	{ route.LiftUpper, route.DispatchDesk },
	{ route.DispatchDesk, route.YuraDesk },
	{ route.LabBench, route.YuraDesk },
	{ route.YuraDesk, route.LiftUpper },
	{ route.LabBench, route.LiftUpper },
	{ route.LabBench, route.StairTop },
	{ route.LiftLobby, route.SecureSide },
	{ route.Turnstile, route.OfficeBoarding },
	{ route.OfficeArrival, route.Reception },
	{ route.FestivalArrival, route.GateApproach },
	{ route.GateApproach, route.GateMeasure },
	{ route.GateMeasure, route.StageMeasure },
	{ route.StageMeasure, route.FieldBench },
	{ route.FieldBench, route.GateMeasure },
	{ route.GateMeasure, route.FieldBench },
	{ route.FieldBench, route.StageMeasure },
	{ route.StageMeasure, route.FinalScreen },
	{ route.FinalScreen, route.FestivalBoarding },
}
local stairs = { route.StairFoot, route.Stair2, route.Stair3, route.Stair4, route.StairTop }
local rooms = { route.SecureSide, route.ServiceLobby2, route.ServiceLobby3, route.PlanningStudio, route.LabBench }
for floor = 1, 5 do
	table.insert(walks, { stairs[floor], rooms[floor] })
	if floor > 1 then
		table.insert(walks, { stairs[floor - 1], stairs[floor] })
		table.insert(walks, { stairs[floor], stairs[floor - 1] })
	end
end
local aboveFloor = Vector3.new(0, 2, 0)
local failures = {}
for _, pair in walks do
	local origin, target = pair[1], pair[2]
	local path = pathfinding:CreatePath({ AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = false })
	path:ComputeAsync(origin.Position + aboveFloor, target.Position + aboveFloor)
	if path.Status ~= Enum.PathStatus.Success then
		table.insert(failures, origin.Name .. " -> " .. target.Name)
	end
	path:Destroy()
end
assert(#failures == 0, table.concat(failures, ", "))
return ("%d walkable routes, six passenger lifts on five floors, %d staff, two shuttle stops and one spawn verified"):format(
	#walks,
	#staff
)
