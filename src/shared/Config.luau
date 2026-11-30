--[[
	Config — every tunable number, action, piece of furniture and NPC lives here.
	Both server and client read this module, so UI text always matches game rules.

	Need values run 0..100 where HIGHER IS BETTER (100 = fully satisfied).
]]

local C = Color3.fromRGB

local Config = {}

Config.GameName = "Bahay Buhay"
Config.Version = "0.4.0-beta"
Config.CityName = "Kalakhang Maynila" -- Metro Manila: the one big city; its districts are in Config.Cities

Config.StartingPesos = 1000 -- "puhunan" for new players
Config.DayLengthMinutes = 14 -- real-time minutes per in-game day
Config.StartClockTime = 7 -- 7:00 AM
Config.MorningHour = 6 -- bills are collected and a new "Araw" begins
Config.AutosaveSeconds = 120
Config.DataStoreName = "BahayBuhay_v1"

Config.WalkSpeed = 16
Config.TiredWalkSpeed = 9

-- Building
Config.LotHalfSize = 27 -- furniture must be within ±27 studs of the lot centre
Config.MaxBuildHeight = 14
Config.MaxFurniturePerLot = 40
Config.SellRefund = 0.6

-- Bills ("Bayarin sa kuryente at tubig") charged every morning
Config.BillBase = 25
Config.BillPerFurniture = 5
-- Daily upa (rent) depends on the district you live in: see Config.Cities[..].rent
Config.CarUpkeepPerDay = 40 -- gasolina at rehistro, per owned car
Config.MoveFee = 500 -- lipat-bahay fee after your first, free, choice of district

--------------------------------------------------------------------------
-- NEEDS
--------------------------------------------------------------------------
Config.NeedOrder = { "Hunger", "Energy", "Hygiene", "Fun", "Social", "Bladder" }

Config.Needs = {
	Hunger = {
		label = "Kabusugan",
		english = "Hunger",
		icon = "🍚",
		decayPerMinute = 11,
		color = C(242, 153, 74),
		lowText = "Kumakalam na ang sikmura mo! Kumain ka na.",
	},
	Energy = {
		label = "Lakas",
		english = "Energy",
		icon = "⚡",
		decayPerMinute = 7,
		color = C(250, 210, 70),
		lowText = "Antok na antok ka na. Matulog ka muna.",
	},
	Hygiene = {
		label = "Kalinisan",
		english = "Hygiene",
		icon = "🧼",
		decayPerMinute = 6,
		color = C(110, 190, 240),
		lowText = "Medyo amoy-araw ka na... Maligo ka na!",
	},
	Fun = {
		label = "Saya",
		english = "Fun",
		icon = "🎉",
		decayPerMinute = 9,
		color = C(235, 110, 180),
		lowText = "Nabo-bore ka na. Maglibang ka naman!",
	},
	Social = {
		label = "Pakikisama",
		english = "Social",
		icon = "💬",
		decayPerMinute = 7,
		color = C(150, 120, 240),
		lowText = "Nalulungkot ka. Makipagkwentuhan ka sa kapitbahay!",
	},
	Bladder = {
		label = "Banyo",
		english = "Bladder",
		icon = "🚽",
		decayPerMinute = 14,
		color = C(120, 210, 150),
		lowText = "Ihing-ihi ka na! Hanapin ang CR!",
	},
}

-- Mood is derived from the average of all needs. payMult scales job income.
Config.Moods = {
	{ min = 75, label = "Masayang-masaya", color = C(80, 220, 120), payMult = 1.2 },
	{ min = 55, label = "Ayos lang", color = C(190, 230, 90), payMult = 1.0 },
	{ min = 35, label = "Medyo malungkot", color = C(245, 180, 60), payMult = 0.9 },
	{ min = -1, label = "Pagod at stressed", color = C(235, 80, 70), payMult = 0.75 },
}

