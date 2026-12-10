-- lune run tests/first_shift.luau
local story = require("../src/t2/FirstShift")
local Progress = require("../src/t2/ShiftServer/Progress")

local function play(order, interest, useHelp, forced)
	local draws = 0
	local now = 100
	local run = Progress.new(story, function(low, high)
		draws += 1
		if low then
			assert(low == 63 and high == 65, "ordinary readings range from 63 to 65")
			return 64
		end
		return 0.35
	end, function()
		return now
	end)
	run.forceStage67 = forced
	local function answer(id, ...)
		assert(run:step().id == id, id)
		assert(run:answer({ ... }), id)
	end
	assert(not run:world("ride") and not run:measure("gateMeter"), "steps cannot be skipped")
	answer("intro")
	for _, id in { "call", "pass", "gate", "floor" } do
		assert(run:world(id), id)
	end
	assert(run:atStation("yura") and not run:atStation("desk"), "meet Yura before unlocking the desk")
	answer("meetYura")
	assert(run:atStation("desk") and not run:atStation("kit"), "the dispatch desk offers this ticket")
	run:wrongNode("stageMeter")
	assert(run:snapshot().stats.errors == 0, "route mistakes only count during a measurement")
	if useHelp then
		assert(not run:answer({ "invalid" }) and run.mistakes == 0, "unknown answers do not count as mistakes")
		assert(not run:answer({ "entry" }) and not run:help() and run.mistakes == 1, "one mistake leaves help locked")
		assert(run:snapshot().mistakes == 1, "reopening the first question keeps the first attempt")
		assert(not run:answer({ "office" }) and run:help(), "two mistakes unlock help")
		assert(run:snapshot().mistakes == story.helpAfterMistakes, "the client can show the same help threshold")
		local walks, _, marked = run:help()
		assert(walks and marked.stage and not marked.entry, "Yura recommends the stage")
	end
	answer("ticket", "stage")
	assert(run:snapshot().mistakes == 0 and not run:help(), "advancing resets mistakes")
	answer("kit")
	assert(not run:world("ride") and run:atStation("yura"), "invite Yura before leaving")
	answer("invite")
	assert(run:world("ride"), "invited party can depart")
	if useHelp then
		run:wrongNode(order[1])
		run:wrongNode(order[1])
	end
	assert(run:step().id == "before" and run:measure(order[1]), "record first baseline")
	run:wrongNode(order[1])
	assert(not run:measure(order[1]) and not run:answer({}), "cannot repeat a baseline")
	assert(run:measure(order[2]), "record second baseline")
	answer("hypothesis", "capacity")
	assert(not run:answer({ "equal", "equal" }) and run.mistakes == 0, "reject duplicate answers")
	if useHelp then
		assert(not run:answer({ "file", "busy" }) and run.mistakes == 1, "count incorrect evidence")
		assert(not run:answer({ "lost", "equal" }) and run:help(), "offer evidence help after two errors")
		assert(not run:answer({ "lost", "file" }), "two incorrect options in one submitted answer")
		local _, _, marked = run:help()
		assert(marked.equal and marked.busy and not marked.file, "highlight the two relevant clues")
	end
	answer("evidence", "busy", "equal")
	if useHelp then
		assert(not run:answer({ "entry" }) and run:step().id == "model", "wrong reserve keeps the model open")
	end
	answer("model", "stage")
	assert(not run:measure(order[1]), "reserve requires approval")
	answer("approve")
	assert(run:measure(order[2]) and not run:measure(order[2]), "control sample recorded once")
	assert(not run:world("close") and run:step().id == "after", "both controls required")
	assert(run:measure(order[1]), "record remaining control")
	now = 244.9
	answer("close", "control")
	now = 402
	assert(run:step().id == "career" and not run:answer({ interest }), "the last reflection is a conversation")
	assert(not run:reflect("unknown") and run.mistakes == 0, "reflection is not graded")
	assert(run:reflect(interest) and not run:reflect(interest), "record the first reply once")
	local data = run:snapshot()
	assert(data.stats.seconds == 144, "time stops when the ticket closes, before the final call")
	assert(data.stats.errors == (if useHelp then 9 else 0), "count wrong answers and all wrong nodes across the shift")
	assert(data.stageLoad == (if forced then 67 else 64), "save sampled result in snapshot")
	assert(draws == (if forced then 0 else 2), "no extra draws on retries or guaranteed result")
	assert(
		story.reading("after", "stageMeter", data.stageLoad):find(tostring(data.stageLoad) .. "%%"),
		"phone uses saved percentage"
	)
	assert(run:step().id == "done" and data.career == interest and not run:answer({}), "complete chosen career once")
	for _, phase in { "before", "after" } do
		assert(data.samples[phase].gateMeter and data.samples[phase].stageMeter, "both stations saved")
	end
	return run
end

for _, point in { 0, 0.349999 } do
	assert(story.rollStageLoad(false, function()
		return point
	end) == 67, "sub-threshold roll selects 67")
end
for ordinary = 63, 65 do
	assert(story.rollStageLoad(false, function(low, high)
		if low then
			assert(low == 63 and high == 65, "ordinary readings range from 63 to 65")
			return ordinary
		end
		return 0.35
	end) == ordinary, "threshold selects ordinary result")
end
local first = play({ "stageMeter", "gateMeter" }, "field", true, true)
local second = play({ "gateMeter", "stageMeter" }, "planning", false)
play({ "gateMeter", "stageMeter" }, "custom", false)
assert(first.career ~= second.career and Progress.new(story):step().id == "intro", "shifts are independent")
assert(
	story.readingValue("before", "stageMeter", 64).load == 94
		and story.readingValue("after", "gateMeter", 67).load == 35,
	"only the final stage load varies"
)
print("Both survey orders, retries, assistance, reserve approval and all three final replies passed.")
