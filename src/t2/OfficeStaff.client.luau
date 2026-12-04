local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local Storage = game:GetService("ReplicatedStorage")
local Ink = require(Storage:WaitForChild("Communications"):WaitForChild("Ink"))
local player = Players.LocalPlayer
local activeBubble
local staff = {}

local function watch(worker)
	local torso = worker:FindFirstChild("Torso")
	if torso and torso:FindFirstChild("Neck") and torso:FindFirstChild("Right Shoulder") then
		staff[worker] = { torso = torso, neck = torso.Neck, arm = torso["Right Shoulder"], active = false }
	end
end

for _, worker in CollectionService:GetTagged("OfficeWorker") do
	watch(worker)
end
CollectionService:GetInstanceAddedSignal("OfficeWorker"):Connect(watch)
CollectionService:GetInstanceRemovedSignal("OfficeWorker"):Connect(function(worker)
	staff[worker] = nil
end)
local elapsed = 0
RunService.PreSimulation:Connect(function(dt)
	elapsed += dt
	if elapsed < 1 / 16 or not workspace.CurrentCamera then
		return
	end
	elapsed = 0
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, rig in staff do
		local pos = rig.torso.Position
		if math.abs(eye.Y - pos.Y) < 18 and (eye - pos).Magnitude < 65 then
			local t = time() + pos.X * 0.34 + pos.Z * 0.17
			rig.neck.Transform = CFrame.Angles(0, 0, math.sin(t * 0.62) * 0.085)
			rig.arm.Transform = CFrame.Angles(0, 0, math.sin(t * 2.8) * 0.042)
			rig.active = true
		elseif rig.active then
			rig.neck.Transform = CFrame.identity
			rig.arm.Transform = CFrame.identity
			rig.active = false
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
			Storage.ShiftEvent:FireServer("help", player:GetAttribute("ShiftStep"))
		else
			speak(head, prompt.ObjectText, head.Line.Value)
		end
	end
end)

Storage:WaitForChild("OfficeAccess").OnClientEvent:Connect(function(result)
	local lobby = workspace.Campus.OfficeLevel.Office.Lobby
	if result == "pass" then
		speak(
			lobby.Reception.Secretary.Head,
			"Алина",
			"Твой пропуск готов. Турникеты справа, радиосеть на пятом."
		)
	else
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			speak(
				root,
				"Турникет",
				"Сначала забери пропуск у Алины на ресепшене."
			)
		end
	end
end)
