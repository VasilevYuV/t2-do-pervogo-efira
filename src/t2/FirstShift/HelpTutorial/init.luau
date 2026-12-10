local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Ink = require(Storage.Communications.Ink)
local Choice = require(script.Parent.AnswerChoice)
local handPointer = require(script.Parent.RouteTutorial.HandPointer)

local Tutorial = {
	{
		title = "Когда можно позвать Юру?",
		body = "Попробуй ответить сам. Если дважды ошибёшься в одном вопросе, появится кнопка «Позвать Юру».",
	},
	{
		title = "Нажми «Позвать Юру»",
		body = "Юра подойдёт и подскажет. Ищи розовый ответ с надписью «Совет Юры», выбери его и нажми «Проверить».",
	},
}

local width, height = 440, 184
local photo

local function wording(parent, name, text, x, y, w, h, size, color)
	local label = Ink.label(parent, name, text, Ink.bold, size, color)
	Ink.place(label, x, y, w, h)
	return label
end

local function exampleChoice(parent, key, text, x, y, w, h)
	local option = Choice.new(parent, key, text)
	Ink.place(option, x, y, w, h)
	option.Interactable, option.Selectable = false, false
	option.Answer.TextSize = 16
	return option
end

local function animate(board, period, still, draw)
	local elapsed = 0
	local function frame(dt)
		elapsed = (elapsed + dt) % period
		local reduced = GuiService.ReducedMotionEnabled
		draw(if reduced then still else elapsed, reduced)
	end
	frame(0)
	local animation = RunService.RenderStepped:Connect(frame)
	board.Destroying:Once(function()
		animation:Disconnect()
	end)
end

local function wrongAttempts(board)
	local sheet = Ink.frame(board, "Question", Ink.paper)
	sheet.Size = UDim2.fromScale(1, 1)
	wording(sheet, "QuestionTitle", "Где забрать пропуск?", 9, 3, 295, 26, 19, Ink.dark)
	local count = wording(sheet, "Attempts", "", 308, 4, 122, 24, 15, Ink.rose)
	count.TextXAlignment = Enum.TextXAlignment.Right
	local bus = exampleChoice(sheet, "bus", "В автобусе", 8, 33, 424, 30)
	local lab = exampleChoice(sheet, "lab", "В лаборатории", 8, 67, 424, 30)
	exampleChoice(sheet, "desk", "У Алины", 8, 101, 424, 30)
	local help = Ink.button(sheet, "Help", "Позвать Юру", 15, Ink.dark, Ink.paper)
	Ink.place(help, 8, 140, 123, 36)
	local confirm = Ink.button(sheet, "Confirm", "Проверить", 16, Ink.rose, Ink.paper)
	for _, control in { help, confirm } do
		control.Interactable, control.Selectable = false, false
		Ink.round(control, 6)
	end
	local hand = handPointer(board)
	local stops = {
		{ 0.30, Vector2.new(121, 142) },
		{ 0.80, Vector2.new(260, 51) },
		{ 1.12, Vector2.new(260, 51) },
		{ 1.55, Vector2.new(288, 153) },
		{ 2.45, Vector2.new(288, 153) },
		{ 3.08, Vector2.new(260, 83) },
		{ 3.35, Vector2.new(260, 83) },
		{ 3.85, Vector2.new(288, 153) },
		{ 4.62, Vector2.new(288, 153) },
		{ 5.18, Vector2.new(94, 151) },
	}
	local lastState
	local function draw(t, reduced)
		local attempts = if t >= 4.03 then 2 elseif t >= 1.74 then 1 else 0
		local selected = if t >= 0.88 and t < 1.74 then bus elseif t >= 3.12 and t < 4.03 then lab else nil
		local state = attempts * 3 + (if selected == bus then 1 elseif selected == lab then 2 else 0)
		if state ~= lastState then
			lastState = state
			count.Text = ({ "Без ошибок", "1 ошибка", "2 ошибки" })[attempts + 1]
			help.Visible = attempts == 2
			Ink.place(confirm, if help.Visible then 138 else 8, 140, if help.Visible then 294 else 424, 36)
			confirm.BackgroundColor3 = if selected then Ink.rose else Ink.muted
			Choice.tint(bus, selected == bus, false)
			Choice.tint(lab, selected == lab, false)
		end
		local point = stops[1][2]
		for i = 2, #stops do
			local a, b = stops[i - 1], stops[i]
			local alpha = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			point = a[2]:Lerp(b[2], alpha * alpha * (3 - 2 * alpha))
			if alpha < 1 then
				break
			end
		end
		hand.Position = UDim2.fromOffset(point.X, point.Y)
		local shake = t - (if attempts == 2 then 4.03 else 1.74)
		local dx = if not reduced
				and shake >= 0
				and shake < 0.30
			then math.sin(shake * 75) * (1 - shake / 0.3) * 5
			else 0
		sheet.Position = UDim2.fromOffset(dx, 0)
	end
	animate(board, 7.3, 5.4, draw)
