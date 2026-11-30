--[[
	IdentityService — "Dais ng Kapalaran" (Dice of Fortune).

	FIRST LOGIN: the server rolls 2d6 for each metric (Yaman, Swerte, Galing/DNA).
	The sum sets the tier. It also picks a natural talent, the province you came
	from, and your parents' jobs (they stay in the province, seen only through texts).

	EVERY NEW (real) DAY YOU LOG IN: you pick ONE metric and roll 2d6 again
	(+ bonuses from your login streak and the Pinagpala perk). If the roll lands in a
	higher tier than yours, that metric goes up ONE tier. It never goes down.
	The same roll sets today's luck (Config.DailyLuck), which changes jeep-ride events
	and the LTO exam.

	Rolls happen on the server and are saved, so rejoining never re-rolls.
	The client only animates the dice.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Remotes = require(script.Parent.Remotes)

local IdentityService = {}

local rng = Random.new()

local function rollDice(): { number }
	local dice = {}
	for i = 1, Config.Dice.count do
		dice[i] = rng:NextInteger(1, Config.Dice.sides)
	end
	return dice
end

local function sum(dice: { number }): number
	local total = 0
	for _, d in dice do
		total += d
	end
	return total
end

-- Real-world day number (UTC). A "new day" means you can roll again.
function IdentityService.today(): number
	return math.floor(os.time() / 86400)
end

function IdentityService.roll()
	local identity = {}
	local shown = {}
	for _, metric in Config.MetricOrder do
		local dice = rollDice()
		identity[metric] = Config.tierFromSum(sum(dice))
		table.insert(shown, table.concat(dice, ","))
	end
	identity.Talent = Config.SkillOrder[rng:NextInteger(1, #Config.SkillOrder)]
	identity.Province = Config.ProvinceOrder[rng:NextInteger(1, #Config.ProvinceOrder)]
	local jobs = Config.ParentJobs[identity.Yaman]
	local a = rng:NextInteger(1, #jobs)
	local b = (a % #jobs) + 1
	identity.Papa, identity.Mama = jobs[a], jobs[b]
	-- the dice faces, so the client can show exactly what was rolled ("3,4|5,1|6,6")
	identity.FirstDice = table.concat(shown, "|")
	return identity
end

-- Validates a saved identity table; returns nil if anything is off (so we re-roll).
function IdentityService.sanitize(data: any)
	if type(data) ~= "table" then
		return nil
	end
	for _, metric in Config.MetricOrder do
		local tier = data[metric]
		if type(tier) ~= "number" or tier < 1 or tier > 3 then
			return nil
		end
	end
	if not Config.Skills[data.Talent] or not Config.Professions[data.Papa] or not Config.Professions[data.Mama] then
		return nil
	end
	if not Config.Provinces[data.Province] then
		-- saves from before the beta had a hometown instead of a province
		data.Province = Config.ProvinceOrder[rng:NextInteger(1, #Config.ProvinceOrder)]
	end
	return data
end

function IdentityService.apply(player: Player, identity)
	for _, metric in Config.MetricOrder do
		player:SetAttribute(metric, identity[metric])
	end
	player:SetAttribute("Talent", identity.Talent)
	player:SetAttribute("Province", identity.Province)
	player:SetAttribute("Papa", identity.Papa)
	player:SetAttribute("Mama", identity.Mama)
	player:SetAttribute("FirstDice", identity.FirstDice)
end

function IdentityService.collect(player: Player)
	local identity = {}
	for _, metric in Config.MetricOrder do
		identity[metric] = player:GetAttribute(metric)
	end
	identity.Talent = player:GetAttribute("Talent")
	identity.Province = player:GetAttribute("Province")
	identity.Papa = player:GetAttribute("Papa")
	identity.Mama = player:GetAttribute("Mama")
	identity.FirstDice = player:GetAttribute("FirstDice")
	return IdentityService.sanitize(identity)
end

-- Bonus added to the daily roll: login streak + Pinagpala perk.
function IdentityService.diceBonus(player: Player): number
	local bonus = 0
	local streak = player:GetAttribute("LoginStreak") or 0
	for _, step in Config.Dice.streakBonus do
		if streak >= step.days then
			bonus = step.bonus
		end
	end
	for perkId, perk in Config.Perks do
		if perk.diceBonus and player:GetAttribute("Perk_" .. perkId) then
			bonus += perk.diceBonus
		end
	end
	return bonus
end

-- Today's luck table for a player (defaults to an ordinary day).
function IdentityService.luck(player: Player)
	return Config.dailyLuck(player:GetAttribute("LuckToday"))
end

-- Called on join, after the save is applied: is a daily roll waiting?
function IdentityService.checkDaily(player: Player)
	local last = player:GetAttribute("LastRollDay") or 0
	if player:GetAttribute("IdentitySeen") and last < IdentityService.today() then
		player:SetAttribute("DailyRollReady", true)
	end
end

local function dailyRoll(player: Player, metric: any)
	if not player:GetAttribute("DailyRollReady") or not Config.Metrics[metric] then
		return nil
	end
	player:SetAttribute("DailyRollReady", false)

	local today = IdentityService.today()
	local last = player:GetAttribute("LastRollDay") or 0
	local streak = if last == today - 1 then (player:GetAttribute("LoginStreak") or 0) + 1 else 1
	player:SetAttribute("LoginStreak", streak)
	player:SetAttribute("LastRollDay", today)

	local dice = rollDice()
	local bonus = IdentityService.diceBonus(player)
	local total = sum(dice) + bonus
	local oldTier = player:GetAttribute(metric) or 2
	local newTier = oldTier
	if Config.tierFromSum(total) > oldTier then
		newTier = oldTier + 1
		player:SetAttribute(metric, newTier)
	end
	player:SetAttribute("LuckToday", total)

	local luck = Config.dailyLuck(total)
	if luck.bonusPesos then
		player:SetAttribute("Pesos", (player:GetAttribute("Pesos") or 0) + luck.bonusPesos)
	end

	task.delay(5, function()
		if not player.Parent then
			return
		end
		local m = Config.Metrics[metric]
		if newTier > oldTier then
			Remotes.notify(player, string.format("%s Umangat ang %s mo: %s na!", m.icon, m.label, Config.tierLabel(metric, newTier)), "good")
		end
		Remotes.notify(player, luck.icon .. " " .. luck.label .. ": " .. luck.text, if total >= 10 then "good" else "info")
	end)

	return {
		dice = dice,
		bonus = bonus,
		total = total,
		metric = metric,
		oldTier = oldTier,
		newTier = newTier,
		streak = streak,
		luck = luck.label,
		luckIcon = luck.icon,
	}
end

-- Story messages from the (unseen) parents right after the first roll.
local function introStory(player: Player)
	local yaman = player:GetAttribute("Yaman") or 2
	local province = Config.Provinces[player:GetAttribute("Province")]
	local papa = Config.Professions[player:GetAttribute("Papa")]
	local mama = Config.Professions[player:GetAttribute("Mama")]
	Remotes.notify(player, string.format("%s Lumuwas ka galing %s para mag-adulting sa %s. Si Papa ay %s, si Mama ay %s.",
		province and province.icon or "🧳", province and province.name or "probinsya", Config.CityName,
		papa.label:lower(), mama.label:lower()), "info")
	task.wait(3)
	Remotes.notify(player, Config.ParentIntro[yaman], "info")
	task.wait(3)
	if not player:GetAttribute("Profession") then
		Remotes.notify(player, "💼 Wala ka pang trabaho. Pumunta sa PESO Office para mag-apply! Tingnan ang 📋 Hamon para sa mga dapat gawin.", "warn")
	end
end

-- Morning "padala" from parents, scaled by Yaman.
function IdentityService.morningAllowance(player: Player)
	local yaman = player:GetAttribute("Yaman") or 2
	local amount = Config.YamanEffects.dailyAllowance[yaman] or 0
	if amount > 0 then
		player:SetAttribute("Pesos", (player:GetAttribute("Pesos") or 0) + amount)
		local who = if math.random() < 0.5 then "Papa" else "Mama"
		Remotes.notify(player, string.format("📱 %s: Nagpadala ako ng %s pang-gastos mo. Ingat, anak!", who, Util.formatPesos(amount)), "good")
	elseif math.random() < 0.35 then
		Remotes.notify(player, "📱 Mama: Anak, kumusta ka na? Pasensya na at wala kaming maipadala ngayon.", "info")
	end
end

function IdentityService.init()
	Remotes.IdentitySeen.OnServerEvent:Connect(function(player)
		if player:GetAttribute("IdentitySeen") then
			return
		end
		player:SetAttribute("IdentitySeen", true)
		player:SetAttribute("LastRollDay", IdentityService.today())
		player:SetAttribute("LoginStreak", 1)
		task.spawn(introStory, player)
	end)
	Remotes.RollDaily.OnServerInvoke = dailyRoll
end

return IdentityService
