local addon = ...
local locales = {
	enUS = { "Hide Lunar Festival decorations", "Hide the Lunar Festival decorations for this character until next year.",
		"Keep Lunar Festival decorations still", "Keep the lanterns lit without changing their brightness." },
	deDE = { "Mondfestdekoration ausblenden", "Blendet die Mondfestdekoration für diesen Charakter bis zum nächsten Jahr aus.",
		"Mondfestdekoration unbewegt lassen", "Die Laternen leuchten mit gleichbleibender Helligkeit." },
	esES = { "Ocultar decoraciones del Festival Lunar", "Oculta las decoraciones del Festival Lunar para este personaje hasta el año que viene.",
		"Mantener quietas las decoraciones del Festival Lunar", "Mantiene los faroles encendidos con un brillo constante." },
	frFR = { "Masquer les décorations de la fête lunaire", "Masque les décorations de la fête lunaire de ce personnage jusqu’à l’année prochaine.",
		"Garder les décorations de la fête lunaire immobiles", "Les lanternes restent allumées avec une luminosité constante." },
	itIT = { "Nascondi le decorazioni della Celebrazione della Luna", "Nasconde le decorazioni della Celebrazione della Luna per questo personaggio fino all’anno prossimo.",
		"Mantieni ferme le decorazioni della Celebrazione della Luna", "Le lanterne rimangono accese con una luminosità costante." },
	koKR = { "달의 축제 장식 숨기기", "내년까지 이 캐릭터의 달의 축제 장식을 숨깁니다.",
		"달의 축제 장식 움직이지 않기", "등불을 일정한 밝기로 켜 둡니다." },
	ptBR = { "Ocultar decorações do Festival da Lua", "Oculta as decorações do Festival da Lua para este personagem até o ano que vem.",
		"Manter as decorações do Festival da Lua paradas", "Mantém as lanternas acesas com brilho constante." },
	ruRU = { "Скрыть украшения Лунного фестиваля", "Скрывает украшения Лунного фестиваля для этого персонажа до следующего года.",
		"Неподвижные украшения Лунного фестиваля", "Фонари горят с постоянной яркостью." },
	zhCN = { "隐藏春节装饰", "为此角色隐藏春节装饰，直到明年。",
		"春节装饰保持静止", "让灯笼保持点亮，亮度不变。" },
	zhTW = { "隱藏新年慶典裝飾", "為此角色隱藏新年慶典裝飾，直到明年。",
		"新年慶典裝飾保持靜止", "讓燈籠保持點亮，亮度不變。" }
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
