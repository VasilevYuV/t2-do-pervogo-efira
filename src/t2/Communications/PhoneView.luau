local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local Comms = require(script.Parent)
local Ink = require(script.Parent.Ink)

local PhoneView = {}

local function scrollArea(parent, name)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = name
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = Ink.rose
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = parent
	return scroll
end

function PhoneView.mount(parent, contact)
	local shell = Ink.frame(parent, "Handset", Ink.black)
	shell.Active = true
	shell.AnchorPoint = Vector2.new(1, 1)
	shell.Visible = false
	shell.ZIndex = 3
	Ink.stroke(shell, Ink.paper, 2)
	Ink.round(shell, 21)
	local screen = Ink.frame(shell, "Screen", Ink.dark)
	screen.Position = UDim2.fromOffset(7, 7)
	screen.Size = UDim2.new(1, -14, 1, -17)
	Ink.round(screen, 15)
	Ink.diagonal(screen, 0.65)
	local dots = Ink.halftone(screen, "PrintedCorner", 9, 6)
	dots.AnchorPoint = Vector2.new(1, 1)
	dots.Position = UDim2.new(1, -8, 1, -8)
	local earpiece = Ink.frame(screen, "Earpiece", Ink.black)
	earpiece.AnchorPoint = Vector2.new(0.5, 0)
	earpiece.Position = UDim2.new(0.5, 0, 0, 5)
	earpiece.Size = UDim2.fromOffset(54, 6)
	Ink.round(earpiece, 4)

	local title = Ink.label(screen, "Title", "Телефон", Ink.display, 25, Ink.paper)
	Ink.place(title, 14, 14, 174, 41)
	local close = Ink.button(screen, "Stow", "Убрать", 15, Ink.dark, Ink.paper, Comms.stow)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -9, 0, 12)
	close.Size = UDim2.fromOffset(73, 44)
	Ink.round(close, 7)
	Ink.stroke(close, Ink.paper, 1)

	local home = Ink.frame(screen, "Home", nil)
	home.Position = UDim2.fromOffset(9, 63)
	home.Size = UDim2.new(1, -18, 1, -71)
	local function phoneContact(state)
		return if state.dialogue and not state.dialogue.inPerson then state.dialogue else state.contact or contact
	end
	local function callContact()
		Comms.startDialogue(phoneContact(Comms.getState()))
	end
	local call = Ink.button(home, "Call", "", 16, Ink.dark, Ink.paper, callContact)
	call.Size = UDim2.new(1, 0, 0, 76)
	Ink.round(call, 8)
	Ink.stroke(call, Ink.paper, 2)
	local avatar = Ink.portrait(call, "Avatar")
	Ink.place(avatar, 7, 7, 62, 62)
	Ink.round(avatar, 4)
	local contactName = Ink.label(call, "Name", "", Ink.display, 19, Ink.paper)
	contactName.Position = UDim2.fromOffset(79, 8)
	contactName.Size = UDim2.new(1, -86, 0, 30)
	local action = Ink.label(call, "Action", "", Ink.bold, 16, Ink.blush)
	action.Position = UDim2.fromOffset(80, 39)
	action.Size = UDim2.new(1, -87, 0, 26)

	local sheet = Ink.frame(home, "InboxSheet", nil)
	sheet.Position = UDim2.fromOffset(0, 87)
	sheet.Size = UDim2.new(1, 0, 1, -87)
	Ink.round(sheet, 7)
	local inboxTitle = Ink.label(sheet, "Heading", "Сообщения", Ink.display, 19, Ink.paper)
	Ink.place(inboxTitle, 9, 3, 154, 32)
	local count = Ink.label(sheet, "UnreadCount", "", Ink.bold, 13, Ink.paper)
	count.AnchorPoint = Vector2.new(1, 0)
	count.Position = UDim2.new(1, -8, 0, 4)
	count.Size = UDim2.fromOffset(100, 30)
	count.TextXAlignment = Enum.TextXAlignment.Right
	local list = scrollArea(sheet, "Inbox")
	list.AutomaticCanvasSize = Enum.AutomaticSize.None
	list.Position = UDim2.fromOffset(5, 37)
	list.Size = UDim2.new(1, -10, 1, -42)
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 3)
	stack.Parent = list
	stack:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(stack.AbsoluteContentSize.Y) + 4)
	end)

	local detail = Ink.frame(screen, "Message", Ink.paper)
	detail.Position = UDim2.fromOffset(9, 63)
	detail.Size = UDim2.new(1, -18, 1, -71)
	Ink.round(detail, 8)
	local back = Ink.button(detail, "Inbox", "К сообщениям", 15, Ink.blush, Ink.dark, Comms.showPhone)
	Ink.place(back, 8, 8, 133, 44)
	Ink.round(back, 6)
	local letter = scrollArea(detail, "Letter")
	letter.AutomaticCanvasSize = Enum.AutomaticSize.None
	letter.Position = UDim2.fromOffset(11, 60)
	letter.Size = UDim2.new(1, -22, 1, -70)
	local letterLayout = Instance.new("UIListLayout")
	letterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	letterLayout.Padding = UDim.new(0, 9)
	letterLayout.Parent = letter
	local subject = Ink.label(letter, "Subject", "", Ink.display, 20, Ink.dark)
	local body = Ink.label(letter, "Body", "", Ink.body, 18, Ink.dark)
	local readingSignal = Ink.frame(letter, "Reception", nil)
	readingSignal.LayoutOrder = 4
	readingSignal.Size = UDim2.new(1, -8, 0, 27)
	local signalLabel = Ink.label(readingSignal, "Label", "Сигнал", Ink.bold, 17, Ink.dark)
	Ink.place(signalLabel, 0, 0, 75, 26)
	for i, item in { subject, body } do
		item.LayoutOrder = i
		item.Size = UDim2.new(1, -10, 0, item.TextSize + 4)
		item.TextYAlignment = Enum.TextYAlignment.Top
	end
	body.LayoutOrder = 3
	local statsRow
	local shownMessage, measuredWidth, revision = nil, 0, 0
	local function fitLetter()
		revision += 1
		local version = revision
		measuredWidth = math.floor(letter.AbsoluteSize.X)
		if not shownMessage or measuredWidth < 24 then
			return
		end
		local width = measuredWidth - 12
		task.defer(function()
			local params = Instance.new("GetTextBoundsParams")
			params.Width = width
			for _, item in { subject, body } do
				params.Text, params.Font, params.Size = item.Text, item.FontFace, item.TextSize
				local bounds = TextService:GetTextBoundsAsync(params)
				if version ~= revision then
					break
				end
				item.Size = UDim2.new(1, -10, 0, math.ceil(bounds.Y) + 4)
			end
			params:Destroy()
		end)
	end
	letter:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if math.floor(letter.AbsoluteSize.X) ~= measuredWidth then
			fitLetter()
		end
	end)
	letterLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		letter.CanvasSize = UDim2.fromOffset(0, math.ceil(letterLayout.AbsoluteContentSize.Y) + 8)
	end)

	local rows = {}
	local function syncRows(state)
		for i, entry in state.inbox do
			local row = rows[entry.id]
			if not row then
				local hit = Ink.button(list, "Message_" .. entry.id, "", 16, Ink.paper, Ink.dark, function()
					Comms.openMessage(entry.id)
				end)
				Ink.round(hit, 5)
				hit.Size = UDim2.new(1, -4, 0, 56)
				local mark = Ink.frame(hit, "Unread", Ink.rose)
				Ink.place(mark, 4, 13, 7, 7)
				Ink.round(mark, 4)
				local name = Ink.label(hit, "Title", entry.title, Ink.bold, 16, Ink.dark)
				name.Position = UDim2.fromOffset(17, 2)
				name.Size = UDim2.new(1, -21, 0, 24)
				local preview = Ink.label(hit, "Preview", entry.preview, Ink.body, 15, Ink.muted)
				preview.Position = UDim2.fromOffset(17, 26)
				preview.Size = UDim2.new(1, -21, 0, 24)
				for _, item in { name, preview } do
					item.TextWrapped = false
					item.TextTruncate = Enum.TextTruncate.AtEnd
				end
				row = { hit = hit, mark = mark }
				rows[entry.id] = row
			end
			row.hit.LayoutOrder = i
			row.mark.Visible = not entry.read
		end
		count.Text = if state.unread > 0 then "Новые (" .. state.unread .. ")" else ""
	end

	local lift = Instance.new("NumberValue")
	lift.Parent = shell
	local h = 460
	local function position()
		shell.Position = UDim2.new(1, -12, 1, -10 + (1 - lift.Value) * (h + 24))
	end
	lift.Changed:Connect(position)
	local function layout(size)
		h = math.min(size.Y - 22, 462)
		shell.Size = UDim2.fromOffset(math.min(320, size.X - 24), h)
		position()
	end

	local visible = false
	local motion
	local shownContact
	local function render(state)
		local show = state.screen == "phone" or state.screen == "message"
		if state.screen ~= "message" then
			shownMessage = nil
		end
		if visible ~= show then
			visible = show
			if motion then
				motion:Cancel()
			end
			shell.Visible = true
			motion = TweenService:Create(lift, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Value = if show then 1 else 0,
			})
			motion.Completed:Once(function()
				if not visible and lift.Value == 0 then
					shell.Visible = false
				end
			end)
			motion:Play()
		end
		if not show then
			shell.Interactable = false
			return
		end
		shell.Interactable = true
		home.Visible = state.screen == "phone"
		detail.Visible = not home.Visible
		if home.Visible then
			title.Text = "Телефон"
			local person = phoneContact(state)
			contactName.Text = person.speaker
			action.Text = if person == state.dialogue
				then "Продолжить разговор"
				else "Позвонить"
			if person ~= shownContact then
				shownContact = person
				avatar.Visible = person.portraits ~= nil
				if person.portraits then
					person.portraits.show(avatar, "calm", true)
				end
			end
			syncRows(state)
		else
			title.Text = "Сообщение"
			if shownMessage ~= state.message then
				shownMessage = state.message
				letter.CanvasPosition = Vector2.zero
				subject.Text = shownMessage.title
				body.Text = shownMessage.body
				if statsRow then
					statsRow:Destroy()
					statsRow = nil
				end
				if shownMessage.stats then
					statsRow = Ink.shiftStats(letter, shownMessage.stats)
					statsRow.LayoutOrder = 2
				end
				fitLetter()
			end
			local strength = state.message.signal
			readingSignal.Visible = strength ~= nil
			if strength and readingSignal:GetAttribute("Strength") ~= strength then
				local old = readingSignal:FindFirstChild("SignalBars")
				if old then
					old:Destroy()
				end
				Ink.signalBars(readingSignal, strength, Ink.rose, Ink.blush).Position = UDim2.fromOffset(79, 1)
				readingSignal:SetAttribute("Strength", strength)
			end
		end
	end

	return { layout = layout, render = render, call = call, back = back }
end

return PhoneView
