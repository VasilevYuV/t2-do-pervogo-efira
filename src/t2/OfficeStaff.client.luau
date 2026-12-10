local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local Storage = game:GetService("ReplicatedStorage")
local Ink = require(Storage:WaitForChild("Communications"):WaitForChild("Ink"))
local Alerts = require(Storage.Communications.Alerts)
local Motion = require(Storage:WaitForChild("FirstShift").ActorMotion)
local player = Players.LocalPlayer
local activeBubble
local staff = {}

local function watch(worker)
	local torso, root = worker:FindFirstChild("Torso"), worker:FindFirstChild("HumanoidRootPart")
	if torso and root and root:FindFirstChild("RootJoint") and torso:FindFirstChild("Left Hip") then
		staff[worker] = Motion.animator(worker)
	end
end

for _, tag in { "OfficeWorker", "CampusPerson" } do
	for _, worker in CollectionService:GetTagged(tag) do
		watch(worker)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(worker)
		staff[worker] = nil
	end)
end
local elapsed = 0
RunService.PreSimulation:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 30 or not workspace.CurrentCamera then
		return
	end
	local interval = elapsed
	elapsed = 0
	local eye = workspace.CurrentCamera.CFrame.Position
	for person, animate in staff do
		local root = person.PrimaryPart
		if root and (eye - root.Position).Magnitude < 170 then
			animate(interval, person:GetAttribute("Pose"))
		end
	end
end)

local function speak(adornee, speaker, message)
	if activeBubble then
		activeBubble:Destroy()
	end
	local bubble = Instance.new("BillboardGui")
	bubble.Name = "OfficeConversation"
	bubble.Adornee = adornee
	bubble.AlwaysOnTop = true
	bubble.MaxDistance = 23
	bubble.StudsOffsetWorldSpace = Vector3.new(0, 2.55, 0)
	bubble.Size = UDim2.fromOffset(258, 88)
	bubble.Parent = player.PlayerGui
	local card = Ink.frame(bubble, "Bubble", Ink.paper)
	card.Position = UDim2.fromOffset(3, 3)
	card.Size = UDim2.new(1, -6, 1, -6)
	Ink.round(card, 9)
	Ink.stroke(card, Ink.dark, 2)
	local name = Ink.label(card, "Speaker", speaker, Ink.bold, 14, Ink.rose)
	Ink.place(name, 11, 4, 230, 20)
	local line = Ink.label(card, "Reply", message, Ink.body, 14, Ink.dark)
	Ink.place(line, 11, 23, 229, 55)
	activeBubble = bubble
	task.delay(9, function()
		if activeBubble == bubble then
			activeBubble = nil
			bubble:Destroy()
		end
	end)
end

Prompts.PromptTriggered:Connect(function(prompt)
	local head = prompt.Parent
	if
		prompt.Name == "Speak"
		and head
		and head:FindFirstChild("Line")
		and CollectionService:HasTag(head.Parent, "OfficeWorker")
	then
		if head.Parent.Name == "Yura" then
			local step = player:GetAttribute("ShiftStep")
			Storage.ShiftEvent:FireServer(if step == "ticket" then "meet" else "help", step)
		else
			speak(head, prompt.ObjectText, head.Line.Value)
		end
	end
end)

local accessGui = Instance.new("ScreenGui")
accessGui.Name = "OfficeAccessFeedback"
accessGui.ResetOnSpawn = false
accessGui.DisplayOrder = 32
accessGui.Parent = player:WaitForChild("PlayerGui")
local receipt = Ink.label(accessGui, "Receipt", "✓  Пропуск взят", Ink.bold, 21, Ink.paper)
receipt.AnchorPoint = Vector2.new(0.5, 0.5)
receipt.Position = UDim2.fromScale(0.5, 0.66)
receipt.Size = UDim2.fromOffset(215, 48)
receipt.TextXAlignment = Enum.TextXAlignment.Center
receipt.BackgroundTransparency = 0
receipt.BackgroundColor3 = Ink.dark
receipt.Visible = false
Ink.round(receipt, 8)
Ink.stroke(receipt, Ink.rose, 2)

local function showPass(part)
	if part:GetAttribute("ShiftWaypoint") ~= "pass" then
		return
	end
	local taken = player:GetAttribute("OfficePass") == true
	part.LocalTransparencyModifier = if taken then 1 else 0
	for _, child in part:GetChildren() do
		if child:IsA("SurfaceGui") then
			child.Enabled = not taken
		elseif child:IsA("ProximityPrompt") then
			child.Enabled = not taken and player:GetAttribute("ShiftBriefed") == true
		elseif child:IsA("ClickDetector") and taken then
			child.MaxActivationDistance = 0
		end
	end
end
local function showDoor(part)
	local cleared = player:GetAttribute("ShiftBriefed") == true
	part.LocalTransparencyModifier = if cleared then 1 else 0
	part.CanCollide = not cleared
	if cleared then
		return
	end
	if not part:FindFirstChild("Intercom") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Intercom"
		prompt.ObjectText = "Главный вход"
		prompt.ActionText = "Связаться с Дилей"
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 12
		prompt.Parent = part
		prompt.Triggered:Connect(function()
			local step = player:GetAttribute("ShiftStep")
			if step == "intro" then
				Storage.ShiftEvent:FireServer("open", "intro")
			elseif step == "call" then
				local phone = require(Storage.Communications)
				phone.startDialogue(require(Storage.Communications.Dilya).firstCall)
			end
		end)
	end
end
local function updateAccess()
	for _, part in CollectionService:GetTagged("ShiftWaypoint") do
		showPass(part)
	end
	for _, part in CollectionService:GetTagged("ShiftEntrance") do
		showDoor(part)
		if part:FindFirstChild("Intercom") then
			part.Intercom.Enabled = not player:GetAttribute("ShiftBriefed")
		end
	end
end
CollectionService:GetInstanceAddedSignal("ShiftWaypoint"):Connect(showPass)
CollectionService:GetInstanceAddedSignal("ShiftEntrance"):Connect(showDoor)
player:GetAttributeChangedSignal("OfficePass"):Connect(updateAccess)
player:GetAttributeChangedSignal("ShiftBriefed"):Connect(updateAccess)
updateAccess()

Storage:WaitForChild("OfficeAccess").OnClientEvent:Connect(function(result)
	if result == "pass" then
		receipt.Visible = true
		Alerts.message()
		task.delay(3, function()
			receipt.Visible = false
		end)
	else
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			speak(
				root,
				if result == "needCall" then "Главный вход" else "Турникет",
				if result == "needCall"
					then "Ответь Диле у входа и закончи разговор."
					else "Сначала забери пропуск у Алины на ресепшене."
			)
		end
	end
end)
