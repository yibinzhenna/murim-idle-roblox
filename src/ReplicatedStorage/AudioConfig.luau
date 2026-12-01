--!strict

--[[
	Murim audio tuning: one calm ambient BGM loop plus short SFX cues, all played client-side by
	AudioManager.client. Any client script can request a cue with `AudioConfig.cue("sword_hit")`, which
	fires the local BindableEvent ReplicatedStorage.MurimAudioCue; unknown names are ignored.

	Asset ids: `id` accepts "rbxassetid://123", "rbxasset://sounds/x.wav" or a bare number; an empty or
	malformed id falls back along `fallback` (or stays silent). To swap in uploaded sounds without code,
	put a Sound named after a cue (or "bgm") in SoundService.MurimAudio; its SoundId and Volume win.
	AudioManager preloads every id once and silently disables any that fail to load.

	Background music: when no BGM track is set (or it fails to load) AudioManager plays the AMBIENT
	fallback, a slow generative D-major-pentatonic guzheng / bamboo-chime phrase played on a built-in
	`rbxasset://sounds/` tone through soft EQ and temple reverb. Setting `BGM.id` (or authoring
	SoundService.MurimAudio.bgm) crossfades to that track instead; a Sound named "bgm_pluck" there
	swaps the fallback's pluck sample (e.g. one uploaded guzheng note, recorded at D).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Cue = {
	id: string,
	volume: number,
	pitch: number,
	jitter: boolean,
	minInterval: number,
	maxVoices: number,
	fallback: string?,
}

export type Bgm = {
	id: string,
	volume: number,
	fadeSeconds: number,
}

export type Ambient = {
	enabled: boolean,
	-- Pluck candidates; the first one that preloads is used.
	samples: { string },
	-- PlaybackSpeed that sounds the scale root (D); notes are equal-tempered ratios above it.
	rootPlaybackSpeed: number,
	-- Semitones above the root: D4 E4 F#4 A4 B4 D5 E5 F#5.
	scale: { number },
	volume: number,
	noteVolume: number,
	fadeSeconds: number,
	startDelay: number,
	phraseMinNotes: number,
	phraseMaxNotes: number,
	noteGapMin: number,
	noteGapMax: number,
	restMin: number,
	restMax: number,
	graceChance: number,
	harmonyChance: number,
	droneChance: number,
	-- Soft high cut + long, quiet reverb tail so the tone reads as a plucked string, not a beep.
	eqLowGain: number,
	eqMidGain: number,
	eqHighGain: number,
	reverbDecay: number,
	reverbWet: number,
	reverbDry: number,
}

local AudioConfig = {}

AudioConfig.CUE_EVENT = "MurimAudioCue"
AudioConfig.OVERRIDE_FOLDER = "MurimAudio"
AudioConfig.SFX_MUTED_ATTRIBUTE = "MurimAudioSFXMuted"
AudioConfig.BGM_MUTED_ATTRIBUTE = "MurimAudioBGMMuted"
-- GuiButtons may set this attribute to a cue name, or to "none" to stay silent on click.
AudioConfig.BUTTON_CUE_ATTRIBUTE = "AudioCue"

AudioConfig.MAX_VOLUME = 0.6
AudioConfig.PITCH_JITTER_MIN = 0.94
AudioConfig.PITCH_JITTER_MAX = 1.06
AudioConfig.POOL_SIZE = 8
-- Global ceiling across all SFX so 3x battles never stack into a wall of sound.
AudioConfig.MAX_SFX_PER_SECOND = 12
AudioConfig.MAX_FALLBACK_DEPTH = 3

-- Paste a calm guzheng / guqin loop here (an id you uploaded or one licensed to your experience, e.g.
-- "rbxassetid://123") or author SoundService.MurimAudio.bgm. While empty, or if it fails to load, the
-- AMBIENT pentatonic fallback below plays instead.
AudioConfig.BGM = {
	id = "",
	volume = 0.18,
	fadeSeconds = 2.5,
} :: Bgm

AudioConfig.AMBIENT_OVERRIDE = "bgm_pluck"

AudioConfig.AMBIENT = {
	enabled = true,
	samples = { "rbxasset://sounds/electronicpingshort.wav" },
	rootPlaybackSpeed = 0.5,
	scale = { 0, 2, 4, 7, 9, 12, 14, 16 },
	volume = 0.32,
	noteVolume = 0.55,
	fadeSeconds = 4,
	startDelay = 1.2,
	phraseMinNotes = 3,
	phraseMaxNotes = 6,
	noteGapMin = 0.9,
	noteGapMax = 1.7,
	restMin = 3.5,
	restMax = 7,
	graceChance = 0.18,
	harmonyChance = 0.22,
	droneChance = 0.45,
	eqLowGain = 2,
	eqMidGain = -2,
	eqHighGain = -18,
	reverbDecay = 5,
	reverbWet = -3,
	reverbDry = -6,
} :: Ambient

local function cue(id: string, volume: number, minInterval: number, maxVoices: number, extra: { [string]: any }?): Cue
	local options: { [string]: any } = extra or {}
	return {
		id = id,
		volume = volume,
		pitch = if type(options.pitch) == "number" then options.pitch else 1,
		jitter = options.jitter ~= false,
		minInterval = minInterval,
		maxVoices = maxVoices,
		fallback = if type(options.fallback) == "string" then options.fallback else nil,
	}
end

AudioConfig.Cues = {
	ui_click = cue("rbxasset://sounds/clickfast.wav", 0.22, 0.06, 2),
	scroll_open = cue("", 0.2, 0.25, 1, { fallback = "ui_click", pitch = 0.82 }),
	sword_hit = cue("rbxasset://sounds/swordslash.wav", 0.16, 0.09, 3),
	crit_hit = cue("rbxasset://sounds/swordlunge.wav", 0.22, 0.18, 2, { fallback = "sword_hit" }),
	boss_clear = cue("", 0.3, 2, 1, { fallback = "summon_reveal", pitch = 0.88, jitter = false }),
	summon_reveal = cue("rbxasset://sounds/unsheath.wav", 0.26, 0.15, 2),
	loot_collect = cue("", 0.24, 0.4, 1, { fallback = "ui_click", pitch = 1.18 }),
	breakthrough = cue("", 0.3, 2, 1, { fallback = "summon_reveal", pitch = 0.8, jitter = false }),
	-- TODO(audio): no verified Roblox library id yet. An id of 0 is silent (normalizeId rejects it), so
	-- these three cues play nothing until a real id is pasted here or a Sound named after the cue is
	-- authored in SoundService.MurimAudio. They deliberately have no fallback.
	gong = cue("0", 0.34, 1.5, 1, { jitter = false }),
	thunder = cue("0", 0.3, 0.35, 2, { pitch = 0.92 }),
	crit_impact = cue("0", 0.24, 0.12, 2),
	-- TODO(audio): prologue cinematic hooks (see Shared/PrologueTimeline.Sfx). Id 0 = silent until a real
	-- asset id is pasted here or a Sound of the same name is authored in SoundService.MurimAudio.
	prologue_ink_drop = cue("0", 0.22, 0.2, 1, { jitter = false }), -- TODO: one water/ink drop
	prologue_cup_shatter = cue("0", 0.3, 0.5, 1, { jitter = false }), -- TODO: porcelain cup shattering
	prologue_blade = cue("0", 0.3, 0.5, 1, { jitter = false }), -- TODO: single blade strike / stab
	prologue_paper_tear = cue("0", 0.3, 0.5, 1, { jitter = false }), -- TODO: long paper tear
	prologue_heartbeat = cue("0", 0.28, 0.3, 1, { jitter = false }), -- TODO: one low heartbeat thump
	prologue_title_slam = cue("0", 0.34, 1, 1, { jitter = false }), -- TODO: taiko / gong hit for the title
} :: { [string]: Cue }

function AudioConfig.normalizeId(value: unknown): string?
	if type(value) == "number" then
		return if value > 0 and value % 1 == 0 then `rbxassetid://{value}` else nil
	end
	if type(value) ~= "string" then
		return nil
	end
	local id = string.gsub(value, "^%s+", "")
	id = string.gsub(id, "%s+$", "")
	-- Asset id 0 is the "not chosen yet" placeholder: treated as no sound at all.
	local digits = string.match(id, "^%d+$") or string.match(id, "^rbxassetid://(%d+)$")
	if digits then
		return if string.match(digits, "[1-9]") then `rbxassetid://{digits}` else nil
	end
	if string.match(id, "^rbxasset://[%w_%-%./]+$") then
		return id
	end
	return nil
end

function AudioConfig.clampVolume(value: unknown): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(value, 0, AudioConfig.MAX_VOLUME)
end

-- Follows the fallback chain until a usable id is found. Returns the asking cue's own settings.
function AudioConfig.resolve(name: string, override: ((string) -> string?)?): (Cue?, string?)
	local settings = AudioConfig.Cues[name]
	if not settings then
		return nil, nil
	end
	local current: string? = name
	local seen: { [string]: boolean } = {}
	for _ = 1, AudioConfig.MAX_FALLBACK_DEPTH + 1 do
		if not current or seen[current] then
			break
		end
		local step = current :: string
		seen[step] = true
		local entry = AudioConfig.Cues[step]
		if not entry then
			break
		end
		local id = (if override then override(step) else nil) or AudioConfig.normalizeId(entry.id)
		if id then
			return settings, id
		end
		current = entry.fallback
	end
	return settings, nil
end

local cueEvent: BindableEvent? = nil

-- Client-only local BindableEvent; created on first use by either AudioManager or a cue sender.
function AudioConfig.getCueEvent(): BindableEvent?
	if cueEvent and cueEvent.Parent then
		return cueEvent
	end
	if not RunService:IsClient() then
		return nil
	end
	local existing = ReplicatedStorage:FindFirstChild(AudioConfig.CUE_EVENT)
	if existing and existing:IsA("BindableEvent") then
		cueEvent = existing
		return existing
	end
	if existing then
		return nil
	end
	local created = Instance.new("BindableEvent")
	created.Name = AudioConfig.CUE_EVENT
	created.Parent = ReplicatedStorage
	cueEvent = created
	return created
end

function AudioConfig.cue(name: string)
	if AudioConfig.Cues[name] == nil then
		return
	end
	local event = AudioConfig.getCueEvent()
	if event then
		event:Fire(name)
	end
end

return AudioConfig
