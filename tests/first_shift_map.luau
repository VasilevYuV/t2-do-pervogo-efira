-- Compare the built place to the hand-edited master, including duplicate part names.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local function campus(file)
	return roblox.deserializePlace(fs.readFile(file)):GetService("Workspace").Campus
end
local manual = campus("T2-Office-Manual.rbxl")
local built = campus(process.args[1] or "build/T2-PervayaSmena.rbxl")
local function layout(root, validate)
	local parts, count, staff = {}, 0, 0
	local function visit(node, path)
		if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then
			if validate then
				assert(
					node:GetAttribute("WardrobeStyle") and node.Shirt.ShirtTemplate and node.Pants.PantsTemplate,
					node.Name
				)
				assert(node.HumanoidRootPart.Anchored and not node.Torso.Anchored, node.Name)
				if node.Name == "Yura" then
					assert(node.Head.face.Texture == "rbxassetid://31117192", "Yura's expression")
					for _, key in { "Messy Black Hair", "White Headphones", "Silver Chain" } do
						local handle = node[key].Handle
						local weld = handle.AccessoryWeld
						assert(weld.Part0 == handle and weld.Part1 and weld.Part1:IsDescendantOf(node), key)
						assert(not handle.Anchored and handle.Massless, key)
					end
				end
			end
			staff += 1
			return
		end
		if node:IsA("BasePart") then
			if validate then
				assert(node.Anchored, path)
			end
			local key = table.concat({ path, node.ClassName, tostring(node.Size), tostring(node.CanCollide) }, "/")
			parts[key] = parts[key] or {}
			table.insert(parts[key], node.CFrame)
			count += 1
		end
		for _, child in node:GetChildren() do
			visit(child, path .. "/" .. child.Name)
		end
	end
	visit(root, "Campus")
	return parts, count, staff
end
local expected, a, s = layout(manual, false)
local actual, b, t = layout(built, true)
assert(a == b and s == t and s > 0)
for key, frames in expected do
	local matches = actual[key]
	assert(matches and #matches == #frames, key)
	for _, cf in frames do
		local found
		for i, candidate in matches do
			if
				(cf.Position - candidate.Position).Magnitude < 0.0001
				and (cf.RightVector - candidate.RightVector).Magnitude < 0.0001
				and (cf.UpVector - candidate.UpVector).Magnitude < 0.0001
			then
				found = i
				break
			end
		end
		assert(found, key .. " " .. tostring(cf))
		table.remove(matches, found)
	end
end
assert(built.OfficeLevel.OfficeStreet.Spawn.Enabled)
print("Matched", b, "static map parts and", t, "equipped Roblox employees to the saved manual place.")
