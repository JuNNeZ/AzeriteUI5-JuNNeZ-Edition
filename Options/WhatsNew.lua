--[[

	The MIT License (MIT)

	Copyright (c) 2026 Jonas "JuNNeZ" Andersen

--]]
-- What's New: the short notes shown in a popup after an update.
--
-- Written by hand, separately from CHANGELOG.md. The changelog is for reading;
-- this is three to five lines a player can act on, each with a button that
-- takes them to what changed. Options/Kit/WhatsNew.lua draws it.
--
-- Newest release first. The popup shows only the entry whose version matches
-- the installed "## Version:", so a release without an entry shows no popup at
-- all: leave small fixes out and nobody is interrupted for them.
--
-- Each item:
--   text    = one short line, plain English (the changelog is English too)
--   page    = the options page to open, as the key passed to Options:AddGroup:
--             a plain string such as "Action Bars", never L["Action Bars"]; keys
--             are not translated, so a localized one misses the page off English
--             clients (locale_harness checks this file)
--   section = optional, a section heading on that page, as it is drawn
--             (localized, L["Aura Filters"], because the heading is)
--   run     = optional, a function to call instead of opening a page
--   label   = optional, the button text; defaults to "Show me"
-- An item with neither page nor run gets no button.
local Addon, ns = ...

local L = LibStub("AceLocale-3.0"):GetLocale(Addon)

local LegacyCommand = function(input)
	return function()
		local hud = ns:GetModule("LegacyHUD", true)
		if (hud and hud.Command) then hud:Command(input) end
	end
end

local OpenMovers = function()
	local manager = ns:GetModule("MovableFramesManager", true)
	if (manager and manager.OpenMFMFrame) then manager:OpenMFMFrame() end
end

local OpenAppearance = function()
	local panel = ns.OptionsKit and ns.OptionsKit.Panel
	if (panel) then
		panel:SetTab("settings")
		panel:Open("appearance")
	end
end

