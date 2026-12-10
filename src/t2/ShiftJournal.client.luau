local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local Prompts = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local package = Storage:WaitForChild("FirstShift")
local story = require(package)
local Comms = require(Storage:WaitForChild("Communications"))
local Dilya = require(Storage.Communications.Dilya)
local Ink = require(Storage.Communications.Ink)
local Portraits = require(Storage.Communications.Portraits)
local Guide = require(package.Guide)
local Trail = require(package.ObjectiveTrail)
local View = require(package.JournalView)
local Tutorial = require(package.RouteTutorial)
local HelpTutorial = require(package.HelpTutorial)
local remote = Storage:WaitForChild("ShiftEvent")
local gui = Instance.new("ScreenGui")
gui.Name = "ShiftJournal"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local shuttle = gui.Parent:WaitForChild("ShuttleJourney")

local state, panel, view, onContinue, onSecondary, delivery
local tutorialSeen, briefingSeen = false, false
local metInOffice = false
local greetedYura, greetingPending, helping = false, false, false
local activeTalk, answeredTransition
local catchUpPending = false
local playedStageResult = false
local suggested, reflectionKey, ownReflection
local routeMap, setTrailEnabled
local stations, markers, waypoints = {}, {}, {}
local function step()
	return state and story.steps[state.index]
end
local guide = Guide.mount(function(key)
	return stations[key] and stations[key].part
end, function()
	return routeMap
end, function()
	catchUpPending = true
end)

local function close()
	Comms.stow()
end
local function page(data, proceed, secondary)
	onContinue, onSecondary = proceed or Comms.dismissActivity, secondary
	Comms.showActivity(data)
	view.page(data)
end
local function info(title, body, speaker, action, callback)
	page({ title = title, body = body, speaker = speaker or "Диля", action = action or "Понятно" }, callback)
end

local function readingRows(phase)
	local rows = {}
	for _, key in { "gateMeter", "stageMeter" } do
		if state.samples[phase][key] then
			table.insert(
				rows,
				{ name = story.stations[key].name, value = story.readingValue(phase, key, state.stageLoad) }
			)
		end
	end
	return rows
end

local deliveryText = {
	delivered = "Юра получил твоё видео.",
	skipped = "Телефон сам отправил видео в штаб.",
	timeout = "Время вышло. Телефон сам отправил видео в штаб.",
}

local function showReading(phase, station, outcome, stageLoad)
	local reading = story.readingValue(phase, station, stageLoad)
	local card = {
		speaker = if phase == "before" then "Первый замер" else "Контрольный замер",
		title = "Клип отправлен",
		body = (if outcome then deliveryText[outcome] .. " " else "")
			.. "Результат сохранён в телефоне.",
		readings = { { name = story.stations[station].name, value = reading } },
		animateReadings = true,
		action = "Продолжить",
	}
	if phase == "after" and station == "stageMeter" and reading.load == 67 and not playedStageResult then
		card.locked = true
		card.onSpecial = function(tile)
			playedStageResult = true
			View.stageResult(gui, tile, 67, function()
				view.unlock(card)
			end)
		end
	end
	page(card)
end

local function finishDelivery(run, outcome)
	if delivery ~= run or run.outcome then
		return
	end
	run.outcome = outcome
	remote:FireServer("submit", run.id, run.token, {})
end

local function startDelivery(id, station, token)
	local run = { id = id, station = station, token = token }
	delivery = run
	page(
		{
			speaker = story.stations[station].name,
			title = "Маршрут до штаба",
			body = "Проложи маршрут по свободным узлам и доставь видео в штаб. В конце увидишь результаты замера.",
			secondary = "Пропустить",
			delivery = {
				load = story.readings[id][station].load,
				wrongNode = function()
					if delivery == run and not run.outcome then
						remote:FireServer("wrongNode", id, token)
					end
				end,
				finished = function(outcome)
					finishDelivery(run, outcome)
				end,
			},
		},
		nil,
		function()
			finishDelivery(run, "skipped")
		end
	)
