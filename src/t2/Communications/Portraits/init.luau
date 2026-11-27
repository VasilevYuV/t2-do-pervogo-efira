local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

-- Set AtlasAssetId on this module when using a Creator Hub image in a published place.
local cells = {
	calm = Vector2.new(75, 0),
	surprised = Vector2.new(587, 0),
	thinking = Vector2.new(75, 512),
	happy = Vector2.new(587, 512),
}
local texture
local packedImage
local attempted = false
local loading = false
local loaded = Instance.new("BindableEvent")

local function loadAtlas()
	local assetId = script:GetAttribute("AtlasAssetId")
	if assetId and tostring(assetId) ~= "" then
		return Content.fromUri("rbxassetid://" .. tostring(assetId))
	end
	-- A single image shared by portraits, avatars and the contact list, including in a local place.
	local folder = script:WaitForChild("Packed")
	local chunks = {}
	for i = 1, 7 do
		local part = folder:WaitForChild(string.format("%02d", i), 10)
		assert(part, "Missing portrait data")
		table.insert(chunks, part.Value)
	end
	local compressed = EncodingService:Base64Decode(buffer.fromstring(table.concat(chunks)))
	local rgba = EncodingService:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	local size = Vector2.new(1024, 1024)
	assert(buffer.len(rgba) == size.X * size.Y * 4, "Incomplete portrait atlas")
	packedImage = assert(AssetService:CreateEditableImage({ Size = size }), "Image memory unavailable")
	packedImage:WritePixelsBuffer(Vector2.zero, size, rgba)
	return Content.fromObject(packedImage)
end

local Portraits = {}

local function getTexture()
	if loading then
		loaded.Event:Wait()
	elseif not attempted then
		attempted = true
		loading = true
		local ok, result = pcall(loadAtlas)
		if ok then
			texture = result
		else
			warn("T2 portraits: " .. tostring(result) .. ". Set Portraits.AtlasAssetId to the uploaded atlas.")
		end
		loading = false
		loaded:Fire()
	end
	return texture
end

function Portraits.show(label, mood, headshot)
	local image = getTexture()
	if image then
		label.ImageContent = image
	end
	local origin = cells[mood] or cells.calm
	label.ImageRectOffset = origin + (if headshot then Vector2.new(0, 67) else Vector2.zero)
	label.ImageRectSize = if headshot then Vector2.new(362, 362) else Vector2.new(362, 512)
end

return Portraits