ns.WhatsNew = {
	{
		version = "5.65.0-JuNNeZ",
		items = {
			{ text = "The target castbar shows who the cast is aimed at.", page = "Unit Frames" },
			{ text = "Your castbar flashes red when your cast is interrupted.", page = "Unit Frames" },
			{ text = "Choose which debuffs your target shows: All, Smart or Mine.", page = "Unit Frames" },
			{ text = "Raid frames in rows no longer cover the names of the row below.", page = "Group Frames" },
		},
	},
	{
		version = "5.64.0-JuNNeZ",
		items = {
			{ text = "Something extra." },
		},
	},
	{
		version = "5.63.0-JuNNeZ",
		items = {
			{ text = "Forever: a spark on the Power Crystal or Mana Orb shows when your next energy or mana tick is due.", page = "Unit Frames" },
			{ text = "The pet frame shows your pet's mana, focus or energy under its health.", page = "Unit Frames" },
			{ text = "Your castbar turns red and names who interrupted you." },
		},
	},
	{
		version = "5.62.0-JuNNeZ",
		items = {
			{ text = "Choose which parts the 25- and 40-player raid frames show, or keep only the basics with Nameplate only.", page = "Group Frames" },
			{ text = "Lay out raid groups as rows or columns.", page = "Group Frames" },
			{ text = "Raid aura timers are smaller, so they no longer cover the icon.", page = "Group Frames" },
		},
	},
	{
		version = "5.61.0-JuNNeZ",
		items = {
			{ text = "Show party members' pets under their party frames, and pick whose pets to show.", page = "Unit Frames" },
			{ text = "Drag the Party Pets mover in /lock to place the pets.", run = OpenMovers, label = "/lock" },
			{ text = "The wooden player frame art now lasts until level 30, or pick the art yourself.", page = "Unit Frames" },
		},
	},
	{
		version = "5.60.0-JuNNeZ",
		items = {
			{ text = "25- and 40-player raid frames show your HoTs and important debuffs under each health bar.", page = "Group Frames" },
			{ text = "Forever: corner dots now match every rank of the spells you list.", page = "Group Frames" },
			{ text = "Forever: nameplates can show the surname when a first name is a title.", page = "Nameplates" },
		},
	},
	{
		version = "5.59.0-JuNNeZ",
		items = {
			{ text = "Try Tank, Healer, Arena or Explorer. Pick Standard / DPS to return to your usual layout.", page = "Layout Presets" },
			{ text = "Assign a layout to each specialization on this character.", page = "Layout Presets" },
			{ text = "Use /lock to adjust frame positions in the active layout.", run = OpenMovers, label = "/lock" },
		},
	},
	{
		version = "5.58.0-JuNNeZ",
		items = {
			{ text = "Try Crystal Rail for the Personal Resource Display, then reload to apply it.", page = "Themes" },
			{ text = "Azerite Nameplate, Split Rail and Combat Focus have new fitted artwork.", page = "Themes" },
			{ text = "Hide AzeriteUI raid frames in battlegrounds from Group Frames.", page = "Group Frames" },
		},
	},
	{
		version = "5.57.0-JuNNeZ",
		items = {
			{ text = "Choose one of four Personal Resource Display skins, then reload to apply it.", page = "Themes" },
			{ text = "Preview and move the display at its saved position in Blizzard's Edit Mode.", page = "Themes" },
			{ text = "Large raid frames and the folded Raid / Party panel do less work during roster updates." },
		},
	},
	{
		version = "5.56.0-JuNNeZ",
		items = {
			{ text = "Enable Compact aura layout to let party buffs and debuffs share rows.", page = "Group Frames", section = L["Party Frames"] },
			{ text = "Party aura rows start closer to the frame and stay there when you resize icons." },
			{ text = "Round party portraits fit better inside their rings." },
		},
	},
	{
		version = "5.55.0-JuNNeZ",
		items = {
			{ text = "Forever: show your flight destination and learn travel times for each route.", page = "Info Bar" },
			{ text = "Show session XP per hour and time to the next level in the XP ring tooltip.", page = "Minimap" },
			{ text = "Hold Shift while opening a merchant to skip automatic junk sales and repairs.", page = "Bags" },
			{ text = "Select public guild note drafts to copy them into Blizzard's roster.", page = "GuildManager" },
		},
	},
	{
		version = "5.54.0-JuNNeZ",
		items = {
			{ text = "Use Interface Parts to choose which parts of AzeriteUI are active.", page = "Interface Parts" },
			{ text = "Hover a part to find it on screen. Switches tell you when a reload is needed.", page = "Interface Parts" },
			{ text = "Show advanced settings in Appearance to see all the tuning options.", run = OpenAppearance },
		},
	},
	{
		version = "5.53.0-JuNNeZ",
		items = {
			{ text = "Enemy Casts: a movable list of every enemy cast, with markers and who it hits. Off by default.", page = "Enemy Casts" },
			{ text = "Out of combat, click a cast in the list to target its caster; your target's cast is outlined in gold.", page = "Enemy Casts" },
			{ text = "/lock shows example casts for the list, and Preview shows them while you change it.", run = OpenMovers },
			{ text = "Every castbar now has a spark, for casts, channels and empowered spells." },
			{ text = "Choose the color and opacity of the cast overlay on unit frames.", page = "Unit Frames" },
		},
	},
	{
		version = "5.52.0-JuNNeZ",
		items = {
			{ text = "Empty frames such as your target show a preview while you move frames. The eye hides one.", run = OpenMovers },
			{ text = "Alt-click a frame in /lock or Edit Mode to select the one behind it." },
			{ text = "Frame names hide while you drag, so you can see the fit." },
			{ text = "The info bar under the minimap hides with it on Auto-Hide.", page = "Minimap" },
		},
	},
	{
		version = "5.51.0-JuNNeZ",
		items = {
			{ text = "Show guild names under players shown as names, with your own guild highlighted.", page = "Nameplates", section = L["Friendly Players"] },
			{ text = "Nameplates can show your Guild Manager nicknames and star your friends.", page = "Nameplates", section = L["Friendly Players"] },
			{ text = "A thin health bar under name-only players when their health is low.", page = "Nameplates", section = L["Friendly Players"] },
			{ text = "Guild chat nicknames now show members' current level." },
		},
	},
	{
		version = "5.50.0-JuNNeZ",
		items = {
			{ text = "Choose nameplate auras from a list, with suggestions for your class.", page = "Nameplates", section = L["Aura Filters"] },
			{ text = "Tanks: get a warning when your healer runs low on mana.", page = "Nameplates", section = L["Threat Roles"] },
			{ text = "The options are regrouped, with Nameplates in five tabs.", page = "Nameplates" },
			{ text = "Details, Zygor and Total RP 3 skins now share one page.", page = "AddOn Skins" },
			{ text = "Show enemy players you cannot attack as names only.", page = "Nameplates", section = L["Friendly Players"] },
		}
	},
	{
		version = "5.49.0-JuNNeZ",
		items = {
			{ text = "See saved nicknames in player tooltips.", page = "GuildManager" },
			{ text = "Get a chat line when a favorite comes online, and list inactive members.", page = "GuildManager" },
			{ text = "Review guild notes: matching groups hidden, suggested notes ready to use.", page = "GuildManager" },
			{ text = "Forever: merge old realm records into the live characters, with Undo.", page = "GuildManager" },
		}
	},
	{
		version = "5.48.0-JuNNeZ",
		items = {
			{ text = "Enable the optional Total RP 3 skin when TRP3 is loaded.", page = "AddOn Skins", section = "Total RP 3" },
			{ text = "Forever: the guild roster can load when the game hides realm names.", page = "GuildManager" },
			{ text = "Forever: confirm a new theme, then type /reload to apply it.", page = "Themes" },
			{ text = "A highlighted debuff on the once-only list now shows as one gold icon.", page = "Nameplates", section = L["Aura Filters"] },
		}
	},
	{
		version = "5.47.1-JuNNeZ",
		items = {
			{ text = "Dim distant enemies and keep casting enemies visible.", page = "Nameplates", section = L["Fading"] },
			{ text = "Highlight your specialization's auras or show selected spells once per plate.", page = "Nameplates", section = L["Aura Filters"] },
			{ text = "Show each enemy's contribution to Mythic+ forces.", page = "Nameplates", section = L["Mythic+"] },
			{ text = "See who interrupted an enemy cast.", page = "Nameplates", section = L["Enemy Castbars"] },
		}
	},
	{
		version = "5.46.0-JuNNeZ",
		items = {
			{ text = "Choose how friendly nameplates look in dungeons, raids and delves.", page = "Nameplates", section = L["Dungeons and Raids"] },
			{ text = "Skin Zygor's guide window: Forged, Glass or Field Journal.", page = "AddOn Skins", section = "Zygor" },
			{ text = "Let J open the guild overview, or pick a key of your own.", page = "GuildManager" },
		}
	},
	{
		version = "5.45.0-JuNNeZ",
		items = {
			{ text = "Rounded Options adds icons to tabs, headings and appearance controls.", run = OpenAppearance },
			{ text = "Guild Manager has clearer search, filters and officer navigation.", page = "GuildManager" },
			{ text = "Find your loot roll settings under Bags > Group Loot.", page = "Bags", section = L["Group Loot"] },
		}
	},
	{
		version = "5.44.0-JuNNeZ",
		items = {
			{ text = "Show group loot roll counts and hover over the buttons to see who chose them.", page = "Bags" },
			{ text = "Try the optional loot skin and sample drops in Bags, including active class-theme art.", page = "Bags" },
			{ text = "Move the loot stack with the Alerts mover in /lock or Edit Mode.", run = OpenMovers },
		}
	},
	{
		version = "5.43.0-JuNNeZ",
		items = {
			{ text = "Party cast overlays clear more reliably after casts and loading screens.", page = "Group Frames", section = L["Party Frames"] },
			{ text = "Open Guild Manager from the cog menu, sort members and save or discard draft edits.", page = "GuildManager" },
			{ text = "Apply AzeriteUI Forged (Preview) to Details windows from Themes.", page = "AddOn Skins", section = "Details" },
		}
	},
	{
		version = "5.42.0-JuNNeZ",
		items = {
			{ text = "New Guild Manager: members, main/alt links, crafting, history, follow-up and sharing. Also /azguild.", page = "GuildManager" },
			{ text = "Chattynator users: show guild nicknames (and levels) in chat.", page = "GuildManager" },
			{ text = "Forever controller mode keeps Blizzard's bars and functions, now with AzeriteUI button art.", page = "Action Bars" },
			{ text = "Turn on party targeting in Blizzard's controller settings to keep AzeriteUI party frames.", page = "Group Frames" },
			{ text = "Optional: leave the bag bar and backpack buttons to Blizzard.", page = "Bags" },
		}
	},
	{
		version = "5.41.0-JuNNeZ",
		items = {
			{ text = "Party buffs and debuffs have separate areas and independent sizes.", page = "Group Frames", section = L["Party Frames"] },
			{ text = "Hide the portrait debuff icon while keeping the dispellable-debuff highlight.", page = "Group Frames", section = L["Party Frames"] },
			{ text = "Choose range colouring and item/charge count text separately for each action bar.", page = "Action Bars" },
			{ text = "Hover nameplate aura icons to read their descriptions.", page = "Nameplates" },
			{ text = "Death Knight health-casing fitting update; the complete theme remains WIP.", page = "Themes" },
		}
	},
	{
		version = "5.40.0-JuNNeZ",
		items = {
			{ text = "Forever Rogues and Cat Druids: optional combo points on each enemy nameplate.", page = "Nameplates", section = L["Combo Points"] },
			{ text = "Set Combo point size to 50-300%; names and auras leave room automatically.", page = "Nameplates", section = L["Combo Points"] },
			{ text = "Pet and stance buttons now support hover binding in /kb and Quick Keybind Mode.", page = "Action Bars" },
			{ text = "Target castbar fallback fill and full-bar interrupt colours repaired.", page = "Unit Frames", section = L["Target"] },
		}
	},
	{
		version = "5.39.0-JuNNeZ",
		items = {
			{ text = "Greyed-out settings now explain which setting or addon makes them unavailable.", page = "Tooltips" },
			{ text = "Party dispel filters follow what you can remove, with boss and role aura handling.", page = "Group Frames", section = L["Party Frames"] },
			{ text = "Totem visibility follows Blizzard's combat display, with a fallback for competing addons.", page = "Unit Frames", section = L["Totems"] },
			{ text = "Forever combo points follow the target; Details Forged gains repaired fills and text." },
		}
	},
	{
		version = "5.38.0-JuNNeZ",
		items = {
			{ text = "Death Knight, Priest and Warlock themes are available as WIP previews.", page = "Themes" },
			{ text = "A quest item button with its own binding, quest filters and AzeriteUI artwork.", page = "Action Bars", section = L["Quest Item Button"] },
			{ text = "Healer and DPS threat roles, tank percentages and optional sound or visual warnings.", page = "Nameplates", section = L["Threat Roles"] },
			{ text = "Let Masque skin action, pet and stance buttons; reload after enabling it.", page = "Action Bars" },
			{ text = "Optional auto sell junk, auto repair and fast loot, all off by default.", page = "Bags" },
		}
	},
	{
		version = "5.37.0-JuNNeZ",
		items = {
			{
				text = "Tank mode: threat colours for tanks, the name of who a loose mob attacks, and a lost-aggro sound.",
				page = "Nameplates",
				section = L["Threat Roles"]
			},
			{
				text = "Threat percent beside your target's name while in a group.",
				page = "Unit Frames",
				section = L["Target"]
			},
			{
				text = "Friendly NPCs can show names only, with their title such as <Innkeeper>.",
				page = "Nameplates",
				section = L["Friendly NPCs"]
			},
			{
				text = "Class colour switches for enemy and friendly players, and class colours in PvP.",
				page = "Nameplates",
				section = L["Colors"]
			},
			{
				text = "Stance bar clicks cast the form once, and Import's Accept works after pasting."
			},
		}
	},
	{
		version = "5.36.0-JuNNeZ",
		items = {
			{
				text = "Hex action buttons: a new button shape, with a painted rim for each class theme.",
				page = "Action Bars"
			},
			{
				text = "Lite+ crystal and orb effects for every class (WIP), each with its own strength.",
				page = "Themes"
			},
			{
				text = "Legacy: the player mana bar no longer disappears in combat."
			},
			{
				text = "TacoTip no longer draws a second tooltip border, and Forever's minimap tracking menu works again."
			},
		}
	},
	{
		version = "5.35.0-JuNNeZ",
		items = {
			{
				text = "A raid and party panel of our own: groups, markers, ready check and leader tools.",
				page = "Group Frames",
				section = L["Raid / Party panel"]
			},
			{
				text = "Target markers lite: a small separate marker bar you arrange yourself; off by default.",
				page = "Group Frames",
				section = L["Target markers lite"]
			},
			{
				text = "Rogue and Shaman themes (WIP): early previews, still being repainted.",
				page = "Themes"
			},
			{
				text = "Something extra."
			}
		}
	},
	{
		version = "5.32.0-JuNNeZ",
		items = {
			{
				text = "Show object names: nodes and chests can name themselves again; off by default, as the game does.",
				page = "Nameplates",
				section = L["Names"]
			},
			{
				text = "Friendly NPCs follow Friendly players: Shift+V and Ctrl+V can hide NPC plates too.",
				page = "Nameplates",
				section = L["Game Settings"]
			},
			{
				text = "WoW Forever: totem timers above the cast bar, and crowd control and roots marked on auras.",
				page = "Unit Frames",
				section = L["Totems"]
			}
		}
	},
	{
		version = "5.31.0-JuNNeZ",
		items = {
			{
				text = "Warrior theme (WIP): Skyhold iron, Valarjar leather and three weapon endcaps.",
				page = "Themes"
			},
			{
				text = "Enemy castbars show who a cast is aimed at, and glow for casts at you and important ones.",
				page = "Nameplates",
				section = L["Enemy Castbars"]
			},
			{
				text = "Quest marks on nameplates, and new rules for how names are shown.",
				page = "Nameplates",
				section = L["Names"]
			},
			{
				text = "Raid frames glow for debuffs you can dispel; Retail adds totem and statue timers above the cast bar.",
				page = "Group Frames"
			}
		}
	},
	{
		version = "5.30.0-JuNNeZ",
		items = {
			{
				text = "Class endcaps now meet the health casing's lower point and resize around that join.",
				page = "Themes"
			},
			{
				text = "Druid gains Wildheart, Guardian and Moonkin endcaps; Paladin adds Silver Hand and Argent Crusade.",
				page = "Themes"
			},
			{
				text = "Flowing mana keeps your selected orb material and effects, with the bright surface line removed.",
				page = "Unit Frames",
				section = L["Player"]
			}
		}
	},
	{
		version = "5.29.0-JuNNeZ",
		items = {
			{
				text = "Use the small party frame as your player frame, with or without its portrait.",
				page = "Unit Frames",
				section = L["Player (Party Style)"]
			},
			{
				text = "Another fix for party health bars that stayed white-washed after a cast.",
			},
			{
				text = "The mana orb glides to each new value, and Flowing mana fills it with moving water.",
				page = "Unit Frames",
				section = L["Player"]
			}
		}
	},
	{
		version = "5.28.0-JuNNeZ",
		items = {
			{
				text = "The Druid theme is open for testing, with four new Lite+ effects. Feedback welcome!",
				page = "Themes"
			},
			{
				text = "Party health bars keep their class colour after a cast, and the dispel glow works in combat.",
				page = "Group Frames",
				section = L["Party Frames"]
			},
			{
				text = "Party frames now show the leader, incoming summons, members in another phase and who has aggro."
			}
		}
	},
	{
		version = "5.27.1-JuNNeZ",
		items = {
			{
				text = "The Paladin theme is open for testing, no Development Mode needed. Feedback welcome!",
				page = "Themes"
			},
			{
				text = "Anchored frames now load where you left them. If your bars moved, drag them back once in /lock.",
				run = OpenMovers,
				label = "Open /lock"
			},
			{
				text = "Reset in /lock now resets only the layout. The full reset stays under Profiles."
			}
		}
	},
	{
		version = "5.27.0-JuNNeZ",
		items = {
			{
				text = "Anchor frames to each other, and left-click a mover for its settings. Copy a layout from another profile.",
				run = OpenMovers,
				label = "Open /lock"
			},
			{
				text = "Health, power and cast pushback glide instead of jumping. Switch it off if you prefer.",
				page = "Unit Frames"
			},
			{
				text = "Lite+ offers Paladin Light for the crystal and orb, without Development Mode.",
				page = "Themes"
			},
			{
				text = "No more blocked-action errors from the world map in combat."
			}
		}
	},
	{
		version = "5.26.0-JuNNeZ",
		items = {
			{
				text = "Hide the red pushback time beside your cast bar: Show Pushback Time.",
				page = "Unit Frames",
				section = L["Castbar"]
			},
			{
				text = "Hunter and Mage themes: resize and move the cast bar's endcaps.",
				page = "Themes"
			}
		}
	},
	{
		version = "5.25.0-JuNNeZ",
		items = {
			{
				text = "Execute range has its own page: only enemies you fight, a lead before your execute, your own colours.",
				page = "Execute range"
			},
			{
				text = "Group frames can show who is Sated, and your buffs as dots in each frame's corners.",
				page = "Group Frames",
				section = L["Group Indicators"]
			},
			{
				text = "Aura Sounds: hear a sound when a buff or debuff is gained, stacks or fades (Retail).",
				page = "Aura Sounds"
			},
			{
				text = "Combat text works in dungeons again. The options window has scroll bars and section icons."
			}
		}
	},
	{
		version = "5.24.0-JuNNeZ",
		items = {
			{
				text = "Style the Assisted Highlight again: style, thickness, colour and opacity, with a preview.",
				page = "Action Bars",
				section = L["Assisted Combat Highlight"]
			},
			{
				text = "Party frames: choose how many auras per row, and party mana no longer looks full while a healer drinks.",
				page = "Group Frames",
				section = L["Party Frames"]
			},
			{
				text = "The options window has a rounded look with page icons. The old look is under Settings -> Appearance."
			},
			{
				text = "Legacy: the player frame can move to the centre while you have no target (Unit Frames -> Player).",
				page = "Unit Frames",
				section = L["Player"]
			}
		}
	},
	{
		version = "5.23.0-JuNNeZ",
		items = {
			{
				text = "Resize all of AzeriteUI at once: AzeriteUI Scale in the /lock window keeps your layout's proportions.",
				run = OpenMovers,
				label = "Open /lock"
			},
			{
				text = "Friendly players' names are no longer cut to one letter in dungeons and raids."
			},
			{
				text = "Legacy: raid role icons sit inside each frame, and spell highlights show on the buttons again."
			}
		}
	},
	{
		version = "5.22.0-JuNNeZ",
		items = {
			{
				text = "AzeriteUI's frames now show in Blizzard's Edit Mode and snap to edges, the grid and each other. /lock still works."
			},
			{
				text = "Square and Rounded buttons wear the Mage or Hunter border with those themes.",
				page = "Action Bars"
			},
			{
				text = "Mythic+: battle rez charges under the timer, and Blizzard's end banner can be hidden.",
				page = "MythicPlus"
			},
			{
				text = "Show each party member's Mythic+ rating on their frame (off by default).",
				page = "Group Frames",
				section = L["Party Frames"]
			}
		}
	},
	{
		version = "5.21.0-JuNNeZ",
		items = {
			{
				text = "This window now appears once after each update. Turn it off on the Changelog page."
			},
			{
				text = "Target auras no longer get cut off when they wrap onto more rows.",
				page = "Unit Frames",
				section = L["Target"]
			},
			{
				text = "Aura rows everywhere have even gaps, so every row lines up.",
				page = "Auras"
			},
			{
				text = "Legacy no longer draws an empty class power box for classes without one."
			}
		}
	},
	{
		version = "5.20.1-JuNNeZ",
		items = {
			{
				text = "Keybinds, stack counts and procs are visible again on Legacy action buttons.",
				run = LegacyCommand("legacy"),
				label = "/go legacy"
			},
			{
				text = "Proc Highlight style and colour now work under the Legacy HUD.",
				page = "Action Bars",
				section = L["Proc Highlight"]
			}
		}
	}
}
