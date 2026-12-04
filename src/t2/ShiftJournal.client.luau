local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")

local player = Players.LocalPlayer
local package = Storage:WaitForChild("FirstShift")
local story = require(package)
local Comms = require(Storage:WaitForChild("Communications"))
local Dilya = require(Storage.Communications.Dilya)
local Ink = require(Storage.Communications.Ink)
local Guide = require(package.Guide)
local View = require(package.JournalView)
local remote = Storage:WaitForChild("ShiftEvent")
local gui = Instance.new("ScreenGui")
gui.Name = "ShiftJournal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local state, panel, view, onContinue
local stations, markers, waypoints = {}, {}, {}
local function step()
	return state and story.steps[state.index]
end
local guide = Guide.mount(function(key)
	return stations[key] and stations[key].part
end)

local function close()
	Comms.stow()
end
local function page(data, proceed)
	onContinue = proceed or close
	Comms.showActivity()
	view.page(data)
end
local function info(title, body, speaker, action, callback)
	page({ title = title, body = body, speaker = speaker or "Диля", action = action or "Понятно" }, callback)
end

local function readingRows(phase)
	local rows = {}
	for _, key in { "gateMeter", "stageMeter" } do
		if state.samples[phase][key] then
			table.insert(rows, { name = story.stations[key].name, value = story.readings[phase][key] })
		end
	end
	return rows
end

local function report()
	local stage = story.readings.after.stageMeter
	return "Участок: сектор у сцены. Причина: очередь на отправку при хорошем сигнале. Решение: старший согласовал резерв у сцены.\n\nКонтроль с тем же клипом: у сцены 2 → "
		.. stage.speed
		.. " Мбит/с, у входа 16 → 16 Мбит/с.\n\n"
		.. (story.careers[state.career] or "")
		.. "\n\nНаправление в колледже: 11.02.15 «Инфокоммуникационные сети и системы связи»."
end

local function openPanel(id, station, token, feedback)
	panel = { id = id, station = station, token = token }
	local current = step()
	local card
	if current.survey then
		card = {
			speaker = "Тестовый телефон",
			title = story.stations[station].name,
			body = if id == "before"
				then "На телефоне тот же тестовый клип. Отправь его с этой точки и дождись ответа системы мониторинга."
				else "Резерв подключён. Повтори отправку тем же телефоном с этой же отметки.",
			action = "Отправить клип",
		}
	else
		card = table.clone(story.cards[id])
		card.help = card.clue ~= nil
		if id == "hypothesis" or id == "evidence" then
			card.readings = readingRows("before")
		elseif id == "close" then
			card.readings = readingRows("after")
		end
	end
	card.feedback = feedback
	page(card, function()
		if not panel then
			return
		end
		view.waiting("Проверяем…")
		remote:FireServer("submit", id, panel.token, view.selections())
	end)
end

local function resume()
	local current = step()
	if not current then
		return
	end
	if current.id == "call" then
		Comms.startDialogue(Dilya.firstCall)
	elseif current.id == "intro" or current.id == "career" then
		remote:FireServer("open", current.id)
	elseif current.id == "done" then
		info("Карточка первой смены", report(), "Заявка закрыта")
	else
		local hint = current.hint
		if current.survey then
			if state.samples[current.id].gateMeter then
				hint =
					"У входа уже проверено. Подойди к метке Б перед сценой и отправь тот же клип."
			elseif state.samples[current.id].stageMeter then
				hint =
					"У сцены уже проверено. Осталась метка А возле входной арки."
			end
		end
		Comms.startDialogue({
			id = "shift.way." .. current.id,
			speaker = "Диля",
			role = "Наставница",
			first = "hint",
			portraits = Dilya.firstCall.portraits,
			nodes = { hint = { portrait = "thinking", text = hint } },
		})
	end
end

view = View.mount(gui, {
	fold = function()
		view.fold()
	end,
	resume = resume,
	close = close,
	confirm = function()
		if onContinue then
			onContinue()
		end
	end,
	help = function()
		remote:FireServer("help", step().id)
	end,
})

