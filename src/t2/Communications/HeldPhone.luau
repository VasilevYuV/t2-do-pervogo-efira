local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Ink = require(script.Parent.Ink)

local HeldPhone = {}

-- Local visual prop. It never occupies a backpack slot or changes the player's equipped tool.
local function part(model, name, size, color)
	local item = Instance.new("Part")
	item.Name = name
	item.Size = size
	item.Color = color
	item.Material = Enum.Material.SmoothPlastic
	item.Massless = true
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
	item.Parent = model
	return item
end

local function weld(a, b, offset)
	b.CFrame = a.CFrame * offset
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = a
	joint.Part1 = b
	joint.Parent = b
end

local function makePhone(hand)
	local model = Instance.new("Model")
	model.Name = "CommunicatorHandset"
	local case = part(model, "Case", Vector3.new(0.48, 0.82, 0.095), Ink.dark)
	weld(hand, case, CFrame.new(0, -hand.Size.Y * 0.45 + 0.18, -0.12) * CFrame.Angles(math.rad(-18), 0, 0))
	local glass = part(model, "Glass", Vector3.new(0.40, 0.65, 0.014), Ink.rose)
	weld(case, glass, CFrame.new(0, 0.015, -0.052))
	local lens = part(model, "Camera", Vector3.new(0.10, 0.10, 0.016), Ink.muted)
	weld(case, lens, CFrame.new(-0.14, 0.30, 0.055))
	model.Parent = hand.Parent
	return model
end

function HeldPhone.mount()
	local player = Players.LocalPlayer
	local wanted = false
	local revision = 0
	local model, shoulder, rest, movement
	local ik, target

	local function clear()
		if movement then
			movement:Cancel()
			movement = nil
		end
		if shoulder and shoulder.Parent then
			shoulder.C0 = rest
		end
		shoulder = nil
		if ik then
			ik:Destroy()
			target:Destroy()
			ik, target = nil, nil
		end
		if model then
			model:Destroy()
			model = nil
		end
	end

	local function pose(raised)
		if movement then
			movement:Cancel()
		end
		local ease = TweenInfo.new(0.22, Enum.EasingStyle.Quad)
		if ik then
			movement = TweenService:Create(ik, ease, { Weight = if raised then 1 else 0 })
		elseif shoulder then
			local hold = CFrame.new(rest.Position) * CFrame.Angles(math.rad(65), math.rad(-12), 0) * rest.Rotation
			movement = TweenService:Create(shoulder, ease, { C0 = if raised then hold else rest })
		else
			return
		end
		movement:Play()
	end

	local function equip(character, token)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if not humanoid or revision ~= token then
			return
		end
		local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
		local hand = character:WaitForChild(if r15 then "RightHand" else "Right Arm", 5)
		if not hand or not wanted or revision ~= token or character ~= player.Character then
			return
		end
		if not model then
			model = makePhone(hand)
			local torso = character:FindFirstChild("UpperTorso")
			local arm = character:FindFirstChild("RightUpperArm")
			if r15 and arm and torso then
				-- IK works with both AnimationConstraint and Motor6D R15 characters.
				target = Instance.new("Attachment")
				target.Name = "PhoneReadingPosition"
				target.Position = Vector3.new(torso.Size.X * 0.32, torso.Size.Y * 0.22, -torso.Size.Z * 0.65 - 0.52)
				target.Parent = torso
				ik = Instance.new("IKControl")
				ik.Name = "HoldCommunicator"
				ik.Type = Enum.IKControlType.Position
				ik.ChainRoot = arm
				ik.EndEffector = hand
				ik.Target = target
				ik.SmoothTime = 0.05
				ik.Weight = 0
				ik.Parent = humanoid
			else
				local joint = character:FindFirstChild("Right Shoulder", true)
				if joint and joint:IsA("Motor6D") then
					shoulder, rest = joint, joint.C0
				end
			end
		end
		pose(true)
	end

	local function update(raised)
		if wanted == raised then
			return
		end
		wanted = raised
		revision += 1
		local token = revision
		if raised then
			if player.Character then
				task.spawn(equip, player.Character, token)
			end
		elseif model then
			pose(false)
			task.delay(0.23, function()
				if revision == token then
					clear()
				end
			end)
		else
			clear()
		end
	end
	player.CharacterRemoving:Connect(function()
		revision += 1
		clear()
	end)
	player.CharacterAdded:Connect(function(character)
		if wanted then
			task.spawn(equip, character, revision)
		end
	end)
	return update
end

return HeldPhone
