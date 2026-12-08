local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Ink = require(game:GetService("ReplicatedStorage").Communications.Ink)

local Results = {}

function Results.mount(parent, reading, order, animate, onSpecial)
	local row = Ink.frame(parent, "Reading" .. order, Ink.dark)
	row.Size = UDim2.new(1, -9, 0, 100)
	row.LayoutOrder = order
	Ink.round(row, 6)
	local location = Ink.label(row, "Location", reading.name, Ink.bold, 17, Ink.blush)
	location.Position = UDim2.fromOffset(10, 4)
	location.Size = UDim2.new(1, -20, 0, 24)
	local band = Ink.frame(row, "Indicators", nil)
	band.Position = UDim2.fromOffset(6, 32)
	band.Size = UDim2.new(1, -12, 0, 61)

	local function metric(index, key, title, value, suffix)
		local tile = Ink.frame(band, key, Ink.muted)
		tile.AnchorPoint = Vector2.new(0.5, 0.5)
		tile.Position = UDim2.fromScale((index - 0.5) / 3, 0.5)
		tile.Size = UDim2.new(1 / 3, -6, 1, -4)
		Ink.round(tile, 5)
		local caption = Ink.label(tile, "Caption", title, Ink.body, 13, Ink.paper)
		caption.Size = UDim2.new(1, 0, 0, 22)
		caption.TextXAlignment = Enum.TextXAlignment.Center
		local number, bars
		local special = key == "Load" and onSpecial ~= nil and value == 67
		if suffix then
			number = Ink.label(tile, "Value", (if animate then 0 else value) .. suffix, Ink.bold, 17, Ink.paper)
			number.Position = UDim2.fromOffset(1, 21)
			number.Size = UDim2.new(1, -2, 0, 29)
			number.TextXAlignment = Enum.TextXAlignment.Center
		else
			bars = Ink.signalBars(tile, if animate then 0 else value, Ink.paper, Ink.dark)
			bars.AnchorPoint = Vector2.new(0.5, 0)
			bars.Position = UDim2.new(0.5, 0, 0, 23)
		end
		if animate then
			tile.Visible = false
			task.delay((index - 1) * 0.22, function()
				if not tile.Parent then
					return
				end
				if not GuiService.ReducedMotionEnabled then
					local scale = Instance.new("UIScale")
					scale.Scale = 1.14
					scale.Parent = tile
					TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Scale = 1,
					}):Play()
				end
				tile.Visible = true
				local duration = if GuiService.ReducedMotionEnabled then 0 elseif special then 2.85 else 1.15
				local start = os.clock()
				local shown = 0
				while tile.Parent do
					local t = if duration == 0 then 1 else math.clamp((os.clock() - start) / duration, 0, 1)
					local fraction = (1 - math.cos(math.pi * t)) / 2
					if special then
						-- Warp time so the last few integers occupy most of the second half.
						local u = 1 - (1 - t) ^ 2
						fraction = (1 - math.cos(math.pi * u)) / 2
					end
					local nextValue = if t >= 1 then value else math.min(value - 1, math.floor(value * fraction))
					if nextValue ~= shown then
						if number then
							number.Text = nextValue .. suffix
						else
							for i = shown + 1, nextValue do
								bars["Bar" .. i].BackgroundColor3 = Ink.paper
							end
						end
						shown = nextValue
					end
					if t >= 1 then
						break
					end
					RunService.RenderStepped:Wait()
				end
				if special and tile.Parent then
					task.wait(0.25)
					if not tile.Parent then
						return
					end
					number.RichText = true
					number.Text = '67%<font color="#FF62AB">?</font>'
					task.wait(0.48)
					if tile.Parent then
						onSpecial(tile)
					end
				end
			end)
		end
	end
	metric(1, "Speed", "Скорость", reading.value.speed, " Мбит/с")
	metric(2, "Load", "Сеть занята", reading.value.load, "%")
	metric(3, "Signal", "Сигнал", reading.value.signal)
end

return Results
