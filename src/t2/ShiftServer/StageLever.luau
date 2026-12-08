local TweenService = game:GetService("TweenService")

return function(grounds, activate)
	local deck = grounds.BroadcastStage.Floor
	local rear = deck.CFrame:PointToWorldSpace(Vector3.new(-deck.Size.X * 0.34, 0, -deck.Size.Z / 2 - 1.65))
	local ground = grounds.Esplanade.Position.Y + grounds.Esplanade.Size.Y / 2
	local pivot = CFrame.new(rear.X, ground + 2.2, rear.Z) * deck.CFrame.Rotation
	local model = Instance.new("Model")
	model.Name = "BackstageLever"
	local function part(name, size, offset, color)
		local piece = Instance.new("Part")
		piece.Name, piece.Size, piece.CFrame = name, size, pivot * offset
		piece.Anchored, piece.CanCollide = true, false
		piece.Color, piece.Material = Color3.fromHex(color), Enum.Material.Metal
		piece.Parent = model
		return piece
	end
	part("Support", Vector3.new(0.39, 2.25, 0.39), CFrame.new(0, -1.08, 0), "35363C")
	part("Housing", Vector3.new(1.02, 0.96, 0.36), CFrame.identity, "474650")
	local function tilt(angle)
		return CFrame.new(0, 0, -0.29) * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(0, 0.4, 0)
	end
	local handle = part("Handle", Vector3.new(0.21, 0.86, 0.23), tilt(-32), "CE3984")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Служебный рычаг", "Потянуть"
	prompt.MaxActivationDistance, prompt.HoldDuration = 7, 0.35
	prompt.Parent = handle
	model.Parent = grounds
	local spring
	prompt.Triggered:Connect(function(player)
		if activate(player, handle) then
			if spring then
				spring:Cancel()
			end
			handle.CFrame = pivot * tilt(-32)
			spring = TweenService:Create(
				handle,
				TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true),
				{ CFrame = pivot * tilt(-128) }
			)
			spring:Play()
		end
	end)
end
