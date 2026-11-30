# Bahay Buhay — Adulting Beta (v0.2)

> **Update (Metro Manila revamp):** the districts are now **Maynila** (was Baybay Alon), **Makati** (was Sentro) and **Marikina** (was San Bukid), in **Kalakhang Maynila**. The avenue is **EDSA**, with an MRT line, Ilog Pasig, Manila Bay and Laguna de Bay. Players no longer come from a probinsya: they just *bumukod* (moved out of their parents' house). There's a new **🗺️ Mapa** button (or M). All houses are bungalows. The tables below were written before the rename, so read the old names as the new ones.

Target: public beta on Roblox **before 31 December 2026**.

> **Update (feedback round 2):** job shifts are now a **3-minute playable activity** (WorkGame) instead of a loading bar, the districts are **densely built up**, there are **13 more neighbours plus passers-by**, and **kalat** along the roads can be picked up for ₱2–8. Details in the README ("Work is a real activity" and "A busier city"). Job pay was raised about 3× since a shift now takes 3 minutes; the new `Config.Work` table holds the tuning.

## What changed from Phase 0

| Phase 0 | Beta |
|---|---|
| Three separate cities 3,000 studs apart, joined by highways | **One city, Lungsod ng Dakila**, with three districts (Baybay Alon, Sentro, San Bukid) on one avenue, about 1,700 studs end to end |
| Hometown rolled by a wheel; lot assigned in your hometown | **You choose** the district you live in (free the first time, ₱500 to move later). Everyone can go everywhere |
| Start at 18 as "born" into a family | Start at **22 as a bagong salta** from a probinsya (Bicol, Ilocos, Pampanga, Cebu, Iloilo, Davao). Schooling is already done, based on your starting Yaman |
| Ikot ng Kapalaran wheel, once | **Dais ng Kapalaran**: 2d6 per metric at first login, then **one re-roll per day** that can only raise a tier. The daily roll also sets today's luck |
| Provincial buses with trip events | **Own a car** (license at LTO → buy at Casa → drive), plus **jeepney stops** for fast travel. Trip events moved to jeep rides |
| Bills: kuryente at tubig | Bills: **upa** (by district) + kuryente at tubig + car upkeep |
| No goals | **11 adulting challenges** and **4 perks** (📋 Hamon panel) |
| College/maritime/medicine locked until Phase 1 | **Night school** at the Pamantasan: 5 classes → college, 12 → medicine. Seaman now needs college |

## Suggestions I added (all in code, all tunable in `Config.luau`)
1. **Government ID errands** (SSS, PhilHealth, Pag-IBIG, TIN) with a long *pila* during office hours. Finishing all four gives the *May Benepisyo* perk. This is the most relatable "first job" adulting moment.
2. **LTO driving exam** before you can buy a car. Pass chance rises with Pagmamaneho skill and today's luck, so failing and retaking is part of the story.
3. **Padala Center**: you are now the one sending money home (₱500). Mama texts back with a pasalubong from your probinsya. Twice gives the *Pinagpala* perk (+1 on the daily dice).
4. **Login streak** adds +1 to the daily roll from day 3 and +2 from day 7, a retention hook that fits the "luckier on later sign-ins" idea.
5. **Jeepney fast travel** at ₱13 per district crossed, so players without a car aren't stuck walking. It also keeps the luck-weighted surprise events.
6. **Walang Utang** and **Ipon** challenges turn rent and bills into goals rather than just a drain.
7. ~~Probinsya backgrounds~~ Removed in the Metro Manila revamp. Players now start as city kids who just *bumukod*.

## Cut from the beta (can come back after launch)
- Childhood and teen life stages, aging events
- Buses and the long highways between cities
- Car paint/customisation, gas stations, NPC traffic, car crashes and damage
- Romance, marriage, family households, roommates
- Multi-floor building, furniture overlap checks
- Monetisation (game passes, Padala cash packs, subscriptions in the "To write" rows of the copy sheet)
- Parent story cards with choices

## Before publishing (needs Roblox Studio, which the cloud session doesn't have)
The code has **not been run in Studio yet**. I also couldn't run a Luau compiler here, so the syntax has only been checked by reading it. Plan on one play-test session first:
1. Open `release/BahayBuhay.rbxlx` (or `rojo serve`), press Play, and check the Output window for red errors.
2. First join: dice screen → district picker → you appear at your house.
3. Drive test: LTO exam (8AM–5PM in-game) → Casa → 🚗 Kotse → drive on Dakila Avenue on keyboard **and** on a phone (Studio device emulator). Tune `ACCEL`, `speed` and `turn` in `CarDrive.luau` / `Config.Cars` if it feels off.
4. Jeep stop: ride Baybay Alon → San Bukid.
5. Rejoin on another day (or set `LastRollDay` to 0 in the DataStore) to see the daily roll.
6. Work test: get a job at a PESO Office, start a shift and play the full 3 minutes on keyboard/mouse **and** in the phone emulator. Check that every task kind (choice, timing, tap, memory) feels fair, and tune `Config.Work` or the task speeds in `WorkService.luau`.
7. Walk each district and EDSA: look for buildings blocking a door or a road, NPCs stuck on walls, and server lag from the bigger city (Studio's *View → Performance Stats*). If it's heavy, lower the number of side streets in `buildDensity()`.
8. Pick up some kalat and check the Malinis na Lungsod challenge.
9. Game Settings: Max players **18**, turn on *Enable Studio Access to API Services* to test saving.
10. Phone test (v0.4): in Studio, *Test → Device* → pick a phone (e.g. iPhone 14 / Galaxy S-series, landscape) and press Play. Check: the 3×3 button grid is top-right and doesn't hit the jump button; need bars sit under the status card and fold when you tap "Pangangailangan"; menus fit on screen; GAS / PRENO / Baba show up while driving; in Gawa mode, tapping the floor moves the preview and ✔ Ilagay places it; the job shift screen is big enough to tap. Then check *View → Performance Stats* while walking Makati.

## Mobile (v0.4)
- `UI/Device.luau` detects phones (touch, short screen). Text under 15 is bumped to 15 on touch screens, and every menu fits itself to the screen (`Device.fit`), re-fitting when the phone rotates.
- Phones: side buttons become a 3×3 grid in the top-right; need bars move under the status card and fold; the action bar sits low between the thumbstick and jump button; long job lists scroll.
- Driving on phones: steer with the thumbstick, big **GAS** / **PRENO** pedals and a **Baba** button on the right.
- Gawa on phones: tap the floor to preview (dragging the camera never places), then ✔ Ilagay · ↻ Ikot · 💰 Ibenta · ✖ Bitawan buttons.
- Performance: streaming radius 64–400 studs with Opportunistic stream-out; every building streams whole and shows a low-detail mesh when far (so the city still looks full); small parts don't cast shadows; scenery doesn't run touch checks; bloom and sun rays are off on phones only. The dense districts, NPCs and trash counts are unchanged.

## Copy changes vs. the copywriting inventory sheet ("Strings" tab)

**Feedback round 2 (new strings, all "To write"/new rows):** WorkGame task text for all 10 careers (titles, prompts, answers and praise lines) lives in `server/Services/WorkService.luau`; WorkGame UI labels ("Itigil ang shift", "Bonus ni Boss", "Tapos na ang shift mo!") in `client/UI/WorkGame.luau`. 13 new NPCs with 3 lines each and the passer-by names and lines are in `Config.NPCs` / `Config.Crowd`. Trash: prompt "Pulutin", 7 trash labels in `Config.Trash`, and the toast "🧹 Pinulot mo ang …". New challenge "🧹 Malinis na Lungsod". New shop signs for the city fill (`SIGNS` in `WorldBuilder.luau`). Job pay amounts in the PESO list changed (rows for each job's pay).

**Metro Manila revamp, on top of the table below:** district names are now Maynila / Makati / Marikina (rows 290–295), and their `kind` lines are "Lumang Maynila · Manila Bay", "CBD" and "Riverside · may taniman pa". Kuya Jun says "Cubao! Cubao! Sakay na!" and "Traffic na naman sa EDSA." (rows 267, 269). Ate Joy says "...dito sa Makati!" (row 272). All three Tatay Ambo lines are rewritten for Marikina. Traffic trip event: "...sa EDSA" (row 334). Signs: jeepney routes are QUIAPO - DIVISORIA, CUBAO - QUIAPO, AYALA - GUADALUPE and MARIKINA - CUBAO (rows 431, 432, 447, 450). Other renamed signs: PALENGKE NG MAYNILA (433), LUNGSOD NG MAYNILA (439), MALIGAYANG PAGDATING SA MAKATI / MARIKINA (440, 448), OSPITAL NG LUNGSOD (443), METRO MALL (444), PAMANTASAN NG LUNGSOD (446), and PAARALANG ELEMENTARYA NG MAYNILA / MARIKINA (438, 449). New signs: MRT station names, ILOG PASIG, and six EDSA billboards. Province intro and padala lines are rewritten without a probinsya. The 🗺️ map screen adds new UI strings in `client/UI/MapView.luau`.

Row numbers are from the sheet as of 20 Nov 2026.

**Text changed**
| Row | ID | Old | New |
|---|---|---|---|
| 272 | AteJoy lines[2] | Ang mahal ng upa dito sa Metro! | Ang mahal ng upa dito sa Sentro! |
| 286 | DNA label | DNA | Galing |
| 291 | BaybayAlon kind | Bayan sa tabing-dagat | Distrito sa tabing-dagat |
| 292–293 | MetroDakila name/kind | Metro Dakila / Siyudad | **Sentro** / Downtown (ID is now `Sentro`) |
| 295 | SanBukid kind | Bayan sa bukid | Distrito sa bukid |
| 318 | vocational | Vocational / TechVoc | Vocational / TESDA |
| 322–324 | ParentIntro1–3 | (as before) | Same lines, plus "sa lungsod" / "Proud kami sa'yo" |
| 325 | Barya | …sa sahig ng bus… | …sa sahig ng jeep… |
| 327 | LostFound | …sa konduktor… | …sa drayber… |
| 333 | Flat | …gulong ng bus… | …gulong ng jeep… |
| 337–338 | Main#2, Main#3 | lot full / hometown messages | Rewritten for districts |
| 339 | Main#4 | Wala kang sariling lote. | Wala ka pang tirahan. Pumunta sa Barangay Hall o City Hall para pumili ng distrito. |
| 342–343 | Main#7, Main#8 | kuryente at tubig | upa at bills (with a breakdown) |
| 371 | IdentityService#1 | Ipinanganak ka sa %s… | Lumuwas ka galing %s para mag-adulting sa %s… |
| 372 | IdentityService#2 | …para mag-apply! | …para mag-apply! Tingnan ang 📋 Hamon para sa mga dapat gawin. |
| 416 | Ako row | 📍 Bayang sinilangan | 🧳 Probinsya |
| 406 | Menus "Edukasyon mo:" line | …nakalistang bayan… | …nakalistang distrito… Night school sa Pamantasan para sa college. |
| 434 | BARANGAY HALL | (sign) | Same text, now also a "Lumipat ng tirahan" station |
| 435 | TERMINAL · BIYAHENG METRO DAKILA | | SAKAYAN NG JEEP · BAYBAY ALON |
| 439 | BAYBAY ALON · MAGANDANG BIYAHE! | | DISTRITO NG BAYBAY ALON |
| 440 | MALIGAYANG PAGDATING SA METRO DAKILA | | MALIGAYANG PAGDATING SA SENTRO |
| 441 | TERMINAL · BIYAHENG BAYBAY ALON | | SAKAYAN NG JEEP · SENTRO |
| 446 | PAMANTASAN NG DAKILA | | PAMANTASAN NG DAKILA · NIGHT SCHOOL |

**Removed**: 320 (Maritime graduate), 335 (Hilo trip event, replaced by "Sukli"), 379–385 (all TravelService bus messages), 407–410 and 430 (SpinWheel screen), 442 (TERMINAL · BIYAHENG SAN BUKID; San Bukid's stop is now SAKAYAN NG JEEP · SAN BUKID). Row 467 (childhood events) is cut from the beta. Row 465 (Lipat-Bayan pass) no longer fits; moving is now an in-game ₱500 fee.

**New strings to add to the sheet** (all in `Config.luau` unless noted): Dais ng Kapalaran screens (`client/UI/DiceRoll.luau`), DailyLuck labels and texts, Provinces, district `desc` lines, Cars (names and descs), Challenges (titles and descs), Perks, the new actions (KumuhaSSS/PhilHealth/PagIBIG/TIN, LTOExam, MagAral, MagPadala), new stations (GovCenter, LTO, Pamantasan, PadalaCenter, Casa, JeepStop, BarangayHall), the Sukli trip event, VehicleService messages, ChallengeService messages, the LTO/night-school/padala/gov-ID result messages in ActionService, the district/Casa/jeep menus and Hamon panel in `Menus.luau`, and the new signs (LTO, GOVERNMENT CENTER, PADALA CENTER, CITY HALL, CASA · DAKILA MOTORS).