local function marker(part, name)
	local flag = Instance.new("BillboardGui")
	flag.Name = "ObjectiveMarker"
	flag.Adornee = part
	flag.AlwaysOnTop = true
	flag.LightInfluence = 0
	flag.MaxDistance = 130
	flag.StudsOffsetWorldSpace = Vector3.new(0, 4.65, 0)
	flag.Size = UDim2.fromOffset(137, 25)
	flag.Parent = gui
	local label = Ink.label(flag, "Place", name, Ink.bold, 13, Ink.paper)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.1
	label.BackgroundColor3 = Ink.dark
	label.TextXAlignment = Enum.TextXAlignment.Center
	Ink.round(label, 6)
	Ink.stroke(label, Ink.rose, 1.5)
	return flag
end

local function refreshWorld()
	if not state then
		return
	end
	local current = step()
	local world = Comms.getState().screen == "world"
	view.setWorld(world)
	local targets = {}
	for key, station in stations do
		local needed = current.stations and table.find(current.stations, key)
		if current.survey and state.samples[current.id][key] then
			needed = false
		end
		station.prompt.Enabled = world and needed ~= false and needed ~= nil
		if world and needed then
			targets[station.part] = story.stations[key].name
		end
	end
	for part, id in waypoints do
		if world and id == current.id then
			targets[part] = ({
				pass = "Ресепшен",
				gate = "Турникеты",
				floor = "Лифтовой холл",
				ride = "Автобус команды",
			})[id]
		end
	end
	for part, tag in markers do
		if not targets[part] then
			tag:Destroy()
			markers[part] = nil
		end
	end
	for part, name in targets do
		if not markers[part] then
			markers[part] = marker(part, name)
		end
	end
	guide.setField(player:GetAttribute("ShiftAtFestival") == true)
end

local function trackStation(part)
	local key = part:GetAttribute("ShiftStation")
	if not key or not story.stations[key] or stations[key] and stations[key].part == part then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShiftInteract"
	prompt.ActionText = story.stations[key].action
	prompt.ObjectText = story.stations[key].name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.ClickablePrompt = true
	prompt.Parent = part
	prompt.Triggered:Connect(function()
		if state then
			remote:FireServer("open", step().id, key)
		end
	end)
	stations[key] = { part = part, prompt = prompt }
	refreshWorld()
end
Tags:GetInstanceAddedSignal("ShiftStation"):Connect(trackStation)
Tags:GetInstanceRemovedSignal("ShiftStation"):Connect(function(part)
	local key = part:GetAttribute("ShiftStation")
	if key and stations[key] and stations[key].part == part then
		stations[key].prompt:Destroy()
		stations[key] = nil
		refreshWorld()
	end
end)
for _, part in Tags:GetTagged("ShiftStation") do
	trackStation(part)
end
local function waypoint(part)
	waypoints[part] = part:GetAttribute("ShiftWaypoint")
	refreshWorld()
end
Tags:GetInstanceAddedSignal("ShiftWaypoint"):Connect(waypoint)
Tags:GetInstanceRemovedSignal("ShiftWaypoint"):Connect(function(part)
	waypoints[part] = nil
	refreshWorld()
end)
for _, part in Tags:GetTagged("ShiftWaypoint") do
	waypoint(part)
end

local function broadcast(screen)
	if not state or state.index < story.index.career then
		return
	end
	local printGui = screen:FindFirstChild("Print")
	if not printGui then
		return
	end
	printGui.Status.Text = "В ЭФИРЕ"
	printGui.TitleTop.Text = "Школьный"
	printGui.TitleBottom.Text = "Медиафест"
end
Tags:GetInstanceAddedSignal("ShiftBroadcast"):Connect(broadcast)
player:GetAttributeChangedSignal("ShiftAtFestival"):Connect(refreshWorld)
Comms.Changed:Connect(function()
	if Comms.getState().screen ~= "activity" then
		view.page(nil)
	end
	refreshWorld()
end)
Comms.DialogueFinished:Connect(function(id)
	if state and id == Dilya.firstCall.id and step().id == "call" then
		remote:FireServer("callFinished", "call")
	end
end)

