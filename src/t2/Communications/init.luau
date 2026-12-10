-- One communications session per client. Game logic can send messages or open a conversation.
local changed = Instance.new("BindableEvent")
local finished = Instance.new("BindableEvent")
local replied = Instance.new("BindableEvent")

local Comms = {
	Changed = changed.Event,
	DialogueFinished = finished.Event,
	DialogueReplied = replied.Event,
}

local state = {
	screen = "world",
	inbox = {},
	unread = 0,
	toast = nil,
	message = nil,
	dialogue = nil,
	node = nil,
}
local byId = {}
local pending = {}
local bookmarks = {}

function Comms.getState()
	return state
end

local function refresh()
	state.toast = if state.screen == "world" then pending[1] else nil
	changed:Fire()
end

local function markRead(entry)
	if entry.read then
		return
	end
	entry.read = true
	state.unread -= 1
	local index = table.find(pending, entry)
	if index then
		table.remove(pending, index)
	end
end

function Comms.notify(message, quiet)
	assert(type(message.id) == "string" and message.id ~= "", "A notification needs a stable id")
	assert(type(message.title) == "string" and type(message.body) == "string", "Missing notification text")
	if byId[message.id] then
		return
	end
	local entry = table.clone(message)
	entry.preview = message.preview or message.body:match("[^\n]+") or message.body
	entry.read = false
	byId[entry.id] = entry
	table.insert(state.inbox, 1, entry)
	if not quiet then
		if entry.dialogue then
			table.insert(pending, 1, entry)
		else
			table.insert(pending, entry)
		end
	end
	state.unread += 1
	refresh()
end

function Comms.dismissToast(entry)
	if entry and state.toast == entry then
		table.remove(pending, 1)
		refresh()
	end
end

function Comms.retireToast(id)
	local entry = byId[id]
	local index = entry and table.find(pending, entry)
	if index then
		table.remove(pending, index)
		refresh()
	end
end

function Comms.showPhone()
	state.screen = "phone"
	state.message = nil
	refresh()
end

function Comms.setContact(contact)
	state.contact = contact
	refresh()
end

function Comms.showActivity(page)
	state.screen = "activity"
	state.activity = page
	state.message = nil
	refresh()
end

function Comms.stow()
	state.screen = "world"
	state.activity = nil
	state.message = nil
	refresh()
end

function Comms.dismissActivity()
	if state.screen == "activity" then
		local page = state.activity
		Comms.stow()
		if page and page.onDismiss then
			page.onDismiss()
		end
	end
end

function Comms.togglePhone()
	if state.screen == "world" then
		Comms.showPhone()
	else
		Comms.stow()
	end
end

function Comms.startDialogue(dialogue)
	local nodeId = bookmarks[dialogue.id] or dialogue.first
	assert(dialogue.nodes[nodeId], "Unknown dialogue node: " .. tostring(nodeId))
	state.dialogue = dialogue
	state.node = nodeId
	state.message = nil
	state.screen = "dialogue"
	for _, entry in state.inbox do
		if entry.dialogue and entry.dialogue.id == dialogue.id then
			markRead(entry)
		end
	end
	refresh()
end

function Comms.openMessage(id)
	local entry = byId[id]
	if not entry then
		return
	end
	markRead(entry)
	if entry.dialogue then
		Comms.startDialogue(entry.dialogue)
	else
		state.screen = "message"
		state.message = entry
		refresh()
	end
end

-- Free text appears only in the player's own conversation and report.
function Comms.replyText(text)
	local line = text:gsub("%s+", " "):match("^%s*(.-)%s*$")
	local limit = utf8.offset(line, 161)
	return if limit then line:sub(1, limit - 1) else line
end

function Comms.advance(choiceIndex, text)
	if state.screen ~= "dialogue" then
		return
	end
	local dialogue = state.dialogue
	local node = dialogue.nodes[state.node]
	local nextId = node.next
	local reply, own
	if node.input and choiceIndex == nil then
		own = Comms.replyText(text or "")
		if own == "" then
			return
		end
		reply = node.input
	elseif node.choices then
		local choice = node.choices[choiceIndex]
		if not choice then
			return
		end
		nextId, reply = choice.next, choice.reply
	elseif choiceIndex ~= nil then
		return
	end
	if reply then
		replied:Fire(dialogue.id, reply, own)
	end
	if nextId then
		assert(dialogue.nodes[nextId], "Unknown dialogue node: " .. nextId)
		bookmarks[dialogue.id] = nextId
		state.node = nextId
		refresh()
	else
		local lastNode = state.node
		bookmarks[dialogue.id] = dialogue.replayFrom
		state.dialogue = nil
		state.node = nil
		if dialogue.onFinish then
			dialogue.onFinish(lastNode)
		end
		if state.screen == "dialogue" and state.dialogue == nil then
			Comms.stow()
		end
		finished:Fire(dialogue.id)
	end
end

return Comms
