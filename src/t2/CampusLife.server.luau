local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Motion = require(Storage.FirstShift.ActorMotion)
local campus = script.Parent
local office = campus.OfficeLevel.Office
local grounds = campus.FestivalLevel.FestivalGrounds
local route = campus.Route
local up = Vector3.yAxis

for _, standard in grounds:GetChildren() do
	if standard.Name == "FestivalStandard" then
		standard.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		standard:AddTag("FestivalFlag")
	end
end
for _, stack in grounds.BroadcastStage:GetChildren() do
	if stack.Name == "SpeakerStack" then
		stack.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		stack:AddTag("FestivalSpeaker")
	end
end

local function group(parent)
	local folder = Instance.new("Folder")
	folder.Name = "AmbientPeople"
	folder.Parent = parent
	return folder
end
local coworkers = group(office)
local festival = group(grounds)

-- Use the clothed R6 rigs fitted to this building. Only the original story characters offer quests.
local function character(source, name)
	local person = source:Clone()
	person.Name = name
	person.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	person.Humanoid.DisplayName = name
	person.Humanoid.EvaluateStateMachine = false
	person:RemoveTag("OfficeWorker")
	for _, prop in person.Head:GetChildren() do
		if prop.Name == "Speak" or prop.Name == "Line" then
			prop:Destroy()
		end
	end
	return person
end

local function place(person, parent, frame, tag)
	person:PivotTo(frame)
	person:AddTag(tag)
	person.Parent = parent
	-- A Humanoid enables its torso collider as soon as its model enters Workspace.
	for _, part in person:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		end
	end
end

local function seatCoworker(leadName, template, name)
	local lead = office:FindFirstChild(leadName, true)
	local island = lead.Parent
	local occupied = {}
	for _, rig in island:GetChildren() do
		if rig:IsA("Model") and rig:FindFirstChildOfClass("Humanoid") then
			table.insert(occupied, rig.HumanoidRootPart.Position)
		end
	end
	local nearest, vacancy
	for _, chair in island:GetChildren() do
		if chair.Name ~= "TaskChair" then
			continue
		end
		local seat = chair.Seat
		if (lead.HumanoidRootPart.Position - seat.Position).Magnitude < 3 then
			nearest = seat
		end
		local free = true
		for _, position in occupied do
			if (position - seat.Position).Magnitude < 3 then
				free = false
				break
			end
		end
		local leadPosition = lead.HumanoidRootPart.Position
		if
			free
			and (seat.Position - route.DispatchDesk.Position).Magnitude > 6
			and (not vacancy or (seat.Position - leadPosition).Magnitude < (vacancy.Position - leadPosition).Magnitude)
		then
			vacancy = seat
		end
	end
	if nearest and vacancy then
		local person = character(office:FindFirstChild(template, true), name)
		place(
			person,
			coworkers,
			vacancy.CFrame * nearest.CFrame:ToObjectSpace(lead.HumanoidRootPart.CFrame),
			"OfficeWorker"
		)
	end
end

for _, seat in
	{
		{ "PassDesk", "Planner", "Лидия" },
		{ "Planner", "Dispatcher", "Рита" },
		{ "PlannerEast", "SurveyLead", "Артур" },
		{ "RFPlanner", "Designer", "Борис" },
		{ "Designer", "RadioAnalyst", "Инна" },
		{ "RadioOperator", "TransportLead", "Арсений" },
		{ "Dispatcher", "Surveyor", "Стас" },
		{ "LabEngineer", "Planner", "Олеся" },
	}
do
	seatCoworker(table.unpack(seat))
end

-- These classic shirts are fitted to the same R6 rigs as the office staff.
local shirts = {}
for _, name in { "Designer", "Planner", "RFPlanner", "TransportLead", "SurveyLead" } do
	table.insert(shirts, office:FindFirstChild(name, true).Shirt.ShirtTemplate)
