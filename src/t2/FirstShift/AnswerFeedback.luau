local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)

local Feedback = {}

local function badge(sheet)
	local mark = Instance.new("CanvasGroup")
	mark.Name = "CorrectMark"
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Size = UDim2.fromOffset(40, 40)
	mark.ZIndex = 5
	mark.Parent = sheet
	for layer, color in { Ink.paper, Ink.rose } do
		local inset = if layer == 1 then 3 else 0
		for _, stroke in { { 12, 24, 15, 44 }, { 24, 19, 26, -48 } } do
			local line = Ink.frame(mark, "Tick", color)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			Ink.place(line, stroke[1], stroke[2], stroke[3] + inset, 5 + inset)
			line.Rotation = stroke[4]
			line.ZIndex = layer
			Ink.round(line, 4)
		end
	end
	local reduced = GuiService.ReducedMotionEnabled
	local target = UDim2.new(1, -5, 1, -5)
	mark.Position = if reduced then target else target + UDim2.fromOffset(19, 13)
	mark.Rotation = if reduced then 0 else -22
	mark.GroupTransparency = 1
	TweenService:Create(mark, TweenInfo.new(0.52, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = target,
		Rotation = 0,
	}):Play()
	TweenService:Create(mark, TweenInfo.new(0.26), { GroupTransparency = 0 }):Play()
	task.delay(1.63, function()
		if mark.Parent then
			TweenService:Create(mark, TweenInfo.new(0.34, Enum.EasingStyle.Sine), { GroupTransparency = 1 }):Play()
		end
	end)
	return mark
end

function Feedback.mount(sheet)
	local center = sheet.Position
	local shakeConnection, mark
	local function reset()
		if mark then
			mark:Destroy()
			mark = nil
		end
		if shakeConnection then
			shakeConnection:Disconnect()
			shakeConnection = nil
		end
		sheet.Position = center
	end
	return {
		reset = reset,
		shake = function()
			reset()
			if GuiService.ReducedMotionEnabled then
				return
			end
			local elapsed = 0
			shakeConnection = RunService.RenderStepped:Connect(function(dt)
				elapsed += dt
				local t = math.min(elapsed / 0.42, 1)
				sheet.Position = center + UDim2.fromOffset(10 * (1 - 0.65 * t) * math.sin(t * math.pi * 8), 0)
				if t == 1 then
					reset()
				end
			end)
		end,
		check = function()
			reset()
			mark = badge(sheet)
		end,
	}
end

return Feedback
