local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)

local Route = {}
local stops = {
	{ "Phone", "Телефон", 0.12, 0.5 },
	{ "A1", "А1", 0.37, 0.26 },
	{ "A2", "А2", 0.37, 0.74 },
	{ "B1", "Б1", 0.63, 0.26 },
	{ "B2", "Б2", 0.63, 0.74 },
	{ "HQ", "Штаб", 0.88, 0.5 },
}
local columns = { { 1 }, { 2, 3 }, { 4, 5 }, { 6 } }
local directions = {
	[2] = "Нажми на А1 или А2 со словом «Свободен».",
	[3] = "Теперь нажми на Б1 или Б2 со словом «Свободен».",
	[4] = "Остался один шаг! Нажми «Штаб» справа.",
}
local duration = 20

function Route.mount(parent, order, load, finished, example, wrongNode)
	local root = Ink.frame(parent, "MessageRoute", Ink.dark)
	root.LayoutOrder = order
	root.Size = UDim2.new(1, -9, 0, 183)
	Ink.round(root, 7)
	local clock = Ink.label(root, "Time", "", Ink.bold, 14, Ink.blush)
	clock.Position = UDim2.fromOffset(10, 4)
	clock.Size = UDim2.new(1, -20, 0, 20)
	local board = Ink.frame(root, "Network", nil)
	board.Position = UDim2.fromOffset(4, 26)
	board.Size = UDim2.new(1, -8, 0, 114)
	local status = Ink.label(root, "Status", directions[2], Ink.body, 15, Ink.paper)
	status.Position = UDim2.fromOffset(10, 140)
	status.Size = UDim2.new(1, -20, 0, 39)

	local points, buttons, links, queues = {}, {}, {}, {}
	for i, stop in stops do
		points[i] = UDim2.fromScale(stop[3], stop[4])
		links[i] = {}
	end
	for column = 1, #columns - 1 do
		for _, from in columns[column] do
			for _, to in columns[column + 1] do
				local link = Ink.frame(board, stops[from][1] .. "_" .. stops[to][1], Ink.muted)
				link.AnchorPoint = Vector2.new(0.5, 0.5)
				links[from][to] = link
			end
		end
	end
	local function layoutLinks()
		local size = board.AbsoluteSize
		for from, outgoing in links do
			for to, link in outgoing do
				local a = Vector2.new(stops[from][3] * size.X, stops[from][4] * size.Y)
				local b = Vector2.new(stops[to][3] * size.X, stops[to][4] * size.Y)
				link.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
				link.Size = UDim2.fromOffset((b - a).Magnitude, 3)
				link.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
			end
		end
	end
	board:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLinks)
	layoutLinks()

	local random = Random.new()
	for column = 2, 3 do
		local hasQueue = load >= 85 or (if load < 50 then column == 3 else column == 2)
		if hasQueue then
			local pair = columns[column]
			queues[pair[if example then 1 else random:NextInteger(1, #pair)]] =
				math.max(1, math.floor((load - 20) / 13))
		end
	end
	local packet = Ink.frame(board, "Envelope", Ink.rose)
	packet.ZIndex = 3
	packet.AnchorPoint = Vector2.new(0.5, 0.5)
	packet.Position = points[1]
	packet.Size = UDim2.fromOffset(22, 16)
	Ink.round(packet, 3)
	Ink.stroke(packet, Ink.paper, 1)
	for i, angle in { 32, -32 } do
		local fold = Ink.frame(packet, "Fold" .. i, Ink.paper)
		fold.AnchorPoint = Vector2.new(0.5, 0.5)
		fold.Position = UDim2.fromScale(if i == 1 then 0.29 else 0.71, 0.36)
		fold.Size = UDim2.fromOffset(11, 1)
		fold.Rotation = angle
	end
	packet.Visible = false

	local visited = { [1] = true }
	local column, current, moving, done = 2, 1, false, false
	local deadline = os.clock() + duration
	local function complete(outcome)
		if done or not root.Parent then
			return
		end
		done = true
		finished(outcome)
	end
	local function refresh()
		for i, button in buttons do
			local active = table.find(columns[column], i) ~= nil
			button.Interactable = not moving and not example
			button.Selectable = active and button.Interactable
			button.BackgroundColor3 = if visited[i] then Ink.rose elseif active then Ink.blush else Ink.muted
			button.TextColor3 = if active and not visited[i] then Ink.dark else Ink.paper
			local caption = if i == 1
				then ""
				elseif i == 6 then "\nЮра"
				elseif active then (if queues[i] then "\nОчередь " .. queues[i] else "\nСвободен")
				else ""
			button.Text = stops[i][2] .. caption
		end
	end
	local function selectNode(i)
		if done or moving or not root.Parent then
			return
		end
		-- Once the player starts routing, leave as much time as they need to retry.
		deadline = nil
		clock.Text = "Твой маршрут"
		if not table.find(columns[column], i) or queues[i] then
			status.Text = if table.find(columns[column], i)
				then "Тут очередь. Попробуй соседнюю кнопку со словом «Свободен»."
				else directions[column]
			if wrongNode then
				wrongNode()
			end
			return
		end
		moving = true
		visited[i] = true
		links[current][i].BackgroundColor3 = Ink.rose
		refresh()
		packet.Visible = true
		local travel = if GuiService.ReducedMotionEnabled then 0 else 0.32
		if travel > 0 then
			TweenService:Create(packet, TweenInfo.new(travel, Enum.EasingStyle.Linear), { Position = points[i] }):Play()
		else
			packet.Position = points[i]
		end
		task.delay(travel, function()
			if done or not root.Parent then
				return
			end
			if i == 6 then
				complete("delivered")
				return
			end
			current, column, moving = i, column + 1, false
			packet.Visible = false
			status.Text = directions[column]
			refresh()
			if Input.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = buttons[columns[column][1]]
			end
		end)
	end
	for i, stop in stops do
		local button = Ink.button(board, stop[1], "", 13, Ink.muted, Ink.paper, function()
			selectNode(i)
		end)
		button.ZIndex = 2
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = points[i]
		button.Size = UDim2.new(0.215, 0, 0, 44)
		Ink.round(button, 6)
		buttons[i] = button
	end
	if example then
		local path = { 1, 3, 5, 6 }
		column = example + 1
		current = path[example]
		local nextStop = path[column]
		for n = 2, example do
			visited[path[n]] = true
			links[path[n - 1]][path[n]].BackgroundColor3 = Ink.rose
		end
		clock.Visible, status.Visible = false, false
		board.Position = UDim2.fromOffset(4, 8)
		root.Size = UDim2.new(1, -9, 0, 144)
		refresh()
		return buttons[current],
			buttons[nextStop],
			function(pressed)
				visited[nextStop] = pressed
				links[current][nextStop].BackgroundColor3 = if pressed then Ink.rose else Ink.muted
				refresh()
			end
	end
	refresh()
	task.spawn(function()
		while root.Parent and not done and deadline do
			local remaining = math.ceil(deadline - os.clock())
			if remaining <= 0 then
				complete("timeout")
				break
			end
			clock.Text = string.format("Видео отправится само через %d с", remaining)
			task.wait(0.25)
		end
	end)
	return buttons[2]
end

return Route
