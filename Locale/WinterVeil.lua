-- Winter Veil settings, registered after the base locales.
local addon = ...
local locales = {
	enUS = { "Hide Winter Veil decorations", "Hide the seasonal decorations for this character until next Winter Veil. Available only during the event.",
		"Keep Winter Veil decorations still", "Show the decorations without snow, blinking lights, swinging lanterns or visitors on the minimap." },
	deDE = { "Winterhauchdekoration ausblenden", "Blendet die saisonale Dekoration für diesen Charakter bis zum nächsten Winterhauchfest aus. Nur während des Ereignisses verfügbar.",
		"Winterhauchdekoration unbewegt lassen", "Zeigt die Dekoration ohne Schnee, blinkende Lichter, schwingende Laternen oder Besucher auf der Minikarte." },
	esES = { "Ocultar decoraciones del Festival de Invierno", "Oculta las decoraciones de temporada para este personaje hasta el próximo Festival de Invierno. Solo disponible durante el evento.",
		"Mantener quietas las decoraciones del Festival de Invierno", "Muestra las decoraciones sin nieve, luces parpadeantes, faroles que se balancean ni visitantes en el minimapa." },
	frFR = { "Masquer les décorations du Voile d’hiver", "Masque les décorations saisonnières de ce personnage jusqu’au prochain Voile d’hiver. Disponible uniquement pendant l’événement.",
		"Garder les décorations du Voile d’hiver immobiles", "Affiche les décorations sans neige, guirlandes clignotantes, lanternes qui se balancent ni visiteurs sur la minicarte." },
	itIT = { "Nascondi le decorazioni di Grande Inverno", "Nasconde le decorazioni stagionali per questo personaggio fino alla prossima Festa di Grande Inverno. Disponibile solo durante l’evento.",
		"Mantieni ferme le decorazioni di Grande Inverno", "Mostra le decorazioni senza neve, luci lampeggianti, lanterne che oscillano o visitatori sulla minimappa." },
	koKR = { "겨울맞이 축제 장식 숨기기", "다음 겨울맞이 축제까지 이 캐릭터의 시즌 장식을 숨깁니다. 축제 기간에만 사용할 수 있습니다.",
		"겨울맞이 축제 장식 움직이지 않기", "눈, 깜박이는 전구, 흔들리는 등불, 미니맵 방문자 없이 장식만 표시합니다." },
	ptBR = { "Ocultar decorações do Véu de Inverno", "Oculta as decorações sazonais deste personagem até o próximo Véu de Inverno. Disponível apenas durante o evento.",
		"Manter as decorações do Véu de Inverno paradas", "Mostra as decorações sem neve, luzes piscando, lanternas balançando ou visitantes no minimapa." },
	ruRU = { "Скрыть украшения Зимнего Покрова", "Скрывает праздничные украшения для этого персонажа до следующего Зимнего Покрова. Доступно только во время события.",
		"Неподвижные украшения Зимнего Покрова", "Показывает украшения без снега, мигающих огней, качающихся фонарей и гостей на миникарте." },
	zhCN = { "隐藏冬幕节装饰", "为此角色隐藏节日装饰，直到下一个冬幕节。仅在活动期间可用。",
		"冬幕节装饰保持静止", "显示装饰，但不显示雪花、闪烁的彩灯、摇摆的灯笼或小地图上的访客。" },
	zhTW = { "隱藏冬幕節裝飾", "為此角色隱藏節日裝飾，直到下一個冬幕節。僅在活動期間可用。",
		"冬幕節裝飾保持靜止", "顯示裝飾，但不顯示雪花、閃爍的彩燈、搖擺的燈籠或小地圖上的訪客。" }
}

local ace = LibStub("AceLocale-3.0")
local fallback = ace:NewLocale(addon, "enUS", true, true)
for _, key in ipairs(locales.enUS) do fallback[key] = true end
for locale, strings in pairs(locales) do
	if (locale ~= "enUS") then
		local L = ace:NewLocale(addon, locale)
		if (L) then
			for index, key in ipairs(locales.enUS) do L[key] = strings[index] end
		end
	end
end
