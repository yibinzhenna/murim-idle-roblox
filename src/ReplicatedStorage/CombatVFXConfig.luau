--!strict

--[[
	Visual language for arena combat effects (rendered by StarterPlayerScripts/CombatVFX).
	Pure data: faction-themed technique styles, CRIT / ultimate callouts and timing caps that keep the
	courtyard calm (ink, jade, lacquer, muted gold) instead of noisy particle spam.
]]

local HeroRoster = require(script.Parent.HeroRoster)

export type Shape = "arc" | "palm" | "burst" | "cleave" | "slash"

export type Style = {
	id: string,
	school: string,
	technique: string,
	techniqueHanzi: string,
	glyph: string,
	shape: Shape,
	-- Main stroke colour, its softer trailing edge, and the hit-flash ring colour.
	arc: Color3,
	edge: Color3,
	flash: Color3,
	-- Stroke thickness and arc diameter in field pixels (before speed scaling).
	thickness: number,
	size: number,
	-- Degrees the arc sweeps through while fading.
	sweep: number,
}

export type Callout = {
	text: string,
	glyph: string,
	color: Color3,
	stroke: Color3,
}

local rgb = Color3.fromRGB

local CombatVFXConfig = {}

CombatVFXConfig.Palette = {
	Parchment = rgb(247, 231, 196),
	ParchmentDeep = rgb(234, 213, 168),
	Lacquer = rgb(58, 30, 20),
	Crimson = rgb(185, 55, 40),
	CrimsonDeep = rgb(142, 42, 31),
	Gold = rgb(224, 176, 74),
	GoldPale = rgb(244, 220, 150),
	Cream = rgb(255, 246, 224),
}

CombatVFXConfig.Styles = {
	mountHua = {
		id = "mountHua",
		school = "Mount Hua",
		technique = "Plum Blossom Sword",
		techniqueHanzi = "梅花劍",
		glyph = "華",
		shape = "arc",
		arc = rgb(126, 196, 160),
		edge = rgb(232, 244, 230),
		flash = rgb(170, 220, 190),
		thickness = 3,
		size = 96,
		sweep = 70,
	},
	wudang = {
		id = "wudang",
		school = "Wudang",
		technique = "Taiji Azure Palm",
		techniqueHanzi = "太極掌",
		glyph = "武",
		shape = "palm",
		arc = rgb(112, 156, 204),
		edge = rgb(222, 234, 246),
		flash = rgb(160, 196, 230),
		thickness = 3,
		size = 84,
		sweep = 0,
	},
	tang = {
		id = "tang",
		school = "Tang Clan",
		technique = "Ink Needle Rain",
		techniqueHanzi = "墨針雨",
		glyph = "唐",
		shape = "burst",
		arc = rgb(126, 96, 150),
		edge = rgb(46, 38, 34),
		flash = rgb(170, 146, 190),
		thickness = 2,
		size = 64,
		sweep = 0,
	},
	generalWei = {
		id = "generalWei",
		school = "General Wei",
		technique = "Crimson Halberd Cleave",
		techniqueHanzi = "赤戟斬",
		glyph = "衛",
		shape = "cleave",
		arc = rgb(196, 70, 52),
		edge = rgb(228, 186, 98),
		flash = rgb(232, 190, 110),
		thickness = 5,
		size = 120,
		sweep = 90,
	},
	bloodSect = {
		id = "bloodSect",
		school = "Blood Sect",
		technique = "Crimson Shadow Slash",
		techniqueHanzi = "血影斬",
		glyph = "血",
		shape = "slash",
		arc = rgb(128, 30, 28),
		edge = rgb(62, 18, 16),
		flash = rgb(170, 60, 52),
		thickness = 4,
		size = 104,
		sweep = 0,
	},
	wanderer = {
		id = "wanderer",
		school = "Wandering Blade",
		technique = "Rough Saber Cut",
		techniqueHanzi = "亂刀斬",
		glyph = "刀",
		shape = "arc",
		arc = rgb(201, 180, 146),
		edge = rgb(240, 228, 204),
		flash = rgb(201, 158, 82),
		thickness = 3,
		size = 88,
		sweep = 50,
	},
} :: { [string]: Style }

CombatVFXConfig.Callouts = {
	crit = {
		text = "CRIT",
		glyph = "會心",
		color = rgb(255, 212, 77),
		stroke = rgb(58, 30, 20),
	},
	ultimate = {
		text = "ULTIMATE",
		glyph = "奧義",
		color = rgb(255, 246, 224),
		stroke = rgb(142, 42, 31),
	},
} :: { [string]: Callout }