local messages = {
	kit = {
		"Заявка принята",
		"В 12:10 выросла нагрузка у сцены. В лаборатории на пятом этаже забери тестовый телефон.",
	},
	ride = {
		"Комплект на выезд",
		"Тестовый телефон и клип у тебя. Автобус до Медиафеста ждёт у главного входа.",
	},
	before = {
		"Координатор эфира",
		"У арки мой ролик ушёл сразу, а у сцены до сих пор висит. Я буду у камеры, когда понадоблюсь!",
	},
	after = {
		"Резерв подключён",
		"Старший инженер: «Обоснование принято. Команда подключила резерв у сцены. Жду две контрольные отправки».",
	},
}
local function applyState(nextState)
	local old = state
	state = nextState
	local current = step()
	local changed = not old or old.revision ~= state.revision
	if changed and panel then
		panel = nil
		if Comms.getState().screen == "activity" then
			close()
		end
	end
	if old and story.steps[old.index].chapter ~= current.chapter and Comms.getState().screen == "world" then
		local complete = table.clone(state)
		complete.index = old.index
		complete.completedChapter = true
		view.setState(complete)
		task.delay(0.9, function()
			if state == nextState then
				view.setState(state)
			end
		end)
	else
		view.setState(state)
	end
	if not old or old.index ~= state.index then
		local contact = if state.index <= story.index.call
			then Dilya.firstCall
			else {
				id = "shift.dilya." .. current.id,
				speaker = "Диля",
				role = "Наставница",
				first = "hint",
				portraits = Dilya.firstCall.portraits,
				nodes = {
					hint = { portrait = if current.id == "done" then "happy" else "thinking", text = current.hint },
				},
			}
		Comms.setContact(contact)
		if current.id == "intro" or current.id == "career" then
			remote:FireServer("open", current.id)
		elseif current.id == "call" then
			Comms.notify(Dilya.incoming)
		elseif current.id == "done" then
			Comms.notify(
				{ id = "shift.report", title = "Карточка первой смены", body = report() },
				true
			)
			info("Смена завершена", report(), "Диля", "Вернуться на фестиваль")
		end
		local msg = messages[current.id]
		if msg then
			Comms.notify({ id = "shift." .. current.id, title = msg[1], body = msg[2] })
		end
		for _, screen in Tags:GetTagged("ShiftBroadcast") do
			broadcast(screen)
		end
	end
	refreshWorld()
end

remote.OnClientEvent:Connect(function(event, a, b, c)
	if event == "state" then
		applyState(a)
	elseif event == "panel" and step() and step().id == a then
		openPanel(a, b, c)
	elseif event == "retry" and panel and panel.id == a then
		openPanel(a, panel.station, b, c)
	elseif event == "upload" and panel and panel.token == a then
		view.waiting("Идёт отправка…")
	elseif event == "stationClosed" and panel and panel.station then
		panel = nil
		close()
	elseif event == "reading" then
		local caption = if a == "before" then "Первый замер" else "Контрольный замер"
		local id = "shift." .. a .. "." .. b
		Comms.notify({ id = id, title = caption .. ". " .. story.stations[b].name, body = story.reading(a, b) }, true)
		page({
			speaker = caption,
			title = "Клип отправлен",
			body = "Результат сохранён в телефоне.",
			readings = { { name = story.stations[b].name, value = story.readings[a][b] } },
			action = "Продолжить",
		})
	elseif event == "notice" then
		info(a, b, "Команда связи")
	elseif event == "help" then
		local requested = step().id
		local function hint(walked)
			if not step() or requested ~= step().id then
				return
			end
			local function back()
				if panel and panel.id == requested then
					openPanel(panel.id, panel.station, panel.token)
				else
					close()
				end
			end
			info(
				if walked then "Посмотрим вместе" else "Юра на связи",
				b,
				"Дежурный инженер",
				"Вернуться к заданию",
				back
			)
		end
		if a then
			close()
			guide.approach(c, hint)
		else
			hint(false)
		end
	end
end)

remote:FireServer("sync")
