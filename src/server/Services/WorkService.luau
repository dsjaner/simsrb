--[[
	WorkService — makes every job shift a ~3-minute playable activity.

	ActionService starts the shift (positions the character, runs the 3-minute timer,
	drains needs) and tells the client to open the WorkGame screen. The client then asks
	this service for tasks, one at a time, through the WorkTask RemoteFunction:

	  WorkTask:InvokeServer(nil)     → { task = <first task> }
	  WorkTask:InvokeServer(answer)  → { score, pay, text, task = <next task> }

	The server makes every task and keeps the right answer to itself. Task kinds:
	  choice   — pick 1 of 4 (customer orders, sukli math, quizzes). answer = option index.
	  sequence — memorise a short sequence of icons, then repeat it. answer = { indices }.
	  timing   — press when the needle is in the green zone, a few rounds. answer = score 0..1.
	  tap      — tap the targets as they pop up, avoid decoys. answer = hits.
	For timing and tap, the client reports how well you did; the server clamps it and
	ignores answers that come in faster than a person could play.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local ActionService = require(script.Parent.ActionService)

local WorkService = {}

local rng = Random.new()

local function pick<T>(list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function shuffle(list)
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

--------------------------------------------------------------------------
-- Task makers
--------------------------------------------------------------------------
local function choice(title: string, prompt: string, correct: string, wrongs: { string })
	local options = { correct }
	local pool = shuffle(table.clone(wrongs))
	for i = 1, math.min(3, #pool) do
		table.insert(options, pool[i])
	end
	shuffle(options)
	local answer = table.find(options, correct)
	return { kind = "choice", title = title, prompt = prompt, options = options, _answer = answer, _correct = correct }
end

-- A quiz item: { q, a, w = { wrong answers } }
local function quiz(title: string, items)
	local item = pick(items)
	return choice(title, item.q, item.a, item.w)
end

-- Questions whose wrong answers are the right answers of the other questions.
local function matchQuiz(title: string, items)
	local item = pick(items)
	local wrongs = {}
	for _, other in items do
		if other.a ~= item.a then
			table.insert(wrongs, other.a)
		end
	end
	return choice(title, item.q, item.a, wrongs)
end

local function pesos(n: number): string
	return "₱" .. tostring(n)
end

-- Sukli (change) math: pick the right amount of change.
local function sukli(title: string, prompt: string, total: number)
	local bills = { 20, 50, 100, 200, 500, 1000 }
	local candidates = {}
	for _, bill in bills do
		if bill > total then
			table.insert(candidates, bill)
		end
	end
	local paid = candidates[math.min(#candidates, rng:NextInteger(1, 2))]
	local change = paid - total
	local wrongs = {}
	for _, delta in { -10, 10, -5, 5, -20, 20, -1, 1 } do
		local w = change + delta
		if w > 0 and w ~= change then
			table.insert(wrongs, pesos(w))
		end
	end
	local task = choice(title, string.format(prompt, pesos(total), pesos(paid)) .. " Magkano ang sukli?", pesos(change), wrongs)
	return task
end

local function timing(title: string, prompt: string, icon: string, rounds: number, speed: number, zone: number)
	return { kind = "timing", title = title, prompt = prompt, icon = icon, rounds = rounds, speed = speed, zone = zone }
end

local function tap(title: string, prompt: string, icon: string, decoy: string?, count: number, life: number)
	return { kind = "tap", title = title, prompt = prompt, icon = icon, decoy = decoy, count = count, life = life }
end

local function sequence(title: string, prompt: string, symbols: { string }, length: number)
	local seq = {}
	for i = 1, length do
		seq[i] = rng:NextInteger(1, #symbols)
	end
	return { kind = "sequence", title = title, prompt = prompt, symbols = symbols, sequence = seq, _answer = seq }
end

--------------------------------------------------------------------------
-- Content per profession
--------------------------------------------------------------------------
local SUKI = { "Aling Nena", "Mang Tonyo", "Ate Joy", "Kuya Jun", "Totoy", "Aling Baby", "Lola Remedios", "Ate Precy" }

local PALENGKE = {
	{ "kamatis", "kilo", 60 }, { "sibuyas", "kilo", 120 }, { "bawang", "kilo", 140 }, { "bigas", "kilo", 50 },
	{ "itlog", "piraso", 9 }, { "pandesal", "piraso", 4 }, { "kangkong", "tali", 15 }, { "talong", "kilo", 80 },
}
local ISDA = { { "bangus", 180 }, { "tilapia", 120 }, { "galunggong", 200 }, { "dilis", 160 } }

local ULAM = {
	{ q = "Suki: \"Pabili po ng pang-sinigang!\"", a = "Sampalok (pang-asim)" },
	{ q = "Suki: \"Pabili po ng pang-adobo!\"", a = "Toyo at suka" },
	{ q = "Suki: \"Pabili po ng pang-tinola!\"", a = "Luya at sayote" },
	{ q = "Suki: \"Pabili po ng pang-kare-kare!\"", a = "Mani at bagoong" },
	{ q = "Suki: \"Pabili po ng pang-pinakbet!\"", a = "Ampalaya, talong at kalabasa" },
	{ q = "Suki: \"Pabili po ng pang-halo-halo!\"", a = "Yelo, gatas at sago" },
	{ q = "Suki: \"Pabili po ng pang-lumpiang shanghai!\"", a = "Lumpia wrapper at giniling" },
}

local SAKA = {
	{ q = "Tuyo at bitak-bitak ang lupa ng palayan.", a = "Patubigan ang palayan", w = { "Anihin agad", "Sunugin ang dayami", "Hayaan lang" } },
	{ q = "Maraming golden kuhol sa pitak.", a = "Pulutin at alisin ang mga kuhol", w = { "Dagdagan ang abono", "Magtanim agad ng punla", "Hayaan lang" } },
	{ q = "Ginintuan na at nakayuko ang mga uhay ng palay.", a = "Oras na para mag-ani", w = { "Magtanim ulit", "Diligan pa nang husto", "Bunutin ang punla" } },
	{ q = "May paparating na bagyo ayon sa PAGASA.", a = "Anihin na ang hinog na palay", w = { "Magtanim ng bagong punla", "Iwan ang palay sa bukid", "Magbilad ng palay sa kalsada" } },
	{ q = "Bago magtanim ng punla, ano muna ang ginagawa?", a = "Araruhin at suyurin ang putikan", w = { "Mag-ani", "Magbilad ng palay", "Magbenta sa bigasan" } },
}

local DRIVE = {
	{ q = "Pula ang ilaw trapiko.", a = "Huminto bago ang linya", w = { "Bilisan para makalusot", "Bumusina nang malakas", "Lumiko agad" } },
	{ q = "May tumatawid sa pedestrian lane.", a = "Huminto at paunahin sila", w = { "Businahan sila", "Bilisan bago sila makatawid", "Umiwas sa kabilang lane" } },
	{ q = "Dilaw ang ilaw trapiko.", a = "Bagalan at maghandang huminto", w = { "Bilisan pa", "Huminto sa gitna ng kanto", "Bumusina" } },
	{ q = "Pasahero: \"Para po!\"", a = "Huminto sa ligtas na babaan", w = { "Huminto sa gitna ng kalsada", "Huwag pansinin", "Bilisan pa" } },
	{ q = "Umuulan nang malakas at madulas ang daan.", a = "Bagalan at lumayo sa nasa unahan", w = { "Dikitan ang nasa unahan", "Patayin ang ilaw", "Mag-overtake" } },
	{ q = "May ambulansyang naka-wangwang sa likod mo.", a = "Tumabi para makadaan ito", w = { "Bilisan para hindi maabutan", "Huminto sa gitna", "Sundan ito nang malapit" } },
}

local TOOLS = {
	{ q = "Foreman: \"Pakiabot ang pang-sukat!\"", a = "Metro (tape measure)" },
	{ q = "Foreman: \"Pakiabot ang pamputol ng kahoy!\"", a = "Lagari" },
	{ q = "Foreman: \"Pakiabot ang pambaon ng pako!\"", a = "Martilyo" },
	{ q = "Foreman: \"Pakiabot ang panghalo ng semento!\"", a = "Pala" },
	{ q = "Foreman: \"Tingnan mo kung pantay ang pader!\"", a = "Level (lebel)" },
	{ q = "Foreman: \"Pakiabot ang panghigpit ng turnilyo!\"", a = "Distornilyador" },
}

local TRIVIA = {
	{ q = "Sino ang sumulat ng \"Noli Me Tangere\"?", a = "Jose Rizal", w = { "Andres Bonifacio", "Apolinario Mabini", "Emilio Aguinaldo" } },
	{ q = "Kailan idineklara ang kalayaan ng Pilipinas?", a = "Hunyo 12, 1898", w = { "Hulyo 4, 1946", "Disyembre 30, 1896", "Agosto 21, 1983" } },
	{ q = "Ano ang pinakamataas na bundok sa Pilipinas?", a = "Bundok Apo", w = { "Bundok Pulag", "Bulkang Mayon", "Bundok Makiling" } },
	{ q = "Ano ang pinakamalaking isla ng Pilipinas?", a = "Luzon", w = { "Mindanao", "Samar", "Palawan" } },
	{ q = "Sino ang nagtatag ng Katipunan?", a = "Andres Bonifacio", w = { "Jose Rizal", "Juan Luna", "Emilio Jacinto" } },
	{ q = "Saang probinsya matatagpuan ang Chocolate Hills?", a = "Bohol", w = { "Albay", "Ilocos Norte", "Batangas" } },
	{ q = "Saang probinsya matatagpuan ang Bulkang Mayon?", a = "Albay", w = { "Batangas", "Sorsogon", "Camarines Sur" } },
	{ q = "Anong lungsod ang tinaguriang \"Shoe Capital of the Philippines\"?", a = "Marikina", w = { "Makati", "Pasig", "Cebu" } },
	{ q = "Ano ang pambansang bulaklak ng Pilipinas?", a = "Sampaguita", w = { "Gumamela", "Rosas", "Ilang-ilang" } },
	{ q = "Ano ang pambansang ibon ng Pilipinas?", a = "Agila ng Pilipinas", w = { "Maya", "Kalaw", "Tikling" } },
	{ q = "Anong ilog ang dumadaloy sa gitna ng Kalakhang Maynila?", a = "Ilog Pasig", w = { "Ilog Cagayan", "Ilog Agno", "Ilog Bicol" } },
}

local CARE = {
	{ q = "May lagnat ang pasyente (38.5°C).", a = "Kunin ang vital signs at i-report sa doktor", w = { "Pauwiin agad", "Bigyan ng kape", "Balewalain muna" } },
	{ q = "May maliit na gasgas sa tuhod ang bata.", a = "Linisin ng malinis na tubig at takpan ng benda", w = { "Lagyan ng toothpaste", "Hayaang nakabukas at madumi", "Lagyan ng kape" } },
	{ q = "Nahilo ang pasyente dahil sa init.", a = "Paupuin sa malamig na lugar at painumin ng tubig", w = { "Pabalikin sa arawan", "Painumin ng softdrinks at pasayawin", "Hayaang nakatayo" } },
	{ q = "Oras na ng gamot ni Lolo.", a = "Ibigay ang gamot ayon sa reseta at oras", w = { "Doblehin ang dosis", "Laktawan muna", "Ibigay ang gamot ng ibang pasyente" } },
	{ q = "Bago humawak ng pasyente:", a = "Maghugas ng kamay", w = { "Mag-cellphone muna", "Kumain muna", "Wala nang kailangan" } },
}

local CALLS = {
	{ q = "Caller: \"My internet is so slow!\"", a = "I'm sorry about that. Let me run a line test for you.", w = { "That's not my problem.", "*binaba ang tawag*", "Bukas ka na lang tumawag." } },
	{ q = "Caller: \"I was charged twice this month!\"", a = "I apologize. Let me check your bill and process a refund.", w = { "Bayaran n'yo na lang po.", "Wala po akong magagawa.", "*naka-mute*" } },
	{ q = "Galit na galit at sumisigaw ang caller.", a = "Stay calm, listen, and acknowledge the concern.", w = { "Sigawan din pabalik", "I-mute at hayaan", "Ibaba agad ang tawag" } },
	{ q = "Caller: \"Can I talk to your supervisor?\"", a = "Sure, let me transfer you. Please hold.", w = { "No.", "Wala po kaming supervisor.", "*binaba ang tawag*" } },
	{ q = "Bago tapusin ang tawag:", a = "Is there anything else I can help you with?", w = { "Bye!", "*binaba agad*", "Sana hindi ka na tumawag ulit." } },
}

local SEA = {
	{ q = "Aling bahagi ng barko ang \"port\"?", a = "Kaliwa (nakaharap sa unahan)", w = { "Kanan (nakaharap sa unahan)", "Hulihan", "Ilalim" } },
	{ q = "Aling bahagi ng barko ang \"starboard\"?", a = "Kanan (nakaharap sa unahan)", w = { "Kaliwa (nakaharap sa unahan)", "Unahan", "Ilalim" } },
	{ q = "Ano ang \"bow\" ng barko?", a = "Unahan", w = { "Hulihan", "Kaliwa", "Bubong" } },
	{ q = "Ano ang \"stern\" ng barko?", a = "Hulihan", w = { "Unahan", "Kanan", "Makina" } },
	{ q = "Ano ang ibig sabihin ng \"Mayday\" sa radyo?", a = "May emergency, humihingi ng tulong", w = { "Magandang umaga", "Dumating na sa pantalan", "Oras na ng kain" } },
	{ q = "Anong kulay ng ilaw sa port side ng barko sa gabi?", a = "Pula", w = { "Berde", "Puti", "Asul" } },
}

local DIAGNOSE = {
	{ q = "Mataas na lagnat, pantal, at masakit ang kasu-kasuan. Tag-ulan.", a = "Posibleng dengue, ipa-CBC", w = { "Sipon lang", "Sunburn", "Pilay" } },
	{ q = "Ubo, sipon at lagnat nang 2 araw.", a = "Trangkaso: pahinga at maraming tubig", w = { "Operahan agad", "Ipa-X-ray ang paa", "Pilay" } },
	{ q = "Laging nauuhaw, madalas umihi, at pumapayat.", a = "Suriin ang blood sugar", w = { "Sipon lang", "Ipa-X-ray ang braso", "Bigyan ng kendi" } },
	{ q = "Nahulog sa hagdan, namamaga at masakit ang braso.", a = "Ipa-X-ray ang braso", w = { "Suriin ang blood sugar", "Bigyan ng ubo syrup", "Pauwiin na lang" } },
	{ q = "Lumusong sa baha, ngayon may lagnat at masakit ang binti.", a = "Posibleng leptospirosis, ipa-check agad", w = { "Sipon lang", "Pagod lang", "Sunburn" } },
}

local MARKET_ICONS = { "🍅", "🧅", "🧄", "🥚", "🐟", "🍚", "🥬", "🌶️" }
local TOOL_ICONS = { "🔨", "🪚", "📏", "🧱", "🪣", "🪛" }
local CODE_ICONS = { "🔴", "🟢", "🔵", "🟡", "🟣", "🟠" }
local MED_ICONS = { "🧼", "🧤", "💉", "🩹", "🩺", "💊" }

local function marketSukli(title)
	local item = pick(PALENGKE)
	local qty = rng:NextInteger(1, if item[3] < 20 then 12 else 4)
	return sukli(title, string.format("Bumili si %s ng %d %s ng %s (₱%d bawat %s). %%s lahat. Nagbayad ng %%s.",
		pick(SUKI), qty, item[2], item[1], item[3], item[2]), qty * item[3])
end

local function fishSukli(title)
	local fish = pick(ISDA)
	local kilos = rng:NextInteger(1, 3)
	return sukli(title, string.format("Bumili si %s ng %d kilo ng %s (₱%d/kilo). %%s lahat. Nagbayad ng %%s.",
		pick(SUKI), kilos, fish[1], fish[2]), kilos * fish[2])
end

local function fareSukli(title)
	local riders = rng:NextInteger(1, 4)
	return sukli(title, string.format("\"Bayad po! %d pasahero.\" (₱%d bawat isa) %%s lahat. Inabot ang %%s.",
		riders, Config.JeepFarePerHop), riders * Config.JeepFarePerHop)
end

local function mathQuestion(title)
	local a, b = rng:NextInteger(3, 12), rng:NextInteger(3, 12)
	local correct = a * b
	local wrongs = {}
	for _, d in { -a, a, -b, b, -1, 1, 2, -2 } do
		if correct + d > 0 and d ~= 0 then
			table.insert(wrongs, tostring(correct + d))
		end
	end
	return choice(title, string.format("Estudyante: \"Ma'am/Sir, ano po ang %d × %d?\"", a, b), tostring(correct), wrongs)
end

-- Each profession: a list of task makers. `lvl` = the job's skill level (0..10),
-- which makes the timing zone a bit wider and the targets stay a bit longer.
local POOLS: { [string]: { (lvl: number) -> any } } = {
	Mangingisda = {
		function(lvl)
			return timing("🎣 Hila na!", "Kumagat na ang isda! Pindutin ang HILA kapag nasa berde ang karayom.", "🐟", 3, 0.9, 0.16 + lvl * 0.01)
		end,
		function(lvl)
			return tap("🐟 Ayusin ang huli", "I-tap ang mga isda para ilagay sa banyera. Huwag ang basura!", "🐟", "🧴", 9, 1.3 + lvl * 0.05)
		end,
		function()
			return fishSukli("🧺 Benta sa pantalan")
		end,
	},
	Magsasaka = {
		function(lvl)
			return tap("🌱 Magtanim ng punla", "I-tap ang bawat bakanteng pitak para itanim ang punla. Huwag ang kuhol!", "🌱", "🐌", 9, 1.3 + lvl * 0.05)
		end,
		function(lvl)
			return tap("🌾 Anihin ang palay", "I-tap ang hinog na palay. Huwag pa ang hilaw!", "🌾", "🌿", 9, 1.2 + lvl * 0.05)
		end,
		function()
			return quiz("👨‍🌾 Anong gagawin mo?", SAKA)
		end,
	},
	Tindero = {
		function()
			return marketSukli("🧾 Sukli, suki!")
		end,
		function()
			return matchQuiz("🧺 Ano ang ibibigay mo?", ULAM)
		end,
		function()
			return sequence("📝 Listahan ni suki", "Tandaan ang order ni suki, tapos ibigay sa tamang pagkakasunod.", MARKET_ICONS, 4)
		end,
	},
	Drayber = {
		function(lvl)
			return timing("🛑 Para po!", "Pumreno kapag nasa tapat na ng sakayan (berde) ang jeep.", "🚙", 3, 0.8, 0.16 + lvl * 0.01)
		end,
		function()
			return fareSukli("💰 Bayad po!")
		end,
		function()
			return quiz("🚦 Ligtas na pagmamaneho", DRIVE)
		end,
	},
	Karpintero = {
		function(lvl)
			return timing("🔨 Pukpok!", "Pukpukin ang pako kapag nasa berde ang martilyo.", "🔨", 4, 1.1, 0.15 + lvl * 0.01)
		end,
		function()
			return matchQuiz("🧰 Utos ng foreman", TOOLS)
		end,
		function()
			return sequence("🧱 Tamang pagkakasunod", "Tandaan ang mga gamit na hiningi ng foreman, tapos iabot sa tamang pagkakasunod.", TOOL_ICONS, 4)
		end,
	},
	Guro = {
		function()
			return quiz("📚 Tanong ng estudyante", TRIVIA)
		end,
		function()
			return mathQuestion("✏️ Math time!")
		end,
		function(lvl)
			return tap("🤫 Tahimik, klase!", "Sitahin ang maiingay na estudyante. Huwag istorbohin ang nagbabasa!", "🗣️", "📖", 9, 1.3 + lvl * 0.05)
		end,
	},
	Nars = {
		function()
			return quiz("🩺 Anong gagawin mo?", CARE)
		end,
		function(lvl)
			return tap("🔔 Call lights", "May tumatawag sa ward! I-tap ang bawat 🔔 bago ito mawala.", "🔔", nil, 9, 1.3 + lvl * 0.05)
		end,
		function(lvl)
			return timing("🩺 Blood pressure", "Pindutin kapag nasa berde ang karayom ng BP gauge.", "🩺", 3, 0.9, 0.16 + lvl * 0.01)
		end,
	},
	CallCenter = {
		function()
			return quiz("🎧 Ano ang sasabihin mo?", CALLS)
		end,
		function()
			return sequence("🎫 Ticket code", "Tandaan ang ticket code ng customer, tapos i-type ito.", CODE_ICONS, 5)
		end,
		function(lvl)
			return tap("☎️ Sagutin ang mga linya", "Ang daming tumatawag! I-tap ang bawat ☎️ bago ito mawala.", "☎️", nil, 10, 1.2 + lvl * 0.05)
		end,
	},
	Seaman = {
		function(lvl)
			return timing("⚓ Itali ang lubid", "Hilahin ang lubid kapag nasa berde para maitali ang barko sa daungan.", "⚓", 3, 0.9, 0.16 + lvl * 0.01)
		end,
		function()
			return quiz("🧭 Tanong ng kapitan", SEA)
		end,
		function(lvl)
			return tap("🧽 Linisin ang deck", "I-tap ang mga mantsa ng langis sa deck. Huwag ang lubid!", "🛢️", "🪢", 9, 1.3 + lvl * 0.05)
		end,
	},
	Doktor = {
		function()
			return quiz("🥼 Ano ang diagnosis?", DIAGNOSE)
		end,
		function()
			return sequence("🧤 Tamang proseso", "Tandaan ang tamang hakbang ng procedure, tapos gawin sa tamang pagkakasunod.", MED_ICONS, 5)
		end,
		function(lvl)
			return timing("❤️ Pakinggan ang puso", "Pindutin kapag nasa berde ang tibok para mabilang ang heart rate.", "❤️", 3, 1.0, 0.15 + lvl * 0.01)
		end,
	},
}

local PRAISE = { "Ayos!", "Galing!", "Tama!", "Swabe!", "Pak! Ganern!", "Sakto!" }
local OOPS = { "Ay, sablay!", "Mali!", "Medyo sablay...", "Hindi 'yan!" }

--------------------------------------------------------------------------
-- Shift state (lives on the ActionService state as state.shift)
--------------------------------------------------------------------------
local function newTask(player: Player, shift)
	local pool = POOLS[shift.profession]
	if not pool then
		return nil
	end
	-- don't repeat the same kind of task twice in a row when there's a choice
	local index = rng:NextInteger(1, #pool)
	if #pool > 1 and index == shift.lastPool then
		index = (index % #pool) + 1
	end
	shift.lastPool = index
	local def = Config.Actions[shift.actionId]
	local lvl = Config.skillLevel(player:GetAttribute("Skill_" .. (def.skill or "")))
	local task = pool[index](lvl)
	shift.task = task
	shift.issuedAt = os.clock()
	-- send a copy without the hidden fields
	local public = {}
	for k, v in task do
		if string.sub(k, 1, 1) ~= "_" then
			public[k] = v
		end
	end
	public.number = shift.answered + 1
	return public
end

local function minSeconds(task): number
	if task.kind == "timing" then
		return task.rounds * 0.6
	elseif task.kind == "tap" then
		return task.count * 0.45
	elseif task.kind == "sequence" then
		return #task.sequence * 0.9
	end
	return Config.Work.minTaskSeconds
end

local function grade(task, answer: any): (number, string)
	if task.kind == "choice" then
		if tonumber(answer) == task._answer then
			return 1, pick(PRAISE)
		end
		return 0, pick(OOPS) .. " Ang tama: " .. task._correct
	elseif task.kind == "sequence" then
		if type(answer) ~= "table" then
			return 0, pick(OOPS)
		end
		local right = 0
		for i, v in task._answer do
			if tonumber(answer[i]) == v then
				right += 1
			end
		end
		local score = right / #task._answer
		if score >= 1 then
			return 1, pick(PRAISE) .. " Perpekto ang memorya mo!"
		end
		return score, string.format("%d sa %d ang tama.", right, #task._answer)
	elseif task.kind == "timing" then
		local score = math.clamp(tonumber(answer) or 0, 0, 1)
		return score, if score >= 0.8 then pick(PRAISE) elseif score >= 0.4 then "Pwede na!" else pick(OOPS)
	elseif task.kind == "tap" then
		local hits = math.clamp(math.floor(tonumber(answer) or 0), 0, task.count)
		local score = hits / task.count
		return score, string.format("%s %d sa %d!", if score >= 0.8 then pick(PRAISE) else "Sige pa!", hits, task.count)
	end
	return 0, ""
end

local function onWorkTask(player: Player, answer: any)
	local state = ActionService.getState(player)
	local shift = state and state.shift
	if not shift then
		return nil
	end
	if answer == nil then
		-- (re)send the current task, or make the first one
		if shift.task then
			local public = {}
			for k, v in shift.task do
				if string.sub(k, 1, 1) ~= "_" then
					public[k] = v
				end
			end
			public.number = shift.answered + 1
			shift.issuedAt = os.clock()
			return { task = public }
		end
		return { task = newTask(player, shift) }
	end
	local task = shift.task
	if not task then
		return { task = newTask(player, shift) }
	end
	if os.clock() - shift.issuedAt < minSeconds(task) then
		return { score = 0, pay = 0, text = "Dahan-dahan lang! Gawin nang maayos.", task = nil, retry = true }
	end
	local score, text = grade(task, answer)
	shift.answered += 1
	if score >= 0.7 then
		shift.good += 1
	end
	local pay = 0
	if shift.answered <= Config.Work.maxPaidTasks then
		pay = ActionService.payTask(player, score)
	else
		text ..= " (Overtime na, wala nang dagdag na bayad.)"
	end
	return { score = score, pay = pay, text = text, task = newTask(player, shift) }
end

function WorkService.init()
	Remotes.WorkTask.OnServerInvoke = onWorkTask
end

return WorkService
