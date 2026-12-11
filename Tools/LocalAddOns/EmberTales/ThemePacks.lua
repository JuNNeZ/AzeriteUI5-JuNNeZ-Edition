local _, ns = ...

ns.ThemeOrder = { "classic", "hearthbound", "moonlit", "lanternwake", "folio" }
ns.ThemePacks = {
	classic = { name = "Classic" },
	folio = {
		name = "Folio", paper = true,
		palette = {
			ink = { .23, .15, .10 }, muted = { .40, .28, .19 }, ember = { .55, .23, .11 },
			live = { 1, .82, .54 }, edge = { .69, .50, .31 }, metal = { .76, .58, .40 }
		},
		window = { 1, .99, .97 }, inset = { 1, 1, 1 }, menu = { .98, .95, .92 },
		controlInk = { .99, .91, .77 },
		tints = {
			normal = { .84, .76, .65 }, quiet = { .70, .65, .56 }, primary = { 1, .91, .72 },
			selected = { 1, .86, .62 }, disabled = { .49, .46, .42 }
		}
	},
	hearthbound = {
		name = "Hearthbound",
		period = 1.6,
		palette = {
			ink = { 1, .93, .82 }, muted = { .82, .70, .58 }, ember = { 1, .67, .36 },
			live = { 1, .60, .43 }, edge = { .40, .22, .12 }, metal = { 1, .84, .69 }
		},
		window = { .100, .060, .042 }, inset = { .076, .041, .030 }, menu = { .158, .089, .055 },
		tints = {
			normal = { .90, .73, .57 }, quiet = { .72, .61, .53 }, primary = { 1, .96, .81 },
			selected = { 1, .89, .64 }, disabled = { .51, .43, .37 }
		}
	},
	moonlit = {
		name = "Moonlit Grove",
		period = 4.8,
		palette = {
			ink = { .90, .95, 1 }, muted = { .68, .77, .90 }, ember = { .72, .89, 1 },
			live = { 1, .68, .50 }, edge = { .22, .30, .44 }, metal = { .88, .93, 1 }
		},
		window = { .051, .069, .123 }, inset = { .038, .054, .102 }, menu = { .086, .111, .178 },
		tints = {
			normal = { .73, .85, 1 }, quiet = { .57, .68, .83 }, primary = { 1, 1, 1 },
			selected = { .85, .98, 1 }, disabled = { .48, .55, .66 }
		}
	},
	lanternwake = {
		name = "Lanternwake",
		period = 3.2,
		palette = {
			ink = { .94, .96, .86 }, muted = { .71, .83, .77 }, ember = { 1, .81, .47 },
			live = { 1, .66, .40 }, edge = { .25, .37, .30 }, metal = { .97, .92, .73 }
		},
		window = { .052, .090, .083 }, inset = { .043, .068, .063 }, menu = { .083, .142, .122 },
		tints = {
			normal = { .75, .88, .77 }, quiet = { .58, .72, .68 }, primary = { 1, .96, .79 },
			selected = { 1, .90, .66 }, disabled = { .49, .56, .49 }
		}
	}
}
