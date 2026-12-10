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
panel.Active = true
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(316, 340)
Ink.round(panel, 10)
Ink.stroke(panel, Ink.blush, 2)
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
local selectedCar
local currentFloor, hoveredFloor, focusedFloor
local pending = false
local savedSelection

local function paint()
	for floor, button in buttons do
		local here = floor == currentFloor
		local hover = floor == hoveredFloor or floor == focusedFloor
		button.BackgroundColor3 = if here then Ink.rose elseif hover then Ink.muted else Ink.paper
		button.Number.TextColor3 = if here or hover then Ink.paper else Ink.rose
		button.FloorName.TextColor3 = if here or hover then Ink.paper else Ink.dark
	end
end

local function close()
	if not gui.Enabled then
		return
	end
	gui.Enabled = false
	deck = nil
	selectedCar = nil
	pending = false
	currentFloor, hoveredFloor, focusedFloor = nil, nil, nil
	paint()
	Actions:UnbindAction("OfficeFloorKeys")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = if savedSelection and savedSelection.Parent then savedSelection else nil
	end
	savedSelection = nil
end

local function choose(n)
	if gui.Enabled and not pending then
		pending = true
		remote:FireServer(selectedCar, n)
	end
end

local dismiss = Ink.button(panel, "Close", "Закрыть", 14, nil, Ink.blush, close)
Ink.place(dismiss, 226, 8, 78, 44)
for n = 1, #names do
	local button = Ink.button(panel, "Floor" .. n, "", 17, Ink.paper, Ink.dark, function()
		choose(n)
	end)
	button.AutoButtonColor = false
	Ink.place(button, 14, 58 + (5 - n) * 55, 288, 48)
	Ink.round(button, 6)
	local number = Ink.label(button, "Number", tostring(n), Ink.display, 23, Ink.rose)
	Ink.place(number, 12, 0, 34, 48)
	local name = Ink.label(button, "FloorName", names[n], Ink.bold, 17, Ink.dark)
	name.Position = UDim2.fromOffset(48, 0)
	name.Size = UDim2.new(1, -56, 1, 0)
	buttons[n] = button
	button.MouseEnter:Connect(function()
		if gui.Enabled and Input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			hoveredFloor = n
			paint()
		end
	end)
	button.MouseLeave:Connect(function()
		if hoveredFloor == n then
			hoveredFloor = nil
			paint()
		end
	end)
	button.SelectionGained:Connect(function()
		if gui.Enabled and Input.PreferredInput == Enum.PreferredInput.Gamepad then
			focusedFloor = n
			paint()
		end
	end)
	button.SelectionLost:Connect(function()
		if focusedFloor == n then
			focusedFloor = nil
			paint()
		end
	end)
end

Input:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	hoveredFloor, focusedFloor = nil, nil
	paint()
end)

dismiss.NextSelectionDown = buttons[#names]

local function layout()
	local size = gui.AbsoluteSize
	local wide = size.Y < 360 and size.X >= 450
	local width = math.min(if wide then 476 else 316, math.max(1, size.X - 20))
	panel.Size = UDim2.fromOffset(width, if wide then 218 else 340)
	dismiss.Position = UDim2.new(1, -90, 0, 8)
	title.Size = UDim2.new(1, -114, 0, 40)
	for n, button in buttons do
		local index = 5 - n
		local w = if wide then math.floor((width - 34) / 2) else width - 28
		local x = if wide then (index % 2) * (w + 6) else 0
		local row = if wide then math.floor(index / 2) else index
		Ink.place(button, 14 + x, 58 + row * (if wide then 51 else 55), w, if wide then 45 else 48)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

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

remote.OnClientEvent:Connect(function(action, id, current)
	if action ~= "choose" then
		if id == selectedCar then
			close()
		end
		return
	end
	local campus = workspace:FindFirstChild("Campus")
	local lift = campus and campus:FindFirstChild("OfficeLevel") and campus.OfficeLevel:FindFirstChild("Office")
	local bank = lift and lift:FindFirstChild("Lifts")
	lift = bank and bank:FindFirstChild(id)
	if not lift or not lift:FindFirstChild("Cabin") then
		return
	end
	deck = lift.Cabin.Deck
	selectedCar = id
	currentFloor, hoveredFloor, focusedFloor = current, nil, nil
	pending = false
	title.Text = "Лифт " .. id .. " / Этаж " .. current
	if not gui.Enabled then
		savedSelection = GuiService.SelectedObject
	end
	gui.Enabled = true
	layout()
	paint()
	if Input.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = dismiss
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
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not deck or not deck.Parent or deck.Parent.Parent:GetAttribute("State") == "Moving" then
		close()
		return
	end
	local p = deck.CFrame:PointToObjectSpace(root.Position)
	if math.abs(p.X) > 7.38 or p.Z < -6.85 or p.Z > 6.47 or p.Y < 0 or p.Y >= 9.25 then
		close()
	end
end)
player.CharacterRemoving:Connect(close)
