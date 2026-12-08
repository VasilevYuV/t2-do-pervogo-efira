-- The same computer moves from the engineer's desk to his hand and to the field worktop.
local Laptop = {}
function Laptop.new()
	local model = Instance.new("Model")
	model.Name = "YuraLaptop"
	local baseParts, lidParts = {}, {}
	local ink, silver = Color3.fromHex("25232C"), Color3.fromHex("89909C")
	local function part(list, name, size, offset, color)
		local object = Instance.new("Part")
		object.Name, object.Size, object.Color = name, size, color
		object.Massless = true
		object.CanCollide, object.CanTouch, object.CanQuery = false, false, false
		object.Material = Enum.Material.SmoothPlastic
		object.Parent = model
		local joint
		if model.PrimaryPart then
			joint = Instance.new("Weld")
			joint.Part0, joint.Part1 = model.PrimaryPart, object
			joint.C0 = offset
			joint.Parent = object
		else
			model.PrimaryPart = object
			object.Anchored = true
		end
		table.insert(list, { part = object, offset = offset, size = size, joint = joint })
	end
	part(baseParts, "Base", Vector3.new(2.42, 0.12, 1.66), CFrame.new(), silver)
	part(baseParts, "Keyboard", Vector3.new(2.12, 0.025, 0.7), CFrame.new(0, 0.074, -0.21), ink)
	for row = 1, 3 do
		for col = 1, 10 do
			part(
				baseParts,
				"Key",
				Vector3.new(0.16, 0.018, 0.145),
				CFrame.new((col - 5.5) * 0.20, 0.096, (row - 2) * 0.20 - 0.21),
				Color3.fromHex("525362")
			)
		end
	end
	part(baseParts, "Trackpad", Vector3.new(0.72, 0.018, 0.30), CFrame.new(0, 0.074, 0.48), Color3.fromHex("676A78"))
	part(lidParts, "Lid", Vector3.new(2.42, 0.09, 1.64), CFrame.new(0, 0, 0.80), ink)
	part(lidParts, "Screen", Vector3.new(2.20, 0.025, 1.40), CFrame.new(0, -0.06, 0.80), Color3.fromHex("302136"))
	for i, h in { 0.32, 0.50, 0.40, 0.75, 0.60, 0.93, 0.72 } do
		part(
			lidParts,
			"Signal",
			Vector3.new(0.15, 0.014, h),
			CFrame.new((i - 4) * 0.25, -0.084, 1.38 - h / 2),
			Color3.fromHex(if i == 6 then "F8DFEA" else "CF337E")
		)
	end
	local base = model.PrimaryPart
	local grip, lastAngle, lastScale
	local function shape(parts, pivot, scale)
		for _, piece in parts do
			if scale ~= lastScale then
				piece.part.Size = piece.size * scale
			end
			if piece.joint then
				local offset = pivot * piece.offset
				piece.joint.C0 = CFrame.new(offset.Position * scale) * offset.Rotation
			end
		end
	end
	local function set(cf, angle, scale)
		if scale ~= lastScale then
			shape(baseParts, CFrame.identity, scale)
		end
		if angle ~= lastAngle or scale ~= lastScale then
			shape(lidParts, CFrame.new(0, 0.16, -0.79) * CFrame.Angles(-math.rad(angle), 0, 0), scale)
		end
		lastAngle, lastScale = angle, scale
		base.CFrame = cf
		if not model.Parent then
			model.Parent = workspace
		end
	end
	return {
		set = set,
		hold = function(arm, offset)
			set(arm.CFrame * offset, 0, 0.7)
			grip = Instance.new("Weld")
			grip.Name = "HandGrip"
			grip.Part0, grip.Part1, grip.C0 = arm, base, offset
			base.Anchored = false
			grip.Parent = base
		end,
		release = function()
			local frame = base.CFrame
			grip:Destroy()
			grip = nil
			base.Anchored = true
			base.CFrame = frame
			return frame
		end,
		destroy = function()
			model:Destroy()
		end,
	}
end
return Laptop
