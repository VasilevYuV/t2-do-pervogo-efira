local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)
local Story = require(script.Parent)

local View = {}

local function stack(frame, gap)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = frame
	return layout
end

local function clear(frame)
	for _, item in frame:GetChildren() do
		if item:IsA("GuiObject") then
			item:Destroy()
		end
	end
end

function View.mount(parent, callbacks)
	local root = Ink.frame(parent, "Area", nil)
	root.Size = UDim2.fromScale(1, 1)
	local note = Ink.frame(root, "Objective", Ink.paper)
	Ink.round(note, 7)
	Ink.stroke(note, Ink.dark, 2)
	note.Position = UDim2.fromOffset(10, 8)
	local heading = Ink.button(note, "Heading", "", 15, Ink.dark, Ink.paper, callbacks.fold)
	heading.Size = UDim2.new(1, 0, 0, 39)
	Ink.round(heading, 6)
	Ink.diagonal(heading, 0.84)
	local title = Ink.label(heading, "Chapter", "", Ink.display, 16, Ink.paper)
	title.Position = UDim2.fromOffset(10, 0)
	title.Size = UDim2.new(1, -48, 1, 0)
	local fold = Ink.label(heading, "Fold", "", Ink.bold, 19, Ink.paper)
	fold.Position = UDim2.new(1, -36, 0, 0)
	fold.Size = UDim2.fromOffset(32, 38)
	fold.TextXAlignment = Enum.TextXAlignment.Center
	local rows = Ink.frame(note, "Checklist", nil)
	rows.Position = UDim2.fromOffset(9, 44)
	rows.Size = UDim2.new(1, -17, 0, 1)
	stack(rows, 1)
	local resume = Ink.button(note, "Open", "", 14, Ink.dark, Ink.paper, callbacks.resume)
	Ink.round(resume, 5)
	local sheet = Ink.frame(root, "Casebook", Ink.paper)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.Visible = false
	sheet.Active = true
	Ink.stroke(sheet, Ink.dark, 3)
	Ink.round(sheet, 10)
	local band = Ink.frame(sheet, "Header", Ink.dark)
	band.Size = UDim2.new(1, 0, 0, 42)
	Ink.round(band, 8)
	Ink.diagonal(band, 0.78)
	local speaker = Ink.label(band, "Speaker", "", Ink.bold, 16, Ink.paper)
	speaker.Position = UDim2.fromOffset(15, 0)
	speaker.Size = UDim2.new(1, -76, 1, 0)
	local close = Ink.button(band, "Close", "Закрыть", 14, nil, Ink.paper, callbacks.close)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	close.Size = UDim2.fromOffset(80, 42)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Page"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = Ink.rose
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Position = UDim2.fromOffset(15, 50)
	scroll.Size = UDim2.new(1, -25, 1, -111)
	scroll.Parent = sheet
	local pageLayout = stack(scroll, 8)
	local primary = Ink.button(sheet, "Confirm", "", 16, Ink.rose, Ink.paper, callbacks.confirm)
	primary.AnchorPoint = Vector2.new(1, 1)
	primary.Position = UDim2.new(1, -12, 1, -9)
	Ink.round(primary, 7)
	local help = Ink.button(sheet, "Help", "Позвать Юру", 14, Ink.dark, Ink.paper, callbacks.help)
	help.AnchorPoint = Vector2.new(0, 1)
	help.Position = UDim2.new(0, 12, 1, -9)
	help.Size = UDim2.fromOffset(105, 43)
	Ink.round(help, 7)

	local state, data, selected
	local expanded
	local worldVisible = true
	local function sizePage()
		local size = root.AbsoluteSize
		local width = math.min(504, math.max(1, size.X - 20))
		local height = math.clamp(pageLayout.AbsoluteContentSize.Y + 119, 234, 520)
		sheet.Size = UDim2.fromOffset(width, math.min(height, math.max(1, size.Y - 16)))
	end
	pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(sizePage)
	local function tracker()
		if not state or root.AbsoluteSize.X < 1 then
			return
		end
		local step = Story.steps[state.index]
		local compact = root.AbsoluteSize.X < 620 or root.AbsoluteSize.Y < 445
		local full = if expanded == nil then not compact else expanded
		local width = if compact then math.min(218, math.floor(root.AbsoluteSize.X * 0.58)) else 263
		local rowHeight = if compact then 31 else 26
		clear(rows)
		title.Text = step.chapter .. "/6  " .. Story.chapters[step.chapter]
		fold.Text = if full then "−" else "+"
		local lines = 0
		local function row(text, checked, active)
			if not full and not active then
				return
			end
			lines += 1
			local line = Ink.frame(rows, "Row" .. lines, nil)
			line.LayoutOrder = lines
			line.Size = UDim2.new(1, 0, 0, rowHeight)
			local mark = Ink.label(
				line,
				"Mark",
				if checked then "✓" elseif active then "›" else "□",
				Ink.bold,
				18,
				if active then Ink.rose else Ink.muted
			)
			Ink.place(mark, 0, 0, 22, rowHeight)
			local label = Ink.label(
				line,
				"Text",
				text,
				if active then Ink.bold else Ink.body,
				if compact then 13 else 14,
				if checked then Ink.muted else Ink.dark
			)
			label.Position = UDim2.fromOffset(22, 0)
			label.Size = UDim2.new(1, -23, 1, 0)
		end
		for i, item in Story.steps do
			if item.chapter ~= step.chapter or item.id == "done" then
				continue
			end
			if item.survey then
				for _, key in item.stations do
					local checked = state.samples[item.id][key] == true
					row(Story.stations[key].name, checked, state.index == i and not checked)
				end
			else
				row(
					item.label,
					i < state.index or state.completedChapter,
					i == state.index and not state.completedChapter
				)
			end
		end
		if state.completedChapter or step.id == "done" and not full then
			row(if state.completedChapter then "Задание выполнено" else step.label, true, true)
		end
		local height = 48 + lines * (rowHeight + 1)
		resume.Text = if step.id == "intro"
			then "Начать смену"
			elseif step.id == "call" then "Ответить Диле"
			elseif step.id == "career" or step.id == "done" then "Карточка смены"
			else "Куда идти?"
		resume.Position = UDim2.fromOffset(7, height)
		resume.Size = UDim2.new(1, -14, 0, 34)
		note.Size = UDim2.fromOffset(width, height + 40)
		note.Visible = worldVisible
	end

	local function show(page)
		data = page
		selected = {}
		clear(scroll)
		sheet.Visible = page ~= nil
		if not page then
			return
		end
		speaker.Text = page.speaker
		scroll.CanvasPosition = Vector2.zero
		local order = 0
		local function paragraph(name, text, font, size, color)
			order += 1
			local label = Ink.label(scroll, name, text, font, size, color)
			label.Size = UDim2.new(1, -9, 0, 0)
			label.AutomaticSize = Enum.AutomaticSize.Y
			label.TextYAlignment = Enum.TextYAlignment.Top
			label.LayoutOrder = order
			return label
		end
		paragraph("Title", page.title, Ink.display, 23, Ink.dark)
		if page.body then
			paragraph("Body", page.body, Ink.body, 16, Ink.dark)
		end
		for i, reading in page.readings or {} do
			order += 1
			local row = Ink.frame(scroll, "Reading" .. i, Ink.dark)
			row.Size = UDim2.new(1, -9, 0, 44)
			row.LayoutOrder = order
			Ink.round(row, 5)
			local label = Ink.label(row, "Location", reading.name, Ink.bold, 14, Ink.blush)
			label.Position = UDim2.fromOffset(10, 2)
			label.Size = UDim2.new(1, -20, 0, 19)
			local metrics = Ink.label(
				row,
				"Metrics",
				string.format(
					"Сигнал %d/5     Занято %d%%     %d Мбит/с",
					reading.value.signal,
					reading.value.load,
					reading.value.speed
				),
				Ink.body,
				14,
				Ink.paper
			)
			metrics.Position = UDim2.fromOffset(10, 20)
			metrics.Size = UDim2.new(1, -20, 0, 22)
		end
		if page.feedback then
			paragraph("Feedback", page.feedback, Ink.bold, 16, Ink.muted)
		end
		local buttons = {}
		local function highlight()
			for key, button in buttons do
				local on = table.find(selected, key) ~= nil
				button.BackgroundColor3 = if on then Ink.dark else Ink.blush
				button.TextColor3 = if on then Ink.paper else Ink.dark
			end
			local ready = not page.choices or #selected == (page.count or 1)
			primary.Interactable = ready
			primary.BackgroundColor3 = if ready then Ink.rose else Ink.muted
		end
		for _, option in page.choices or {} do
			local key = option[1]
			order += 1
			local button = Ink.button(scroll, "Choice_" .. key, option[2], 15, Ink.blush, Ink.dark, function()
				local index = table.find(selected, key)
				if index then
					table.remove(selected, index)
				elseif (page.count or 1) == 1 then
					selected = { key }
				elseif #selected < page.count then
					table.insert(selected, key)
				end
				highlight()
			end)
			button.LayoutOrder = order
			button.Size = UDim2.new(1, -9, 0, 42)
			button.AutomaticSize = Enum.AutomaticSize.Y
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
			pad.Parent = button
			Ink.round(button, 6)
			buttons[key] = button
		end
		help.Visible = page.help == true
		primary.Size = UDim2.new(1, if help.Visible then -140 else -24, 0, 43)
		primary.Text = page.action or "Закрыть"
		highlight()
		if Input.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = if page.choices then buttons[page.choices[1][1]] else primary
		end
	end

	local function layout()
		sizePage()
		tracker()
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	return {
		setState = function(nextState)
			state = nextState
			tracker()
		end,
		setWorld = function(visible)
			worldVisible = visible
			note.Visible = state ~= nil and visible
		end,
		fold = function()
			expanded = if expanded == nil then root.AbsoluteSize.X < 620 or root.AbsoluteSize.Y < 445 else not expanded
			tracker()
		end,
		page = show,
		selections = function()
			return table.clone(selected or {})
		end,
		waiting = function(text)
			if data then
				primary.Interactable = false
				primary.Text = text
			end
		end,
	}
end

return View
