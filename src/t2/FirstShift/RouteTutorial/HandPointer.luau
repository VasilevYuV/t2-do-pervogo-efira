-- Alpha mask from the player's pointing-hand reference. The fingertip is at (14, 0).
local rows = {
	"00000000000014310000000000000000000",
	"000000000003effd2000000000000000000",
	"00000000000bffffb000000000000000000",
	"00000000000effffe000000000000000000",
	"00000000001ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00000000000ffffff000000000000000000",
	"00012000000ffffff000000000000000000",
	"01bffd40000ffffff013100000000000000",
	"05ffffe4000ffffff5effa1000000000000",
	"05fffffe100fffffffffffa079600000000",
	"01efffff800ffffffffffffbfffc0000000",
	"00afffffe10fffffffffffffffff6151000",
	"004ffffff50fffffffffffffffffcefe500",
	"000dfffff80ffffffffffffffffffffff20",
	"0008fffffb0ffffffffffffffffffffff60",
	"0004fffffc0ffffffffffffffffffffff80",
	"0000effffc0ffffffffffffffffffffff90",
	"0000bffffc0ffffffffffffffffffffff90",
	"00008ffffc0ffffffffffffffffffffff90",
	"00005ffffe4ffffffffffffffffffffff90",
	"00003ffffffffffffffffffffffffffff80",
	"00000ffffffffffffffffffffffffffff80",
	"00000cfffffffffffffffffffffffffff60",
	"000009fffffffffffffffffffffffffff30",
	"000005ffffffffffffffffffffffffffe00",
	"000000efffffffffffffffffffffffff800",
	"0000007fffffffffffffffffffffffff200",
	"0000001dfffffffffffffffffffffff8000",
	"00000004ffffffffffffffffffffffc0000",
	"000000006ffffffffffffffffffffd20000",
	"0000000007ffffffffffffffffffd200000",
	"00000000004efffffffffffffffb1000000",
	"000000000002affffffffffffd500000000",
	"000000000000028cffffffea50000000000",
	"00000000000000001345420000000000000",
}
local yellow = Color3.fromRGB(255, 220, 93)

return function(board)
	local pointer = Instance.new("Frame")
	pointer.Name = "TutorialHand"
	pointer.BackgroundTransparency = 1
	pointer.Size = UDim2.fromOffset(35, 44)
	pointer.AnchorPoint = Vector2.new(14 / 35, 0)
	pointer.ZIndex = 5
	for y, row in rows do
		local x = 1
		while x <= #row do
			local digit = row:sub(x, x)
			local last = x
			while last < #row and row:sub(last + 1, last + 1) == digit do
				last += 1
			end
			if digit ~= "0" then
				local strip = Instance.new("Frame")
				strip.BorderSizePixel = 0
				strip.BackgroundColor3 = yellow
				strip.BackgroundTransparency = 1 - tonumber(digit, 16) / 15
				strip.Position = UDim2.fromOffset(x - 1, y - 1)
				strip.Size = UDim2.fromOffset(last - x + 1, 1)
				strip.ZIndex = pointer.ZIndex
				strip.Parent = pointer
			end
			x = last + 1
		end
	end
	pointer.Parent = board
	return pointer
end
