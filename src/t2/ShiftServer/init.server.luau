local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")

local story = require(Storage:WaitForChild("FirstShift"))
local Progress = require(script.Progress)
local remote = Storage:WaitForChild("ShiftEvent")
local campus = workspace:WaitForChild("Campus")
local route = campus.Route
local floor = campus.OfficeLevel.Office.EngineeringFloor
local grounds = campus.FestivalLevel.FestivalGrounds
local routePositions = {}
for _, point in route:GetChildren() do
	if point:IsA("BasePart") then
		routePositions[point.Name] = point.Position
	end
end
routePositions.CameraAisle = grounds.MediaCamera.CameraBody.Position + Vector3.new(0, -4, 4)

local function nearestMonitor()
	local nearest, distance
	for _, part in floor:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Monitor" then
			local d = (part.Position - route.DispatchDesk.Position).Magnitude
			if not distance or d < distance then
				nearest, distance = part, d
			end
		end
	end
	return assert(nearest, "Missing dispatch monitor")
end

local function testPhone()
	local plan = floor.FestivalModel.SitePlan
	local phone = Instance.new("Part")
	phone.Name = "SurveyHandset"
	phone.Size = Vector3.new(1.16, 0.18, 1.94)
	phone.Anchored = true
	phone.CanCollide = false
	phone.Color = Color3.fromRGB(29, 27, 33)
	phone.Material = Enum.Material.SmoothPlastic
	phone.CFrame = plan.CFrame * CFrame.new(-5.4, plan.Size.Y / 2 + phone.Size.Y / 2, 2.85) * CFrame.Angles(0, 0.09, 0)
	phone.Parent = floor.FestivalModel
	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Top
	screen.Name = "TestClip"
	screen.Parent = phone
	local display = Instance.new("TextLabel")
	display.Size = UDim2.fromScale(0.86, 0.88)
	display.Position = UDim2.fromScale(0.07, 0.06)
	display.BackgroundColor3 = Color3.fromRGB(205, 43, 126)
	display.TextColor3 = Color3.new(1, 1, 1)
	display.BorderSizePixel = 0
	display.Font = Enum.Font.RobotoMono
	display.Text = "5G"
	display.TextScaled = true
	display.Parent = screen
	return phone
end

local yura = assert(floor:FindFirstChild("Yura", true))
local guide = yura:Clone()
local stations = {
	desk = nearestMonitor(),
	kit = testPhone(),
	yura = yura.Torso,
	gateMeter = grounds.GateSurvey.Marker,
	stageMeter = grounds.StageSurvey.Marker,
	bench = grounds.FieldLab.Worktop,
	camera = grounds.MediaCamera.CameraBody,
}
local radius = 12
for key, part in stations do
	part:SetAttribute("ShiftStation", key)
	Tags:AddTag(part, "ShiftStation")
end
for id, part in
	{
		pass = campus.OfficeLevel.Office.Lobby.Reception.Pass,
		gate = route.Turnstile,
		floor = route.LiftLobby,
		ride = campus.OfficeLevel.ShuttleStop.Shuttle.Door,
	}
do
	part:SetAttribute("ShiftWaypoint", id)
	Tags:AddTag(part, "ShiftWaypoint")
end
guide.Name = "ShiftGuideRig"
Tags:RemoveTag(guide, "OfficeWorker")
guide.Head.Speak:Destroy()
guide.Parent = Storage
Tags:AddTag(grounds.BroadcastStage.FinalScreen, "ShiftBroadcast")

local sessions = {}
local function getRoot(player)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	return if hum and hum.Health > 0 then character:FindFirstChild("HumanoidRootPart") else nil
end

local function nearby(player, station)
	local root = getRoot(player)
	local part = stations[station]
	return root ~= nil and part ~= nil and (root.Position - part.Position).Magnitude <= radius + 1
end

local function agent(player)
	local session = sessions[player]
	if session then
		return session
	end
	session = { progress = Progress.new(story), serial = 0, lastHelp = -10 }
	sessions[player] = session
	return session
end

local function sync(player, session, continuation, answeredToken)
	local progress = session.progress
	player:SetAttribute("ShiftStep", progress:step().id)
	player:SetAttribute("ShiftBriefed", progress.index > story.index.call)
	player:SetAttribute("ShiftHasKit", progress.index > story.index.kit)
	player:SetAttribute("ShiftYuraInvited", progress.index > story.index.invite)
	remote:FireClient(player, "state", progress:snapshot(), continuation, answeredToken)
end

require(script.StageLever)(grounds, function(player, handle)
	local root = getRoot(player)
	if root and (root.Position - handle.Position).Magnitude <= 8 then
		agent(player).progress.forceStage67 = true
		return true
	end
	return false
end)

local function reconcile(player, session)
	local progress = session.progress
	local root = getRoot(player)
	if player:GetAttribute("OfficePass") then
		progress:world("pass")
	end
	if player:GetAttribute("OfficeGateUsed") then
		progress:world("gate")
	end
	if root and progress:step().id == "floor" then
		local delta = root.Position - route.LiftUpper.Position
		if
			math.abs(delta.Y - 3) < 4.5
			and math.abs(root.Position.X) < 108
			and root.Position.Z >= -66
			and root.Position.Z <= 45
		then
			progress:world("floor")
		end
	end
	if player:GetAttribute("ShiftAtFestival") then
		progress:world("ride")
	end
