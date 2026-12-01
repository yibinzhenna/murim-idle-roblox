--!strict

--[[
	Hero Signature Techniques (絕招). Pure Luau (no Roblox APIs), so tools/verify/techniques.luau runs it
	headless. One technique per hero id; BattleConfig.act (server sim) fills each hero's Inner Energy (內力)
	meter, casts at full meter and applies what `resolve` returns. Meters live in battle state only.

	To remove: delete this module and tools/verify/techniques.luau, then the `Techniques` uses in
	BattleConfig, AutoBattleService, MurimArenaUI and CombatFeelFX.
]]

export type Kind = "strike" | "sweep" | "heal" | "shield" | "stun"

export type Technique = {
	hanzi: string,
	english: string,
	kind: Kind,
	-- Multiplier: of a basic attack's damage (strike / sweep / stun), of the caster's ATK (heal / shield).
	power: number,
	energyCost: number,
}

-- The fields of a battle unit the resolver reads. It never writes to them.
export type Fighter = {
	uid: string,
	hp: number,
	maxHp: number,
	atk: number,
	def: number,
	stun: number?,
	stunGuard: number?,
}

-- `hp` is the target's HP after the server applied the result; the resolver leaves it nil.
export type Result = {
	targetId: string,
	damage: number?,
	heal: number?,
	shield: number?,
	stunTurns: number?,
	hp: number?,
}

local Techniques = {}

Techniques.ENERGY_CAP = 100
Techniques.ENERGY_PER_ATTACK = 25
Techniques.ENERGY_PER_HIT_TAKEN = 10
-- Must match BattleConfig.DAMAGE_SCALE (checked by the verifier).
Techniques.DAMAGE_SCALE = 1.8
Techniques.STUN_TURNS = 1
-- Actions a unit takes after waking before it can be stunned again, so stuns never chain.
Techniques.STUN_GUARD_TURNS = 2
Techniques.MAX_RESULTS = 10
Techniques.MAX_AMOUNT = 1e9

Techniques.KINDS = { "strike", "sweep", "heal", "shield", "stun" } :: { Kind }

local function define(hanzi: string, english: string, kind: Kind, power: number, energyCost: number): Technique
	return { hanzi = hanzi, english = english, kind = kind, power = power, energyCost = energyCost }
end

-- Names match HeroRoster.techniqueHanzi / techniqueName for roster heroes (checked by the verifier).
Techniques.ByHero = {
	-- Mount Hua
	lin_mei = define("二十四梅花", "Twenty-Four Plum Blossoms", "strike", 2, 100),
	elder_yun = define("雲海陣", "Cloud Sea Formation", "shield", 0.9, 100),
	bai_song = define("松根樁", "Pine Root Stance", "shield", 1.1, 90),
	hua_xian = define("梅雨劍陣", "Plum Rain Sword Array", "sweep", 0.7, 100),
	-- Wudang
	elder_shen = define("太極雲手", "Taiji Cloud Hands", "heal", 1, 100),
	zhang_qing = define("山門掃", "Mountain Gate Sweep", "sweep", 0.6, 90),
	song_yuan = define("北斗陣", "Big Dipper Array", "stun", 1.2, 100),
	feng_yu = define("梯雲縱", "Ladder to the Clouds", "strike", 2.2, 100),
	-- Tang Clan
	tang_lian = define("暴雨梨花", "Rain of Pear Blossoms", "sweep", 0.65, 100),
	tang_gang = define("縛鐵網", "Binding Iron Web", "stun", 1.1, 90),
	tang_yao = define("百草霧", "Hundred Herb Mist", "heal", 1.1, 100),
	tang_patriarch = define("封天武庫", "Heaven-Sealing Arsenal", "sweep", 0.75, 100),
	-- Blood Sect
	general_wei = define("血旗衝鋒", "Blood Banner Charge", "strike", 1.9, 90),
	xue_ying = define("赤月斬", "Crimson Crescent", "strike", 2.1, 100),
	mo_gu = define("白骨牢", "Bone Cage", "stun", 1.1, 90),
	xue_mo = define("血海掌", "Sea of Blood Palm", "sweep", 0.75, 100),
	-- Starter squad heroes outside the roster
	iron_monk = define("金鐘罩", "Golden Bell Guard", "shield", 1.1, 90),
	jade_archer = define("穿雲箭", "Cloud-Piercing Arrow", "strike", 2, 100),
} :: { [string]: Technique }

