local firstCall = {
	id = "dilya.firstCall",
	speaker = "Диля",
	role = "Наставница",
	first = "hello",
	portraits = require(script.Parent.Portraits),
	nodes = {
		hello = {
			portrait = "calm",
			text = "Привет, я Диля! Твой бадди-наставник на сегодняшний день.",
			next = "pass",
		},
		pass = {
			portrait = "calm",
			text = "Я уже заказала тебе пропуск на сегодня. Он ждёт тебя у Алины на ресепшене, слева от входа.",
			next = "incident",
		},
		incident = {
			portrait = "surprised",
			text = "Ой, с Медиафеста только что пришла заявка! У ведущей на репетиции завис эфир.",
			next = "desk",
		},
		desk = {
			portrait = "thinking",
			text = "Поднимайся в диспетчерскую на пятом. Перед тем как разбирать заявку, загляни к Юре, познакомьтесь. Он сидит за столом у двери.",
			choices = {
				{ text = "Как туда пройти?", next = "directions" },
				{ text = "Уже иду!", next = "bye" },
			},
		},
		directions = {
			portrait = "calm",
			text = "Приложи пропуск к турникету справа от стойки. За турникетом поверни налево к лифту. На пятом ищи табличку «Диспетчерская».",
			next = "bye",
		},
		bye = {
			portrait = "happy",
			text = "Если появятся вопросы или потеряешься по дороге, звони мне. Я на связи!",
		},
	},
}

local afterShiftChoices = {
	{ text = "Останусь на Медиафесте", next = "stay" },
	{ text = "Пойду отдыхать", next = "rest" },
}

local finalCall = {
	id = "dilya.firstShiftComplete",
	speaker = "Диля",
	role = "Наставница",
	first = "congratulations",
	replayFrom = "plans",
	portraits = firstCall.portraits,
	nodes = {
		congratulations = {
			portrait = "happy",
			text = "Мне передали, что ты разобрался со связью. Картинка больше не зависает. С первой закрытой заявкой тебя! Ты здорово выручил ребят.",
			next = "reflection",
		},
		reflection = {
			portrait = "calm",
			text = "А тебе что сегодня больше всего понравилось?",
			choices = {
				{ text = "Проверять связь на площадке", reply = "field", next = "fieldPlans" },
				{ text = "Искать решение на стенде", reply = "planning", next = "planningPlans" },
				{ text = "Написать свой ответ", next = "own" },
			},
		},
		own = {
			portrait = "calm",
			text = "Расскажи, мне интересно. Какой момент тебе запомнился?",
			input = "custom",
			choices = { { text = "К вариантам", next = "reflection" } },
			next = "plans",
		},
		fieldPlans = {
			portrait = "happy",
			text = "Я тоже люблю выезды. Где ещё послушаешь концерт прямо на работе? Останешься?",
			choices = afterShiftChoices,
		},
		planningPlans = {
			portrait = "happy",
			text = "О, я тоже могу засидеться за стендом! Ну что, побудешь ещё на концерте?",
			choices = afterShiftChoices,
		},
		plans = {
			portrait = "calm",
			text = "Спасибо, что рассказал! Рада, что дежурили вместе. Побудешь ещё на концерте?",
			choices = afterShiftChoices,
		},
		stay = {
			portrait = "happy",
			text = "Тогда я тоже ещё одну песню послушаю. Хорошего концерта! Карточку смены оставлю тебе в телефоне.",
		},
		rest = {
			portrait = "happy",
			text = "Хорошего отдыха! Закроешь карточку смены и выйдешь из игры. До связи!",
			choices = {
				{ text = "Выйти из игры" },
				{ text = "Всё-таки останусь", next = "stay" },
			},
		},
	},
}

return {
	firstCall = firstCall,
	finalCall = finalCall,
	finalIncoming = {
		id = "dilya.shiftComplete",
		title = "Диля",
		body = "Мне передали, что эфир снова идёт. Хочу тебя поздравить!",
		preview = "С первой закрытой заявкой!",
		dialogue = finalCall,
	},
	incoming = {
		id = "dilya.welcome",
		title = "Диля",
		body = "Привет, я Диля, твой бадди-наставник на сегодня. Пропуск уже у Алины.",
		preview = "Тебе звонит наставница Диля.",
		dialogue = firstCall,
	},
	reminder = {
		id = "dilya.pass",
		title = "Как найти диспетчерскую",
		preview = "Забери пропуск у Алины.",
		body = "Твой пропуск у Алины на ресепшене, слева от входа. Приложи его к турникету справа от стойки.\n\nЗа турникетом поверни налево к лифтам. На пятом этаже ищи табличку «Диспетчерская». Сначала познакомься с Юрой. Он за столом у двери. Потом открой заявку на своём компьютере.\n\nДиля",
	},
}