function Config.getMood(average: number)
	for _, mood in Config.Moods do
		if average >= mood.min then
			return mood
		end
	end
	return Config.Moods[#Config.Moods]
end

--------------------------------------------------------------------------
-- SKILLS (Kasanayan)
--------------------------------------------------------------------------
Config.SkillOrder = {
	"Pagluluto", "Pagkanta", "Basketball", "Pangingisda", "Pagmamaneho", "Pagtitinda",
	"Pagsasaka", "Pagkakarpintero", "Komunikasyon",
}
Config.Skills = {
	Pagluluto = { label = "Pagluluto", english = "Cooking", icon = "🍳" },
	Pagkanta = { label = "Pagkanta", english = "Singing", icon = "🎤" },
	Basketball = { label = "Basketball", english = "Basketball", icon = "🏀" },
	Pangingisda = { label = "Pangingisda", english = "Fishing", icon = "🎣" },
	Pagmamaneho = { label = "Pagmamaneho", english = "Driving", icon = "🚌" },
	Pagtitinda = { label = "Pagtitinda", english = "Selling", icon = "🧺" },
	Pagsasaka = { label = "Pagsasaka", english = "Farming", icon = "🌾" },
	Pagkakarpintero = { label = "Pagkakarpintero", english = "Construction", icon = "🔨" },
	Komunikasyon = { label = "Komunikasyon", english = "Communication", icon = "🎧" },
}
Config.XpPerLevel = 25
Config.MaxSkillLevel = 10
Config.SkillEffectBonus = 0.06 -- +6% need gain per level on skillBoost actions
Config.SkillPayBonus = 0.08 -- +8% pay per level on payBoost jobs

function Config.skillLevel(xp: number?)
	return math.min(Config.MaxSkillLevel, math.floor((xp or 0) / Config.XpPerLevel))
end

--------------------------------------------------------------------------
-- RELATIONSHIPS (Relasyon)
--------------------------------------------------------------------------
Config.RelationshipLevels = {
	{ min = 85, label = "Parang Kapamilya" },
	{ min = 60, label = "Matalik na Kaibigan" },
	{ min = 30, label = "Kaibigan" },
	{ min = 10, label = "Kakilala" },
	{ min = -1, label = "Hindi pa Kilala" },
}
Config.RelationshipDailyDecay = 2

function Config.relationshipLabel(value: number?)
	value = value or 0
	for _, level in Config.RelationshipLevels do
		if value >= level.min then
			return level.label
		end
	end
	return Config.RelationshipLevels[#Config.RelationshipLevels].label
end

--------------------------------------------------------------------------
-- ACTIONS
--	label         : menu text
--	verb          : progress-bar text while doing it
--	bubble        : emoji thought-bubble shown over the head
--	duration      : seconds
--	cost / pay    : pesos spent up-front / earned over the duration
--	effects       : total need change over the full duration
--	pose          : "stand" (default) or "lie"
--	hours         : {open, close} in-game hours when the action is allowed
--	skill/skillXp : skill trained and xp gained for a full run
--	skillBoost    : positive effects scale with the skill level
--	payBoost      : pay scales with the skill level
--	socialNearby  : extra Social gained if another player is within 18 studs
--	relationship  : relationship points with the NPC on completion
--	doneMessages  : one is picked at random when finished
--	doneHook      : special completion logic ("VideokeScore", "Fishing")
--------------------------------------------------------------------------
Config.Actions = {
	-- Tulugan
	Matulog = { label = "Matulog", verb = "Natutulog", bubble = "💤", duration = 30, pose = "lie",
		effects = { Energy = 85 }, doneMessages = { "Ang sarap ng tulog mo!" } },
	MatulogKama = { label = "Matulog sa kama", verb = "Natutulog", bubble = "💤", duration = 30, pose = "lie",
		effects = { Energy = 100, Fun = 5 }, doneMessages = { "Gising na! Ang himbing ng tulog mo." } },
	Idlip = { label = "Umidlip", verb = "Umiidlip", bubble = "😴", duration = 12, pose = "lie",
		effects = { Energy = 30 } },
	Nahimatay = { label = "Bumagsak sa pagod", verb = "Nakatulog sa sahig", bubble = "😵", duration = 15, pose = "lie",
		effects = { Energy = 35, Fun = -10, Hygiene = -5 }, special = true },

	-- Kusina
	LutoSinangag = { label = "Magluto ng Sinangag at Itlog", verb = "Nagluluto ng sinangag", bubble = "🍳", duration = 8,
		cost = 30, effects = { Hunger = 40 }, skill = "Pagluluto", skillXp = 3, skillBoost = true,
		doneMessages = { "Ang bango ng sinangag na may bawang!" } },
	LutoAdobo = { label = "Magluto ng Adobo", verb = "Nagluluto ng adobo", bubble = "🍗", duration = 12,
		cost = 60, effects = { Hunger = 65 }, skill = "Pagluluto", skillXp = 5, skillBoost = true,
		doneMessages = { "Adobo na naman? Pero ang sarap pa rin!", "Tamang-tama ang asim at alat ng adobo mo." } },
	LutoPancit = { label = "Magluto ng Pancit Bihon", verb = "Nagluluto ng pancit", bubble = "🍜", duration = 10,
		cost = 50, effects = { Hunger = 55, Social = 5 }, skill = "Pagluluto", skillXp = 4, skillBoost = true,
		doneMessages = { "Pancit para humaba ang buhay!" } },
	LutoSinigang = { label = "Magluto ng Sinigang", verb = "Nagluluto ng sinigang", bubble = "🍲", duration = 14,
		cost = 80, effects = { Hunger = 75, Fun = 5 }, skill = "Pagluluto", skillXp = 6, skillBoost = true,
		doneMessages = { "Ang asim-asim ng sinigang! Panalo." } },
	Merienda = { label = "Mag-merienda", verb = "Nagme-merienda", bubble = "🍞", duration = 8,
		cost = 20, effects = { Hunger = 25, Social = 5 } },

	-- Banyo
	Maligo = { label = "Maligo (timba at tabo)", verb = "Naliligo", bubble = "🚿", duration = 12,
		effects = { Hygiene = 90, Energy = 5 }, doneMessages = { "Presko ka na ulit!" } },
	MagCR = { label = "Gumamit ng CR", verb = "Nasa CR", bubble = "🚽", duration = 6,
		effects = { Bladder = 100, Hygiene = -3 } },
	Maghilamos = { label = "Maghilamos sa poso", verb = "Naghihilamos", bubble = "💧", duration = 5,
		effects = { Hygiene = 25, Energy = 5 } },

	-- Libangan
	Teleserye = { label = "Manood ng teleserye", verb = "Nanonood ng teleserye", bubble = "📺", duration = 20,
		effects = { Fun = 45, Energy = -3 },
		doneMessages = { "Grabe ang twist sa teleserye ngayong gabi!", "Iyak ka nang iyak sa episode." } },
	Balita = { label = "Manood ng balita", verb = "Nanonood ng balita", bubble = "📰", duration = 10,
		effects = { Fun = 15, Social = 5 } },
	Kumanta = { label = "Kumanta sa videoke", verb = "Bumibirit sa videoke", bubble = "🎤", duration = 15,
		effects = { Fun = 45, Energy = -5 }, socialNearby = 20, skill = "Pagkanta", skillXp = 5, skillBoost = true,
		doneHook = "VideokeScore" },
	Basketball = { label = "Maglaro ng basketball", verb = "Nagbabasketball", bubble = "🏀", duration = 18,
		effects = { Fun = 50, Energy = -15, Hygiene = -15, Hunger = -5 }, socialNearby = 15,
		skill = "Basketball", skillXp = 6,
		doneMessages = { "Swak! Three points!", "Ang galing ng crossover mo!", "Muntik na ang buzzer-beater!" } },
	Magduyan = { label = "Magduyan", verb = "Nagduduyan", bubble = "🌴", duration = 15, pose = "lie",
		effects = { Energy = 25, Fun = 20 } },
	Magpahangin = { label = "Magpahangin", verb = "Nagpapahangin", bubble = "🌀", duration = 8,
		effects = { Energy = 10, Fun = 10 } },
	Magdasal = { label = "Magdasal", verb = "Nagdarasal", bubble = "🙏", duration = 8,
		effects = { Fun = 15, Social = 5 } },
	Diligan = { label = "Diligan ang sampaguita", verb = "Nagdidilig", bubble = "🌼", duration = 5,
		effects = { Fun = 10 } },
	Magbihis = { label = "Magbihis", verb = "Nagbibihis", bubble = "👕", duration = 5,
		effects = { Hygiene = 10, Fun = 5 } },
	Magsimba = { label = "Magsimba", verb = "Nagsisimba", bubble = "⛪", duration = 15, hours = { 6, 19 },
		effects = { Fun = 15, Social = 25 } },

	-- Sari-sari store ni Aling Nena
	BiliPandesal = { label = "Pandesal", verb = "Kumakain ng pandesal", bubble = "🥖", duration = 4,
		cost = 10, effects = { Hunger = 12 } },
	BiliTuron = { label = "Turon", verb = "Kumakain ng turon", bubble = "🍌", duration = 4,
		cost = 15, effects = { Hunger = 15, Fun = 3 } },
	BiliBalut = { label = "Balut", verb = "Humihigop ng balut", bubble = "🥚", duration = 5,
		cost = 20, effects = { Hunger = 18, Fun = 5 } },
	BiliKakanin = { label = "Kakanin (puto at kutsinta)", verb = "Kumakain ng kakanin", bubble = "🍡", duration = 5,
		cost = 25, effects = { Hunger = 22 } },
	BiliPalamig = { label = "Palamig (sago't gulaman)", verb = "Umiinom ng palamig", bubble = "🥤", duration = 4,
		cost = 15, effects = { Hunger = 5, Fun = 8, Energy = 5 } },

	-- Karinderya (turo-turo)
	Tapsilog = { label = "Tapsilog", verb = "Kumakain ng tapsilog", bubble = "🍳", duration = 10,
		cost = 90, effects = { Hunger = 70, Energy = 5 } },
	Lugaw = { label = "Lugaw na may tokwa't baboy", verb = "Humihigop ng lugaw", bubble = "🥣", duration = 8,
		cost = 35, effects = { Hunger = 35, Energy = 10 } },
	HaloHalo = { label = "Halo-halo", verb = "Kumakain ng halo-halo", bubble = "🍧", duration = 8,
		cost = 60, effects = { Hunger = 20, Fun = 20 } },

	-- Trabaho (jobs)
	DriveJeep = { label = "Mamasada ng jeep", verb = "Namamasada", bubble = "🚌", duration = 30, job = true,
		pay = 650, hours = { 5, 22 }, effects = { Energy = -18, Fun = -8, Hunger = -10, Hygiene = -8 },
		skill = "Pagmamaneho", skillXp = 6, payBoost = true, profession = "Drayber",
		doneMessages = { "Bayad po! Ang daming pasahero ngayon.", "Para po! Tapos na ang biyahe mo." } },
	Magtinda = { label = "Magtinda sa palengke", verb = "Nagtitinda", bubble = "🧺", duration = 25, job = true,
		pay = 480, hours = { 4, 18 }, effects = { Energy = -12, Fun = -5, Hunger = -8, Social = 10 },
		skill = "Pagtitinda", skillXp = 6, payBoost = true, profession = "Tindero",
		doneMessages = { "Suki ka na ng mga mamimili!", "Ubos ang paninda mo ngayon!" } },
	Mangisda = { label = "Mangisda sa bangka", verb = "Nangingisda", bubble = "🎣", duration = 28, job = true,
		pay = 570, effects = { Energy = -15, Hygiene = -12, Hunger = -10, Fun = 5 },
		skill = "Pangingisda", skillXp = 6, payBoost = true, doneHook = "Fishing", profession = "Mangingisda" },
	Magsaka = { label = "Magtanim at mag-ani sa palayan", verb = "Nagsasaka", bubble = "🌾", duration = 28, job = true,
		pay = 510, hours = { 5, 18 }, effects = { Energy = -18, Hygiene = -14, Hunger = -10, Fun = -3 },
		skill = "Pagsasaka", skillXp = 6, payBoost = true, profession = "Magsasaka",
		doneMessages = { "Ang ganda ng ani ngayon!", "Nakapagtanim ka ng isang pitak ng palay." } },
	Magkarpintero = { label = "Magtrabaho sa construction", verb = "Nagkakarpintero", bubble = "🔨", duration = 30, job = true,
		pay = 690, hours = { 6, 18 }, effects = { Energy = -22, Hygiene = -15, Hunger = -12, Fun = -5 },
		skill = "Pagkakarpintero", skillXp = 6, payBoost = true, profession = "Karpintero",
		doneMessages = { "Tapos na ang pader na ginagawa n'yo!", "Sabi ni foreman: 'Ayos ang trabaho mo!'" } },
	CallCenter = { label = "Mag-shift sa call center", verb = "Sumasagot ng tawag", bubble = "🎧", duration = 30, job = true,
		pay = 960, hours = { 18, 6 }, effects = { Energy = -20, Fun = -12, Social = -5, Hunger = -8 },
		skill = "Komunikasyon", skillXp = 6, payBoost = true, profession = "CallCenter",
		doneMessages = { "Na-resolve mo ang 40 na tawag! \"Thank you for calling!\"", "Graveyard shift na naman... pero sulit ang sweldo." } },
	Magturo = { label = "Magturo sa klase", verb = "Nagtuturo", bubble = "📚", duration = 28, job = true,
		pay = 780, hours = { 7, 17 }, effects = { Energy = -15, Fun = -5, Social = 10, Hunger = -8 },
		skill = "Komunikasyon", skillXp = 5, payBoost = true, profession = "Guro",
		doneMessages = { "\"Good morning, Ma'am/Sir!\" Ang kukulit ng mga estudyante mo." } },
	MagNars = { label = "Mag-duty bilang nars", verb = "Nagdu-duty", bubble = "🩺", duration = 30, job = true,
		pay = 900, effects = { Energy = -20, Hygiene = -8, Hunger = -10, Social = 5 },
		skill = "Komunikasyon", skillXp = 5, payBoost = true, profession = "Nars",
		doneMessages = { "Salamat sa pag-aalaga, nars!" } },
	Manggamot = { label = "Manggamot ng pasyente", verb = "Nanggagamot", bubble = "🥼", duration = 30, job = true,
		pay = 1800, effects = { Energy = -25, Fun = -8, Hunger = -12 },
		skill = "Komunikasyon", skillXp = 5, payBoost = true, profession = "Doktor",
		doneMessages = { "Naligtas mo ang isang pasyente. Proud si Mama!" } },
	Maglayag = { label = "Sumampa sa barko", verb = "Naglalayag", bubble = "⚓", duration = 35, job = true,
		pay = 1500, effects = { Energy = -20, Social = -15, Fun = -10, Hunger = -10 },
		skill = "Pangingisda", skillXp = 4, payBoost = true, profession = "Seaman",
		doneMessages = { "Nakauwi ka galing sa biyahe sa dagat." } },

	-- Kapitbahay (NPC)
	Kwentuhan = { label = "Makipagkwentuhan", verb = "Nakikipagkwentuhan", bubble = "💬", duration = 10,
		effects = { Social = 35, Fun = 5 }, relationship = 6 },
	Chismis = { label = "Makichismis", verb = "Nakikichismis", bubble = "🤭", duration = 10,
		effects = { Social = 30, Fun = 12 }, relationship = 4,
		doneMessages = { "Ay, totoo ba 'yan?!", "Huwag mong ipagsasabi ha... sa'yo lang 'to." } },
	Magmano = { label = "Magmano (Mano po!)", verb = "Nagmamano", bubble = "🙏", duration = 4,
		effects = { Social = 15, Fun = 5 }, relationship = 10,
		doneMessages = { "\"Kaawaan ka ng Diyos, apo.\"" } },

	-- Adulting: government IDs (mahabang pila!). govId = which ID you get on completion.
	KumuhaSSS = { label = "Kumuha ng SSS number", verb = "Nakapila sa SSS", bubble = "🪪", duration = 18, cost = 50,
		hours = { 8, 17 }, effects = { Fun = -8, Energy = -5 }, doneHook = "GovID", govId = "SSS" },
	KumuhaPhilHealth = { label = "Kumuha ng PhilHealth", verb = "Nakapila sa PhilHealth", bubble = "🪪", duration = 18, cost = 50,
		hours = { 8, 17 }, effects = { Fun = -8, Energy = -5 }, doneHook = "GovID", govId = "PhilHealth" },
	KumuhaPagIBIG = { label = "Kumuha ng Pag-IBIG", verb = "Nakapila sa Pag-IBIG", bubble = "🪪", duration = 18, cost = 50,
		hours = { 8, 17 }, effects = { Fun = -8, Energy = -5 }, doneHook = "GovID", govId = "PagIBIG" },
	KumuhaTIN = { label = "Kumuha ng TIN sa BIR", verb = "Nakapila sa BIR", bubble = "🪪", duration = 18, cost = 50,
		hours = { 8, 17 }, effects = { Fun = -8, Energy = -5 }, doneHook = "GovID", govId = "TIN" },

	-- Adulting: LTO driving exam (pass chance depends on Pagmamaneho skill and today's luck)
	LTOExam = { label = "Mag-exam para sa lisensya", verb = "Nag-e-exam sa LTO", bubble = "📝", duration = 20, cost = 600,
		hours = { 8, 17 }, effects = { Energy = -8, Fun = -5 }, skill = "Pagmamaneho", skillXp = 3, doneHook = "LicenseExam" },

	-- Adulting: night school at the Pamantasan (credits raise your education)
	MagAral = { label = "Pumasok sa night class", verb = "Nag-aaral", bubble = "📖", duration = 25, cost = 150,
		hours = { 17, 22 }, effects = { Energy = -12, Fun = -5 }, skill = "Komunikasyon", skillXp = 3, doneHook = "Study" },

	-- Adulting: you're the one sending money home now
	MagPadala = { label = "Magpadala ng ₱500 sa pamilya", verb = "Nagpapadala", bubble = "💌", duration = 6, cost = 500,
		effects = { Social = 15, Fun = 10 }, doneHook = "Padala" },
}

--------------------------------------------------------------------------
-- STATIONS — anything you can interact with. A model's StationId attribute
-- points here. One action = starts immediately; several = opens a menu.
--------------------------------------------------------------------------
Config.Stations = {
	-- Furniture
	Banig = { title = "Banig", prompt = "Humiga", actions = { "Matulog", "Idlip" } },
	Kama = { title = "Kamang Kawayan", prompt = "Humiga", actions = { "MatulogKama", "Idlip" } },
	Kalan = { title = "Kalan", prompt = "Magluto",
		actions = { "LutoSinangag", "LutoAdobo", "LutoPancit", "LutoSinigang" } },
	Hapag = { title = "Hapag-Kainan", prompt = "Umupo", actions = { "Merienda" } },
	Paliguan = { title = "Timba at Tabo", prompt = "Maligo", actions = { "Maligo" } },
	Inidoro = { title = "Inidoro", prompt = "Gamitin", actions = { "MagCR" } },
	TV = { title = "TV", prompt = "Manood", actions = { "Teleserye", "Balita" } },
	Videoke = { title = "Videoke", prompt = "Kumanta", actions = { "Kumanta" } },
	Duyan = { title = "Duyan", prompt = "Magduyan", actions = { "Magduyan" } },
	Bentilador = { title = "Bentilador", prompt = "Gamitin", actions = { "Magpahangin" } },
	Altar = { title = "Munting Altar", prompt = "Magdasal", actions = { "Magdasal" } },
	Halaman = { title = "Sampaguita", prompt = "Diligan", actions = { "Diligan" } },
	Aparador = { title = "Aparador", prompt = "Magbihis", actions = { "Magbihis" } },
	Parol = { title = "Parol", actions = {} },

	-- Public places
	SariSari = { title = "Sari-Sari Store ni Aling Nena", prompt = "Bumili",
		actions = { "BiliPandesal", "BiliTuron", "BiliBalut", "BiliKakanin", "BiliPalamig" } },
	Karinderya = { title = "Karinderya", prompt = "Kumain", actions = { "Tapsilog", "Lugaw", "HaloHalo" } },
	Basketball = { title = "Basketball Court", prompt = "Maglaro", actions = { "Basketball" } },
	Jeepney = { title = "Jeepney", prompt = "Mamasada", actions = { "DriveJeep" } },
	Palengke = { title = "Puwesto sa Palengke", prompt = "Magtinda", actions = { "Magtinda" } },
	Bangka = { title = "Bangka", prompt = "Mangisda", actions = { "Mangisda" } },
	Simbahan = { title = "Simbahan", prompt = "Magsimba", actions = { "Magsimba" } },
	Poso = { title = "Poso", prompt = "Maghilamos", actions = { "Maghilamos" } },
	Palayan = { title = "Palayan", prompt = "Magsaka", actions = { "Magsaka" } },
	Construction = { title = "Construction Site", prompt = "Magtrabaho", actions = { "Magkarpintero" } },
	BPO = { title = "Call Center", prompt = "Mag-shift", actions = { "CallCenter" } },
	Ospital = { title = "Ospital", prompt = "Mag-duty", actions = { "MagNars", "Manggamot" } },
	RHU = { title = "Rural Health Unit", prompt = "Mag-duty", actions = { "MagNars" } },
	Paaralan = { title = "Paaralan", prompt = "Magturo", actions = { "Magturo" } },
	Pantalan = { title = "Pantalan", prompt = "Sumampa", actions = { "Maglayag" } },
	PESO = { title = "PESO Office", prompt = "Maghanap ng trabaho", actions = {}, special = "Career" },
	GovCenter = { title = "Government Center", prompt = "Pumila",
		actions = { "KumuhaSSS", "KumuhaPhilHealth", "KumuhaPagIBIG", "KumuhaTIN" } },
	LTO = { title = "LTO", prompt = "Mag-exam", actions = { "LTOExam" } },
	Pamantasan = { title = "Pamantasan ng Dakila (Night School)", prompt = "Mag-aral", actions = { "MagAral" } },
	PadalaCenter = { title = "Padala Center", prompt = "Magpadala", actions = { "MagPadala" } },
	Casa = { title = "Casa (Car Dealer)", prompt = "Tumingin ng kotse", actions = {}, special = "Cars" },
	JeepStop = { title = "Sakayan ng Jeep", prompt = "Sumakay", actions = {}, special = "Jeep" },
	BarangayHall = { title = "Barangay Hall", prompt = "Lumipat ng tirahan", actions = {}, special = "Move" },

	-- NPCs
	NPC_Kapitbahay = { title = "Kapitbahay", prompt = "Kausapin", actions = { "Kwentuhan", "Chismis" } },
	NPC_Lola = { title = "Lola", prompt = "Kausapin", actions = { "Magmano", "Kwentuhan" } },
}

--------------------------------------------------------------------------
-- FURNITURE CATALOG (Build mode). `id` is both the Models builder and StationId.
--------------------------------------------------------------------------
Config.Furniture = {
	{ id = "Banig", name = "Banig", icon = "🧺", price = 150, category = "Tulugan",
		desc = "Hinabing banig para sa mahimbing na tulog." },
	{ id = "Kama", name = "Kamang Kawayan", icon = "🛏️", price = 650, category = "Tulugan",
		desc = "Mas masarap matulog, may dagdag na saya." },
	{ id = "Kalan", name = "Kalan", icon = "🔥", price = 400, category = "Kusina",
		desc = "Magluto ng adobo, sinigang, at iba pa." },
	{ id = "Hapag", name = "Hapag-Kainan", icon = "🍽️", price = 350, category = "Kusina",
		desc = "Sabay-sabay kumain ang pamilya." },
	{ id = "Paliguan", name = "Timba at Tabo", icon = "🪣", price = 120, category = "Banyo",
		desc = "Ang tunay na Pinoy shower." },
	{ id = "Inidoro", name = "Inidoro", icon = "🚽", price = 300, category = "Banyo",
		desc = "Para hindi ka na tumakbo sa kapitbahay." },
	{ id = "TV", name = "TV (de-kahon)", icon = "📺", price = 900, category = "Libangan",
		desc = "Teleserye gabi-gabi." },
	{ id = "Videoke", name = "Videoke", icon = "🎤", price = 1500, category = "Libangan",
		desc = "Birit hanggang madaling-araw." },
	{ id = "Duyan", name = "Duyan", icon = "🌴", price = 250, category = "Libangan",
		desc = "Pahinga sa ilalim ng hangin." },
	{ id = "Bentilador", name = "Bentilador", icon = "🌀", price = 280, category = "Gamit",
		desc = "Panlaban sa init ng tag-araw." },
	{ id = "Aparador", name = "Aparador", icon = "🚪", price = 450, category = "Gamit",
		desc = "Lalagyan ng damit, may salamin pa." },
	{ id = "Altar", name = "Munting Altar", icon = "🕯️", price = 200, category = "Dekorasyon",
		desc = "Tahimik na sulok para magdasal." },
	{ id = "Halaman", name = "Paso ng Sampaguita", icon = "🌼", price = 80, category = "Dekorasyon",
		desc = "Ang pambansang bulaklak." },
	{ id = "Parol", name = "Parol", icon = "⭐", price = 120, category = "Dekorasyon",
		desc = "Ilaw ng Paskong Pinoy. Umiilaw sa gabi." },
}

Config.FurnitureById = {}
for _, item in Config.Furniture do
	Config.FurnitureById[item.id] = item
end

-- Starting furniture for a brand-new player, relative to their lot origin. r = rotation in degrees.
-- inHouse = true: y is measured from the house floor (kubo floor is 4 high, bungalow 0.6).
Config.StarterFurniture = {
	{ id = "Banig", x = -10, y = 0, z = -15.5, r = 0, inHouse = true },
	{ id = "Kalan", x = 9, y = 0, z = -18, r = 0, inHouse = true },
	{ id = "Paliguan", x = 11, y = 0, z = -1, r = 180, inHouse = true },
	{ id = "Inidoro", x = 13, y = 0, z = -9, r = 270, inHouse = true },
	{ id = "Halaman", x = -9, y = 0, z = 12, r = 0 },
}

-- House types. Every house shares the same footprint (lot-local), so furniture fits in any of them.
Config.HouseTypes = {
	Kubo = { label = "Bahay Kubo", floorY = 4 },
	Bungalow = { label = "Bungalow", floorY = 0.6 },
}
Config.HouseFootprint = { minX = -15, maxX = 15, minZ = -20, maxZ = 4 }

function Config.insideHouse(x: number, z: number): boolean
	local f = Config.HouseFootprint
	return x >= f.minX and x <= f.maxX and z >= f.minZ and z <= f.maxZ
end

--------------------------------------------------------------------------
-- NPCs (mga kapitbahay)
--------------------------------------------------------------------------
Config.NPCs = {
	{ id = "AlingNena", name = "Aling Nena", station = "NPC_Kapitbahay", home = Vector3.new(-30, 0.3, -24),
		skin = C(198, 140, 104), shirt = C(232, 93, 117), pants = C(70, 60, 100), accessory = "Apron", walkSpeed = 7,
		lines = { "Uy, kumain ka na ba?", "May bagong dating na pandesal!", "Pautang? Lista ko na lang ha." } },
	{ id = "MangTonyo", name = "Mang Tonyo", station = "NPC_Kapitbahay", home = Vector3.new(12, 0.3, 14),
		skin = C(165, 110, 75), shirt = C(240, 240, 230), pants = C(60, 75, 110), accessory = "Salakot", walkSpeed = 8,
		lines = { "Ang init ngayon, 'no?", "Laro tayo mamaya sa court!", "Noong kabataan ko..." } },
	{ id = "LolaRemedios", name = "Lola Remedios", station = "NPC_Lola", home = Vector3.new(-10, 0.3, 20),
		skin = C(205, 155, 120), shirt = C(130, 160, 210), pants = C(90, 80, 120), accessory = "Bun", walkSpeed = 5,
		lines = { "Apo, nagsimba ka na ba?", "Mag-ingat ka sa daan.", "Kumain ka nang marami, ang payat mo!" } },
	{ id = "KuyaJun", name = "Kuya Jun", station = "NPC_Kapitbahay", home = Vector3.new(100, 0.2, 16),
		skin = C(150, 100, 68), shirt = C(240, 200, 60), pants = C(50, 50, 60), accessory = "Towel", walkSpeed = 8,
		lines = { "Cubao! Cubao! Sakay na!", "Barya lang po sa umaga.", "Traffic na naman sa EDSA." } },
	{ id = "AteJoy", name = "Ate Joy", station = "NPC_Kapitbahay", home = Vector3.new(830, 0.3, 26),
		skin = C(200, 145, 110), shirt = C(60, 90, 160), pants = C(40, 40, 50), accessory = "Towel", walkSpeed = 9,
		lines = { "Kakagaling ko lang sa night shift...", "Ang mahal ng upa dito sa Makati!", "Uuwi ako sa probinsya sa Pasko." } },
	{ id = "TatayAmbo", name = "Tatay Ambo", station = "NPC_Lola", home = Vector3.new(1500, 0.3, -28),
		skin = C(150, 98, 64), shirt = C(235, 235, 225), pants = C(70, 60, 50), accessory = "Salakot", walkSpeed = 5,
		lines = { "Sana hindi na bumaha ulit dito sa Marikina.", "Ang mga anak ko, sa Makati na lahat nagtatrabaho.", "Dati puro taniman dito, apo." } },
	-- more neighbours around the city (added for the beta)
	{ id = "KuyaTaho", name = "Kuya Taho", station = "NPC_Kapitbahay", home = Vector3.new(20, 0.3, -30), radius = 34,
		skin = C(160, 108, 72), shirt = C(250, 250, 245), pants = C(90, 70, 50), accessory = "Taho", walkSpeed = 6,
		lines = { "Tahooo! Taho kayo diyan!", "₱20 lang, may sago at arnibal pa!", "Alas-singko pa lang gising na 'ko para dito." } },
	{ id = "AlingBaby", name = "Aling Baby", station = "NPC_Kapitbahay", home = Vector3.new(110, 0.3, -42), radius = 10,
		skin = C(196, 140, 100), shirt = C(250, 160, 60), pants = C(60, 50, 70), accessory = "Apron", walkSpeed = 6,
		lines = { "Sariwa ang isda ngayon, suki!", "Tawad? Sige na nga, para sa'yo.", "Bagsak-presyo ang kamatis ngayon!" } },
	{ id = "KuyaRider", name = "Kuya Rider", station = "NPC_Kapitbahay", home = Vector3.new(165, 0.3, 12), radius = 20,
		skin = C(150, 100, 66), shirt = C(30, 170, 90), pants = C(40, 40, 50), accessory = "Helmet", walkSpeed = 10,
		lines = { "Delivery po! Ikaw ba 'yung nag-order?", "Ang init sa kalsada, grabe!", "Pa-5 stars naman po!" } },
	{ id = "TanodBert", name = "Tanod Bert", station = "NPC_Kapitbahay", home = Vector3.new(125, 0.3, -72), radius = 22,
		skin = C(155, 104, 70), shirt = C(240, 240, 235), pants = C(30, 40, 70), accessory = "Cap", walkSpeed = 7,
		lines = { "Bawal magkalat dito, ha!", "Ronda kami mamayang gabi.", "Ingat sa pag-uwi. Madilim sa kanto." } },
	{ id = "Totoy", name = "Totoy", station = "NPC_Kapitbahay", home = Vector3.new(24, 0.3, 8), radius = 16,
		skin = C(170, 115, 78), shirt = C(220, 50, 50), pants = C(40, 60, 120), accessory = "Cap", walkSpeed = 11,
		lines = { "Taya ka! Ikaw na ang taya!", "Laro tayo ng patintero!", "Uwian na, may assignment pa ako." } },
	{ id = "ManongGuard", name = "Manong Guard", station = "NPC_Kapitbahay", home = Vector3.new(830, 0.3, 32), radius = 6,
		skin = C(150, 100, 70), shirt = C(240, 240, 240), pants = C(30, 30, 40), accessory = "Guard", walkSpeed = 4,
		lines = { "Good morning po! Pa-check lang ng bag.", "ID po, ma'am/sir.", "Bawal pong pumasok nang naka-tsinelas." } },
	{ id = "AteMaricel", name = "Ate Maricel", station = "NPC_Kapitbahay", home = Vector3.new(780, 0.3, -24), radius = 18,
		skin = C(205, 150, 112), shirt = C(130, 60, 150), pants = C(30, 30, 40), accessory = "Glasses", walkSpeed = 9,
		lines = { "Kape muna bago mag-shift!", "Promoted na 'ko bilang team lead!", "May hiring kami sa BPO, apply ka!" } },
	{ id = "AtePrecy", name = "Ate Precy", station = "NPC_Kapitbahay", home = Vector3.new(700, 0.3, 26), radius = 20,
		skin = C(210, 160, 120), shirt = C(240, 120, 160), pants = C(60, 60, 90), walkSpeed = 8,
		lines = { "Milk tea muna tayo!", "Ang traffic sa EDSA kanina, grabe!", "Sweldo na bukas! Konting tiis na lang." } },
	{ id = "KuyaDodong", name = "Kuya Dodong", station = "NPC_Kapitbahay", home = Vector3.new(770, 0.3, -30), radius = 14,
		skin = C(140, 92, 60), shirt = C(240, 140, 40), pants = C(70, 70, 80), accessory = "Helmet", walkSpeed = 7,
		lines = { "Ingat, may ginagawa dito!", "Merienda muna tayo, pare!", "Taga-Bicol ako. Dito ako nagtatrabaho para sa pamilya." } },
	{ id = "AlingCora", name = "Aling Cora", station = "NPC_Kapitbahay", home = Vector3.new(1540, 0.3, 26), radius = 16,
		skin = C(200, 148, 108), shirt = C(90, 170, 120), pants = C(70, 60, 80), accessory = "Apron", walkSpeed = 6,
		lines = { "May bagong lutong bibingka, tikman mo!", "Bagong lipat ka lang? Welcome sa Marikina!", "Malinis dito, kaya bawal magkalat!" } },
	{ id = "MangCelso", name = "Mang Celso", station = "NPC_Lola", home = Vector3.new(1690, 0.3, -22), radius = 10,
		skin = C(150, 100, 68), shirt = C(200, 190, 160), pants = C(60, 50, 40), accessory = "Glasses", walkSpeed = 5,
		lines = { "Gawang Marikina ang sapatos ko, matibay!", "Tatlong dekada na akong sapatero.", "Pa-sukat ka, gagawan kita ng sapatos." } },
	{ id = "LolaPacing", name = "Lola Pacing", station = "NPC_Lola", home = Vector3.new(1610, 0.3, 30), radius = 10,
		skin = C(205, 158, 122), shirt = C(210, 190, 230), pants = C(80, 70, 100), accessory = "Bun", walkSpeed = 4,
		lines = { "Apo, nag-almusal ka na ba?", "Noong bata ako, puro bukid pa dito.", "Mag-ipon ka habang bata ka pa." } },
	{ id = "KuyaPaeng", name = "Kuya Paeng", station = "NPC_Kapitbahay", home = Vector3.new(360, 0.3, 17), radius = 24,
		skin = C(150, 100, 66), shirt = C(60, 120, 200), pants = C(40, 40, 50), accessory = "Cap", walkSpeed = 7,
		lines = { "Mag-ingat sa pagtawid sa EDSA!", "Sa footbridge ka dumaan, ha.", "Ang ganda ng sunset sa Manila Bay." } },
}

-- Ambient passers-by (mga dumadaan): random clothes and names, walk between a few
-- spots in each district. They can't be talked to; they just make the city busy.
Config.Crowd = {
	perDistrict = 7,
	names = { "Mark", "Joanna", "Jun-jun", "Bea", "Carlo", "Rowena", "Paolo", "Kristine", "Ramon", "Liza", "Jessa", "Nonoy", "Dindo", "Grace", "Arnel", "Mylene" },
	lines = { "Excuse me po.", "Ang init!", "Saan ba dito ang sakayan?", "Late na 'ko!", "Uy, ingat!", "Nakita mo ba si Jun-jun?" },
	-- lanes they walk back and forth on, relative to each district's origin: z, fromX, toX
	lanes = {
		BaybayAlon = { { 0, 80, 150 }, { 65, -70, 70 }, { -65, -70, 70 }, { 175, -90, 300 }, { -175, -90, 300 }, { 22, 160, 300 } },
		Sentro = { { 20, -220, 220 }, { -20, -220, 220 }, { 150, -220, 220 }, { -150, -220, 220 }, { 250, -220, 220 } },
		SanBukid = { { 14, -220, 220 }, { -14, -220, 220 }, { 110, -220, 220 }, { -110, -220, 220 }, { 190, -220, 220 } },
	},
}

Config.NPCById = {}
for _, npc in Config.NPCs do
	Config.NPCById[npc.id] = npc
end

--------------------------------------------------------------------------
-- IDENTITY — "Dais ng Kapalaran" (Dice of Fortune).
-- Everyone starts as a young adult who just moved out of their parents' house ("bumukod").
-- Three privilege metrics, each with 3 tiers (1 = low, 2 = middle, 3 = high).
-- FIRST LOGIN: roll 2d6 per metric; the sum sets the tier (see Config.tierFromSum).
-- EVERY NEW DAY YOU LOG IN: roll again for ONE metric you choose. If the roll beats
-- your tier, it goes up by one. It never goes down, so nothing ever "resets".
-- The same daily roll also sets today's luck ("Swerte ng Araw").
-- None of these are shown to other players. Only AGE is public.
--------------------------------------------------------------------------
Config.StartAge = 22 -- adults only: fresh graduate who just "bumukod" (moved out)
Config.DaysPerYear = 7 -- in-game days (while you're online) per year of age

Config.MetricOrder = { "Yaman", "Swerte", "DNA" }
Config.Metrics = {
	Yaman = {
		label = "Yaman", english = "Wealth", icon = "💰",
		tiers = { { label = "Mahirap" }, { label = "Katamtaman" }, { label = "Maykaya" } },
	},
	Swerte = {
		label = "Swerte", english = "Luck", icon = "🍀",
		tiers = { { label = "Malas" }, { label = "Karaniwan" }, { label = "Swerte" } },
	},
	DNA = {
		label = "Galing", english = "Talent", icon = "🧬",
		tiers = { { label = "Karaniwan" }, { label = "Magaling" }, { label = "Henyo" } },
	},
}

Config.Dice = {
	count = 2, -- 2d6: sums 2..12, bell-shaped, so the middle tier is the most common
	sides = 6,
	-- sum <= low → tier 1 (28%), sum <= mid → tier 2 (44%), else tier 3 (28%)
	low = 5,
	mid = 8,
	-- Daily re-roll: one tier up when the roll lands in a higher tier than yours.
	streakBonus = { { days = 3, bonus = 1 }, { days = 7, bonus = 2 } }, -- login streak adds to the roll
}

function Config.tierFromSum(sum: number): number
	if sum <= Config.Dice.low then
		return 1
	elseif sum <= Config.Dice.mid then
		return 2
	end
	return 3
end

-- Today's luck, from the same daily roll (with bonuses). Checked top to bottom.
Config.DailyLuck = {
	{ max = 4, label = "Malas na Araw", icon = "🌧️", goodMult = 0.7, badMult = 1.5,
		text = "Ingat ka ngayon. Baka malas ang araw mo..." },
	{ max = 9, label = "Karaniwang Araw", icon = "⛅", goodMult = 1, badMult = 1,
		text = "Ordinaryong araw. Kayod lang!" },
	{ max = 11, label = "Swerteng Araw", icon = "🌈", goodMult = 1.35, badMult = 0.7,
		text = "Ang ganda ng gising mo! Mas swerte ka ngayon." },
	{ max = 99, label = "JACKPOT!", icon = "🎰", goodMult = 1.6, badMult = 0.4, bonusPesos = 500,
		text = "Biyaya ng langit! May bonus ka pang ₱500." },
}

function Config.dailyLuck(total: number?)
	total = total or 7
	for _, luck in Config.DailyLuck do
		if total <= luck.max then
			return luck
		end
	end
	return Config.DailyLuck[2]
end

-- What each tier does (index = tier).
Config.YamanEffects = {
	startingPesos = { 400, 1000, 3000 },
	dailyAllowance = { 0, 60, 200 }, -- "padala" from your parents every morning
	socialDecayMult = { 0.8, 1, 1 }, -- Mahirap perk: "Matibay ang samahan" — tight community ties
}
Config.SwerteEffects = {
	goodEventMult = { 0.7, 1, 1.4 },
	badEventMult = { 1.6, 1, 0.6 },
	xpMult = { 1.1, 1, 1 }, -- Malas perk: "Natututo sa hirap" — setbacks teach you faster
}
Config.DNAEffects = {
	xpMult = { 1.0, 1.15, 1.3 },
	talentBonus = 0.25, -- extra xp in your one natural talent skill
}

function Config.tierLabel(metric: string, tier: number?): string
	local m = Config.Metrics[metric]
	local t = m and m.tiers[tier or 2]
	return if t then t.label else "?"
end

-- Combined skill xp multiplier for a player (reads replicated attributes).
function Config.xpMultiplier(source: Instance, skill: string?): number
	local mult = Config.DNAEffects.xpMult[source:GetAttribute("DNA") or 2] or 1
	mult *= Config.SwerteEffects.xpMult[source:GetAttribute("Swerte") or 2] or 1
	if skill and source:GetAttribute("Talent") == skill then
		mult *= 1 + Config.DNAEffects.talentBonus
	end
	return mult
end

-- Adults start with schooling that already happened (based on starting Yaman).
-- Night school at the Pamantasan can raise it later.
Config.StartEducationByYaman = { "highschool", "vocational", "college" }

--------------------------------------------------------------------------
-- ONE CITY (Kalakhang Maynila), THREE DISTRICTS on EDSA. Everyone can go anywhere;
-- you choose where you live. Internal ids stay BaybayAlon / Sentro / SanBukid so
-- older saves keep working; players see the names below.
--------------------------------------------------------------------------
Config.CityOrder = { "BaybayAlon", "Sentro", "SanBukid" }
Config.Cities = {
	BaybayAlon = {
		name = "Maynila", icon = "⛪", kind = "Lumang Maynila · Manila Bay",
		desc = "Baywalk, simbahan, palengke at plaza ng barangay. Sakto ang upa.",
		color = C(214, 120, 90),
		costMult = 1.0, payMult = 1.0, house = "Bungalow", rent = 80,
		origin = Vector3.new(0, 0, 0), spawn = Vector3.new(-2, 3, -22),
	},
	Sentro = {
		name = "Makati", icon = "🏙️", kind = "CBD",
		desc = "BPO, ospital, mall, LTO at Casa. Mahal ang upa pero malapit sa trabaho.",
		color = C(90, 120, 200),
		costMult = 1.3, payMult = 1.25, house = "Bungalow", rent = 160,
		origin = Vector3.new(800, 0, 0), spawn = Vector3.new(800, 3, -20),
	},
	SanBukid = {
		name = "Marikina", icon = "👟", kind = "Riverside · may taniman pa",
		desc = "Malinis at tahimik, may taniman sa gilid ng lungsod. Pinakamura ang upa, malayo sa Makati.",
		color = C(110, 170, 90),
		costMult = 0.85, payMult = 0.9, house = "Bungalow", rent = 50,
		origin = Vector3.new(1600, 0, 0), spawn = Vector3.new(1600, 3, -20),
	},
}

function Config.city(id: string?)
	return Config.Cities[id or ""] or Config.Cities.BaybayAlon
end

-- Price of an action at a station in a given district.
function Config.scaledCost(def, cityId: string?): number
	return math.floor((def.cost or 0) * Config.city(cityId).costMult + 0.5)
end

--------------------------------------------------------------------------
-- EDUCATION & PROFESSIONS (10)
--------------------------------------------------------------------------
Config.Education = {
	none = { label = "Walang natapos", rank = 0 },
	highschool = { label = "High school graduate", rank = 1 },
	vocational = { label = "Vocational / TESDA", rank = 1 },
	college = { label = "College graduate", rank = 2 },
	medicine = { label = "Doctor of Medicine", rank = 3 },
}
Config.StartEducation = "highschool"
Config.StudyCredits = { college = 5, medicine = 12 } -- night classes needed (total)

function Config.meetsEducation(have: string?, need: string?): boolean
	local haveRank = (Config.Education[have or "none"] or Config.Education.none).rank
	local needRank = (Config.Education[need or "none"] or Config.Education.none).rank
	return haveRank >= needRank
end

Config.ProfessionOrder = {
	"Mangingisda", "Magsasaka", "Tindero", "Drayber", "Karpintero",
	"Guro", "Nars", "CallCenter", "Seaman", "Doktor",
}
Config.Professions = {
	Mangingisda = { label = "Mangingisda", english = "Fisherfolk", icon = "🎣", education = "none", job = "Mangisda", cities = { "BaybayAlon" } },
	Magsasaka = { label = "Magsasaka", english = "Farmer", icon = "🌾", education = "none", job = "Magsaka", cities = { "BaybayAlon", "SanBukid" } },
	Tindero = { label = "Tindero / Negosyante", english = "Vendor", icon = "🧺", education = "none", job = "Magtinda", cities = { "BaybayAlon", "Sentro", "SanBukid" } },
	Drayber = { label = "Drayber", english = "Driver", icon = "🚌", education = "none", job = "DriveJeep", cities = { "BaybayAlon", "Sentro", "SanBukid" } },
	Karpintero = { label = "Karpintero / Construction", english = "Construction", icon = "🔨", education = "none", job = "Magkarpintero", cities = { "BaybayAlon", "Sentro", "SanBukid" } },
	Guro = { label = "Guro", english = "Teacher", icon = "📚", education = "college", job = "Magturo", cities = { "BaybayAlon", "Sentro", "SanBukid" } },
	Nars = { label = "Nars", english = "Nurse", icon = "🩺", education = "college", job = "MagNars", cities = { "BaybayAlon", "Sentro", "SanBukid" } },
	CallCenter = { label = "Call Center Agent", english = "BPO", icon = "🎧", education = "highschool", job = "CallCenter", cities = { "Sentro" } },
	Seaman = { label = "Seaman", english = "Seafarer", icon = "⚓", education = "college", job = "Maglayag", cities = { "BaybayAlon" } },
	Doktor = { label = "Doktor", english = "Doctor", icon = "🥼", education = "medicine", job = "Manggamot", cities = { "Sentro" } },
}

-- Parents' jobs by starting Yaman tier. Parents live in another part of the city
-- and are never shown as characters, only through text messages.
Config.ParentJobs = { { "Mangingisda", "Magsasaka", "Tindero" }, { "Guro", "Drayber", "Karpintero" }, { "Seaman", "Nars", "Doktor" } }

Config.ParentIntro = {
	"📱 Mama: Anak, kahit mahirap ang buhay natin, nandito lang kami. Kayod lang!",
	"📱 Papa: Ingat ka palagi sa biyahe, anak. Tumawag ka kung may kailangan ka.",
	"📱 Mama: Anak, huwag mong sasayangin ang mga oportunidad mo, ha? Proud kami sa'yo.",
}

--------------------------------------------------------------------------
-- JEEPNEY STOPS on EDSA — cheap fast travel between districts (for players without a car).
-- A ride may bring a surprise event, weighted by Swerte and today's luck.
--------------------------------------------------------------------------
Config.JeepFarePerHop = 13 -- per district crossed
Config.JeepRideSeconds = 6
Config.JeepEventChance = 0.6

-- good events scale with Swerte; bad events are likelier when Malas.
-- pesos = {min, max}; negative = you lose money. %s in text is replaced by the amount.
Config.TripEvents = {
	{ id = "Barya", good = true, weight = 30, pesos = { 5, 25 }, text = "🪙 May napulot kang barya sa sahig ng jeep: %s!" },
	{ id = "Ninong", good = true, weight = 10, pesos = { 100, 300 }, text = "🎁 Nakasabay mo si Ninong Boy! Inabutan ka ng %s. \"Pang-merienda mo, inaanak!\"" },
	{ id = "LostFound", good = true, weight = 12, pesos = { 50, 150 }, text = "👛 May naiwang pitaka sa upuan. Isinauli mo sa drayber at binigyan ka ng pabuya na %s." },
	{ id = "Katabi", good = true, weight = 20, effects = { Social = 20 }, text = "💬 Nakakuwentuhan mo ang katabi mo. Ang dami n'yong pagkakapareho!" },
	{ id = "Mani", good = true, weight = 15, effects = { Hunger = 12 }, text = "🥜 Sumakay ang tindero ng mani at chicharon. Nilibre ka ng katabi mo!" },
	{ id = "Tanawin", good = true, weight = 15, effects = { Fun = 15 }, text = "🌄 Ang ganda ng tanawin sa bintana..." },
	{ id = "Idlip", good = true, weight = 15, effects = { Energy = 15 }, text = "😴 Nakaidlip ka sa biyahe. Ang sarap!" },
	{ id = "Dukot", good = false, weight = 10, pesos = { -80, -20 }, text = "😱 Nadukutan ka! Nawala ang %s. Ingat sa gamit!" },
	{ id = "Flat", good = false, weight = 12, effects = { Fun = -10 }, text = "🛞 Na-flat ang gulong ng jeep. Ang tagal maghintay..." },
	{ id = "Traffic", good = false, weight = 15, effects = { Energy = -10, Fun = -5 }, text = "🚗 Grabe ang traffic sa EDSA..." },
	{ id = "Sukli", good = false, weight = 10, effects = { Fun = -8 }, text = "😤 Nakalimutan ng drayber ang sukli mo. Nahiya ka nang maningil..." },
}

--------------------------------------------------------------------------
-- CARS — buy at the Casa in Makati (needs a driver's license from the LTO).
-- Spawn your car with the 🚗 button. Only you can drive it; friends can ride along.
--------------------------------------------------------------------------
Config.CarOrder = { "Kakarag", "Multicab", "OwnerJeep", "SUV" }
Config.Cars = {
	Kakarag = { name = "Segunda-manong Kotse", icon = "🚗", price = 6000, speed = 48, turn = 1.6,
		color = C(170, 60, 50), style = "Sedan", desc = "Luma pero maaasahan. Minsan ayaw mag-start." },
	Multicab = { name = "Multicab", icon = "🚐", price = 12000, speed = 54, turn = 1.8,
		color = C(240, 240, 235), style = "Multicab", desc = "Maliit, matipid, kasya ang barkada." },
	OwnerJeep = { name = "Owner-Type Jeep", icon = "🛻", price = 20000, speed = 62, turn = 1.8,
		color = C(200, 205, 210), style = "Owner", desc = "Stainless na pang-porma. Pinoy na Pinoy." },
	SUV = { name = "SUV", icon = "🚙", price = 45000, speed = 72, turn = 1.7,
		color = C(30, 40, 60), style = "SUV", desc = "Pang-asensado. Malamig ang aircon." },
}

--------------------------------------------------------------------------
-- ADULTING CHALLENGES (Hamon ng Buhay) and the perks they unlock.
-- event: what counts toward the goal (see ChallengeService.record / setAtLeast)
--------------------------------------------------------------------------
Config.Perks = {
	Benepisyo = { label = "May Benepisyo", icon = "🪪", desc = "+5% sahod (kumpleto ang requirements mo)", payMult = 1.05 },
	Masipag = { label = "Masipag", icon = "💪", desc = "+5% sahod sa lahat ng trabaho", payMult = 1.05 },
	Matipid = { label = "Matipid", icon = "🐷", desc = "-10% sa upa at bayarin araw-araw", billMult = 0.9 },
	Pagpapala = { label = "Pinagpala", icon = "🙏", desc = "+1 sa Dais ng Kapalaran araw-araw", diceBonus = 1 },
}

Config.ChallengeOrder = {
	"UnangSahod", "Requirements", "Lisensya", "UnangKotse", "BayadLahat",
	"Ipon", "Padala", "Kusinero", "Kapitbahay", "Masipag", "Graduate", "Malinis",
}
Config.Challenges = {
	UnangSahod = { title = "Unang Sahod", icon = "💵", desc = "Tapusin ang unang shift mo sa trabaho.", event = "shift", goal = 1, reward = 200 },
	Requirements = { title = "Kumpleto sa Requirements", icon = "🪪", desc = "Kumuha ng SSS, PhilHealth, Pag-IBIG at TIN sa Government Center.", event = "govid", goal = 4, reward = 300, perk = "Benepisyo" },
	Lisensya = { title = "May Lisensya Na!", icon = "🪪", desc = "Pumasa sa driving exam sa LTO.", event = "license", goal = 1, reward = 250 },
	UnangKotse = { title = "Unang Kotse", icon = "🚗", desc = "Bumili ng sariling sasakyan sa Casa.", event = "car", goal = 1, reward = 500 },
	BayadLahat = { title = "Walang Utang", icon = "🧾", desc = "Mabayaran nang buo ang upa at bills 3 umaga nang sunod-sunod.", event = "billStreak", goal = 3, reward = 300 },
	Ipon = { title = "Ipon Challenge", icon = "🐷", desc = "Magkaroon ng ₱5,000 na ipon nang sabay.", event = "savings", goal = 5000, reward = 0, perk = "Matipid" },
	Padala = { title = "Tulong sa Pamilya", icon = "💌", desc = "Magpadala ng pera sa pamilya mo, 2 beses.", event = "padala", goal = 2, reward = 0, perk = "Pagpapala" },
	Kusinero = { title = "Marunong Nang Magluto", icon = "🍳", desc = "Magluto ng 5 ulam sa sariling kalan.", event = "cook", goal = 5, reward = 150 },
	Kapitbahay = { title = "Mabuting Kapitbahay", icon = "🤝", desc = "Maging Kaibigan ng 2 kapitbahay.", event = "friends", goal = 2, reward = 200 },
	Masipag = { title = "Masipag", icon = "💪", desc = "Tapusin ang 10 shift sa trabaho.", event = "shift", goal = 10, reward = 400, perk = "Masipag" },
	Graduate = { title = "Graduate na!", icon = "🎓", desc = "Makatapos ng college sa night school ng Pamantasan.", event = "graduate", goal = 1, reward = 500 },
	Malinis = { title = "Malinis na Lungsod", icon = "🧹", desc = "Pumulot ng 30 kalat sa kalsada.", event = "trash", goal = 30, reward = 250 },
}

--------------------------------------------------------------------------
-- TRABAHO: every job shift is a ~3-minute playable activity (WorkService + WorkGame).
-- The server deals one small task at a time (customer orders, sukli math, timing,
-- tapping, memory). Pay = job pay / paidTasks for each task, times how well you did.
--------------------------------------------------------------------------
Config.Work = {
	shiftSeconds = 180, -- 3 minutes of actual work per shift
	paidTasks = 12, -- a full, perfect shift pays the job's full "pay"
	maxPaidTasks = 16, -- fast workers can earn a little more, up to this many tasks
	minTaskSeconds = 1.5, -- answers faster than this are ignored (anti-spam)
	bonusAccuracy = 0.8, -- "Bonus ni Boss" if at least 80% of tasks were done well...
	bonusMinTasks = 8, -- ...over at least this many tasks
	bonusRate = 0.15, -- +15% of what you earned this shift
	xpPerShift = 2, -- skill XP per shift = action skillXp × this
}

--------------------------------------------------------------------------
-- KALAT (trash) along roads. Walk up and press "Pulutin" for a few pesos.
--------------------------------------------------------------------------
Config.Trash = {
	perDistrict = 26, -- pieces on the ground at once, per district
	perAvenue = 14, -- pieces along each EDSA stretch between districts
	respawnSeconds = { 40, 90 },
	pay = { 2, 8 }, -- pesos per piece (Swerte tier 3 adds +1, a lucky day adds +1)
	kinds = {
		{ id = "Bote", label = "plastik na bote", weight = 3 },
		{ id = "Lata", label = "lata ng softdrinks", weight = 3 },
		{ id = "Supot", label = "plastik na supot", weight = 3 },
		{ id = "Sachet", label = "sachet ng shampoo", weight = 2 },
		{ id = "Karton", label = "karton", weight = 2 },
		{ id = "Styro", label = "styro ng pagkain", weight = 2 },
		{ id = "Diyaryo", label = "lumang diyaryo", weight = 1 },
	},
}

Config.GovIds = {
	SSS = "SSS",
	PhilHealth = "PhilHealth",
	PagIBIG = "Pag-IBIG",
	TIN = "TIN (BIR)",
}

--------------------------------------------------------------------------
-- MAP (🗺️ Mapa button). World positions (X, Z) of places, kept in sync by hand
-- with WorldBuilder. The map screen draws these over a Metro Manila-style layout.
-- +X is east, +Z is north.
--------------------------------------------------------------------------
Config.MapBounds = { minX = -380, maxX = 1960, minZ = -560, maxZ = 360 }
Config.MapAreas = {
	-- water and landmarks drawn on the map (and built in the world)
	ManilaBay = { label = "Manila Bay", minX = -380, maxX = -140, minZ = -560, maxZ = 360 },
	PasigRiver = { label = "Ilog Pasig", x = 440, width = 50 },
	LagunaDeBay = { label = "Laguna de Bay", minX = 1380, maxX = 1960, minZ = -560, maxZ = -300 },
	EDSA = { label = "EDSA", fromX = 150, toX = 1835, z = 0 },
	MRT = { label = "MRT", fromX = 150, toX = 1835, z = -34 },
}
Config.DistrictBounds = {
	BaybayAlon = { minX = -140, maxX = 310, minZ = -300, maxZ = 300 },
	Sentro = { minX = 565, maxX = 1035, minZ = -300, maxZ = 300 },
	SanBukid = { minX = 1365, maxX = 1835, minZ = -300, maxZ = 300 },
}
Config.MapPlaces = {
	-- Maynila
	{ district = "BaybayAlon", icon = "⛪", name = "Simbahan", x = 126, z = 52 },
	{ district = "BaybayAlon", icon = "🏀", name = "Plaza at Basketball Court", x = 10, z = 0 },
	{ district = "BaybayAlon", icon = "🧺", name = "Palengke", x = 115, z = -30 },
	{ district = "BaybayAlon", icon = "🏪", name = "Sari-sari ni Aling Nena", x = -38, z = -36 },
	{ district = "BaybayAlon", icon = "🍛", name = "Karinderya", x = -38, z = 36 },
	{ district = "BaybayAlon", icon = "🌴", name = "Baywalk", x = -128, z = 0 },
	{ district = "BaybayAlon", icon = "⚓", name = "Pantalan", x = -150, z = -90 },
	{ district = "BaybayAlon", icon = "💼", name = "PESO Office", x = 112, z = -62 },
	{ district = "BaybayAlon", icon = "🏛️", name = "Barangay Hall", x = 125, z = -88 },
	{ district = "BaybayAlon", icon = "💌", name = "Padala Center", x = 230, z = 32 },
	{ district = "BaybayAlon", icon = "🚙", name = "Sakayan ng Jeep", x = 195, z = 20 },
	-- Makati
	{ district = "Sentro", icon = "🏥", name = "Ospital", x = 650, z = 48 },
	{ district = "Sentro", icon = "🪪", name = "LTO", x = 710, z = 48 },
	{ district = "Sentro", icon = "🛍️", name = "Metro Mall", x = 770, z = 48 },
	{ district = "Sentro", icon = "🎧", name = "BPO Tower", x = 830, z = 48 },
	{ district = "Sentro", icon = "🏢", name = "Government Center", x = 872, z = 48 },
	{ district = "Sentro", icon = "🎓", name = "Pamantasan (Night School)", x = 920, z = 48 },
	{ district = "Sentro", icon = "🚗", name = "Casa · Dakila Motors", x = 1000, z = 55 },
	{ district = "Sentro", icon = "💼", name = "PESO Office", x = 650, z = -48 },
	{ district = "Sentro", icon = "💌", name = "Padala Center", x = 705, z = -45 },
	{ district = "Sentro", icon = "🏛️", name = "City Hall", x = 1015, z = -48 },
	{ district = "Sentro", icon = "🚙", name = "Sakayan ng Jeep", x = 595, z = -20 },
	-- Marikina
	{ district = "SanBukid", icon = "⛪", name = "Simbahan", x = 1440, z = 40 },
	{ district = "SanBukid", icon = "🏛️", name = "Barangay Hall", x = 1500, z = 45 },
	{ district = "SanBukid", icon = "🏫", name = "Paaralan", x = 1630, z = 48 },
	{ district = "SanBukid", icon = "💼", name = "PESO Office", x = 1720, z = 45 },
	{ district = "SanBukid", icon = "🌾", name = "Taniman", x = 1470, z = -50 },
	{ district = "SanBukid", icon = "🧺", name = "Palengke", x = 1575, z = -42 },
	{ district = "SanBukid", icon = "🚙", name = "Sakayan ng Jeep", x = 1395, z = -20 },
}

return Config