end

local function report()
	local stage = story.readingValue("after", "stageMeter", state.stageLoad)
	local career = state.career or reflectionKey
	return "У сцены зрители одновременно отправляли видео, и возникла очередь. После включения запасного канала нагрузка снизилась с 94% до "
		.. stage.load
		.. "%.\n\nПовторная отправка того же видео у сцены ускорилась с 2 до "
		.. stage.speed
		.. " Мбит/с. У входа видео по-прежнему отправляется со скоростью 16 Мбит/с.\n\n"
		.. (if career == "custom" and ownReflection
			then "Мне понравилось: " .. ownReflection
			else story.careers[career] or "")
		.. "\n\nНаправление в колледже: 11.02.15 «Инфокоммуникационные сети и системы связи»."
end

local function showReport(leaving)
	page({
		speaker = "Заявка закрыта",
		title = "Карточка первой смены",
		stats = state.stats,
		body = report(),
		action = if leaving then "Закрыть и выйти" else "Закрыть",
		onDismiss = if leaving
			then function()
				view.page(nil)
				player:Kick("Первая смена завершена. Хорошего отдыха!")
			end
			else nil,
	})
end

Dilya.finalCall.onFinish = function(lastNode)
	showReport(lastNode == "rest")
end

local function talk(id, lines, finished, cancelled)
	local nodes = {}
	for i, line in lines do
		nodes[tostring(i)] = { portrait = line[1], text = line[2], next = if i < #lines then tostring(i + 1) else nil }
	end
	activeTalk = { id = id, cancelled = cancelled }
	Comms.startDialogue({
		id = id,
		speaker = "Юра",
		role = "Старший инженер Медиафеста",
		inPerson = true,
		portraits = Portraits,
		first = "1",
		nodes = nodes,
		onFinish = function()
			if activeTalk and activeTalk.id == id then
				activeTalk = nil
				if finished then
					finished()
				end
			end
		end,
	})
end

local function showBriefing(proceed)
	info(
		"Разбор сбоя в штабе",
		"Сравни замеры и выясни, почему у сцены задерживается видео. Проверь своё решение на стенде и пришли мне результат на согласование.",
		"Юра",
		"Открыть первый вопрос",
		function()
			briefingSeen = true
			proceed()
		end
	)
end

local function showLesson(guidebook, heading, action, index, available, finish)
	local slide = guidebook[index]
	local last = index == #guidebook
	local function turn(nextIndex)
		if not available() then
			return
		end
		if nextIndex > #guidebook then
			finish()
		else
			showLesson(guidebook, heading, action, nextIndex, available, finish)
		end
	end
	page(
		{
			speaker = string.format("%s    %d / %d", heading, index, #guidebook),
			title = slide.title,
			body = slide.body,
			lesson = { guide = guidebook, index = index },
			action = if last then action else "Дальше",
			secondary = if index > 1 then "Назад" else nil,
		},
		function()
			turn(index + 1)
		end,
		if index > 1
			then function()
				turn(index - 1)
			end
			else nil
	)
end

local function officeIntroduction(available, finish)
	local function training()
		if available() then
			showLesson(HelpTutorial, "Как позвать Юру", "Продолжить", 1, available, finish)
		end
	end
	if metInOffice then
		training()
		return
	end
	talk("shift.yura.office", {
		{
			"yuraNeutral",
			"Привет. Я Юра, старший инженер на Медиафесте. С площадки пришла заявка как раз по нашей части.",
		},
		{
			"yuraSigh",
			"Я пока на созвоне с техниками. Открой заявку за своим столом и попробуй разобраться сам. Если застрянешь, позови меня. Я рядом.",
		},
	}, function()
		metInOffice = true
		training()
	end)
end

local function openPanel(id, station, token, feedback)
	if delivery then
		return
	end
	panel = { id = id, station = station, token = token }
	local function available()
		return panel ~= nil and panel.token == token and step().id == id and not delivery
	end
	if id == "meetYura" then
		officeIntroduction(available, function()
			remote:FireServer("submit", id, token, {})
		end)
		return
	end
	if id == "hypothesis" and not briefingSeen then
		showBriefing(function()
			openPanel(id, station, token, feedback)
		end)
		return
	end
	if id == "invite" then
		talk("shift.yura.invite", {
			{
				"yuraNeutral",
				"Телефон у тебя? Тогда всё готово. Пойдём, наш автобус у главного входа.",
			},
		}, function()
			remote:FireServer("submit", id, token, {})
		end)
		return
	end
	local current = step()
	local card
	local function deliveryLesson()
		showLesson(
			Tutorial,
			"Как доставить видео",
			"Начать доставку",
			1,
			available,
			function()
				tutorialSeen = true
				startDelivery(id, station, token)
			end
		)
	end
	if current.survey then
		card = {
			speaker = "Тестовый телефон",
			title = story.stations[station].name,
			body = if id == "before"
				then "Отправь видео отсюда в штаб. Так ты узнаешь, с какой скоростью оно дойдёт до Юры."
				else "Запасной канал включён. Отправь то же видео ещё раз и сравни скорость с первым замером.",
			action = if tutorialSeen then "Начать доставку" else "Как играть",
			secondary = if tutorialSeen then "Как играть" else nil,
		}
	else
		card = table.clone(story.cards[id])
		card.help = card.clue ~= nil and state.mistakes >= story.helpAfterMistakes
		card.suggested = suggested
		if id == "hypothesis" or id == "evidence" then
			card.readings = readingRows("before")
		elseif id == "close" then
			card.readings = readingRows("after")
		end
	end
	card.feedback = feedback
	page(card, function()
		if not panel or panel.token ~= token or delivery then
			return
		end
		if current.survey then
			if tutorialSeen then
				startDelivery(id, station, token)
			else
				deliveryLesson()
			end
			return
		end
		view.waiting("Проверяем…")
		remote:FireServer("submit", id, panel.token, view.selections())
	end, if current.survey and tutorialSeen then deliveryLesson else nil)
end

local function greetYura()
	if greetedYura or greetingPending or helping or activeTalk then
		return
	end
	greetingPending = guide.approach("bench", function(arrived)
		greetingPending = false
		if not arrived then
			return
		end
		if Comms.getState().screen ~= "world" or not player:GetAttribute("ShiftAtFestival") then
			guide.release()
			return
		end
		local samples = state.samples.before
		local line
		if samples.gateMeter and samples.stageMeter then
			line =
				"У входа ролик ушёл сразу, а у сцены еле загрузился. Оба замера у тебя в телефоне."
		elseif samples.gateMeter then
			line =
				"Замер у входа есть. Отправь тот же ролик у сцены, тогда будет с чем сравнить."
		elseif samples.stageMeter then
			line =
				"Видео со сцены получил. Остался замер у входной арки. Отправь оттуда тот же ролик."
		else
			line =
				"Отправь один и тот же ролик у арки и у сцены. Сравним, сколько времени он шёл из каждой точки."
		end
		talk("shift.yura.field", {
			{
				"yuraNeutral",
				"У сцены уже тесно. Если все разом отправляют видео, сеть может не справляться.",
			},
			{ "yuraNeutral", line },
			{
				"yuraSigh",
				"Попробуй сам разобраться с заявкой. Я пока согласую резерв с дежурной сменой. Если понадобится помощь, позови меня.",
			},
		}, function()
			greetedYura = true
			guide.release()
			local current = step()
			local r = player.Character and player.Character.PrimaryPart
			local bench = stations.bench and stations.bench.part
			if
				current
				and current.stations
				and table.find(current.stations, "bench")
				and r
				and bench
				and (r.Position - bench.Position).Magnitude <= 12
			then
				local function openBench()
					if step().id == current.id then
						remote:FireServer("open", current.id, "bench")
					end
				end
				if current.id == "hypothesis" and not briefingSeen then
					showBriefing(openBench)
				else
					openBench()
				end
			end
		end, guide.release)
	end)
end

local function returningToFestival()
	return state
		and state.index >= story.index.before
		and state.index <= story.index.close
		and player:GetAttribute("ShiftAtFestival") ~= true
end

local function updateContact()
	local current = step()
	if not current then
		return
	end
	if state.index <= story.index.call then
		Comms.setContact(Dilya.firstCall)
		return
	end
	if current.id == "career" or current.id == "done" then
		Comms.setContact(Dilya.finalCall)
		return
	end
	local hint = current.hint
	if returningToFestival() then
		hint =
			"Хочешь вернуться на Медиафест? Автобус ждёт у главного входа. За замеры не переживай, они в телефоне."
	elseif current.survey then
		if state.samples[current.id].gateMeter then
			hint =
				"Замер у входа уже есть. Теперь попробуй у сцены. Отправь тот же ролик с метки Б."
		elseif state.samples[current.id].stageMeter then
			hint =
				"Замер у сцены уже есть. Осталось узнать, как быстро тот же ролик уйдёт с метки А у входной арки."
		end
	end
	Comms.setContact({
		id = "shift.dilya." .. current.id,
		speaker = "Диля",
		role = "Наставница",
		first = "hint",
		portraits = Dilya.firstCall.portraits,
		nodes = { hint = { portrait = "thinking", text = hint } },
	})
end

local function resume()
	local current = step()
	if not current then
		return
	end
	if current.id == "call" then
		Comms.startDialogue(Dilya.firstCall)
	elseif current.id == "career" then
		Comms.startDialogue(Dilya.finalCall)
	elseif current.id == "intro" then
		remote:FireServer("open", current.id)
	elseif current.id == "done" then
		showReport(false)
	else
		Comms.startDialogue(Comms.getState().contact)
	end
end

view = View.mount(gui, {
	fold = function()
		view.fold()
	end,
	resume = resume,
	trail = function(enabled)
		setTrailEnabled(enabled)
	end,
	close = Comms.dismissActivity,
	confirm = function()
		if onContinue then
			onContinue()
		end
	end,
	help = function()
		if onSecondary then
			onSecondary()
		else
			remote:FireServer("help", step().id)
		end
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
	flag.Size = UDim2.fromOffset(176, 33)
	flag.Parent = gui
	local label = Ink.label(flag, "Place", name, Ink.bold, 17, Ink.paper)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.1
	label.BackgroundColor3 = Ink.dark
	label.TextXAlignment = Enum.TextXAlignment.Center
	Ink.round(label, 6)
	Ink.stroke(label, Ink.rose, 1.5)
	return flag
end

-- At the interaction point the native E/tap prompt takes over from the distant sign.
local shownPrompts = {}
local function displayMarker(part)
	local flag = markers[part]
	if flag then
		flag.Enabled = not shownPrompts[part]
	end
end
Prompts.PromptShown:Connect(function(prompt)
	local part = prompt:FindFirstAncestorWhichIsA("BasePart")
	if part and (part:GetAttribute("ShiftWaypoint") or part:GetAttribute("ShiftStation")) then
		shownPrompts[part] = prompt
		displayMarker(part)
	end
end)
Prompts.PromptHidden:Connect(function(prompt)
	local part = prompt:FindFirstAncestorWhichIsA("BasePart")
	if part and shownPrompts[part] == prompt then
		shownPrompts[part] = nil
		displayMarker(part)
	end
end)

local function handsetVisibility(part)
	local taken = player:GetAttribute("ShiftHasKit") == true or (state and state.index > story.index.kit)
	part.LocalTransparencyModifier = if taken then 1 else 0
	local screen = part:FindFirstChild("TestClip")
	if screen then
		screen.Enabled = not taken
	end
end

local function refreshWorld()
	if not state then
		return
	end
	local current = step()
	local world = Comms.getState().screen == "world" and not shuttle.Enabled
	view.setWorld(world)
	local targets = {}
	for key, station in stations do
		local needed = current.stations and table.find(current.stations, key)
		if current.survey and state.samples[current.id][key] then
			needed = false
		end
		if key == "kit" then
			handsetVisibility(station.part)
		end
		if key == "yura" then
			station.prompt.ActionText = if current.id == "meetYura"
				then "Познакомиться"
				else story.stations.yura.action
		end
		station.prompt.Enabled = world and needed ~= false and needed ~= nil
		if world and needed then
			targets[station.part] = story.stations[key].name
		end
	end
	for part, id in waypoints do
		if world and (id == current.id or id == "ride" and returningToFestival()) then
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
			displayMarker(part)
		end
	end
	guide.sync(player:GetAttribute("ShiftAtFestival") == true, state.index > story.index.invite, current.id)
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
			if key == "bench" and not greetedYura then
				greetYura()
				return
			end
			remote:FireServer("open", step().id, key)
		end
	end)
	stations[key] = { part = part, prompt = prompt }
	if key == "kit" then
		handsetVisibility(part)
		stations[key].onChild = part.ChildAdded:Connect(function(child)
			if child.Name == "TestClip" then
				handsetVisibility(part)
			end
		end)
	end
	refreshWorld()
end
Tags:GetInstanceAddedSignal("ShiftStation"):Connect(trackStation)
Tags:GetInstanceRemovedSignal("ShiftStation"):Connect(function(part)
	local key = part:GetAttribute("ShiftStation")
	if key and stations[key] and stations[key].part == part then
		if stations[key].onChild then
			stations[key].onChild:Disconnect()
		end
		shownPrompts[part] = nil
		stations[key].prompt:Destroy()
		stations[key] = nil
		refreshWorld()
	end
end)
for _, part in Tags:GetTagged("ShiftStation") do
	trackStation(part)
end
local function waypoint(part)
	local campus = workspace:FindFirstChild("Campus")
	if not campus or not part:IsDescendantOf(campus) then
		return
	end
	waypoints[part] = part:GetAttribute("ShiftWaypoint")
	refreshWorld()
end
Tags:GetInstanceAddedSignal("ShiftWaypoint"):Connect(waypoint)
Tags:GetInstanceRemovedSignal("ShiftWaypoint"):Connect(function(part)
	waypoints[part] = nil
	shownPrompts[part] = nil
	refreshWorld()
end)
for _, part in Tags:GetTagged("ShiftWaypoint") do
	waypoint(part)
end
shuttle:GetPropertyChangedSignal("Enabled"):Connect(refreshWorld)
player:GetAttributeChangedSignal("ShiftHasKit"):Connect(refreshWorld)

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
local function interruptMeeting()
	greetingPending, helping, catchUpPending = false, false, false
	if activeTalk then
		activeTalk = nil
		if Comms.getState().screen == "dialogue" then
			Comms.stow()
		end
	end
	guide.release()
end
player.CharacterRemoving:Connect(interruptMeeting)
player:GetAttributeChangedSignal("ShiftAtFestival"):Connect(function()
	interruptMeeting()
	updateContact()
	refreshWorld()
end)
Comms.Changed:Connect(function()
	local ui = Comms.getState()
	if activeTalk and ui.screen ~= "dialogue" and ui.dialogue and ui.dialogue.id == activeTalk.id then
		local ended = activeTalk
		activeTalk = nil
		if ended.cancelled then
			ended.cancelled()
		end
	end
	if Comms.getState().screen ~= "activity" then
		view.page(nil)
		if delivery and not delivery.outcome then
			delivery = nil
		end
	end
	refreshWorld()
end)
Comms.DialogueReplied:Connect(function(id, reply, text)
	if id == Dilya.finalCall.id and step() and step().id == "career" then
		reflectionKey, ownReflection = reply, text
		remote:FireServer("reflect", "career", reply)
	end
end)
Comms.DialogueFinished:Connect(function(id)
	if state and id == Dilya.firstCall.id and step().id == "call" then
		remote:FireServer("callFinished", "call")
	end
end)

local messages = {
	kit = {
		"Заявка принята",
		"Забери телефон в лаборатории.",
		"Проверим связь у сцены. Для замеров нужен тестовый телефон. Он лежит на краю макета сцены в лаборатории на пятом этаже.",
	},
	invite = {
		"Телефон у тебя",
		"Позови Юру на выезд.",
		"Ролик для проверки уже загружен. Вернись в диспетчерскую и позови Юру. Он за соседним столом.",
	},
	ride = {
		"Автобус на Медиафест",
		"Автобус у главного входа.",
		"Спускайтесь с Юрой на первый этаж. Автобус ждёт снаружи у главного входа. У пассажирской двери выбери «На фестиваль».",
	},
	before = {
		"От координатора эфира",
		"У сцены видео зависает.",
		"У арки мой ролик отправился сразу, а у сцены всё ещё загружается. Можешь проверить обе точки? Я у камеры, справа перед сценой.",
	},
	after = {
		"Резерв подключён",
		"Повтори замеры в двух точках.",
		"Запасной канал у сцены уже работает. Отправь тот же ролик у арки и у сцены. Сравни скорость с первыми замерами.\n\nЮра",
	},
}
local function applyState(nextState, continuation)
	local old = state
	state = nextState
	local current = step()
	local changed = not old or old.revision ~= state.revision
	local keepOpen = continuation
		and panel
		and panel.station == continuation.station
		and Comms.getState().screen == "activity"
	if changed then
		suggested = nil
	end
	if changed and panel then
		panel = nil
		if not keepOpen and not delivery and Comms.getState().screen == "activity" then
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
	if changed then
		updateContact()
	end
	if not old or old.index ~= state.index then
		if old then
			local previous = story.steps[old.index].id
			Comms.retireToast("shift." .. previous)
			Comms.retireToast("busy." .. previous)
			if previous == "pass" then
				Comms.retireToast(Dilya.reminder.id)
			end
		end
		if current.id == "intro" then
			remote:FireServer("open", current.id)
		elseif current.id == "career" then
			Comms.notify(Dilya.finalIncoming)
		elseif current.id == "call" then
			Comms.notify(Dilya.incoming)
		elseif current.id == "done" then
			Comms.notify({
				id = "shift.report",
				title = "Карточка первой смены",
				preview = "Эфир восстановлен. Заявка закрыта.",
				stats = state.stats,
				body = report(),
			}, true)
		end
		local msg = messages[current.id]
		if msg then
			Comms.notify({ id = "shift." .. current.id, title = msg[1], preview = msg[2], body = msg[3] })
		end
		for _, screen in Tags:GetTagged("ShiftBroadcast") do
			broadcast(screen)
		end
	end
	refreshWorld()
	if keepOpen then
		openPanel(continuation.step, continuation.station, continuation.token)
	end
end

remote.OnClientEvent:Connect(function(event, a, b, c, choices)
	if event == "route" then
		routeMap = a
	elseif event == "state" then
		if answeredTransition then
			if a.revision <= answeredTransition.revision then
				return
			end
			answeredTransition = nil
		end
		local ui = Comms.getState()
		if panel and panel.token == c and ui.screen == "activity" and ui.activity and ui.activity.choices then
			answeredTransition = a
			view.correct()
			task.delay(2, function()
				if answeredTransition == a then
					answeredTransition = nil
					applyState(a, b)
				end
			end)
		else
			applyState(a, b)
		end
	elseif event == "panel" and step() and step().id == a then
		openPanel(a, b, c)
	elseif event == "meet" and step() and step().id == "ticket" and Comms.getState().screen == "world" then
		if state.mistakes >= story.helpAfterMistakes then
			talk("shift.yura.atDesk", {
				{
					"yuraNeutral",
					"Открой вопрос за своим столом и нажми «Позвать Юру». Подойду, посмотрим вместе.",
				},
			})
		else
			talk("shift.yura.atDesk", {
				{
					"yuraNeutral",
					"Заявка на твоём компьютере. Начни с того, где выросла нагрузка.",
				},
			})
		end
	elseif event == "retry" and panel and panel.id == a then
		state.mistakes = choices
		local scrollPosition = view.scrollPosition()
		openPanel(a, panel.station, b, c)
		view.shake(scrollPosition)
	elseif event == "stationClosed" and panel and panel.station then
		delivery = nil
		panel = nil
		close()
	elseif event == "reading" then
		local caption = if a == "before" then "Первый замер" else "Контрольный замер"
		local id = "shift." .. a .. "." .. b
		local reading = story.readingValue(a, b, c)
		Comms.notify({
			id = id,
			title = caption .. ". " .. story.stations[b].name,
			preview = string.format(
				"Отправка %d Мбит/с, сеть занята на %d%%.",
				reading.speed,
				reading.load
			),
			body = story.reading(a, b, c),
			signal = reading.signal,
		}, true)
		local run = delivery
		if run and run.id == a and run.station == b then
			delivery = nil
			showReading(a, b, run.outcome, c)
		else
			showReading(a, b, nil, c)
		end
	elseif event == "notice" then
		delivery = nil
		info(a, b, "Команда связи")
	elseif event == "help" then
		local requested = step().id
		local function back(line)
			if step().id == requested and panel and panel.id == requested then
				openPanel(panel.id, panel.station, panel.token, line)
			end
		end
		if not a then
			if panel and panel.id == requested then
				back("Юра по рации: «" .. b .. "»")
			else
				Comms.notify({
					id = "busy." .. requested,
					title = "Юра по рации",
					body = b,
					preview = "Юра пока на созвоне.",
				})
			end
			return
		end
		if helping then
			return
		end
		helping = true
		close()
		task.spawn(function()
			local function arrived(success)
				helping = false
				if step().id ~= requested then
					guide.release()
					return
				end
				if not success then
					back("Подойди к рабочему столу и позови Юру ещё раз.")
					return
				end
				if Comms.getState().screen ~= "world" then
					guide.release()
					return
				end
				suggested = choices
				talk("shift.yura.help." .. requested, {
					{ "yuraNeutral", b },
				}, function()
					guide.release()
					back()
				end, guide.release)
			end
			for _ = 1, 36 do
				if step().id ~= requested or Comms.getState().screen ~= "world" then
					helping = false
					return
				end
				if guide.approach(c, arrived) then
					return
				end
				task.wait(0.35)
			end
			arrived(false)
		end)
	end
end)

setTrailEnabled = Trail.mount(function()
	local picker = gui.Parent:FindFirstChild("FloorPicker")
	if Comms.getState().screen == "world" and not (picker and picker.Enabled) and not shuttle.Enabled then
		return step(), state, routeMap
	end
	return nil
end)
remote:FireServer("sync")

task.spawn(function()
	while gui.Parent do
		task.wait(0.2)
		if
			catchUpPending
			and not activeTalk
			and not shuttle.Enabled
			and Comms.getState().screen == "world"
			and not player:GetAttribute("ShiftAtFestival")
		then
			catchUpPending = false
			talk("shift.yura.catchUp", {
				{
					"yuraSigh",
					"Фух. Дай отдышаться. Ты всегда так быстро ходишь?",
				},
			})
		end
	end
end)

task.spawn(function()
	while not greetedYura do
		task.wait(0.25)
		local bench = stations.bench and stations.bench.part
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if
			state
			and bench
			and root
			and player:GetAttribute("ShiftAtFestival")
			and Comms.getState().screen == "world"
			and (root.Position - bench.Position).Magnitude < 18
		then
			greetYura()
		end
	end
end)
