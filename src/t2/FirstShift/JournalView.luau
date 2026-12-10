local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)
local Story = require(script.Parent)
local MessageRoute = require(script.Parent.MessageRoute)
local Choice = require(script.Parent.AnswerChoice)
local ReadingResults = require(script.Parent.ReadingResults)
local AnswerFeedback = require(script.Parent.AnswerFeedback)

local View = {}

function View.stageResult(journal, tile, value, finished)
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "StageResultEffect"
	overlay.ScreenInsets = Enum.ScreenInsets.None
	overlay.ClipToDeviceSafeArea = false
	overlay.DisplayOrder = journal.DisplayOrder + 10
	overlay.ResetOnSpawn = false
	overlay.Parent = journal.Parent
	local onClose = tile.Destroying:Connect(function()
		overlay:Destroy()
	end)
	local colors = { Ink.rose, Ink.paper, Ink.black }
	local reduced = GuiService.ReducedMotionEnabled
	local count = if reduced then 1 else 50
	local shortSide = math.min(overlay.AbsoluteSize.X, overlay.AbsoluteSize.Y)
	for i = 1, count do
		local color = colors[(i - 1) % #colors + 1]
		local size = math.clamp(math.round(shortSide * (0.15 + (i % 3) * 0.014)), 48, 168)
		local number = Ink.label(overlay, "Number" .. i, tostring(value), Ink.display, size, color)
		number.AnchorPoint = Vector2.new(0.5, 0.5)
		number.Size = UDim2.fromOffset(size * 2, size * 1.5)
		number.TextWrapped = false
		number.TextXAlignment = Enum.TextXAlignment.Center
		number.TextStrokeColor3 = if color == Ink.black then Ink.paper else Ink.black
		number.TextStrokeTransparency = 0.08
		number.Rotation = -17
		if reduced then
			number.Position = UDim2.fromScale(0.5, 0.29)
			TweenService
				:Create(number, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, 0.4), {
					TextTransparency = 1,
					TextStrokeTransparency = 1,
				})
				:Play()
		else
			-- All five staggered rows move together; the complete sheet enters and leaves the screen.
			local columns = if overlay.AbsoluteSize.X >= overlay.AbsoluteSize.Y then 10 else 5
			local rows = count / columns
			local row, col = math.floor((i - 1) / columns), (i - 1) % columns
			local x = (col + 0.25 + 0.5 * (row % 2)) / columns
			local y = (row + 0.5) / rows
			number.Position = UDim2.fromScale(x - 1.42, y + 1.23)
			local finish = UDim2.fromScale(x + 1.42, y - 1.23)
			TweenService:Create(number, TweenInfo.new(2.35, Enum.EasingStyle.Linear), { Position = finish }):Play()
		end
	end
	task.delay(if reduced then 1 else 2.45, function()
		onClose:Disconnect()
		overlay:Destroy()
		if finished then
			finished()
		end
	end)