function Techniques.get(heroId: string?): Technique?
	return if heroId then Techniques.ByHero[heroId] else nil
end

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Meter after gaining `amount`, held inside 0..ENERGY_CAP.
function Techniques.gain(energy: number, amount: number): number
	local now = if finite(energy) then energy else 0
	local add = if finite(amount) then amount else 0
	return math.clamp(now + add, 0, Techniques.ENERGY_CAP)
end

-- Share of the meter filled, 0..1, for the client bar.
function Techniques.ratio(energy: number, energyCost: number): number
	if not finite(energy) or not finite(energyCost) or energyCost <= 0 then
		return 0
	end
	return math.clamp(energy / energyCost, 0, 1)
end

local function damage(caster: Fighter, target: Fighter, power: number, roll: number): number
	local atk = math.max(0, caster.atk)
	local def = math.max(0, target.def)
	if atk <= 0 then
		return 1
	end
	local amount = atk * atk / (atk + def) * Techniques.DAMAGE_SCALE * (0.92 + roll * 0.16) * power
	return math.clamp(math.floor(amount), 1, Techniques.MAX_AMOUNT)
end

local function lowestHp(units: { Fighter }): Fighter?
	local pick: Fighter? = nil
	for _, unit in units do
		if unit.hp > 0 and (pick == nil or unit.hp < pick.hp) then
			pick = unit
		end
	end
	return pick
end

-- What a cast does, in target order. Pure: reads its arguments, mutates nothing, and with the same `rng`
-- sequence returns the same results. `allies` includes the caster; `rng` returns a float in [0, 1).
function Techniques.resolve(
	technique: Technique,
	caster: Fighter,
	allies: { Fighter },
	enemies: { Fighter },
	rng: () -> number
): { Result }
	local results: { Result } = {}
	local kind = technique.kind
	if kind == "sweep" then
		for _, enemy in enemies do
			if enemy.hp > 0 then
				table.insert(results, { targetId = enemy.uid, damage = damage(caster, enemy, technique.power, rng()) })
			end
		end
	elseif kind == "heal" or kind == "shield" then
		local amount = math.clamp(math.floor(math.max(0, caster.atk) * technique.power), 1, Techniques.MAX_AMOUNT)
		for _, ally in allies do
			if ally.hp > 0 then
				table.insert(
					results,
					if kind == "heal"
						then { targetId = ally.uid, heal = amount }
						else { targetId = ally.uid, shield = amount }
				)
			end
		end
	elseif kind == "strike" then
		local target = lowestHp(enemies)
		if target then
			table.insert(results, { targetId = target.uid, damage = damage(caster, target, technique.power, rng()) })
		end
	else
		-- Stun: the most dangerous enemy that can still be stunned, else the most dangerous one.
		local target: Fighter? = nil
		local open = false
		for _, enemy in enemies do
			if enemy.hp > 0 then
				local free = (enemy.stun or 0) <= 0 and (enemy.stunGuard or 0) <= 0
				if target == nil or (free and not open) or (free == open and enemy.atk > target.atk) then
					target = enemy
					open = free
				end
			end
		end
		if target then
			table.insert(results, {
				targetId = target.uid,
				damage = damage(caster, target, technique.power, rng()),
				stunTurns = if open then Techniques.STUN_TURNS else nil,
			})
		end
	end
	return results
end

local function amountOf(value: any): number?
	if not finite(value) or value <= 0 then
		return nil
	end
	return math.min(math.floor(value), Techniques.MAX_AMOUNT)
end

-- Client side: a technique event's `results` as they arrived over the remote, reduced to well-formed
-- entries with clamped numbers. Anything malformed is dropped.
function Techniques.sanitizeResults(raw: any): { Result }
	local clean: { Result } = {}
	if type(raw) ~= "table" then
		return clean
	end
	for index = 1, Techniques.MAX_RESULTS do
		local entry = raw[index]
		if type(entry) ~= "table" then
			break
		end
		if type(entry.targetId) == "string" then
			local stun = amountOf(entry.stunTurns)
			table.insert(clean, {
				targetId = entry.targetId,
				damage = amountOf(entry.damage),
				heal = amountOf(entry.heal),
				shield = amountOf(entry.shield),
				stunTurns = if stun then math.min(stun, Techniques.STUN_TURNS) else nil,
				hp = if finite(entry.hp) then math.clamp(entry.hp, 0, Techniques.MAX_AMOUNT) else nil,
			})
		end
	end
	return clean
end

return Techniques
