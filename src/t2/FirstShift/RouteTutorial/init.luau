local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local MessageRoute = require(script.Parent.MessageRoute)
local handPointer = require(script.HandPointer)

local Tutorial = {
	{
		title = "Начни у телефона",
		body = "Видео в телефоне слева. Нажми на А1 или А2 со словом «Свободен».",
	},
	{
		title = "Перейди к букве Б",
		body = "Теперь ищи «Свободен» на Б1 или Б2. Если на одной кнопке очередь, нажми на другую.",
	},
	{
		title = "Доставь видео в штаб",
		body = "Нажми «Штаб» справа. Юра получит видео, а телефон покажет скорость отправки.",
	},
}

function Tutorial.mount(parent, order, index)
	local start, target, showClick = MessageRoute.mount(parent, order, 94, nil, index)
	local hand = handPointer(start.Parent)
	local scale = Instance.new("UIScale")
	scale.Parent = hand
	local offset = UDim2.fromOffset(4, 6)
	local from, to = start.Position + offset, target.Position + offset
	hand.Position = from
	local elapsed, clicked = 0, false
	local animation = RunService.RenderStepped:Connect(function(dt)
		elapsed = (elapsed + dt) % 2.8
		local progress = math.clamp((elapsed - 0.35) / 0.85, 0, 1)
		local down = math.clamp((elapsed - 1.2) / 0.15, 0, 1) * math.clamp((1.65 - elapsed) / 0.22, 0, 1)
		local pressed = elapsed >= 1.34 and elapsed < 2.55
		if pressed ~= clicked then
			clicked = pressed
			showClick(pressed)
		end
		if GuiService.ReducedMotionEnabled then
			hand.Position = to
		else
			local ease = progress * progress * (3 - 2 * progress)
			hand.Position = from:Lerp(to, ease) + UDim2.fromOffset(0, 4 * down)
			scale.Scale = 1 - 0.18 * down
		end
	end)
	hand.Destroying:Once(function()
		animation:Disconnect()
	end)
end
return Tutorial