end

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
	local title = Ink.label(heading, "Chapter", "", Ink.bold, 18, Ink.paper)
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
	local lightsOn = true
	local lightsButton = Ink.button(note, "Trail", "Скрыть огоньки", 14, Ink.blush, Ink.dark)
	Ink.round(lightsButton, 5)
	lightsButton.Activated:Connect(function()
		lightsOn = not lightsOn
		lightsButton.Text = if lightsOn then "Скрыть огоньки" else "Показать огоньки"
		callbacks.trail(lightsOn)
	end)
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
	scroll.Position = UDim2.fromOffset(0, 50)
	scroll.Size = UDim2.new(1, -10, 1, -111)
	scroll.Parent = sheet
	-- Keep the tilted advice badge inside the scrollable area at the left of each answer.
	local pagePadding = Instance.new("UIPadding")
	pagePadding.PaddingLeft = UDim.new(0, 15)
	pagePadding.Parent = scroll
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
	local buttons = {}
	local feedback = AnswerFeedback.mount(sheet)
	local textCells = {}
	local reflowRevision, measuredWidth = 0, 0
	local function reflow()
		reflowRevision += 1
		local revision, cells = reflowRevision, textCells
		measuredWidth = math.floor(scroll.AbsoluteSize.X)
		local width = measuredWidth - pagePadding.PaddingLeft.Offset
		if width < 50 or #cells == 0 then
			return
		end
		task.defer(function()
			local params = Instance.new("GetTextBoundsParams")
			for _, cell in cells do
				local label = cell.label
				params.Text, params.Font, params.Size = label.Text, label.FontFace, label.TextSize
				params.Width = width - 11 - cell.paddingX
				local bounds = TextService:GetTextBoundsAsync(params)
				if reflowRevision ~= revision or not label.Parent then
					break
				end
				local container = cell.container or label
				container.Size = UDim2.new(1, -9, 0, math.max(cell.minimum, math.ceil(bounds.Y) + cell.paddingY + 2))
			end
			params:Destroy()
		end)
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if math.floor(scroll.AbsoluteSize.X) ~= measuredWidth then
			reflow()
		end
	end)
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
		local width = if compact then math.min(290, math.floor(root.AbsoluteSize.X * 0.60)) else 342
		clear(rows)
		title.Text = step.chapter .. "/6  " .. Story.chapters[step.chapter]
		fold.Text = if full then "−" else "+"
		local lines, listHeight = 0, 0
		local function row(text, checked, active)
			if not full and not active then
				return
			end
			lines += 1
			local fontSize = if compact then 15 else 17
			local rowHeight = math.max(
				25,
				math.ceil(TextService:GetTextSize(text, fontSize, Enum.Font.Roboto, Vector2.new(width - 49, 1000)).Y)
					+ 6
			)
			listHeight += rowHeight + 1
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
				fontSize,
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
					local place = if key == "gateMeter" then "у входной арки" else "у сцены"
					row(
						(
							if item.id == "after"
								then "Повторить отправку "
								else "Отправить видео "
						) .. place,
						checked,
						state.index == i and not checked
					)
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
		local height = 48 + listHeight
		resume.Text = if step.id == "intro"
			then "Начать смену"
			elseif step.id == "call" or step.id == "career" then "Ответить Диле"
			elseif step.id == "done" then "Карточка смены"
			else "Куда идти?"
		resume.Position = UDim2.fromOffset(7, height)
		if width >= 274 then
			local first = math.floor((width - 20) / 2)
			resume.Size = UDim2.fromOffset(first, 36)
			Ink.place(lightsButton, 13 + first, height, width - first - 20, 36)
			note.Size = UDim2.fromOffset(width, height + 43)
		else
			resume.Size = UDim2.new(1, -14, 0, 36)
			Ink.place(lightsButton, 7, height + 40, width - 14, 36)
			note.Size = UDim2.fromOffset(width, height + 83)
		end
		note.Visible = worldVisible
	end

	local function show(page)
		feedback.reset()
		data = page
		selected, buttons = {}, {}
		textCells = {}
		reflowRevision += 1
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
			label.Size = UDim2.new(1, -9, 0, size + 3)
			table.insert(textCells, { label = label, paddingX = 0, paddingY = 0, minimum = size })
			label.TextYAlignment = Enum.TextYAlignment.Top
			label.LayoutOrder = order
			return label
		end
		paragraph("Title", page.title, Ink.bold, 24, Ink.dark)
		if page.stats then
			order += 1
			Ink.shiftStats(scroll, page.stats).LayoutOrder = order
		end
		if page.body then
			paragraph("Body", page.body, Ink.body, 18, Ink.dark)
		end
		local firstNode
		if page.lesson then
			order += 1
			page.lesson.guide.mount(scroll, order, page.lesson.index)
		end
		if page.delivery then
			order += 1
			firstNode = MessageRoute.mount(
				scroll,
				order,
				page.delivery.load,
				page.delivery.finished,
				nil,
				page.delivery.wrongNode
			)
		end
		for _, reading in page.readings or {} do
			order += 1
			ReadingResults.mount(scroll, reading, order, page.animateReadings, page.onSpecial)
		end
		if page.feedback then
			paragraph("Feedback", page.feedback, Ink.bold, 16, Ink.muted)
		end
		local function highlight()
			for key, button in buttons do
				local on = table.find(selected, key) ~= nil
				local advised = page.suggested and page.suggested[key]
				Choice.tint(button, on, advised)
			end
			local ready = not page.locked and (not page.choices or #selected == (page.count or 1))
			primary.Interactable = ready
			primary.BackgroundColor3 = if ready then Ink.rose else Ink.muted
		end
		for _, option in page.choices or {} do
			local key = option[1]
			order += 1
			local button = Choice.new(scroll, key, option[2], function()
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
			table.insert(textCells, {
				label = button.Answer,
				container = button,
				paddingX = Choice.padding,
				paddingY = 11,
				minimum = 44,
			})
			buttons[key] = button
		end
		help.Interactable = true
		help.Visible = page.help == true or page.secondary ~= nil
		help.Text = page.secondary or "Позвать Юру"
		primary.Visible = page.delivery == nil
		primary.Position = UDim2.new(1, -12, 1, -9)
		primary.Size = UDim2.new(1, if help.Visible then -140 else -24, 0, 43)
		primary.Text = page.action or "Закрыть"
		close.Interactable = not page.locked
		highlight()
		reflow()
		if Input.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = firstNode or (if page.choices then buttons[page.choices[1][1]] else primary)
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
		scrollPosition = function()
			return scroll.CanvasPosition
		end,
		shake = function(position)
			scroll.CanvasPosition = position
			feedback.shake()
		end,
		correct = function()
			primary.Text = "Принято"
			feedback.check()
		end,
		unlock = function(page)
			if data == page then
				page.locked = false
				close.Interactable, primary.Interactable = true, true
				primary.BackgroundColor3 = Ink.rose
			end
		end,
		selections = function()
			return table.clone(selected or {})
		end,
		waiting = function(text)
			if data then
				primary.Interactable = false
				primary.Text = text
				if data.choices then
					data.locked = true
					close.Interactable, help.Interactable = false, false
					for _, button in buttons do
						button.Interactable = false
					end
				end
			end
		end,
	}
end

return View
