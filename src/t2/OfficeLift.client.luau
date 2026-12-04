local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Actions = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = Storage:WaitForChild("OfficeLift")
local Ink = require(Storage:WaitForChild("Communications"):WaitForChild("Ink"))
local gui = Instance.new("ScreenGui")
gui.Name = "FloorPicker"
gui.Enabled = false
gui.ResetOnSpawn = false
gui.DisplayOrder = 75
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Ink.frame(gui, "Panel", Ink.dark)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(316, 340)
Ink.round(panel, 10)
Ink.stroke(panel, Ink.blush, 2)
local scale = Instance.new("UIScale")
scale.Parent = panel
local title = Ink.label(panel, "Title", "Куда едем?", Ink.display, 23, Ink.paper)
Ink.place(title, 19, 10, 217, 40)
local buttons = {}
local keys = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }
local names = {
	"Холл",
	"Служебный этаж",
	"Служебный этаж",
	"Планирование сети",
	"Радиосеть",
}
local deck
local savedSelection

local function close()
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	deck = nil
	Actions:UnbindAction("OfficeFloorKeys")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = if savedSelection and savedSelection.Parent then savedSelection else nil
	end
end

local function choose(n)
	if gui.Enabled then
		remote:FireServer(deck.Parent.Parent.Name, n)
		close()
	end
end

local dismiss = Ink.button(panel, "Close", "Закрыть", 14, nil, Ink.blush, close)
Ink.place(dismiss, 226, 8, 78, 44)
for n = 1, #names do
	local button = Ink.button(panel, "Floor" .. n, "", 17, Ink.paper, Ink.dark, function()
		choose(n)
	end)
	Ink.place(button, 14, 58 + (5 - n) * 55, 288, 48)
	Ink.round(button, 6)
	local number = Ink.label(button, "Number", tostring(n), Ink.display, 23, Ink.rose)
	Ink.place(number, 12, 0, 34, 48)
	local name = Ink.label(button, "Name", names[n], Ink.bold, 17, Ink.dark)
	Ink.place(name, 53, 0, 224, 48)
	buttons[n] = button
end

local function shortcut(_, state, input)
	if state == Enum.UserInputState.Begin then
		local n = table.find(keys, input.KeyCode)
		if n then
			choose(n)
		else
			close()
		end
	end
	return Enum.ContextActionResult.Sink
end

remote.OnClientEvent:Connect(function(id, current)
	local campus = workspace:FindFirstChild("Campus")
	local lift = campus and campus:FindFirstChild("OfficeLevel") and campus.OfficeLevel:FindFirstChild("Office")
	local bank = lift and lift:FindFirstChild("Lifts")
	lift = bank and bank:FindFirstChild(id)
	if not lift or not lift:FindFirstChild("Cabin") then
		return
	end
	deck = lift.Cabin.Deck
	title.Text = "Лифт " .. id .. " / Этаж " .. current
	if not gui.Enabled then
		savedSelection = GuiService.SelectedObject
	end
	gui.Enabled = true
	for n, button in buttons do
		button.BackgroundColor3 = if n == current then Ink.blush else Ink.paper
	end
	if Input.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = buttons[current]
	end
	local bindings = table.clone(keys)
	table.insert(bindings, Enum.KeyCode.Backspace)
	table.insert(bindings, Enum.KeyCode.ButtonB)
	Actions:BindActionAtPriority("OfficeFloorKeys", shortcut, false, 3100, table.unpack(bindings))
end)

RunService.Heartbeat:Connect(function()
	if not gui.Enabled then
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		scale.Scale = math.min(1, (camera.ViewportSize.X - 26) / 316, (camera.ViewportSize.Y - 58) / 340)
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not deck or not deck.Parent or deck.Parent.Parent:GetAttribute("State") == "Moving" then
		close()
		return
	end
	local p = deck.CFrame:PointToObjectSpace(root.Position)
	if math.abs(p.X) > 7.6 or math.abs(p.Z) > 7.2 or p.Y < 0 or p.Y > 10 then
		close()
	end
end)
player.CharacterRemoving:Connect(close)
