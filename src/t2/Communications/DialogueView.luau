local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Comms = require(script.Parent)
local Ink = require(script.Parent.Ink)

local DialogueView = {}

function DialogueView.mount(parent)
	local panel = Ink.frame(parent, "Conversation", nil)
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	local shadow = Ink.frame(panel, "InkShadow", Ink.black)
	shadow.Position = UDim2.fromOffset(5, 6)
	shadow.Size = UDim2.fromScale(1, 1)
	local cover = Ink.frame(panel, "Panel", Ink.dark)
	cover.Active = true
	cover.Size = UDim2.fromScale(1, 1)
	Ink.diagonal(cover, 0.69)
	Ink.stroke(cover, Ink.paper, 2)
	local printDots = Ink.halftone(cover, "PrintedCorner", 7, 4)

	local picture = Ink.portrait(cover, "Portrait")
	Ink.stroke(picture, Ink.paper, 2)
	local speaker = Ink.label(cover, "Speaker", "", Ink.display, 30, Ink.paper)
	local role = Ink.label(cover, "Role", "", Ink.bold, 15, Ink.blush)
	local back = Ink.button(cover, "ToPhone", "К телефону", 15, Ink.dark, Ink.paper, Comms.showPhone)
	Ink.stroke(back, Ink.paper, 1.5)
	Ink.round(back, 5)

	local tail = Ink.frame(cover, "BalloonTail", Ink.paper)
	tail.Rotation = 45
	local balloonShadow = Ink.frame(cover, "BalloonShadow", Ink.black)
	Ink.round(balloonShadow, 9)
	local bubble = Ink.button(cover, "Balloon", "", 16, Ink.paper, Ink.dark)
	bubble.AutoButtonColor = false
	bubble.Selectable = false
	Ink.round(bubble, 9)
	local words = Ink.label(bubble, "Line", "", Ink.body, 22, Ink.dark)
	words.Position = UDim2.fromOffset(15, 4)
	words.Size = UDim2.new(1, -30, 1, -8)

	local typing
	local lineLength = 0
	local function reveal()
		if typing then
			typing:Cancel()
			typing = nil
		end
		words.MaxVisibleGraphemes = -1
	end
	bubble.Activated:Connect(reveal)
	local function proceed()
		if words.MaxVisibleGraphemes >= 0 and words.MaxVisibleGraphemes < lineLength then
			reveal()
		else
			Comms.advance()
		end
	end
	local reply = Instance.new("TextBox")
	reply.Name = "OwnReply"
	reply.ClearTextOnFocus = false
	reply.MultiLine = false
	reply.TextTruncate = Enum.TextTruncate.AtEnd
	reply.TextXAlignment = Enum.TextXAlignment.Left
	reply.FontFace = Ink.body
	reply.TextSize = 17
	reply.TextColor3, reply.BackgroundColor3 = Ink.dark, Ink.paper
	reply.PlaceholderText = "Твой ответ"
	reply.PlaceholderColor3 = Ink.muted
	reply.Text = ""
	reply.Visible = false
	reply.Parent = cover
	Ink.round(reply, 5)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	padding.Parent = reply
	local function sendReply()
		if reply.Visible and Comms.replyText(reply.Text) ~= "" then
			Comms.advance(nil, reply.Text)
			reply.Text = ""
		end
	end
	local buttons = {}
	local nextButton = Ink.button(cover, "Next", "Дальше", 18, Ink.dark, Ink.paper, function()
		if reply.Visible then
			sendReply()
		else
			proceed()
		end
	end)
	local function enableSend()
		nextButton.Interactable = not reply.Visible or Comms.replyText(reply.Text) ~= ""
		nextButton.BackgroundColor3 = if nextButton.Interactable then Ink.dark else Ink.muted
	end
	reply:GetPropertyChangedSignal("Text"):Connect(function()
		local limit = utf8.offset(reply.Text, 161)
		if limit then
			reply.Text = reply.Text:sub(1, limit - 1)
		end
		enableSend()
	end)
	reply.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			sendReply()
		end
	end)
	Ink.stroke(nextButton, Ink.paper, 2)
	Ink.round(nextButton, 5)
	local lastDialogue, lastNode
	local narrow, width, height = false, 792, 254
	local currentChoices = 0
	local viewport

	local function positionActions()
		local x = if narrow then 14 else 213
		local available = width - x - 14
		local gap = 9
		local rowHeight = if narrow then 46 else 52
		local total = if narrow then math.max(currentChoices, 1) * (rowHeight + gap) - gap else rowHeight
		local y = height - total - 15
		local bubbleY = if narrow then 137 else 70
		local bubbleHeight = y - bubbleY - 13 - (if reply.Visible then 52 else 0)
		Ink.place(bubble, x, bubbleY, available, bubbleHeight)
		Ink.place(balloonShadow, x + 3, bubbleY + 4, available, bubbleHeight)
		if reply.Visible then
			Ink.place(reply, x, y - 51, available, 42)
		end
		Ink.place(tail, if narrow then 66 else x - 5, if narrow then bubbleY - 6 else bubbleY + 24, 16, 16)
		Ink.place(nextButton, x + available - 149, y, 149, rowHeight)
		local w = if narrow
			then available
			else (available - gap * (math.max(currentChoices, 1) - 1)) / math.max(currentChoices, 1)
		for i = 1, currentChoices do
			local bx = if narrow then x else x + (i - 1) * (w + gap)
			local by = if narrow then y + (i - 1) * (rowHeight + gap) else y
			Ink.place(buttons[i], bx, by, w, rowHeight)
		end
		if reply.Visible then
			local half = math.floor((available - gap) / 2)
			Ink.place(buttons[1], x, y, half, rowHeight)
			Ink.place(nextButton, x + half + gap, y, available - half - gap, rowHeight)
		end
	end

	local function layout(size)
		viewport = size
		narrow = size.X < 540 and size.Y > size.X
		width = if narrow then math.clamp(size.X - 32, 310, 390) else math.clamp(size.X - 32, 590, 792)
		height = (if narrow then 373 + math.max(0, currentChoices - 2) * 55 else 254)
			+ (if reply.Visible then 52 else 0)
		scale.Scale = math.min(1, (size.X - 32) / width, (size.Y - 22) / height)
		panel.Size = UDim2.fromOffset(width, height)
		panel.Position = UDim2.new(0.5, 0, 1, if size.Y < 430 then -10 else -22)
		if narrow then
			Ink.place(picture, 13, 9, 83, 117)
			Ink.place(speaker, 111, 37, 208, 37)
			Ink.place(role, 113, 76, 190, 22)
			Ink.place(back, width - 101, 6, 93, 44)
			printDots.Position = UDim2.fromOffset(width - 77, 80)
		else
			Ink.place(picture, 12, -13, 180, 254)
			Ink.place(speaker, 213, 9, 225, 48)
			Ink.place(role, 215, 50, 220, 18)
			Ink.place(back, width - 115, 8, 101, 50)
			printDots.Position = UDim2.fromOffset(width - 188, 17)
		end
		positionActions()
	end

	local function render(state)
		local visible = state.screen == "dialogue"
		panel.Visible = visible
		if not visible then
			reveal()
			lastNode = nil
			return
		end
		local dialogue = state.dialogue
		if lastDialogue == dialogue and lastNode == state.node then
			return
		end
		lastDialogue, lastNode = dialogue, state.node
		local node = dialogue.nodes[state.node]
		speaker.Text = dialogue.speaker
		role.Text = dialogue.role or ""
		back.Visible = not dialogue.inPerson
		picture.Visible = dialogue.portraits ~= nil or node.image ~= nil
		if dialogue.portraits then
			dialogue.portraits.show(picture, node.portrait, false)
		elseif node.image then
			picture.ImageRectOffset = Vector2.zero
			picture.ImageRectSize = Vector2.zero
			picture.Image = node.image
		end
		reveal()
		words.Text = node.text
		lineLength = 0
		for _ in utf8.graphemes(node.text) do
			lineLength += 1
		end
		words.MaxVisibleGraphemes = 0
		typing = TweenService:Create(words, TweenInfo.new(math.min(lineLength / 56, 2), Enum.EasingStyle.Linear), {
			MaxVisibleGraphemes = lineLength,
		})
		typing:Play()
		currentChoices = if node.choices then #node.choices else 0
		for i, choice in node.choices or {} do
			if not buttons[i] then
				local button = Ink.button(cover, "Choice" .. i, "", 17, Ink.dark, Ink.paper, function()
					Comms.advance(i)
				end)
				Ink.round(button, 5)
				Ink.stroke(button, Ink.paper, 2)
				buttons[i] = button
			end
			buttons[i].Text = if UserInputService.KeyboardEnabled then i .. "   " .. choice.text else choice.text
		end
		for i, button in buttons do
			button.Visible = i <= currentChoices
		end
		reply.Visible = node.input ~= nil
		nextButton.Visible = reply.Visible or currentChoices == 0
		nextButton.Text = if reply.Visible
			then "Отправить"
			elseif node.next then "Дальше"
			else "Завершить"
		enableSend()
		if viewport then
			layout(viewport)
		end
	end

	return {
		layout = layout,
		render = render,
		proceed = proceed,
		firstButton = function()
			return if reply.Visible then reply elseif currentChoices > 0 then buttons[1] else nextButton
		end,
	}
end

return DialogueView
