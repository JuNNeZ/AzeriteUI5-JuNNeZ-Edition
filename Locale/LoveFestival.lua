local addon = ...
local locales = {
	enUS = { "Hide Love is in the Air decorations", "Hide the roses, letters and hearts for this character until next year.",
		"Keep Love is in the Air decorations still", "Show the decorations without rose petals falling on the minimap." },
	deDE = { "Dekoration von „Liebe liegt in der Luft“ ausblenden", "Blendet die Rosen, Briefe und Herzen für diesen Charakter bis zum nächsten Jahr aus.",
		"Dekoration von „Liebe liegt in der Luft“ unbewegt lassen", "Zeigt die Dekoration ohne fallende Rosenblätter auf der Minikarte." },
	esES = { "Ocultar decoraciones de Amor en el aire", "Oculta las rosas, las cartas y los corazones para este personaje hasta el año que viene.",
		"Mantener quietas las decoraciones de Amor en el aire", "Muestra las decoraciones sin pétalos de rosa cayendo en el minimapa." },
	frFR = { "Masquer les décorations de De l’amour dans l’air", "Masque les roses, les lettres et les cœurs de ce personnage jusqu’à l’année prochaine.",
		"Garder les décorations de De l’amour dans l’air immobiles", "Affiche les décorations sans pétales de rose tombant sur la mini-carte." },
	itIT = { "Nascondi le decorazioni di Amore nell’Aria", "Nasconde le rose, le lettere e i cuori per questo personaggio fino all’anno prossimo.",
		"Mantieni ferme le decorazioni di Amore nell’Aria", "Mostra le decorazioni senza petali di rosa che cadono sulla minimappa." },
	koKR = { "온누리에 사랑을 장식 숨기기", "내년까지 이 캐릭터의 장미, 편지, 하트를 숨깁니다.",
		"온누리에 사랑을 장식 움직이지 않기", "미니맵에 장미 꽃잎이 떨어지지 않게 장식을 표시합니다." },
	ptBR = { "Ocultar decorações de O Amor Está No Ar", "Oculta as rosas, as cartas e os corações para este personagem até o ano que vem.",
		"Manter as decorações de O Amor Está No Ar paradas", "Mostra as decorações sem pétalas de rosa caindo no minimapa." },
	ruRU = { "Скрыть украшения события «Любовная лихорадка»", "Скрывает розы, письма и сердечки для этого персонажа до следующего года.",
		"Неподвижные украшения события «Любовная лихорадка»", "Показывает украшения без лепестков роз, падающих на миникарте." },
	zhCN = { "隐藏情人节装饰", "为此角色隐藏玫瑰、信件和爱心，直到明年。",
		"情人节装饰保持静止", "显示装饰，但小地图上不飘落玫瑰花瓣。" },
	zhTW = { "隱藏愛就在身邊裝飾", "為此角色隱藏玫瑰、信件和愛心，直到明年。",
		"愛就在身邊裝飾保持靜止", "顯示裝飾，但小地圖上不飄落玫瑰花瓣。" }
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