end

local function loadPhoto()
	local data = EncodingService:Base64Decode(buffer.fromstring(script.Example.Value))
	local pixels = EncodingService:DecompressBuffer(data, Enum.CompressionAlgorithm.Zstd)
	local size = Vector2.new(544, 224)
	local image = assert(AssetService:CreateEditableImage({ Size = size }))
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return image
end

local function engineer(board, widthOfPhoto)
	if not photo then
		local ok, result = pcall(loadPhoto)
		if ok then
			photo = result
		end
	end
	if photo then
		local image = Instance.new("ImageLabel")
		image.Name = "EngineerAtWork"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromOffset(widthOfPhoto, height)
		image.ImageRectSize = Vector2.new(270, 224)
		image.ImageContent = Content.fromObject(photo)
		image.Parent = board
		return
	end
	local left = Instance.new("ViewportFrame")
	left.Name = "Engineer"
	left.BackgroundColor3 = Ink.dark
	left.BorderSizePixel = 0
	left.Ambient = Color3.fromRGB(191, 176, 190)
	left.Parent = board
	Ink.place(left, 0, 0, widthOfPhoto, height)
	local template = Storage:FindFirstChild("ShiftGuideRig")
	if template then
		local rig = template:Clone()
		require(script.Parent.ActorMotion).stand(rig)
		rig:PivotTo(CFrame.identity)
		local world = Instance.new("WorldModel")
		world.Parent = left
		rig.Parent = world
		local camera = Instance.new("Camera")
		camera.CFrame = CFrame.lookAt(Vector3.new(-2, 0.9, -5.8), Vector3.new(0, 0.4, 0))
		camera.FieldOfView = 44
		camera.Parent = left
		left.CurrentCamera = camera
	end
end

local function example(board)
	local half = width / 2
	engineer(board, half - 2)
	local right = Ink.frame(board, "Reply", Ink.paper)
	Ink.place(right, half + 2, 0, half - 2, height)
	wording(right, "QuestionTitle", "Где забрать пропуск?", 10, 5, half - 22, 32, 18, Ink.dark)
	local answers =
		{ { "bus", "В автобусе" }, { "lab", "В лаборатории" }, { "desk", "У Алины" } }
	local rows = {}
	for i, item in answers do
		rows[i] = exampleChoice(right, item[1], item[2], 7, 38 + (i - 1) * 46, half - 16, 39)
	end
	local hand = handPointer(board)
	animate(board, 5, 2.8, function(t)
		local showAdvice = t >= 0.9
		Choice.tint(rows[3], t >= 3.15, showAdvice)
		hand.Visible = showAdvice
		local move = math.clamp((t - 1.3) / 1.25, 0, 1)
		local point = Vector2.new(half - 18, 106):Lerp(Vector2.new(half + 126, 148), move * move * (3 - 2 * move))
		local press = math.clamp(1 - math.abs(t - 3.15) / 0.18, 0, 1)
		hand.Position = UDim2.fromOffset(point.X, point.Y + press * 4)
	end)
end

function Tutorial.mount(parent, order, index)
	local frame = Ink.frame(parent, "HelpExample", Ink.dark)
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, -9, 0, height)
	frame.ClipsDescendants = true
	local board = Ink.frame(frame, "Illustration", Ink.dark)
	board.Size = UDim2.fromOffset(width, height)
	local scale = Instance.new("UIScale")
	scale.Parent = board
	local function fit()
		local factor = frame.AbsoluteSize.X / width
		if factor > 0 then
			scale.Scale = factor
			frame.Size = UDim2.new(1, -9, 0, math.round(height * factor))
		end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	if index == 1 then
		wrongAttempts(board)
	else
		example(board)
	end
end

return Tutorial
