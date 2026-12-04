-- Each player owns a separate instance. Only the server records completed work.
local Progress = {}
Progress.__index = Progress

local answers = {
	ticket = { stage = true },
	hypothesis = { capacity = true },
	evidence = { equal = true, busy = true },
	model = { stage = true },
	close = { control = true },
}
local feedback = {
	ticket = {
		entry = "У входа в момент жалобы занято всего 35%. Посмотри, где за эти десять минут собралась очередь.",
		office = "Ведущая снимает на фестивале. Найди на его карте сектор с изменением в 12:10.",
	},
	hypothesis = {
		signal = "И у арки, и у сцены четыре деления. Посмотри, чем отличаются занятость и скорость отправки.",
		clip = "У входа тот же клип отправился со скоростью 16 Мбит/с. Что изменилось у сцены?",
	},
	evidence = "Сверь обе записи. Телефон и файл были одинаковыми. Какие две строки подтверждают нехватку ёмкости?",
	model = {
		entry = "Модель добавила запас у входа. У сцены занято 94%, отправка всё ещё 2 Мбит/с. Измени направление резерва.",
	},
	close = {
		bars = "Сигнал у сцены по-прежнему 4 из 5. Посмотри, что показала повторная отправка.",
		model = "Стенд дал прогноз. У тебя уже есть две контрольные отправки с площадки. Каков их результат?",
	},
}

function Progress.new(story)
	return setmetatable({
		story = story,
		index = 1,
		revision = 0,
		mistakes = 0,
		samples = { before = {}, after = {} },
		career = nil,
	}, Progress)
end

function Progress:step()
	return self.story.steps[self.index]
end

function Progress:advance()
	self.index += 1
	self.mistakes = 0
	self.revision += 1
end

function Progress:world(id)
	if self:step().id ~= id then
		return false
	end
	self:advance()
	return true
end

function Progress:snapshot()
	return { index = self.index, revision = self.revision, samples = self.samples, career = self.career }
end

function Progress:atStation(station)
	local step = self:step()
	return step.stations
		and table.find(step.stations, station) ~= nil
		and (not step.survey or not self.samples[step.id][station])
end

function Progress:measure(station)
	local step = self:step()
	if not step.survey or not self:atStation(station) then
		return false
	end
	local sheet = self.samples[step.id]
	sheet[station] = true
	if sheet.gateMeter and sheet.stageMeter then
		self:advance()
	else
		self.revision += 1
	end
	return true
end

function Progress:answer(picks)
	local id = self:step().id
	local card = self.story.cards[id]
	if not card or type(picks) ~= "table" or #picks ~= (if card.choices then card.count or 1 else 0) then
		return false
	end
	local chosen = {}
	for i, value in picks do
		if type(i) ~= "number" or i < 1 or i > #picks or type(value) ~= "string" or chosen[value] then
			return false
		end
		local found = false
		for _, option in card.choices or {} do
			if option[1] == value then
				found = true
				break
			end
		end
		if not found then
			return false
		end
		chosen[value] = true
	end
	for required in answers[id] or {} do
		if not chosen[required] then
			self.mistakes += 1
			local why = feedback[id]
			return false, if type(why) == "table" then why[picks[1]] else why
		end
	end
	if id == "career" then
		self.career = picks[1]
	end
	self:advance()
	return true
end

function Progress:help()
	local step = self:step()
	local card = self.story.cards[step.id]
	if card and card.clue and self.mistakes >= 2 then
		return true, card.clue
	end
	return false, "Я ещё на линии. " .. step.hint
end

return Progress
