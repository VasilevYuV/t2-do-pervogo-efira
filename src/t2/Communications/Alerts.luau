local SoundService = game:GetService("SoundService")
local Alerts = {}

-- This short UI tone ships with the Roblox client. Both cues work in a local place.
local function tone(name, speed, volume)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxasset://sounds/volume_slider.ogg"
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local message = tone("ShiftMessage", 1.65, 0.42)
local low = tone("ShiftRingLow", 1.05, 0.36)
local high = tone("ShiftRingHigh", 1.4, 0.38)
local ringing

function Alerts.message()
	message:Play()
end

function Alerts.stopRing()
	if ringing then
		task.cancel(ringing)
		ringing = nil
	end
	low:Stop()
	high:Stop()
end

function Alerts.ring()
	Alerts.stopRing()
	ringing = task.defer(function()
		while true do
			low:Play()
			task.wait(0.23)
			high:Play()
			task.wait(0.25)
			high:Play()
			task.wait(1.45)
		end
	end)
end

return Alerts