end
local fabrics = { "FFFFFF", "BCCEDD", "DFC9B5", "B8CABA", "C4B8D3", "D5AEB4", "A8B4CA", "E8DAB6" }
local trousers = { "FFFFFF", "B5C9D8", "C6B9AB", "B8B8C2" }
local function outfit(person, index)
	local n = index - 1
	person.Shirt.ShirtTemplate = shirts[n % #shirts + 1]
	person.Shirt.Color3 = Color3.fromHex(fabrics[(math.floor(n / #shirts) + (n % #shirts) * 3) % #fabrics + 1])
	person.Pants.Color3 = Color3.fromHex(trousers[(math.floor(n / (#shirts * #fabrics)) + n) % #trousers + 1])
end

local function standing(parent, template, name, feet, facing, style)
	local person = character(office:FindFirstChild(template, true), name)
	Motion.stand(person)
	if style then
		outfit(person, style)
	end
	place(person, parent, Motion.face(feet + up * 3, facing - feet), "CampusPerson")
	return person
end

local reception = route.Reception.Position
local visitor =
	standing(coworkers, "Surveyor", "Посетитель Никита", reception + Vector3.new(2, 0, 3), reception)
-- His denim jacket identifies the visitor in the lobby.
visitor.Shirt.ShirtTemplate = "rbxassetid://398633582"
visitor.Pants.PantsTemplate = "rbxassetid://382537805"
task.spawn(function()
	local root = visitor.HumanoidRootPart
	local function active()
		return visitor.Parent ~= nil
	end
	task.wait(2)
	local cushions = {}
	for _, part in office.Lobby:GetDescendants() do
		if part.Name == "SeatCushion" and part.Parent.Name == "LoungeSofa" then
			table.insert(cushions, part)
		end
	end
	table.sort(cushions, function(a, b)
		return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude
	end)
	while active() do
		for _, cushion in cushions do
			local sofa = cushion.Parent
			local back
			for _, piece in sofa:GetChildren() do
				if
					piece.Name == "UpholsteredBack"
					and (
						not back
						or (piece.Position - cushion.Position).Magnitude
							< (back.Position - cushion.Position).Magnitude
					)
				then
					back = piece
				end
			end
			local outward = ((cushion.Position - back.Position) * Vector3.new(1, 0, 1)).Unit
			local along = cushion.CFrame.RightVector
				* math.sign((cushion.Position - sofa.Base.Position):Dot(cushion.CFrame.RightVector))
			local seat = cushion.Position + up * (cushion.Size.Y / 2 + 1.05) + outward * 0.22
			local front = Vector3.new(cushion.Position.X, reception.Y + 3, cushion.Position.Z) + outward * 2.7
			local aisle, corner = front + along * 5.7, front + along * 1.85
			local path = Motion.route(root.Position, aisle, { visitor })
			if path and Motion.clear(aisle, corner, { visitor }) and Motion.walk(root, path, 5.8, active) then
				Motion.walk(root, { corner }, 3.8, active)
				Motion.turn(root, outward, 0.42, active)
				visitor:SetAttribute("Pose", "Sit")
				local origin = root.Position
				local elapsed = 0
				while elapsed < 1 and active() do
					elapsed = math.min(1, elapsed + RunService.Heartbeat:Wait() / 0.70)
					root.CFrame = Motion.face(origin:Lerp(seat, elapsed * elapsed * (3 - 2 * elapsed)), outward)
				end
				visitor:SetAttribute("SeatedAtSofa", true)
				return
			end
		end
		task.wait(2)
	end
end)

local cafe = route.Cafe.Position
standing(
	coworkers,
	"Estimator",
	"Курьер Саша",
	cafe + Vector3.new(10, 0, -9),
	cafe + Vector3.new(10, 0, -14),
	62
)

local plazaY = grounds.Esplanade.Position.Y + grounds.Esplanade.Size.Y / 2
local function plaza(part, dx, dz)
	return Vector3.new(part.Position.X + dx, plazaY, part.Position.Z + dz)
end
local deck = grounds.BroadcastStage.Floor
local function onStage(x, z)
	return deck.CFrame:PointToWorldSpace(Vector3.new(x, deck.Size.Y / 2, z))
end
local audience = route.StageMeasure
standing(festival, "RadioAnalyst", "Солистка Лика", onStage(-10, 8.6), audience.Position, 64)
standing(festival, "RFPlanner", "Ударник Ян", onStage(4, -2.9), audience.Position, 65)
local camera = grounds.MediaCamera.CameraBody
local operator =
	standing(festival, "PlannerEast", "Оператор Лера", plaza(camera, -3.2, 1.1), camera.Position)
local function accessory(limb, name, size, offset, color)
	local part = Instance.new("Part")
	part.Name, part.Size, part.Color = name, size, Color3.fromHex(color)
	part.Massless = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CFrame = limb.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = limb, part, offset
	weld.Parent = part
	part.Parent = limb
	return part
end
local vest = accessory(operator.Torso, "FestivalCrewVest", Vector3.new(2.05, 1.85, 1.07), CFrame.new(), "362430")
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local printGui = Instance.new("SurfaceGui")
	printGui.Face, printGui.CanvasSize = face, Vector2.new(240, 216)
	local stripe = Instance.new("TextLabel")
	stripe.Size, stripe.Position = UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.28)
	stripe.BackgroundColor3, stripe.TextColor3 = Color3.fromHex("BC216B"), Color3.new(1, 1, 1)
	stripe.BorderSizePixel, stripe.Font = 0, Enum.Font.GothamBold
	stripe.TextScaled, stripe.TextWrapped = true, true
	local printSize = Instance.new("UITextSizeConstraint")
	printSize.MaxTextSize = 29
	printSize.Parent = stripe
	stripe.Text = if face == Enum.NormalId.Front then "МЕДИАФЕСТ" else "КОМАНДА"
	stripe.Parent, printGui.Parent = printGui, vest
end
local mixing = grounds.FrontOfHouse.Console
standing(
	festival,
	"TransportLead",
	"Звукорежиссёр Данил",
	plaza(mixing, -2, 3.5),
	mixing.Position,
	67
)
local counter = grounds.PressBooth.Counter
standing(festival, "Dispatcher", "Координатор Ася", plaza(counter, 0, -2.7), plaza(counter, 0, 4), 68)
standing(festival, "SurveyLead", "Корреспондент Вера", plaza(counter, -3.4, 4.0), counter.Position, 70)
standing(festival, "Estimator", "Фотограф Антон", plaza(counter, 2.9, 4.2), counter.Position, 71)
standing(festival, "Designer", "Редактор Мила", plaza(counter, -0.5, 6.7), plaza(counter, -2, 2), 72)

local rigs = {
	"Surveyor",
	"Planner",
	"RFPlanner",
	"Designer",
	"SurveyLead",
	"PlannerEast",
	"Estimator",
	"RadioAnalyst",
	"TransportLead",
	"PassDesk",
	"LabEngineer",
}
local names = {
	"Илья",
	"Соня",
	"Егор",
	"Лиза",
	"Марат",
	"Эмма",
	"Артур",
	"Арина",
	"Тимур",
	"Ася",
	"Федя",
	"Ника",
}
local initialCount, crowdLimit = 26, 70
local arrivalSlowdown = 3
local waves = {
	before = 28,
	hypothesis = 40,
	evidence = 46,
	model = 52,
	approve = 56,
	after = 62,
	close = 67,
	career = 70,
	done = 70,
}
local requested, spawned = initialCount, 0
local function cluster(anchor, x, z, places)
	return { center = plaza(anchor, x, z), places = places }
end
local spot = Vector2.new
-- Conversation groups leave an opening between people who face one another.
local circles = {
	cluster(grounds.Esplanade, -16, 11, {
		spot(-3.9, -1.4),
		spot(-1.9, 2.6),
		spot(2.0, 3.3),
		spot(4.0, 0.1),
		spot(2.6, -3.2),
		spot(-0.9, -3.9),
	}),
	cluster(grounds.Esplanade, -43, 36, {
		spot(-4.3, 0.4),
		spot(-2.2, -2.7),
		spot(1.7, -3.0),
		spot(4.9, -1.2),
		spot(2.9, 2.6),
		spot(-0.7, 3.6),
	}),
	cluster(grounds.Esplanade, 43, 34, {
		spot(-2.1, 3.5),
		spot(1.7, 4.2),
		spot(4.1, 0.9),
		spot(2.6, -2.5),
		spot(0.0, -4.8),
		spot(-2.9, -1.2),
	}),
	cluster(grounds.Esplanade, 14, 41, {
		spot(-4.6, -2.5),
		spot(-1.3, -2.8),
		spot(2.1, -2.0),
		spot(4.4, 1.1),
		spot(0.6, 2.6),
		spot(-3.1, 3.2),
	}),
}
local stageSeats, circleSeats = 0, 0
local circleSlots = { [3] = true, [7] = true, [11] = true }
-- Fill both sides of the front rows first and leave the survey aisle open in the middle.
-- The field headquarters occupies three places on the left. Seat those guests behind the center.
local seatsByHeadquarters = { [30] = 46, [40] = 47, [42] = 48 }
local function stageSpot(seat)
	seat = seatsByHeadquarters[seat] or seat
	local row, column
	if seat < 16 then
		row, column = seat % 2, math.floor(seat / 2)
	else
		local back = seat - 16
		row, column = 2 + math.floor(back / 10), back % 10
	end
	local random = Random.new(7081 + seat * 163)
	local side = if column % 2 == 0 then -1 else 1
	local stepAngle = if row < 2 then 20 else 15.5
	local angle = math.rad(side * (9 + math.floor(column / 2) * stepAngle + row % 2 * 4 + random:NextNumber(-2, 2)))
	local x = (23 + row * 4.7) * math.sin(angle) + random:NextNumber(-0.65, 0.65)
	local z = 32.5 + (12 + row * 4.8) * math.cos(angle) + random:NextNumber(-0.65, 0.65)
	local destination = plaza(deck, x, z)
	local turn = CFrame.Angles(0, math.rad(random:NextNumber(-5.5, 5.5)), 0)
	return destination, destination + turn:VectorToWorldSpace(deck.Position - destination)
end
local function groupSpot(groups, seat)
	local index = seat % #groups + 1
	local clusterData = groups[index]
	local offset = clusterData.places[math.floor(seat / #groups) + 1]
	return clusterData.center + Vector3.new(offset.X, 0, offset.Y), index
end
local function addGuest(i)
	-- Four trios are already talking when the festival opens. New arrivals join both areas.
	local waveSlot = (i - initialCount - 1) % 11 + 1
	local atStage = if i <= initialCount then i > 16 or i % 4 == 0 else not circleSlots[waveSlot]
	local destination, facing, groupIndex, filming
	if atStage then
		local seat = stageSeats
		stageSeats += 1
		destination, facing = stageSpot(seat)
		filming = seat % 4 == 1
	else
		local seat = circleSeats
		circleSeats += 1
		destination, groupIndex = groupSpot(circles, seat)
		facing = circles[groupIndex].center + Vector3.new(math.sin(i) * 0.9, 0, math.cos(i) * 0.8)
	end
	local lane = if destination.X < deck.Position.X then -7.5 else 7.5
	local entrance = plaza(route.GateApproach, lane + (i % 3 - 1) * 2.1, 10 + (i % 4) * 2)
	local feet = if i <= initialCount then destination else entrance
	local guest = standing(
		festival,
		rigs[(i - 1) % #rigs + 1],
		names[(i - 1) % #names + 1],
		feet,
		if i <= initialCount then facing else route.GateApproach.Position,
		i
	)
	guest:SetAttribute("StageGuest", atStage)
	guest:SetAttribute("FestivalCircle", groupIndex)
	guest:SetAttribute("AudienceSlot", i)
	local function settle()
		if atStage then
			guest:SetAttribute("WatchingStage", true)
		end
		if filming then
			local phone = accessory(
				guest["Right Arm"],
				"CameraPhone",
				Vector3.new(0.65, 0.38, 0.10),
				CFrame.new(0, -1.08, -0.04) * CFrame.Angles(-2.28, 0, 0),
				"221D27"
			)
			accessory(phone, "Preview", Vector3.new(0.55, 0.29, 0.022), CFrame.new(0, 0, 0.058), "CD6496")
			accessory(phone, "Lens", Vector3.new(0.09, 0.09, 0.024), CFrame.new(0.22, 0.10, -0.056), "788BAC")
			guest:SetAttribute("Pose", "Film")
		end
	end
	if i <= initialCount then
		settle()
		return
	end
	task.spawn(function()
		local root = guest.HumanoidRootPart
		local function active()
			return guest.Parent ~= nil
		end
		local approach = if atStage then Vector3.new(destination.X, plazaY, deck.Position.Z + 61) else destination
		local path = { plaza(route.GateMeasure, lane, 7), approach }
		if atStage then
			table.insert(path, destination)
		end
		for _, point in path do
			while active() do
				local to = point + up * 3
				if
					Motion.walk(
						root,
						Motion.route(root.Position, to, { guest }),
						(6.8 + (i % 5) * 0.45) / arrivalSlowdown,
						active
					)
				then
					break
				end
				task.wait(1.6)
			end
		end
		if active() then
			Motion.turn(root, facing - root.Position, 0.45, active)
			settle()
		end
	end)
end
local function track(player)
	local function advance()
		requested = math.clamp(
			math.max(requested, waves[player:GetAttribute("ShiftStep")] or initialCount),
			initialCount,
			crowdLimit
		)
	end
	player:GetAttributeChangedSignal("ShiftStep"):Connect(advance)
	advance()
end
Players.PlayerAdded:Connect(track)
for _, player in Players:GetPlayers() do
	track(player)
end
-- This is one shared audience for the server. Joining, revisiting and overlapping waves never duplicate a slot.
while festival.Parent do
	if spawned < requested then
		spawned += 1
		addGuest(spawned)
		if spawned >= initialCount then
			task.wait(arrivalSlowdown * (0.7 + (spawned % 4) * 0.16))
		end
	else
		task.wait(0.5)
	end
end
