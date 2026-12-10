local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)

local Choice = {}
Choice.padding = 18

function Choice.new(parent, key, text, callback)
	local button = Ink.button(parent, "Choice_" .. key, "", 17, Ink.blush, Ink.dark, callback)
	Ink.round(button, 6)
	local answer = Ink.label(button, "Answer", text, Ink.bold, 17, Ink.dark)
	answer.Position = UDim2.fromOffset(Choice.padding / 2, 5)
	answer.Size = UDim2.new(1, -Choice.padding, 1, -10)
	answer.TextXAlignment = Enum.TextXAlignment.Center
	local advice = Ink.label(button, "Advice", "Совет Юры", Ink.bold, 11, Color3.new(1, 1, 1))
	advice.BackgroundColor3 = Color3.fromRGB(84, 84, 84)
	advice.BackgroundTransparency = 0
	advice.BorderSizePixel = 0
	Ink.round(advice, 6)
	advice.AnchorPoint = Vector2.new(0, 0.5)
	advice.Position = UDim2.fromOffset(-12, 1)
	advice.Size = UDim2.fromOffset(72, 16)
	advice.Rotation = -15
	advice.ZIndex = button.ZIndex + 2
	advice.TextXAlignment = Enum.TextXAlignment.Center
	advice.Visible = false
	return button
end

function Choice.tint(button, selected, advised)
	button.Advice.Visible = advised == true
	button.BackgroundColor3 = if selected and advised
		then Color3.fromHex("8C2058")
		elseif selected then Ink.dark
		elseif advised then Ink.rose
		else Ink.blush
	button.Answer.TextColor3 = if selected or advised then Ink.paper else Ink.dark
end

return Choice
