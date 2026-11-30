# Bahay Buhay 🏠🇵🇭

A Filipino-themed adulting life-sim for Roblox, inspired by Sims-style games but simpler: you start as a young adult in a Metro Manila-style city.

Pick your district, get your own house, look after your needs, earn pesos, get your government IDs and driver's license, buy a car, make friends with the *kapitbahay*, and help your family.

Everything (world, buildings, furniture, UI) is made in code from parts, so you don't need to upload any meshes, decals or sounds to start.

---

## Beta (v0.2) — Adulting sa Metro Manila

You start as a **22-year-old who just *bumukod*** (moved out of your parents' house) in **Kalakhang Maynila**, a Metro Manila-style city. No childhood stages. The game is about *adulting*: getting your requirements, your first sahod, paying upa, getting a license, buying a car, and sending help to your family.

### One city, three districts
Everyone can go anywhere. You **choose which district you live in**. The first choice is free. Later moves cost ₱500 at any Barangay Hall or City Hall, and your furniture comes with you.

| District | Feel | Upa/day | Prices | Pay |
|---|---|---|---|---|
| ⛪ **Maynila** | Old Manila by Manila Bay: Baywalk, simbahan, palengke, plaza, pier | ₱80 | ×1.0 | ×1.0 |
| 🏙️ **Makati** | CBD: BPO, hospital, Metro Mall, LTO, Government Center, Casa, Pamantasan | ₱160 | ×1.3 | ×1.25 |
| 👟 **Marikina** | Quiet riverside city with farmland at its edge | ₱50 | ×0.85 | ×0.9 |

The districts are joined by **EDSA**, about 1,700 studs end to end. The **MRT** runs above it on pillars, with stations at each district. EDSA crosses **Ilog Pasig** on a bridge and is lined with towers and *BAWAL UMIHI DITO*-style billboards. **Manila Bay** lies to the west and **Laguna de Bay** to the south-east.

### 🗺️ Mapa
Press **M** or the 🗺️ button to open a Metro Manila-style map. It shows Manila Bay, the three districts, EDSA, the MRT, Ilog Pasig, Laguna de Bay, pins for the main places, your house 🏠, and a live dot for where you are. Tap a district or pin to read about it.

### Dais ng Kapalaran (dice of fortune)
- **First login:** the server rolls **2d6** for each of 💰 **Yaman** (wealth), 🍀 **Swerte** (luck) and 🧬 **Galing** (talent). A sum of 2–5 is the low tier (28%), 6–8 the middle (44%), 9–12 the high tier (28%). It also picks a natural talent skill and your parents' jobs (they live elsewhere in the city and only text you). Your starting Yaman sets your pesos, your daily padala from home, and your schooling (high school / TESDA / college).
- **Every new day you log in:** pick **one** metric and roll again. If the roll lands in a higher tier, that metric goes **up one tier**. It never goes down, so nothing resets.
  - A **login streak** adds +1 to the roll from day 3 and +2 from day 7. The *Pinagpala* perk adds +1.
  - The same roll sets **today's luck**: 🌧️ Malas na Araw (≤4), ⛅ Karaniwan (5–9), 🌈 Swerteng Araw (10–11), 🎰 JACKPOT (12+, plus ₱500). Today's luck changes jeepney-ride events and your LTO exam chances.
- Only your **age** is visible to other players. Everything else is in your private 🪪 **Ako** panel.

### Getting around
- **Your own car.** Pass the driving exam at the **LTO** in Makati (₱600 before district pricing, 8AM–5PM; your chance goes up with Pagmamaneho skill and today's luck). Then buy a car at the **Casa · Dakila Motors**:
  - Segunda-manong Kotse ₱6,000 · Multicab ₱12,000 · Owner-Type Jeep ₱20,000 · SUV ₱45,000
  - Press **🚗 Kotse** to bring it out beside you (press again to park it). Walk up and press **E** to drive. **W/S** = gas/reverse, **A/D** = steer, **Space** = get out. On phones, the thumbstick drives.
  - Only you can drive your car. Friends can press **E** to ride in the passenger seats.
  - Each car adds ₱40/day to your bills (gasolina + rehistro).
- **Jeepney stops.** Every district has a *Sakayan ng Jeep*. Pick a destination and pay ₱13 per district crossed. Rides can bring surprise events (barya on the floor, Ninong Boy, a pickpocket, traffic...), weighted by your Swerte and today's luck.

### Adulting challenges (📋 Hamon) and perks
| Challenge | Goal | Reward |
|---|---|---|
| 💵 Unang Sahod | Finish your first work shift | ₱200 |
| 🪪 Kumpleto sa Requirements | Get SSS, PhilHealth, Pag-IBIG and TIN at the Government Center (long pila, office hours) | ₱300 + **May Benepisyo** perk (+5% pay) |
| 🪪 May Lisensya Na! | Pass the LTO exam | ₱250 |
| 🚗 Unang Kotse | Buy a car | ₱500 |
| 🧾 Walang Utang | Pay upa and bills in full 3 mornings in a row | ₱300 |
| 🐷 Ipon Challenge | Have ₱5,000 at once | **Matipid** perk (−10% bills) |
| 💌 Tulong sa Pamilya | Send ₱500 to your family twice at a Padala Center | **Pinagpala** perk (+1 daily dice) |
| 🍳 Marunong Nang Magluto | Cook 5 ulam | ₱150 |
| 🤝 Mabuting Kapitbahay | Become Kaibigan with 2 neighbours | ₱200 |
| 💪 Masipag | Finish 10 work shifts | ₱400 + **Masipag** perk (+5% pay) |
| 🎓 Graduate na! | Finish 5 night classes at the Pamantasan | ₱500, and you're a college graduate |
| 🧹 Malinis na Lungsod | Pick up 30 pieces of kalat (trash) along the roads | ₱250 |

### Careers
The **PESO Office** (one in every district) lists 10 professions: Mangingisda, Magsasaka, Tindero, Drayber, Karpintero, Guro, Nars, Call Center Agent, Seaman, Doktor. Some jobs can only be done in certain districts. Guro, Nars and Seaman need college; Doktor needs 12 night classes in total. **Night school** runs 5PM–10PM at the Pamantasan in Makati.

### Work is a real activity (about 3 minutes per shift)
Starting a job opens the **💼 WorkGame** screen. For 3 minutes the server deals one small task at a time, and each task pays right away based on how well you did. Every career has three kinds of tasks, for example:

| Career | Tasks |
|---|---|
| 🎣 Mangingisda | Hila ng lambat (timing) · ayusin ang huli, iwas basura (tap) · sukli sa pantalan (math) |
| 🌾 Magsasaka | Magtanim ng punla, iwas kuhol (tap) · anihin ang hinog na palay (tap) · "Anong gagawin mo?" farm scenarios |
| 🧺 Tindero | Sukli, suki! (math) · pang-sinigang, pang-adobo… (pick the right ingredients) · listahan ni suki (memory) |
| 🚙 Drayber | "Para po!" (timing) · "Bayad po!" fare change at ₱13 each · safe-driving questions |
| 🔨 Karpintero | Pukpok ng pako (timing) · utos ng foreman (tools) · tamang pagkakasunod (memory) |
| 📚 Guro | Filipino trivia from students · multiplication · tahimik, klase! (tap) |
| 🩺 Nars | Basic patient care questions · call lights (tap) · blood pressure (timing) |
| 🎧 Call Center | Pick the right line for the caller · ticket code (memory) · ringing lines (tap) |
| ⚓ Seaman | Itali ang lubid (timing) · port/starboard, Mayday (quiz) · linisin ang deck (tap) |
| 🥼 Doktor | Simple diagnosis cases · procedure steps (memory) · pakinggan ang puso (timing) |

A perfect shift pays the job's full pay (about 3× the old 30-second shift). Doing at least 80% of 8+ tasks well adds a **Bonus ni Boss** (+15%). Higher skill makes the timing zones wider and the targets stay longer. Wrong answers show the right one, so the quizzes also teach a little. Everything is in `Config.Work` and `server/Services/WorkService.luau`.

### A busier city
- Every district is now packed: side streets with sidewalks and lamps, rows of **shophouses** (botika, bigasan, vulcanizing, sapatos ng Marikina…), **paupahan apartments** with sampayan and aircon, and towers in Makati. EDSA between districts is lined with buildings too. The fill never builds on top of a landmark or in front of a job site.
- **13 new neighbours** you can talk to (Kuya Taho, Aling Baby, Kuya Rider, Tanod Bert, Totoy, Manong Guard, Ate Maricel, Ate Precy, Kuya Dodong, Aling Cora, Mang Celso, Lola Pacing, Kuya Paeng), for 19 in all, plus **passers-by** walking the streets of every district.
- **Kalat** (bottles, cans, supot, sachets, karton, styro, diyaryo) lies along the roads. Press **Pulutin** for ₱2–8 (a little more with high Swerte or a lucky day). Picked-up trash comes back elsewhere after 40–90 seconds. Tires, sako, LPG tanks, paso and kariton clutter the sidewalks for looks.

### Daily bills
Every 6AM: **upa** (by district) + **kuryente at tubig** (by furniture) + **car upkeep**, minus the Matipid perk. Pay them in full to keep your Walang Utang streak.

- **StreamingEnabled** is on (set in the place file and in `default.project.json`), so phones only load the area around the player.

## Features

| System | What it does |
|---|---|
| **Needs (Pangangailangan)** | Six needs decay over time: Kabusugan (hunger), Lakas (energy), Kalinisan (hygiene), Saya (fun), Pakikisama (social), Banyo (bladder). If a need runs out, something happens: you pass out on the floor, have an "accident", or walk slower. |
| **Mood + Parol** | Your average need sets your mood (*Masayang-masaya → Pagod at stressed*). A floating **parol star** over your head shows it, and mood changes your job pay. |
| **Actions** | Use objects through ProximityPrompts (key **E**). Each action is timed and puts your character in position (stand, sit or lie down). An emoji thought bubble shows over your head and a progress bar shows on screen. Moving or jumping cancels the action. |
| **Jobs (Trabaho)** | Drive a **jeepney** (5AM–10PM), sell at the **palengke** (4AM–6PM), or go fishing in a **bangka**. Pay comes in while you work. |
| **Skills (Kasanayan)** | Pagluluto, Pagkanta, Basketball, Pangingisda, Pagmamaneho, Pagtitinda. Higher levels make cooking more filling and raise job pay. |
| **Relationships (Relasyon)** | Talk to Aling Nena, Mang Tonyo, Lola Remedios and Kuya Jun: *Makipagkwentuhan*, *Makichismis*, *Magmano*. Levels go from *Hindi pa Kilala* up to *Parang Kapamilya*. Relationships fade a little each day. |
| **Build mode (Gawa)** | Press **B**. Buy furniture from a catalog, preview it as a ghost (green/red), rotate with **R**, place with a click, and sell back with **X** (60% refund). |
| **Day/night + bills** | 14 real minutes is one in-game day. Lamps and parols light up at night. Every 6AM, *kuryente at tubig* (electricity and water) bills are charged based on how much furniture you have. |
| **Saving** | DataStore saves pesos, needs, skills, relationships and your full furniture layout. |
| **Multiplayer** | 18 lots (6 per district), one per player. Videoke and basketball give extra Pakikisama when another player is nearby. Friends can ride in your car. |

### Maynila's barangay
- **Plaza:** basketball court, Aling Nena's sari-sari store (with hanging *tingi* sachets), karinderya (*turo-turo*), videoke pavilion with monobloc chairs, poso (water pump), monument, and banderitas strung between lamp posts.
- **East:** jeepney terminal (2 jeepneys), palengke (3 stalls), simbahan with a bell tower, barangay hall.
- **West:** Baywalk on Manila Bay with coconut trees, a cottage, and bangkas with *katig* (outriggers).
- **Residential:** 6 lots, each with a concrete bungalow (window grills, red GI roof, porch), a fence, a name sign, and coconut trees. The bahay kubo model is still in the code (`Config.HouseTypes.Kubo`) if you want it back for a district.

### Things to buy and do
| Furniture | Price | Action |
|---|---|---|
| Banig / Kamang Kawayan | ₱150 / ₱650 | Matulog, Umidlip |
| Kalan | ₱400 | Sinangag, Adobo, Pancit Bihon, Sinigang |
| Hapag-Kainan | ₱350 | Mag-merienda |
| Timba at Tabo / Inidoro | ₱120 / ₱300 | Maligo / CR |
| TV (de-kahon) | ₱900 | Teleserye, Balita |
| Videoke | ₱1,500 | Kumanta (with a random score!) |
| Duyan, Bentilador, Aparador, Altar, Sampaguita, Parol | ₱80–₱450 | Rest, cool off, change clothes, pray, water plants, decor |

Public places: sari-sari store (pandesal, turon, balut, kakanin, palamig), karinderya (tapsilog, lugaw, halo-halo), simbahan (*Magsimba*), poso (*Maghilamos*).

---

## Setup

### Easiest — open the ready-made place file
Open `release/BahayBuhay.rbxlx` in Roblox Studio (File → Open from File), then press **Play**.
If you change the code, rebuild it with `python3 tools/build_place.py`.

### Option A — Rojo (recommended)
1. Install [Rojo](https://rojo.space/) (CLI 7.x) and the Rojo plugin in Roblox Studio.
2. In this folder, run:
   ```bash
   rojo serve
   ```
3. In Studio, open a new **Baseplate** place, click **Rojo → Connect**, then press **Play**.

To make a place file without Studio syncing:
```bash
rojo build -o BahayBuhay.rbxl
```

### Option B — Copy and paste into Studio
Make these objects and paste each file's contents in:

| Studio location | Type | File |
|---|---|---|
| `ReplicatedStorage › Shared` (Folder) | ModuleScript `Config`, `Util`, `Models` | `src/shared/*.luau` |
| `ServerScriptService › Server` (Folder) | Script `Main` | `src/server/Main.server.luau` |
| `ServerScriptService › Server › Services` (Folder) | ModuleScripts (one per file) | `src/server/Services/*.luau` |
| `StarterPlayer › StarterPlayerScripts › Client` (Folder) | LocalScript `Main` | `src/client/Main.client.luau` |
| `… › Client` | ModuleScript `BuildMode` | `src/client/BuildMode.luau` |
| `… › Client › UI` (Folder) | ModuleScripts `Theme`, `HUD`, `Menus` | `src/client/UI/*.luau` |

### Studio settings
- **Saving in Studio:** Game Settings → Security → turn on *Enable Studio Access to API Services*. Without it the game still runs, but progress isn't saved.
- **Max players:** set this to **18** (one per lot) under Game Settings → Places.
- The default Baseplate is removed automatically when the server starts.

---

## Controls
| Key | Action |
|---|---|
| **E** | Interact with the object or person in front of you |
| **W/A/S/D**, **Space** | Moving or jumping cancels the current action |
| **B** | Enter/exit build mode |
| **R** / **X** / **Q** | Rotate / sell / deselect (in build mode) |
| **Esc** | Close menus |
| **W/S/A/D** (in your car) | Gas / reverse / steer. **Space** gets out |
| **M** | Open/close the 🗺️ map |
| Side buttons | 🏠 Bahay (go home) · 🔨 Gawa · 📊 Kasanayan · ❤️ Relasyon · 🪪 Ako · 📋 Hamon · 🚗 Kotse · 🗺️ Mapa |

---

## Code layout
```
src/
  shared/                 (ReplicatedStorage.Shared)
    Config.luau           all tunables: needs, actions, stations, furniture, NPCs, skills
    Models.luau           procedural builders for every 3D object
    Util.luau             helpers (part factory, peso/clock formatting, hours)
  server/                 (ServerScriptService.Server)
    Main.server.luau      bootstrap, player join/leave, autosave, daily bills
    Services/
      WorldBuilder        lighting, terrain, the three districts, EDSA, MRT, Pasig, bays, dense city blocks
      LotService          18 lots (6 per district), assignment, moving, signs
      IdentityService     Dais ng Kapalaran: first roll, daily roll, today's luck
      VehicleService      cars (buy, spawn, ownership) and jeepney fast travel
      ChallengeService    adulting challenges and perks
      CareerService       PESO job board
      BuildService        place/sell furniture (server-validated), (de)serialize layout
      StationService      ProximityPrompts → actions or choice menus
      ActionService       timed actions: positioning, effects, pay, skills, relationships
      WorkService         the 3-minute job shifts: makes and grades WorkGame tasks
      TrashService        kalat along the roads: spawn, Pulutin, pay, respawn
      NeedsService        decay, mood, warnings, consequences
      NPCService          neighbours and passers-by: rigs, wandering, speech bubbles
      TimeService         day/night cycle, night lights, morning callbacks
      DataService         DataStore load/save
      Overhead            parol mood star + thought bubble
      Remotes             RemoteEvents/Functions
  client/                 (StarterPlayerScripts.Client)
    Main.client.luau      HUD bootstrap, side buttons, cancel-on-move
    BuildMode.luau        ghost preview, catalog, place/rotate/sell
    CarDrive.luau         drives your car while you're in its DriveSeat (client-owned physics)
    UI/Theme, HUD, Menus  UI building blocks, HUD, station/PESO/district/Casa/jeep menus, side panels
    UI/DiceRoll           first-login and daily dice screens
    UI/MapView            the 🗺️ Metro Manila map
    UI/WorkGame           the playable job shift screen
```

State replicates through **player attributes** (`Pesos`, `Need_*`, `Skill_*`, `Rel_*`, `CurrentAction`, `ActionProgress`, `Mood`), so the UI just listens for changes. The server is authoritative for money, needs and placement.

---

## Extending it

**Add a food or activity.** Add an entry to `Config.Actions`, then add its id to a station's `actions` list in `Config.Stations`. No other code changes are needed.

**Add furniture.**
1. Write `Builders.MyThing()` in `Models.luau`. The pivot goes at floor centre, +Z is the front, and you add a `UsePoint` part (or a Seat named `UsePoint`).
2. Add a `Config.Stations.MyThing` entry.
3. Add a `Config.Furniture` entry.

**Tune balance.** Need decay rates, prices, pay, day length, bills and starting pesos are all in `Config.luau`.

### Ideas for next steps
- Custom animations (sleeping, cooking, singing): put animation asset ids into the action defs and play them in `ActionService.positionCharacter`.
- Sound: rooster at sunrise, videoke music, jeepney horn, rain on a nipa roof.
- Fiesta events (banderitas plus a lechon feast) and Pasko season (more parols, Noche Buena).
- More jobs: tricycle driver, sari-sari store owner, call-center agent at night.
- Weather: typhoon days and *tag-ulan* (rainy season).
- Wall and floor painting, and second-floor building.
- Family/household: live together with friends on one lot.
- Use real meshes for the jeepney, people and furniture once you have art.

---

## Notes and limitations
- The code has **not yet been run in Roblox Studio**. Play-test it there first, and check the Output window for errors from small API mismatches.
- NPCs use Roblox's default R15 walk and idle animations. If those animation ids fail to load in your place, the NPCs will just slide (a warning is printed).
- Player actions use positioning (standing, lying, sitting on Seats) but no custom animations yet.
- Placement checks bounds and money but not overlap between furniture.
- Build mode is designed for mouse and keyboard. Touch placement works but is basic.