CombatVFXConfig.Timing = {
	SLASH_SECONDS = 0.3,
	FLASH_SECONDS = 0.26,
	NUMBER_SECONDS = 0.7,
	BANNER_SECONDS = 1.3,
	TECHNIQUE_TAG_SECONDS = 0.9,
	-- Real seconds between crit technique tags so 3x speed never stacks them.
	TECHNIQUE_TAG_COOLDOWN = 2.5,
	-- Effects never shrink below this fraction of their 1x duration, so 3x stays readable.
	MIN_DURATION_SCALE = 0.45,
	-- Combat juice. Hit-stop freezes fighter tweens; shake nudges the arena root by a few pixels.
	HIT_STOP_CRIT_SECONDS = 0.06,
	HIT_STOP_BOSS_SECONDS = 0.1,
	SHAKE_SECONDS = 0.24,
	SHAKE_BOSS_PIXELS = 5,
	SHAKE_KILL_PIXELS = 8,
	CALLOUT_SECONDS = 0.9,
	-- Real seconds between hero crit callouts; skill callouts always show.
	CALLOUT_COOLDOWN = 2.5,
	DISSOLVE_SECONDS = 0.32,
}

-- Local player attribute that turns off screen shake, banner slides and white flashes. Roblox's own
-- GuiService.ReducedMotionEnabled setting is honoured as well.
CombatVFXConfig.REDUCE_MOTION_ATTRIBUTE = "ReduceMotion"
-- Ink blots shared by every dissolve puff; a puff that finds the pool empty is skipped.
CombatVFXConfig.PUFF_POOL_SIZE = 16
CombatVFXConfig.PUFF_BLOTS = 4

-- Hard caps that keep multi-hit skills and 3x speed from flooding the field.
CombatVFXConfig.MAX_ACTIVE_EFFECTS = 18
CombatVFXConfig.MAX_ARCS_PER_ACTION = 5

-- Arena palette faction (BattleConfig / LineupBattleSquad) -> style.
CombatVFXConfig.FACTION_STYLE = {
	jade = "mountHua",
	azure = "wudang",
	ink = "tang",
	violet = "tang",
	crimson = "generalWei",
	gold = "generalWei",
	blood = "bloodSect",
	bandit = "wanderer",
} :: { [string]: string }

-- HeroRoster faction -> style; roster heroes resolve here before the palette fallback.
CombatVFXConfig.ROSTER_STYLE = {
	MountHua = "mountHua",
	Wudang = "wudang",
	Tang = "tang",
	Blood = "bloodSect",
} :: { [string]: string }

-- Named units whose palette colour would otherwise pick the wrong school.
CombatVFXConfig.NAME_STYLE = {
	["General Wei"] = "generalWei",
} :: { [string]: string }

function CombatVFXConfig.resolveStyle(faction: string?, heroId: string?, name: string?): Style
	local styles = CombatVFXConfig.Styles
	if name and CombatVFXConfig.NAME_STYLE[name] then
		return styles[CombatVFXConfig.NAME_STYLE[name]]
	end
	local hero = if heroId then HeroRoster.getHero(heroId) else nil
	if hero and CombatVFXConfig.ROSTER_STYLE[hero.faction] then
		return styles[CombatVFXConfig.ROSTER_STYLE[hero.faction]]
	end
	local styleId = if faction then CombatVFXConfig.FACTION_STYLE[faction] else nil
	return styles[styleId or "wanderer"] or styles.wanderer
end

export type Technique = { hanzi: string, english: string }

-- Technique shown by the callout banner: the roster hero's own signature move, else the school's.
function CombatVFXConfig.resolveTechnique(style: Style, heroId: string?): Technique
	local hero = if heroId then HeroRoster.getHero(heroId) else nil
	if hero then
		return { hanzi = hero.techniqueHanzi, english = hero.techniqueName }
	end
	return { hanzi = style.techniqueHanzi, english = style.technique }
end

-- Seconds an effect lasts at the given battle speed, floored so fast battles stay legible.
function CombatVFXConfig.duration(seconds: number, speed: number): number
	local scale = math.max(1 / math.max(speed, 1), CombatVFXConfig.Timing.MIN_DURATION_SCALE)
	return seconds * scale
end

return CombatVFXConfig
