-- Run from the project root after saving the manual place in Studio.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("T2-Office-Manual.rbxl"))
local world = place:GetService("Workspace")
local campus = world.Campus
assert(campus.OfficeLevel and campus.FestivalLevel and campus.Route, "Missing campus level or route")
for _, item in world:GetChildren() do
	assert(
		item == campus or item:IsA("Camera") or item:IsA("Terrain"),
		"Move the outside object into Campus first: " .. item.Name
	)
end
-- Rojo supplies these scripts from source alongside the saved geometry.
for _, name in { "CampusTransit", "CampusLife", "OfficeAccess", "OfficeLift" } do
	local mapped = campus:FindFirstChild(name)
	if mapped and mapped:IsA("Script") then
		mapped:Destroy()
	end
end
-- Use the native classic clothes and accessory meshes fitted on an R6 rig in Studio.
-- Reconnecting the original attachments keeps each hand-placed worker's pose and seat.
local wardrobe = roblox.deserializeModel(fs.readFile("assets/t2/OfficeWardrobe.rbxm"))[1]
local assignments = {
	Secretary = "Blouse",
	PassDesk = "BlueShirt",
	AccessLead = "NavyJacket",
	ProjectLead = "NavyJacket",
	Planner = "Blouse",
	PlannerEast = "BlueShirt",
	TransportLead = "DressShirt",
	RFPlanner = "Waistcoat",
	SurveyLead = "NavyJacket",
	Designer = "BlueShirt",
	Estimator = "DressShirt",
	Surveyor = "BlueShirt",
	Coordinator = "Blouse",
	RadioOperator = "BlueShirt",
	Dispatcher = "Waistcoat",
	FieldLead = "NavyJacket",
	LabEngineer = "DressShirt",
	RadioAnalyst = "Blouse",
	Yura = "Yura",
}
local dressed = 0
local rigParts = {}
for _, worker in campus.OfficeLevel.Office:GetDescendants() do
	if not worker:IsA("Model") or not worker:FindFirstChildOfClass("Humanoid") then
		continue
	end
	local style = wardrobe[assignments[worker.Name] or "DressShirt"]
	for _, garment in worker:GetChildren() do
		if garment:IsA("Clothing") or (worker.Name == "Yura" and garment:IsA("Accessory")) then
			garment:Destroy()
		end
	end
	for _, source in style:GetChildren() do
		local garment = source:Clone()
		if garment:IsA("Accessory") then
			local handle = garment.Handle
			local attachment = handle:FindFirstChildOfClass("Attachment")
			local target = if attachment.Name == "NeckAttachment" then worker.Torso else worker.Head
			local mount = target[attachment.Name]
			local weld = handle.AccessoryWeld
			weld.Part0, weld.Part1 = handle, target
			weld.C0, weld.C1 = attachment.CFrame, mount.CFrame
			handle.Anchored, handle.Massless, handle.CanCollide = false, true, false
			handle.CanTouch, handle.CanQuery = false, false
			handle.CFrame = target.CFrame * weld.C1 * weld.C0:Inverse()
		end
		garment.Parent = worker
	end
	worker:SetAttribute("WardrobeStyle", style.Name)
	if worker.Name == "Yura" then
		worker.Head.face.Texture = "rbxassetid://31117192" -- The classic Roblox Skeptic face (catalog 31117267).
		local skin = roblox.Color3.fromRGB(205, 174, 146)
		for _, name in { "Head", "Left Arm", "Right Arm" } do
			worker[name].Color = skin
		end
		local tones = worker:FindFirstChildOfClass("BodyColors")
		if tones then
			tones.HeadColor3, tones.LeftArmColor3, tones.RightArmColor3 = skin, skin, skin
		end
	end
	for _, part in worker:GetDescendants() do
		if part:IsA("BasePart") then
			rigParts[part] = part.Name == "HumanoidRootPart"
		end
	end
	dressed += 1
end
-- The manual file has the anchored flag off even on slabs, route markers and the spawn.
-- The cab and barrier controllers animate anchored parts. On rigs only the root is fixed.
for _, part in campus:GetDescendants() do
	if part:IsA("BasePart") then
		part.Anchored = rigParts[part] ~= false
	elseif part:IsA("SurfaceGui") and part.Name == "Print" and part:FindFirstChildWhichIsA("TextLabel", true) then
		-- Printed signs in the manual place have proportional layouts. Give small glyphs more texels.
		local canvas = part.CanvasSize
		local factor = math.clamp(1600 / math.max(canvas.X, canvas.Y, 1), 1, 2.5)
		part.CanvasSize = roblox.Vector2.new(math.round(canvas.X * factor), math.round(canvas.Y * factor))
	end
end
fs.writeFile("assets/t2/CampusManual.rbxm", roblox.serializeModel({ campus }))
print("Saved the manual campus and dressed", dressed, "employees")
