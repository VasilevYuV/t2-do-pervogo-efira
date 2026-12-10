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
		office = "Ведущая снимает на фестивале. Посмотри, в какой его части сеть резко оказалась занята в 12:10.",
	},
	hypothesis = {
		signal = "И у арки, и у сцены четыре деления. Посмотри, чем отличаются занятость и скорость отправки.",
		clip = "У входа тот же клип отправился со скоростью 16 Мбит/с. Что изменилось у сцены?",
	},
	evidence = "Сверь обе записи. Телефон и файл были одинаковыми. Что показывают полоски связи и сколько людей делят сеть у сцены?",
	model = {
		entry = "Модель добавила запас у входа. У сцены занято 94%, отправка всё ещё 2 Мбит/с. Измени направление резерва.",
	},
	close = {
		bars = "У сцены горят те же полоски связи. Сравни скорость первой и повторной отправки.",
		model = "Стенд дал прогноз. У тебя уже есть две контрольные отправки с площадки. Каков их результат?",
	},
}

function Progress.new(story, random, clock)
	return setmetatable({
		story = story,
		random = random or math.random,
		clock = clock or os.clock,
		index = 1,
		revision = 0,
		mistakes = 0,
		totalMistakes = 0,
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
	return {
		index = self.index,
		revision = self.revision,
		mistakes = self.mistakes,
		stats = {
			seconds = if self.startedAt then math.floor((self.finishedAt or self.clock()) - self.startedAt) else 0,
			errors = self.totalMistakes,
		},
		samples = self.samples,
		career = self.career,
		stageLoad = self.stageLoad,
	}
end

function Progress:wrongNode(station)
	if self:step().survey and self:atStation(station) then
		self.totalMistakes += 1
	end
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
	if step.id == "after" and station == "stageMeter" then
		self.stageLoad = self.story.rollStageLoad(self.forceStage67, self.random)
	end
	sheet[station] = true
	if sheet.gateMeter and sheet.stageMeter then
		self:advance()
	else
		self.revision += 1
	end
	return true
end

function Progress:reflect(reply)
	if self:step().id ~= "career" or type(reply) ~= "string" or not self.story.careers[reply] then
		return false
	end
	self.career = reply
	self:advance()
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
	local wrong = 0
	for choice in chosen do
		if not answers[id][choice] then
			wrong += 1
		end
	end
	if wrong > 0 then
		self.mistakes += 1
		self.totalMistakes += wrong
		local why = feedback[id]
		return false, if type(why) == "table" then why[picks[1]] else why
	end
	if id == "intro" then
		self.startedAt = self.clock()
	elseif id == "close" then
		self.finishedAt = self.clock()
	end
	self:advance()
	return true
end

function Progress:help()
	local step = self:step()
	local card = self.story.cards[step.id]
	if card and card.clue and self.mistakes >= self.story.helpAfterMistakes then
		return true, card.clue, answers[step.id]
	end
	return false,
		if card and card.clue
			then "Попробуй сам. После двух ошибок в вопросе появится кнопка «Позвать Юру»."
			else "Я пока на созвоне. Если потерялся, позвони Диле, она подскажет дорогу."
end

return Progress