end

local function afterChange(player, session, lastPanel)
	session.panel = nil
	reconcile(player, session)
	local progress = session.progress
	if lastPanel and lastPanel.station == "bench" and progress:atStation("bench") and nearby(player, "bench") then
		session.serial += 1
		session.panel = { token = session.serial, step = progress:step().id, station = "bench" }
	end
	sync(player, session, session.panel, lastPanel and lastPanel.token)
end

local function attach(player)
	local session = agent(player)
	if session.attached then
		return
	end
	session.attached = true
	sync(player, session)
	local function changed()
		local prev = session.progress.revision
		reconcile(player, session)
		if prev ~= session.progress.revision then
			sync(player, session)
		end
	end
	for _, key in { "OfficePass", "OfficeGateUsed", "ShiftAtFestival" } do
		player:GetAttributeChangedSignal(key):Connect(changed)
	end
	player.CharacterAdded:Connect(function(character)
		if session.panel and session.panel.station then
			session.panel = nil
			remote:FireClient(player, "stationClosed")
		end
		local index = session.progress.index
		local destination
		if player:GetAttribute("ShiftAtFestival") then
			destination = route.FestivalArrival
		elseif index >= story.index.ride then
			destination = route.OfficeArrival
		elseif index >= story.index.meetYura then
			destination = route.LiftUpper
		end
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if destination and root and player.Character == character then
			if workspace.StreamingEnabled then
				pcall(player.RequestStreamAroundAsync, player, destination.Position, 2)
			end
			if player.Character ~= character or not root.Parent then
				return
			end
			character:PivotTo(destination.CFrame + Vector3.new(0, 3.5, 0))
		end
	end)
end
Players.PlayerAdded:Connect(attach)
Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
end)
for _, player in Players:GetPlayers() do
	attach(player)
end

local function openPanel(player, session, station)
	local p = session.progress
	local step = p:step()
	if step.stations then
		if not p:atStation(station) or not nearby(player, station) then
			return
		end
	elseif step.id ~= "intro" or station ~= nil then
		return
	end
	if session.panel and session.panel.step == step.id and session.panel.station == station then
		remote:FireClient(player, "panel", step.id, station, session.panel.token)
		return
	end
	session.serial += 1
	session.panel = { token = session.serial, step = step.id, station = station }
	remote:FireClient(player, "panel", step.id, station, session.serial)
end

remote.OnServerEvent:Connect(function(player, action, stepId, value, picks)
	local session = agent(player)
	local p = session.progress
	if action == "sync" then
		remote:FireClient(player, "route", routePositions)
		sync(player, session)
		return
	end
	local step = p:step()
	if stepId ~= step.id then
		return
	end
	if action == "open" then
		openPanel(player, session, value)
	elseif action == "meet" and step.id == "ticket" and nearby(player, "yura") then
		remote:FireClient(player, "meet")
	elseif (action == "callFinished" and p:world("call")) or (action == "reflect" and p:reflect(value)) then
		afterChange(player, session)
	elseif action == "help" then
		if os.clock() - session.lastHelp < 1 then
			return
		end
		session.lastHelp = os.clock()
		local canWalk, line, choices = p:help()
		local station = step.stations and step.stations[1]
		if canWalk and not nearby(player, station) then
			remote:FireClient(
				player,
				"notice",
				"Юра",
				"Подойди к рабочему месту и позови меня ещё раз. Разберём показания вместе."
			)
		else
			remote:FireClient(player, "help", canWalk, line, station, choices)
		end
	elseif action == "submit" or action == "wrongNode" then
		local panel = session.panel
		if not panel or panel.token ~= value or panel.step ~= step.id then
			return
		end
		if panel.station and not nearby(player, panel.station) then
			session.panel = nil
			remote:FireClient(
				player,
				"notice",
				"Рабочее место",
				"Подойди ближе и снова открой задание."
			)
			return
		end
		if step.survey then
			if action == "wrongNode" then
				p:wrongNode(panel.station)
			elseif p:measure(panel.station) then
				afterChange(player, session)
				remote:FireClient(player, "reading", panel.step, panel.station, p.stageLoad)
			end
			return
		end
		if action ~= "submit" then
			return
		end
		local ok, why = p:answer(picks)
		if ok then
			afterChange(player, session, panel)
		elseif why then
			-- A second click for the same submitted form must not count as another attempt.
			session.serial += 1
			panel.token = session.serial
			remote:FireClient(player, "retry", step.id, panel.token, why, p.mistakes)
		end
	end
end)

-- Arrival by either the lift or the stairs counts on the fifth floor.
while task.wait(0.3) do
	for player, session in sessions do
		if session.progress:step().id == "floor" then
			reconcile(player, session)
			if session.progress:step().id ~= "floor" then
				sync(player, session)
			end
		end
	end
end
