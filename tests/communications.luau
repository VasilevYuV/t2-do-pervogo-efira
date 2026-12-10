-- Run in Studio's Edit or Client context. The clone gives every run a fresh inbox.
assert(game:GetService("RunService"):IsStudio(), "Studio only")
local modules = game:GetService("ReplicatedStorage"):WaitForChild("Communications")
local fixture = modules:Clone()
local phone = require(fixture)
local dilya = require(fixture.Dilya)
local call = dilya.firstCall
local state = phone.getState()

assert(state.screen == "world" and state.unread == 0, "session starts with an empty inbox")
phone.notify(dilya.incoming)
phone.notify(dilya.reminder)
phone.notify(dilya.incoming)
assert(
	state.unread == 2 and #state.inbox == 2 and state.inbox[1].id == dilya.reminder.id,
	"duplicate IDs do not create new entries"
)
local banner = state.toast
assert(banner.id == dilya.incoming.id, "first banner follows arrival order")
assert(banner.preview == dilya.incoming.preview, "inbox and notification share the authored call preview")
phone.dismissToast(banner)
assert(state.toast.id == dilya.reminder.id and state.unread == 2, "dismissing a banner preserves unread messages")
phone.dismissToast(banner) -- A timer for an old banner must leave the next one on screen.
assert(state.toast.id == dilya.reminder.id, "a stale timer cannot dismiss the next banner")
phone.notify({
	id = "finished-step",
	title = "Задание",
	body = "Первая строка\nВторая строка",
})
phone.retireToast("finished-step")
assert(
	state.inbox[1].preview == "Первая строка" and not state.inbox[1].read,
	"a retired banner stays in the inbox"
)
phone.openMessage("finished-step")
phone.stow()
phone.togglePhone()
assert(state.screen == "phone" and state.toast == nil, "the open phone suppresses world banners")
phone.openMessage(dilya.reminder.id)
phone.openMessage(dilya.reminder.id)
assert(
	state.screen == "message" and state.message.id == dilya.reminder.id and state.unread == 1,
	"opening a message twice marks it read once"
)

local completed = {}
local connection = phone.DialogueFinished:Connect(function(id)
	table.insert(completed, id)
end)
phone.startDialogue(table.clone(call)) -- Same conversation, even if a scene reloads its definition.
assert(state.node == "hello" and state.unread == 0, "dialing a reloaded definition marks the incoming call read")
phone.advance()
assert(state.node == "pass", "the mentor explains where the prepared pass is waiting")
phone.advance()
assert(state.node == "incident" and call.nodes[state.node].portrait == "surprised", "the new ticket surprises Dilya")
phone.stow()
phone.showPhone()
phone.startDialogue(call)
assert(state.node == "incident", "resuming restores the news about the ticket")
phone.notify({ id = "another", title = "Напоминание", body = "Встреча в холле" })
assert(state.toast == nil and state.screen == "dialogue", "an arriving message cannot interrupt a conversation")
phone.advance()
assert(state.node == "desk", "Dilya sends the player to their desk to open the ticket")
phone.advance()
assert(state.node == "desk", "the player must choose at a branch")
phone.advance(1)
assert(state.node == "directions", "asking for directions explains the route to dispatch")
phone.advance()
assert(state.node == "bye", "directions lead back to the invitation to call for help")
phone.advance()
assert(
	state.screen == "world" and state.dialogue == nil and state.toast.id == "another",
	"finishing releases queued notifications"
)
phone.openMessage(dilya.incoming.id)
assert(state.node == "hello" and state.unread == 1, "reopening a completed call starts at the greeting")
phone.advance()
phone.advance()
phone.advance()
phone.advance(2)
assert(state.node == "bye", "a player who knows the way still hears how to reach Dilya")
phone.advance()
task.wait()
assert(
	#completed == 2 and completed[1] == call.id and completed[2] == call.id,
	"completion fires once on each finished playthrough"
)
connection:Disconnect()

local function hearFinalReply(choice, expectedReply, plan, expectedPlan)
	local freshModules = modules:Clone()
	local session = require(freshModules)
	local finalCall = require(freshModules.Dilya).finalCall
	local reply
	local listener = session.DialogueReplied:Connect(function(id, key)
		assert(id == finalCall.id, "the reply belongs to the final call")
		reply = key
	end)
	session.startDialogue(finalCall)
	session.advance()
	session.advance(choice)
	local reaction = finalCall.nodes[session.getState().node].text
	session.advance(plan)
	task.wait()
	assert(reply == expectedReply and session.getState().node == expectedPlan, "reflection opens the chosen plan")
	listener:Disconnect()
	freshModules:Destroy()
	return reaction
end

local fieldReply = hearFinalReply(1, "field", 1, "stay")
local planningReply = hearFinalReply(2, "planning", 2, "rest")
assert(fieldReply ~= planningReply, "Dilya responds to what the player enjoyed")

local replies = {}
local replyConnection = phone.DialogueReplied:Connect(function(id, key, text)
	assert(id == dilya.finalCall.id, "only the final call collects a reflection")
	table.insert(replies, { key, text })
end)
local exits = 0
dilya.finalCall.onFinish = function(node)
	phone.showActivity({
		title = "Карточка первой смены",
		onDismiss = if node == "rest"
			then function()
				exits += 1
			end
			else nil,
	})
end
phone.startDialogue(dilya.finalCall)
phone.advance()
assert(state.node == "reflection", "Dilya asks which part of the shift the player enjoyed")
phone.advance(3)
phone.advance(nil, "  ")
assert(state.node == "own", "an empty reply keeps the text field open")
phone.stow()
phone.startDialogue(dilya.finalCall)
assert(state.node == "own", "reopening the call resumes the player's reply")
phone.advance(1)
assert(state.node == "reflection" and #replies == 0, "returning to choices does not submit a reflection")
phone.advance(3)
phone.advance(nil, "  Снимать   концерт  ")
task.wait()
assert(
	state.node == "plans"
		and #replies == 1
		and replies[1][1] == "custom"
		and replies[1][2] == "Снимать концерт",
	"a personal reply is normalized, recorded once and followed by the plan"
)
phone.advance(2)
phone.advance(2)
assert(state.node == "stay", "leaving remains optional")
phone.advance()
assert(
	state.screen == "activity" and state.activity.title == "Карточка первой смены",
	"staying also shows the shift card"
)
phone.dismissActivity()
assert(state.screen == "world" and exits == 0, "closing the shift card keeps the player at the festival")
phone.startDialogue(dilya.finalCall)
assert(state.node == "plans" and #replies == 1, "reopening the final call keeps the recorded reply")
phone.advance(2)
phone.advance(1)
assert(state.screen == "activity" and exits == 0, "show the report before leaving")
phone.dismissActivity()
phone.dismissActivity()
assert(state.screen == "world" and exits == 1, "a single exit when the report closes")
assert(utf8.len(phone.replyText(string.rep("я", 161))) == 160, "limit Russian replies by character")
replyConnection:Disconnect()
fixture:Destroy()
return "Passed notification order, both calls, interruption, replay and personal replies."
