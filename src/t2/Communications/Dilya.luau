local firstCall = {
	id = "dilya.firstCall",
	speaker = "Диля",
	role = "Наставница",
	first = "hello",
	portraits = require(script.Parent.Portraits),
	nodes = {
		hello = {
			portrait = "calm",
			text = "Привет! Я Диля, твоя наставница. У нас скоро прямой эфир. Ты уже у офиса?",
			choices = {
				{ text = "Да! Что за эфир?", next = "broadcast" },
				{ text = "Где взять пропуск?", next = "desk" },
			},
		},
		broadcast = {
			portrait = "surprised",
			text = "Ой, снова зависло! У ребят возле сцены четыре деления, а видео никак не отправится.",
			next = "clue",
		},
		clue = {
			portrait = "thinking",
			text = "Интересно, у входа то же самое? Возьмём тестовый телефон и сравним. Но сперва загляни на ресепшен.",
			next = "bye",
		},
		desk = {
			portrait = "thinking",
			text = "Видишь стойку у входа? Там тебя ждёт пропуск. Приложишь его к турникету и сможешь подняться к нам.",
			next = "bye",
		},
		bye = {
			portrait = "happy",
			text = "До встречи! Отправлю тебе памятку. Если забудешь дорогу, она будет в телефоне.",
		},
	},
}

return {
	firstCall = firstCall,
	incoming = {
		id = "dilya.welcome",
		title = "Диля",
		body = "Ты уже здесь? Давай созвонимся!",
		dialogue = firstCall,
	},
	reminder = {
		id = "dilya.pass",
		title = "Как взять пропуск",
		body = "Зайди в холл и подойди к стойке ресепшена. Твой пропуск уже там. Забери его и приложи к считывателю у турникета. Увидимся наверху!\n\nДиля",
	},
}
