local Ink = {
	dark = Color3.fromRGB(27, 25, 30),
	rose = Color3.fromRGB(205, 43, 126),
	black = Color3.fromRGB(11, 10, 14),
	paper = Color3.fromRGB(255, 252, 253),
	blush = Color3.fromRGB(255, 217, 226),
	muted = Color3.fromRGB(89, 75, 86),
	body = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Regular),
	bold = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold),
	display = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
}

function Ink.place(item, x, y, width, height)
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
end

function Ink.frame(parent, name, color)
	local item = Instance.new("Frame")
	item.Name = name
	item.BorderSizePixel = 0
	item.BackgroundTransparency = if color then 0 else 1
	item.BackgroundColor3 = color or Ink.dark
	item.Parent = parent
	return item
end

function Ink.stroke(item, color, width)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = width
	stroke.Parent = item
	return stroke
end

function Ink.round(item, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
end

function Ink.label(parent, name, text, font, size, color)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.FontFace = font
	item.Text = text
	item.TextColor3 = color
	item.TextSize = size
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextWrapped = true
	item.Parent = parent
	return item
end

function Ink.button(parent, name, text, size, fill, color, callback)
	local item = Instance.new("TextButton")
	item.Name = name
	item.AutoButtonColor = true
	item.BorderSizePixel = 0
	item.BackgroundColor3 = fill or Ink.dark
	item.BackgroundTransparency = if fill then 0 else 1
	item.FontFace = Ink.bold
	item.Text = text
	item.TextColor3 = color or Ink.paper
	item.TextSize = size
	item.TextWrapped = true
	if callback then
		item.Activated:Connect(callback)
	end
	item.Parent = parent
	return item
end

function Ink.diagonal(item, split)
	item.BackgroundColor3 = Color3.new(1, 1, 1)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 27
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Ink.dark),
		ColorSequenceKeypoint.new(split, Ink.dark),
		ColorSequenceKeypoint.new(split + 0.002, Ink.rose),
		ColorSequenceKeypoint.new(1, Ink.rose),
	})
	grad.Parent = item
end

function Ink.portrait(parent, name)
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundColor3 = Ink.dark
	image.BorderSizePixel = 0
	image.ScaleType = Enum.ScaleType.Stretch
	image.Parent = parent
	return image
end

function Ink.signalBars(parent, strength, active, empty)
	local group = Ink.frame(parent, "SignalBars", nil)
	group.Size = UDim2.fromOffset(42, 22)
	for i = 1, 5 do
		local height = 3 + i * 3
		local bar = Ink.frame(group, "Bar" .. i, if i <= strength then active else empty)
		Ink.place(bar, (i - 1) * 8, 21 - height, 6, height)
		Ink.round(bar, 2)
	end
	return group
end

function Ink.shiftStats(parent, stats)
	local row = Ink.frame(parent, "ShiftStats", nil)
	row.Size = UDim2.new(1, -9, 0, 34)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 12)
	layout.Parent = row

	local seconds = stats.seconds
	local timeText = if seconds >= 3600
		then string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
		else string.format("%02d:%02d", seconds // 60, seconds % 60)
	local function metric(name, value, order)
		local cell = Ink.frame(row, name, nil)
		cell.LayoutOrder = order
		cell.Size = UDim2.fromScale(0, 1)
		cell.AutomaticSize = Enum.AutomaticSize.X
		local number = Ink.label(cell, "Value", value, Ink.bold, 19, Ink.dark)
		number.Position = UDim2.fromOffset(29, 0)
		number.Size = UDim2.fromScale(0, 1)
		number.TextWrapped = false
		number.AutomaticSize = Enum.AutomaticSize.X
		return cell
	end
	local function stroke(cell, name, x, y, length, angle)
		local line = Ink.frame(cell, name, Ink.rose)
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromOffset(x, y)
		line.Size = UDim2.fromOffset(length, 3)
		line.Rotation = angle
		Ink.round(line, 2)
	end
	local timeCell = metric("ElapsedTime", timeText, 1)
	stroke(timeCell, "Rim", 14, 7, 18, 0)
	stroke(timeCell, "Base", 14, 27, 18, 0)
	stroke(timeCell, "LeftGlass", 14, 17, 24, 53)
	stroke(timeCell, "RightGlass", 14, 17, 24, -53)
	stroke(timeCell, "Sand", 14, 24, 8, 0)
	local errorCell = metric("Errors", tostring(stats.errors), 2)
	stroke(errorCell, "Slash", 14, 17, 20, -45)
	stroke(errorCell, "Backslash", 14, 17, 20, 45)
	return row
end

-- Offset rows of print dots, like the ink texture of a comic panel.
function Ink.halftone(parent, name, columns, rows)
	local patch = Ink.frame(parent, name, nil)
	patch.Size = UDim2.fromOffset(columns * 9 + 4, rows * 9)
	for row = 0, rows - 1 do
		for column = 0, columns - 1 do
			local diameter = if row == 0 or column == 0 then 2 else 3
			local dot = Ink.frame(patch, "Dot", Ink.dark)
			dot.BackgroundTransparency = 0.52
			Ink.place(dot, column * 9 + (row % 2) * 4, row * 9, diameter, diameter)
			Ink.round(dot, 2)
		end
	end
	return patch
end

function Ink.phoneIcon(parent, x, y)
	local body = Ink.frame(parent, "PhoneIcon", Ink.dark)
	Ink.place(body, x, y, 18, 27)
	Ink.round(body, 4)
	Ink.stroke(body, Ink.paper, 2)
	local display = Ink.frame(body, "Glass", Ink.rose)
	Ink.place(display, 3, 4, 12, 17)
	local home = Ink.frame(body, "HomeBar", Ink.paper)
	Ink.place(home, 6, 23, 6, 1)
	body.Rotation = -9
end

return Ink
