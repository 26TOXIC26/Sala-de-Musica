# Mini phases b Darija (0.1 → 2.4, 2.6 → 2.17, 3.1 → 3.7, 4.1 → 4.20, 5.1 → 5.18, 6.1 → 6.12, 7.1 → 7.7, 8.1 → 8.8)

Had l-fichier kaychra7 lik **kol mini phase** li tkmlat f projet *Music Room* (l-app dyal telefon li knkhdmou b Flutter): **achno tzad**, **achno tsl7**, w kifach tchecki b rassk.

- L-Darija mktouba b l7oruf latiniya: `3` = ع, `7` = ح, `9` = ق, `kh` = خ, `gh` = غ, `ch` = ش.
- L-kelmat dyal l-programmation (widget, commit, test, router...) khallithom b l-englizia, 7it hiya li ghadi tlqaha f code w f Google. Kolma kelma jdida kanchra7-ha mra lawla, w kayn **Glossaire** f l-lekhr.
- L-plan kamel kayn f [`plan.md`](plan.md). Hna l-charh dyal chno tdar fi3lan.
- Mor kol mini phase kaytzad hna section jdida.

---

## Fihrist

| Phase | Smiya | Commit | Tests mor l-phase |
|---|---|---|---|
| 0.1 | Nadafa dyal repo w `.env` | `26d9f0e` | — |
| 0.2 | Backend smoke check (bla code) | ma kaynch commit | — |
| 0.3 | Flutter project "hello" | `cccdeca` | 5 |
| 0.4 | Makefile targets | `5218632` | 5 |
| 0.5 | Colors, theme w page `/dev` | `cccdeca` | 14 |
| 0.6 | Fonts w text styles | `8ab4b06` | 24 |
| 0.7 | Router w 4 tabs | `efe5f2f` | 36 |
| 0.8 | Server address setting | `25d3372` | 69 |
| 0.9 | API client, 3 headers w Test connection | `75976d3` | 114 |
| 0.10 | Android emulator | `0e40c5d` | 117 |
| 0.11 | Phase 0 check (fta7 sarim) | `ded6673` | 124 |
| 1.1 | Error messages (`ApiException`) | `0bd4876` | 160 |
| 1.2 | Buttons (Primary, Secondary, Social, divider) | `1aec590` | 242 |
| 1.3 | Text field (`AppTextField`) | `af017d4` | 268 |
| 1.4 | Top bar w Banner | `ac85e7e` | 309 |
| 1.5 | Register (l-look) | `84bfb3b` | 320 |
| 1.6 | Register (l-checks 3la t-telifoun) | `342f782` | 353 |
| 1.7 | Register (live, kat-kellem l-backend) | `aff4249` | 381 |
| 1.8 | Verify email (l-look) | `df4b97e` | 404 |
| 1.9 | Saved login (bla screen) | `328258a` | 430 |
| 1.10 | Verify email (live) | `c36cd7b` | 463 |
| 1.11 | Log in (l-look) | `4322af9` | 498 |
| 1.12 | Log in (live) | `306f407` | 523 |
| 1.13 | Token f kol call w refresh | `32dafb3` | 556 |
| 1.14 | Splash, keep me signed in w route guard | `7e99ca3` | 626 |
| 1.15 | Forgot password (look w live) | `206ec71` | 660 |
| 1.16 | Reset password w Password updated | `20e0fb9` | 719 |
| 1.17 | Welcome (l-look w l-links) | `ab0bc53` | 761 |
| 1.18 | Social login b l-token dyal dev | `61fa6d3` | 812 |
| 1.19 | Too many tries (backend w app) | `0a56b1a` | 819 (w 35 f backend) |
| 1.20 | Google sign-in 7a9i9i (Chrome w telifoun) | `16274d1` | 899 |
| 1.21 | Phase 1 check (fta7 sarim) + `make mobile-emulator` | `589e8e5` | 899 (w 35 f backend) |
| — | Knssou Facebook (decision D2) | `5de4c40` | 892 |
| 2.1 | Settings: l-cards l-okhra (look) | `2aa694e` | 921 |
| 2.2 | Settings: l-9iyam dyal t-telifoun w Log out | `0e32248` | 950 |
| 2.3 | Change password (sheet) | `5e2abb1` | 1013 |
| 2.4 | [BACKEND] `linked_providers` f `auth/me/` | `e31c558` | 1013 (w 45 f backend) |
| 2.5 | Link Google | **tfat daba** (l-backend ma-3ndouch Google sign-in mfa3el) | — |
| 2.6 | Profile: l-jiha l-foqiya (look) | `ec03232` | 1085 |
| 2.7 | Profile: Friends-Only w Private Vault (look) | `7bcc89f` | 1117 |
| 2.8 | Profile live (`GET users/me/`) | `b3b29a0` | 1170 |
| 2.9 | Edit profile (l-look) | `cf0942b` | 1290 |
| 2.10 | Edit profile live (`PATCH users/me/`) | `54dbfc0` | 1383 |
| 2.11 | Friends (l-look) | `c854366` | 1451 |
| 2.12 | Friends live (`GET users/friendships/`) | `a218136` | 1505 |
| 2.13 | Friends: tabs Requests w Sent (look w live) | `e8d49a1` | 1581 |
| 2.14 | [BACKEND] Friend request tampering (G2) | `5f1e302` | 1581 (w 48 f backend) |
| 2.15 | Friends: Find people (look w live) | `050711d` | 1691 |
| 2.16 | Profile dyal chi wa7ed akhor (look w live) | `1ff8adf` | 1785 |
| 2.17 | Phase 2 check (fta7 sarim) | `c0dbb7e` | 1785 (w 48 f backend) |
| 3.1 | Track search sheet (l-look) | `e6072e0` | 1881 |
| 3.2 | Track search live (`music/search/`) | `6fce488` | 1968 |
| 3.3 | Play one preview (just_audio) | `be186fe` | 2046 |
| 3.4 | Mini player bar (foq t-tabs) | `bd44c33` | 2095 |
| 3.5 | Now Playing (look) | `431c4d5` | 2180 |
| 3.6 | Now Playing (live) | `e0d891a` | 2237 |
| 3.7 | Phase 3 check | `b772af9` | 2237 (w 48 f backend) |
| 4.1 | [BACKEND] WebSocket login w visibility (G3) | `f726247` | 2237 (w 79 f backend) |
| 4.2 | [BACKEND] Suggest-track check (G5) | `3e762ff` | 2237 (w 89 f backend) |
| 4.3 | Location helper (geolocator) | `72627cb` | 2288 (w 89 f backend) |
| 4.4 | Events look (top) | `190fb4f` | 2326 (w 89 f backend) |
| 4.5 | Events look (cards) | `d374591` | 2428 (w 89 f backend) |
| 4.6 | Events live (l-backend) | `15cff62` | 2573 (w 89 f backend) |
| 4.7 | Create Room 1: l-hawiya dyal l-room (look) | `0d48593` | 2632 (w 89 f backend) |
| 4.8 | Create Room 1: l-wa9t w l-blasa (look) | `81b2dd5` | 2683 (w 89 f backend) |
| 4.9 | Create Room 1: qawanin t-tasswit (look) | `fbc47a1` | 2771 (w 89 f backend) |
| 4.10 | Create Room 1: qawanin d l-form | `12d5875` | 2896 (w 89 f backend) |
| 4.11 | Create Room 2: s-safha dyal l-review (look) | `c280647` | 3049 (w 89 f backend) |
| 4.12 | Create Room live (Launch) | `98229d7` | 3098 (w 89 f backend) |
| 4.13 | Live room (look) | `e523b6d` | 3223 (w 89 f backend) |
| 4.14 | Live room (queue) | `86711b4` | 3288 (w 89 f backend) |
| 4.15 | Live room (vote) | `445c8da` | 3359 (w 89 f backend) |
| 4.16 | Live room (real time) | `e06c2b6` | 3449 (w 89 f backend) |
| 4.17 | Live room (suggest a track) | `fbc78ea` | 3471 (w 95 f backend) |
| 4.18 | Invite friends (room) | `789016b` | 3554 (w 95 f backend) |
| 4.19 | Live room (play the top song) | `ca000af` | 3605 (w 95 f backend) |
| 4.20 | Phase 4 check | `3ccce0c` | 3605 (w 95 f backend) |
| 5.1 | [BACKEND] Playlist tracks list (G8) | `1ae05c6` | 3605 (w 115 f backend) |
| 5.2 | [BACKEND] Playlist members (G9) | `f258b9b` | 3605 (w 151 f backend) |
| 5.3 | [BACKEND] Tracks added_by_name (G10) | `92258fb` | 3605 (w 172 f backend) |
| 5.4 | Library look (top) | `4a116ad` | 3676 |
| 5.5 | Library look (cards) | `4039e8a` | 3750 |
| 5.6 | Library live | `ad8d4ca` | 3874 |
| 5.7 | New playlist (sheet) | `f1b8cf6` | 3949 |
| 5.8 | Editor look | `6709751` | 4057 |
| 5.9 | Editor live read | `089adbf` | 4142 |
| 5.10 | Editor add and remove | `5cfd8e6` | 4203 |
| 5.11 | Editor drag to reorder | `0087ff5` | 4261 |
| 5.12 | Editor save the order | `7c21e16` | 4344 |
| 5.13 | Editor real time | `e9b5491` | 4430 |
| 5.14 | Playlist settings | `50eb112` | 4504 |
| 5.15 | Members page | `8e2d559` | 4607 |
| 5.16 | Invite friends (playlist) | `782dae8` | 4698 |
| 5.17 | [BACKEND] Only the creator edits (G1) | `96f424b` | 4698 |
| 5.18 | Phase 5 check | `eb8d20a` | 4698 |
| 6.1 | Home look top | `93fed10` | 4762 |
| 6.2 | Home look lists | `6321371` | 4822 |
| 6.3 | Home live | `14df360` | 4873 |
| 6.4 | Profile crates and rooms hosted | `48db31d` | 4917 |
| 6.5 | Cant reach the server and the Reconnecting pill | `e38f771` | 4957 |
| 6.6 | States pass | `5388aaf` | 4957 |
| 6.7 | BACKEND Logs show only my rows | `5edeed0` | 4957 |
| 6.8 | BACKEND Safe defaults | `fe1f3da` | 4957 |
| 6.9 | Load test and report | `f301c09` | 4957 |
| 6.10 | CI | `82d6fd7` | 4957 |
| 6.11 | README and defense notes | `138b674` | 4957 |
| 6.12 | Final check with the subject | `856f921` | 4957 |
| 7.1 | Devices and delegation design | `bd639ee` | 4957 |
| 7.2 | BACKEND Devices and delegation | `578cffe` | 4957 |
| 7.3 | Devices page look | `1124fe7` | 5006 |
| 7.4 | Devices page live | `4a93a94` | 5067 |
| 7.5 | Remote control | `07fd256` | 5128 |
| 7.6 | Bonuses plan | `ff1b28b` | 5128 |
| 7.7 | Phase 7 check | `b22089b` | 5129 |
| — | Check dyal ga3 l-phases (0 → 7) | `47f2a31` | 5131 |
| — | Backend: l-docs dyal API (Swagger) | `9e902ad` | 5131 |
| — | Backend G21: demande dyal s7oubiya mra wa7da | `27c20cd` | 5131 |
| — | Backend G18: email b l7oruf sghar | `f63b10f` | 5131 |
| — | Backend G17: Register mli serveur dyal email ta7 | `ed0c243` | 5131 |
| — | Backend G22: recherche dyal music mli Deezer ta7 | `0cb7d16` | 5131 |
| — | Backend G25: ghir s7ab f playlist w event | `89c8c6c` | 5131 |
| — | Backend G19: password jdid kaysed ga3 l-logins | `e4aebea` | 5136 |
| — | Backend G20: limites dyal profil | `041dc40` | 5139 |
| — | Backend C7: versions tabtin | `89a7d5c` | 5139 |
| — | Backend C2: player.html t7ayed | `20ef809` | 5139 |
| — | Backend: l-khulasa dyal check | `d2db3ff` | 5139 |
| — | Makefile: `up` / `down` global (backend + phone) | `e102f6e` | — |
| — | Backend G27: l-app kat-tsnna l-link dyal email | `ca25f8b` | 379 |
| — | App D6: page Verify email kat-tsnna l-link | `c5884f0` | 5162 |
| — | Makefile: `make up` kay-3awd ila l-emulator t-crashat | `6540396` | — |
| — | App D6b: page *Email verified* f l-app | `d8e5808` | 5170 |
| 8.1 | Backend: photo dyal profile (upload) | `d199a8a` | 423 (backend) |
| 8.2 | App: l-photo, l-data (picker, upload, controller) | `6eaf9f4` | 5191 |
| 8.3 | App: Edit profile, tbddel s-sora | `63aae4e` | 5227 |
| 8.4 | App: s-sora dyal header kat-fte7 l-profile | `2f72466` | 5244 |
| 8.5 | App: host w curator, smiya w sora kat-fte7 l-profile | `897c25a` | 5278 |
| 8.6 | App: members, Added by, devices | `79ee232` | 5289 |
| 8.7 | Phase 8 check (3d phase: photo w links) | `876ec2e` | 423 (backend) + 5289 |
| 8.8 | Backend: s-sora aman kter (mor security review) | `472d8b0` | 430 (backend) |
| — | Infra C8: database, Redis w Mailhog ghir f had l-pc, w password jdid | (had l-commit) | 430 (backend) |

(0.3 w 0.5 f commit wa7ed, 7it l-fichiers dyalhom tbddlo m3a ba3d w ma 9dertch nfrr9hom. 0.2 ma 3ndha commit 7it ma tbddel ta fichier.)

---

## Kifach kankhdmou (la méthode)

Kol mini phase katmchi b nfs l-tartib:

1. Kanakhtaro mini phase wa7da men `plan.md` (b l-commande dyalk "go 0.X").
2. Kan9olo f **3 stor** achno ghadi nbniw.
3. Kanbniw **ghir hadchi**, 7ta chi 7aja okhra.
4. Kan-lanciw `flutter analyze` (kay9ra l-code w kay-qoul wach kayn ghalat) w `flutter test` (kay-dir l-tests).
5. Kanchofou natija f l-**vrai Chrome** w kan9arnouha m3a Figma b tswira.
6. Kan-tickiw l-box f `plan.md` w kan-bddlo "Next mini phase".
7. Kandiro **commit wa7ed** l had mini phase.
8. Kanwqfou w kanstenaw "go" jdid.

---

## 9bel l-phases: `plan.md`, Figma w l-rollback

**Achno tzad**
- `plan.md` (f root): l-plan kamel dyal l-projet: kol page dyal l-app w l-backend call dyalha, l-infrastructure (Docker...), w f part 8 **110 mini phases** (men 0.1 7ta 7.4) b check boxes.
- Commit: `3ef9d57`.

**Achno tsl7**
- L-mra lawla bghina nbniw "Phase 0" kamla f marra wa7da (project, theme, router, API, settings, 100 tests...). Wqafti-ha w gelti: *"bghitk tkhli khdma w plan 3la chkl mini phases, page page awla chi 7aja sghira men hadchi"*. Hadchi howa sbab dyal had l-mini phases.
- L-rollback mcha m3ah `plan.md`; rje3nah men l-historique dyal Claude w ktebna part 8 men jdid.
- **Figma**: 9bel ma nbdaw, sle7na l-mochkilat li kanu f design (mktoubin f `plan.md` 4.6): titres ghalat ("Music Roon"), l-bouton dyal **Apple** tbddl l **Facebook** (7it l-backend kay3ref ghir Google w Facebook), nos ma9tou3a (cut), l-bar dyal l-boutons f Create Room, les couleurs tdkhlo f **variables** dyal Figma, w tzado 30 frames jdad (login, settings, forms...).

**Kelmat jdad**: *commit*, *plan*, *rollback*, *Figma variable*.

---

## Mini phase 0.1: Nadafa dyal repo w `.env`

**Chno bghina**: l-projet fih **secrets** (passwords, keys). L-secrets ma khassuhomch yt-commitaw f git. W kanu fichiers zayda (`.DS_Store`) men macOS.

**Achno tzad**
1. **`.gitignore`** (f root): lista dyal chno git **ma ydirch lih commit**. Fiha:
   - `.env` w `.env.*` (l-secrets), b exception `!.env.example`;
   - fichiers dyal Python (`__pycache__/`, `.venv/`, `*.log`...);
   - fichiers li kaydirhom l-ordinateur bnefsso (`.DS_Store`, `Thumbs.db`...);
   - fichiers dyal l-editors (`.idea/`, `*.iml`);
   - Flutter (`.dart_tool/`, `mobile/build/`);
   - clés dyal Android (`*.jks`, `*.keystore`, `key.properties`) — hadi secrets tani.
2. **`.env.example`**: namodaj dyal l-settings dyal backend, b **valeurs mzeyfin** (ma fih ta secret 7a9i9i): `SECRET_KEY`, `DEBUG`, `ALLOWED_HOSTS`, `JWT_ACCESS_MINUTES`, `JWT_REFRESH_DAYS`, `APP_URL`, w settings ikhtiyariya (email, database, redis). Hada **kayt-commita** 7it ma fih ta secret 7a9i9i.
3. **`.env`** l-7a9i9i: tsawb men `.env.example`, w `SECRET_KEY` tbddel b 9ima tawila 3chwa2iya (68 7arf). L-fichier 3ndo permissions `600` (ghir sa7b l-ordinateur li y9dr y9rah). Hada **ma kayt-commitach** (`git check-ignore .env` kay9ol "ignored").
4. 7aydna joj fichiers **`.DS_Store`** men git (wa7ed f root w wa7ed f `backend/`).

**Achno tsl7 (mochkil → 7all)**
- *Mochkil*: `docker-compose.yml` kay9ra `.env`; ila ma kaynch, `make backend-up` w `make backend-seed` kaywqfou b "`.env` not found".
  *7all*: dernaha `.env` + `.env.example`. (Gap **C1** f `plan.md`.)
- `.DS_Store`: tsl7 (jzé2i men gap **C2**). Walakin `backend/player.html` mazal f git → **9rar dyalk**: n7aydouh awla nkhalliwh?

**Kifach tchecki**: `git status` ma ykhrej-ch fih `.env` abadan, w `make backend-up` kaykhdem.

**Kelmat jdad**: *secret*, `.env`, `.gitignore`, *ignored*.

---

## Mini phase 0.2: Backend smoke check (bla code)

**Chno bghina**: nfhmou chno kaydir l-backend 9bel ma nbdaw nkhdmou b Flutter.

**Achno dernah** (ma tzad ta fichier):
- `make backend-seed`: kay3mr l-database b data dyal demo w users:
  - `alice@42.fr` / `<SEED_USER_PASSWORD>`
  - `bob@42.fr` / `<SEED_USER_PASSWORD>`
  - `admin@musicroom.local` / `<SEED_ADMIN_PASSWORD>`
  - (**intiba**: `make backend-seed` kay3awd kay-reset had l-passwords.)
- **Swagger** (`http://localhost:8000/api/docs/`): documentation interactive dyal l-API; tqdr t-jreb l-requests men l-browser.
- **Mailhog** (`http://localhost:8025`): kay9bed kol l-emails li kayssifto l-backend (verify email, reset password) w kay-warrihom lik, bla ma yskhdem email 7a9i9i. Kan fih email dyal tjrba.
- Login b `curl`: `POST /api/auth/login/` → l-jawab `{"tokens": {"access": ..., "refresh": ...}, "user": ...}`.
- Fhemna l-**4 containers**: `backend` (Django), `postgres` (database), `redis` (messages dyal WebSocket), `mailhog` (emails).

**Mor ma kmelna**: gelti "tfi servers" → wqqfna backend w Mailhog (Postgres w Redis b9aw khdamin; `make backend-up` kayrje3 kolchi).

**Achno tsl7**: walou, hadi phase dyal t7a99oq.

**Commit**: ma kaynch (ma tbddel ta fichier).

**Kelmat jdad**: *container*, *API*, *token*, *Swagger*, *seed*.

---

## Mini phase 0.3: Flutter project "hello"

**Chno bghina**: nkhl9o l-project Flutter w nchofou chi 7aja kat-ban f Chrome.

**Achno tzad** (kolchi f dossier `mobile/`)
- L-project nkhla9 b had l-commande:
  `flutter create --empty --org com.musicroom --project-name app --platforms=android,ios,web mobile`
  - Smiyat l-app: `com.musicroom.app` (Android w iOS). Smiyat l-package dyal Dart: `app` (ghadi tchof `import 'package:app/...'`).
  - Platforms: Android, iOS w web (Chrome).
- Fichiers li khl9 Flutter: `pubspec.yaml` (l-"identité" dyal l-app w les packages dyalha), `analysis_options.yaml` (qawa3id dyal l-lint), dossiers `android/`, `ios/`, `web/`.
- Fichiers li kteb-na:
  - `lib/main.dart`: l-fonction `main()` (hiya l-awla li kat-lanci Dart) w `runApp(...)` kat7ot l-widget l-lowel f l-écran.
  - `lib/app/music_room_app.dart`: `MusicRoomApp` (l-widget l-kbir, fih `MaterialApp`) w `HelloPage` (page mou2a99ata kat-ktb "Music Room" f l-west).
  - `lib/shared/widgets/phone_column.dart`: `PhoneColumn`. Ila l-window **3rida** (> 600 px, bhal kompyuter) kat-dir **colonne dyal 390 px** (b7al telefon, nfs l-3ard dyal Figma). Ila sghira (telefon) kat-khdem b l-3ard kamel.
  - Tests: `phone_column_test.dart` (3) w `music_room_app_test.dart` (2) = **5 tests**.

**Achno tsl7 (mochkil → 7all)**
- *Mochkil*: terminal dyalk 3tak "Target file lib/main.dart not found" w "Changing current working directory to: …/Trash/files".
  *Sbab*: terminal kan **dakhl dossier `mobile` l-9dim** (li mcha l Trash mor l-rollback). Mli khl9na `mobile` jdid f nfs l-blasa, terminal b9a mrbout b l-9dim li f Trash.
  *7all*: `cd ~/Desktop/Sala-De-Musica` (awla terminal jdid). Ya3ni ila 7aydna awla 3awdna khl9na dossier w terminal dakhlo, khass tkhrej w tdkhl men jdid.
- `flutter run` bla `-d chrome` t7mlat 3lih fichiers dyal Linux desktop (36 MB). Hadchi 3lach daba **dima kandiro `-d chrome`**.
- Flutter mdkhol f `~/develop/flutter` w machi f PATH dyal l-tool li kankhdem bih (Claude Code); kanzid `export PATH="$HOME/develop/flutter/bin:$PATH"`. (L-terminal dyalk 3ndo `flutter` f PATH.)

**Kifach tchecki**: `flutter analyze` w `flutter test` khadrin; `flutter build web` nj7; `flutter run -d chrome` kaybayyen "Music Room".

**Kelmat jdad**
- **widget**: 7aja f l-écran (text, bouton, page kamla). Widgets kaydkhlo f ba3d b7al sanadi9.
- **`StatelessWidget`** + **`build`**: widget ma 3ndo walou kay-tbddel b rasso; `build` kay-qoul "kifach kay-ban".
- **`const`**: "had l-9ima ma ghadi tbddel" → Flutter kay-3awd kay-stkhdmha (asra3).
- **`Scaffold`**: l-haykal dyal page (background, bar, body). **`Center`**: kay7ot l-child f l-west.

---

## Mini phase 0.4: Makefile targets

**Chno bghina**: l-subject dyal 42 kay9ol bli l-dependencies khassha ttinstalla b **commande wa7da** men clone jdid. Hadchi kayt-dar b **Makefile**.

**Achno tzad** (f `Makefile` dyal root)
- `make mobile-deps` → `flutter pub get` (kay-telecharger les packages, b7al "npm install").
- `make mobile-run` → kay-lanci l-app f Chrome. (`q` f terminal bach twqqfha.)
- `make mobile-test` → `flutter test`.
- `make mobile-analyze` → `flutter analyze`.
- `check-flutter`: ila Flutter ma mtsabch, kay-ktb message wadi7 3wad ma ykhrej error ghamed.
- Variables: `FLUTTER=` (ila bghiti Flutter akhor) w `DEVICE=` (default `chrome`).
- Targets l-9dima dyal Docker (`up`, `down`, `seed`...) **ma tmssouch**.

**Achno tsl7 / mazal mftou7**
- Gap **C3**: `make fclean` w `make re` (l-9dam) kay-7aydo **kol data dyal Docker** f l-ordinateur (machi ghir dyal projet). Ma bdelnahomch 7it **9rar dyalk**: n-sle7ouhom awla la.

**Kifach tchof result live** (soualk "kifach n9dr nchof result live"):
- Mn root: `make mobile-run` → Chrome kayt7l.
- F terminal: `r` = **hot reload** (kayt-bddel l-code f jouj tawani w kayb9a l-état), `R` = **hot restart** (kay3awd men l-awal), `q` = tfi.
- "Bla ma npress r": f VS Code, `dart.hotReloadOnSave` = `allIfDirty` (m3a `files.autoSave: afterDelay` li 3ndk). **Walakin** kaykhdem **ghir ila VS Code houwa li lanca l-app** (F5, device Chrome), machi `make mobile-run` f terminal.

**Kelmat jdad**: *Makefile* / *target*, *hot reload*, *hot restart*, *dependency*, *package*.

---

## Mini phase 0.5: Colors, theme w page `/dev`

**Chno bghina**: l-couleurs dyal design (Figma) f l-code, f blasa wa7da, bla ma n-ktbou hex f kol page.

**Achno tzad**
- `lib/app/theme/app_colors.dart`: **`AppColors`** fiha **27 couleur** nfs smiyat dyal **variables** dyal Figma (collection "Music Room — Colors"). L-qa3ida: `surface/card` f Figma = `AppColors.surfaceCard` f Dart. L-couleurs li fihom transparence (b7al `surface/teal-tint`) kaykounu **getters**. W `AppColors.all` = lista dyal kolchi (ghadi n-st3mlouha f page `/dev` w f tests).
- `lib/app/theme/app_theme.dart`: **`AppTheme.dark`** = `ThemeData` (dark only, l-design ma fihch light mode). Fih `ColorScheme` li kayrbt l-couleurs b widgets dyal Material (primary = cyan `#5FA8B3`, surface = card...).
- `lib/features/dev/style_guide_page.dart`: page **`/dev`** li kat-warri kol couleur (carré + smiya dyal Figma + hex). Hiya **ghir l-développeurs**: ma kaykounch f l-release app (`!kReleaseMode`).
- Tests: `app_colors_test.dart` (kay9arn l-code m3a **snapshot** dyal Figma dyal 2026-10-19: lista, 9iyam, alias), `app_theme_test.dart`, `style_guide_page_test.dart`, w tbddlat tests dyal l-app → **14 tests**.

**Achno tsl7 (mochkil → 7all)**
- Figma fiha **45 variables**: **27 couleur 7a9i9iya** + **18 "helpers"** b7al `action/primary/opacity-30` (nfs couleur b transparence). Ma n-copiw-hom-ch: f Dart kan-ktbo `AppColors.actionPrimary.withValues(alpha: 0.3)`.
- Hot reload ma kay3awdch y-khdem `static final`. Hadchi 3lach `AppTheme.dark` w `AppColors.all` **getters**, w l-couleurs l-3adiya `static const`. Hakka ila bddelti couleur w dreti `r`, kat-ban.
- L-app f dev kat-bda f `/dev`, w f release kat-bda f page 3adiya.

**Kifach tchecki**: `/dev` fih kol 27 couleur b nfs smiya w nfs hex dyal Figma.

**Kelmat jdad**
- **`Color(0xFF5FA8B3)`**: hex b l-format ARGB (alpha, red, green, blue).
- **`ThemeData` / `ColorScheme`**: sanduq dyal couleurs w styles; kol widget kay-9ra menno ("achmen couleur nst3ml?").
- **`static const`** (9ima tabta) vs **getter** (kay-tt7sab men jdid kol mra).
- **`kReleaseMode`**: true ila l-app "release" (nhai2iya), false f dev.

---

## Mini phase 0.6: Fonts w text styles

**Chno bghina**: l-fonts w l-styles dyal l-ktaba kif f Figma (Plus Jakarta Sans l-titres, Inter l-baqi).

**Achno tzad**
- **Fonts** f `mobile/assets/fonts/` (men l-releases rassmiya dyal GitHub): **Inter 4.1** (Regular, Medium, SemiBold) w **Plus Jakarta Sans 2.7.1** (SemiBold, SemiBold Italic) = **5 fichiers**, m3ahom licenses OFL (7orra) w `README.md`. Msjlin f `pubspec.yaml` (`fonts:` + `weight:` 400/500/600).
- `lib/app/theme/app_text.dart`: **`AppText`** fiha **11 styles**: `title28`, `title28Italic`, `title22`, `title18`, `body14`, `body14Medium`, `body14SemiBold`, `body12`, `body12Medium`, `body12SemiBold`, `label`. Kol wa7ed mnhom nsakha men style dyal Figma (b `_make`: font, size, line height, tracking). Fiha tani `AppText.all` (lista) w `AppText.textTheme` (kat7ot styles f les widgets dyal Material: AppBar, boutons, TextField).
- `AppTheme` daba kay-st3ml `AppText.textTheme`.
- Page `/dev` daba kat-warri **text styles lowel**, w mor-hom les couleurs; kol style kayban b **jomla mital** mktouba b style nafso, w taht-ha l-arqam li 9rathom l-code men style nafso (`describeTextStyle`: "Plus Jakarta Sans SemiBold · 22 px · line 28 · tracking -0.5").
- `plan.md` 4.3: jadwal dyal **22 style dyal Figma → smiya f Dart**.
- Tests: `app_text_test.dart` (6) w tbddlat tests okhra → **24 tests**.

**Achno tsl7 (mochkil → 7all)**
- Material kay-zid **letter spacing** mn 3ndo → kol style 3ndo **`inherit: false`** (ya3ni "khod ghir li ktbt hna") m3a `textBaseline`.
- F Flutter, line height kayt-ktb b **kam mra men l-size** (`height` = line ÷ size). Mataln: Figma 3ndo line 28 l size 22 → `height` = 28 ÷ 22.
- Mli l-line tkon a7wal men l-7orouf, kayn fra8 zayd. Figma kay-qsmo **b l-3adl** fo9 w ta7t l-text; Flutter b7dha kay-qsmo b nisba mkhtalfa → zedna `leadingDistribution: even`.
- Figma fiha 22 styles, walakin ghalban kat-khtalf ghir f **line height** → khallina 11 w l-bqiya kan-dirohom b `copyWith(height: ...)`.
- Zedna test kay9ra `FontManifest.json` w y-t2akked bli smiyat (`Inter`, `Plus Jakarta Sans`) f code dyal Dart homa nfs li f `pubspec.yaml`. 7it ila ktebti smiya ghalat, l-app kat-khdem b font akhor **bla ma t3ref** (ma kayn ta error).
- **Lqina f Figma**: l-**11 frames l-asliya** (`1:*`) fihom ~500 text **bla style** (size w spacing mktoubin f kol blasa). L-30 frames jdad w l-Components kay-st3mlo l-styles. Ghadi nst3mlo "a9reb style" w nakhdo l-9rar page b page (mktoub f `plan.md` 4.6).

**Kifach tchecki**: `/dev` → text styles; qarenhom m3a Figma. Dernahom b 5 nass 7a9i9iyin men Figma w l-9iyas f Chrome: mfarq **1 pixel** (anti-aliasing). L-tswira "side-by-side" tsiftha lik.

**Kelmat jdad**
- **`TextStyle`**: objet dyal Dart li kay-wasf kifach nass kayban (font, size, weight...).
- **`copyWith`**: kaakhod style w kay-dir wa7ed bddel: `AppText.body12.copyWith(color: ...)`.
- **`assets`** / **`pubspec.yaml`**: fin kanqolo l-Flutter achno fichiers kayn (fonts, icons).
- **OFL**: license 7orra dyal fonts (khass t7ot l-license m3a l-font).

---

## Mini phase 0.7: Router w 4 tabs

**Chno bghina**: l-navigation: 4 tabs (Home, Events, Playlists, Profile) b bottom bar, w **kol tab 3ndo adresse** (`/events`...).

**Achno tzad**
- **Packages jdad**: `go_router` (router), `flutter_svg` (kay-rsm icons SVG), w `flutter_web_plugins` (men Flutter: adresses nqiya f Chrome).
- `lib/app/router/app_routes.dart`: **`AppRoutes`**: kol adresse mktouba **mra wa7da** (`AppRoutes.events` = `/events`).
- `lib/app/router/app_router.dart`: **`createRouter()`**. Les 4 tabs ghir **`StatefulShellRoute.indexedStack`**: kol tab "branch" mstqil, w **ila khrjti men tab w rje3ti lih, kayb9a kif khrjti** (kol tab y7afd 3la blastou). `/` kay-wddi l `/home`.
- `lib/app/router/main_shell.dart`: **`MainShell`** = frame (page dyal tab + bottom bar).
- `lib/shared/widgets/app_bottom_bar.dart`: **`AppBottomBar`**, mnqola men `Nav` dyal Figma: khalfiya `background/page` b 95%, **blur 12**, **ombre**, 4 tabs b icon SVG + smiya, tab l-mftou7 **cyan** (`#5FA8B3`) w l-baqi gris (`#BBC6CA`), kol tab **>= 44×44 px** (7ajm dyal sbe3). Hauteur = 68 px (4 + 64) + safe area dyal telefon.
- `assets/icons/nav_home.svg`, `nav_events.svg`, `nav_playlists.svg`, `nav_profile.svg`: icons li **n9alnahom men Figma** (links dyal Figma kat-sali men ba3d 7 ayam, hadchi 3lach kansjlouhom f project). Wa7ed SVG l-kol icon, w l-couleur kat-tbdel b `colorFilter`.
- `lib/shared/widgets/placeholder_page.dart` + 4 pages khawyin (`HomePage`, `EventsPage`, `PlaylistsPage`, `ProfilePage`): kol wa7da fiha ghir smiya w "ghadi tt-bna f Phase X".
- `MusicRoomApp` wlla **`StatefulWidget`** w kat-st3ml **`MaterialApp.router`**. `HelloPage` t7aydat.
- `main()` kat-nadi `usePathUrlStrategy()`: Chrome kayban `/events` w machi `/#/events`.
- L-app daba kat-bda f **Home** (machi `/dev`). `/dev` mazal kayn: f Home kayn **bouton "Open the style guide (/dev)"** (ghir f dev) w f `/dev` fih **flèch back**.
- Tests: `app_bottom_bar_test.dart` (7), `app_router_test.dart` (8), tests dyal l-app → **36 tests**.

**Achno tsl7 (mochkil → 7all)**
- Test t-fshl: mli kan-dir `context.push('/dev')` l-adresse f Chrome **ma kat-tbddelch**. Hadchi tabi3i f go_router: `go` kat-bddel l-adresse, `push` la. *7all*: `context.go('/dev')` + flèche back f page `/dev`. **9a3ida l-mostaqbal**: page li khassha adresse (`/events/:id`) = **`go`**; `push` ghir l-chi 7aja 9asira (dialog, bottom sheet).
- Les noms dyal tabs f Figma **bla text style** (l-frames l-asliya) → khdemna b `AppText.body12Medium.copyWith(height: 16/12, letterSpacing: 0.24)`.
- Mini player li f Figma fo9 l-tabs **mazal**: ghadi yji f Phase 3. Daba l-bar b7dha.
- Router kayt-sna3 **mra wa7da**: ila bddelti `createRouter` khass **`R`** (hot restart) machi `r`.

**Kifach tchecki**: `make mobile-run` → dos 3la kol tab w chof l-adresse (`/events`...), khrej men Events w rje3 lih, jreb **Back dyal browser** (hadi ma qdritch njerrebha b headless, jerrebha b rassk). 9arnna l-bar m3a Figma f l-4 7alat: aqsa farq **1 pixel**.

**Kelmat jdad**
- **router** / **route**: ya3ni "l-adresse (`/events`) l-ay page".
- **`StatefulShellRoute`**: frame (b bottom bar) 7awl tabs li kay7fdo l-état dyalhom.
- **`StatefulWidget`** + **`State`**: widget li kay7fed chi 7aja bin build w build (hna l-router).
- **SVG**: fichier dyal tswira vectoriel (icons) li kay-tkbr bla ma tkhsr jawda.
- **`colorFilter`**: kay-lawwen l-SVG b couleur akhra.

---

## Mini phase 0.8: Server address setting

**Chno bghina**: l-subject kay9ol bli **adresse dyal l-serveur khassha tkoun setting**. Page `/settings` fiha ghir card **Server**: champ dyal l-adresse, **Save**, **Use default**. L-adresse **kat-t7fd f l-appareil**.

**Achno tzad**
- **Packages**: `flutter_riverpod` (state) w `shared_preferences` (7fd settings sghar f l-appareil; f Chrome f **localStorage**).
- `lib/core/config/server_address.dart` (fonctions bssita, sahlin l-test):
  - `defaultServerAddress` → `http://localhost:8000` (Chrome, iOS simulator, kompyuter) w `http://10.0.2.2:8000` (Android emulator).
  - `cleanServerAddress` → kay7ayd l-fra8at w `/` men l-lekhr.
  - `serverAddressError` → kay-checki l-text: khass yb9a b `http://` awla `https://`, 3ndo host, port men 1 7ta 65535 (ila ktbto), w **bla path**. Ila ghalat kayrj3 message b l-englizia l-bssita.
- `lib/core/config/server_address_provider.dart`:
  - `sharedPreferencesProvider`: fin kay7fd (main kay7to, tests kay7to fake).
  - **`ServerAddressNotifier`** (Riverpod): sanduq fih l-adresse (`state`); `build()` kaybda b l-adresse l-mahfoud awla l-default; `save()` w `useDefault()`.
  - **`serverAddressProvider`**: hada li ghadi y9ra l-API client f 0.9.
- `lib/features/settings/settings_page.dart`: **`SettingsPage`** (route `/settings`, bla bottom bar). Fiha top bar (back + "MUSIC ROOM" + "Settings"), card **Server** (titre, champ, message taht l-champ, **Use default** / **Save**, "Only change this for testing."). Message: **akhdar** "Saved." ila nj7at, w **cyan fate7** m3a **khat 7awl l-champ** ila l-adresse ghalat. **Enter** (Done) kay-dir Save.
- `lib/shared/widgets/app_card.dart`: **`AppCard`** (card couleur `surface/card`, radius 12, padding 16, ombre) — wa7da men l-widgets l-mchtarka.
- `ProfilePage` fiha daba bouton **Settings** → `/settings`. L-route `/settings` f `createRouter` (khargh l-tabs).
- `main()` daba **`async`**: kat7ell `SharedPreferences` mra wa7da w kat7ot l-app f **`ProviderScope`**.
- `assets/icons/chevron_left.svg`: flèch dyal back.
- `Makefile`: `make mobile-run` daba kay-lanci Chrome f **`http://localhost:5000`** (variable `WEB_PORT`).
- Tests: `server_address_test.dart` (15), `server_address_provider_test.dart` (5), `settings_page_test.dart` (10), tests dyal router/theme → **69 tests**. W kayn `test/helpers/pump_app.dart` (kay-lanci l-app kamla b "SharedPreferences fake").

**Achno tsl7 (mochkil → 7all)**
1. *Mochkil*: `Uri` dyal Dart **kay-9bl bzaf**: `http://my host:8000` (b l-space) w port `99999999` kay-douzo. *7all*: zedna checks: ma ykounch fih space, port men 1 7ta 65535.
2. *Mochkil (bug dyali)*: kan-7ayd l-`/` men l-lekhr, w `http://` bo7do kan-ydir `http:` (7aydt `//` dyal protocole). *7all*: l-boucle kat-wqaf 9bel ma t-7ayd `://`. Test jdid.
3. *Mochkil*: l-champ fl-Chrome ban **40 px** w Figma **48 px**; w l-text bda b **4 px** zyada. *Sbab 1*: Flutter f kompyuter/Chrome kayst3ml **densité "compact"** (kay-sghr l-controls b 8 px). *7all*: `visualDensity: VisualDensity.standard` f theme (w f l-champ). *Sbab 2*: Flutter kay-zid 4 px mn 3ndo f kol janib (`inputGap`) → `contentPadding` kter men Figma b 4: `12` w `10` bach ywsl **16** w **14**. Test jdid kay-chof l-champ b **android** w b **linux**. Daba l-champ **b nfs l-9iyas dyal Figma** (48 px, l-text men 16 px).
4. *Mochkil*: `flutter run` kay-khtar **port 3chwa2i** f Chrome, w localStorage **kay7fd l-data l kol adresse+port**. Ya3ni mor ma t3awd `make mobile-run`, l-adresse l-mahfouda **kat-ban dayra**. *7all*: **port tabit 5000** (`WEB_PORT`).
5. *Mochkil (ban mor ma kmlat phase, f terminal dyalk)*: `MissingPluginException(No implementation found for method getAll on channel plugins.flutter.io/shared_preferences)`.
   *Sbab*: `flutter run` kan khdam men **15:59**, w `shared_preferences` tzad f **19:37**. Package li fih **plugin** (code dyal platform) kaytsjjel f l-app **mra wa7da mli kaybda** `flutter run`; `r` (hot reload) w `R` (hot restart) **ma kay3awdoush** had t-sjil. Ma kayn ta ghalat f l-code: t2akkdt belli build jdid kay-tsjjel `SharedPreferencesPlugin`.
   *7all*: `q` f terminal (twqqaf `flutter run`) w men jdid `make mobile-run`. **9a3ida l-mostaqbal**: kol mra kan-zido package jdid (khssatan li fih plugin: `shared_preferences`, `device_info_plus`, `package_info_plus`, `geolocator`...), **twqqaf w 3awd lanci** `flutter run`, ma tkfich `r` wlla `R`.
6. **Figma ma fihch kolchi**: card Server f Figma **ma fihach Save w Use default** (fiha "Test connection" w pill "Connected"). L-plan hna zad Save w Use default, w nsakhna l-chakl dyal l-boutons sghar dyal Figma (Save cyan, Use default gris). Champ f Figma f 7alat l-error 3ndo ghir **khat 7awlih**, **bla message**: ana ktebt l-message taht l-champ b style dyal l-helper w couleur l-error. W top bar f Figma fih **bouton dyal profile** l-lyamin: ma tzadch (ghadi yji m3a l-top bar l-7a9i9i f 1.4).

**Kifach tchecki** (hadi hiya l-check dyal l-plan; jerrebtha ana f Chrome 7a9i9i b l-protocole DevTools):
1. Ila kan `flutter run` khdam men 9bel, **twqqfo b `q`** (chof mochkil #5 fo9). Mor `make mobile-run` → Chrome f `http://localhost:5000`.
2. Tab **Profile** → **Settings**.
3. Mse7 l-adresse w kteb `http://192.168.1.20:8000/` → **Save** → kat-ban "Saved." w l-adresse **bla `/`** f l-lekhr.
4. **F5** (reload): l-adresse **mazal temma**.
5. **Use default**: kat-rj3 l `http://localhost:8000`.
6. Kteb `localhost:8000` (bla `http://`) → **Save**: message l-ghalat w **ma kayt-7fdch**.

**Natija dyal t-jriba f Chrome** (chno kan f `localStorage`, f l-key `flutter.server_address`):
- 9bel ma ndir walou: **khawi**.
- Mor ma ktebt `http://192.168.1.20:8000/` w dert Save: `"http://192.168.1.20:8000"` (**bla `/`**).
- Mor reload: **mazal temma**.
- Mor **Use default**: **khawi** men jdid.
- Mor nass ghalat (`localhost:8000`) + Save: **b9a khawi**.

**Kelmat jdad**
- **provider** (Riverpod): sanduq dyal 9ima li l-widgets kay-chofouha w kay3awdo rsm ila tbddlat.
- **`Notifier`**: provider fih l-9ima (`state`) w l-methodes li kat-bddlha.
- **`ConsumerStatefulWidget`** / **`ref`**: widget li kay9ra providers.
- **`async` / `await` / `Future`**: "stenna chi 7aja bti2a (7fd f l-appareil) bla ma t-jmd l-app".
- **`TextEditingController`**: kay7fed text dyal l-champ w kay-khllik tbddlo men l-code.
- **`shared_preferences`**: 7fd data sghira (kay-khdem b localStorage f web).
- **`ProviderScope`**: l-mkan fin kay3ichou l-providers dyal l-app.
- **`VisualDensity`**: 7ajm l-controls (compact/standard).
- **plugin**: package fih code dyal platform (Android, iOS, web), khassu y-tsjjel f l-app mra wa7da mli kaybda `flutter run`.

---

## Mini phase 0.9: API client, 3 headers w Test connection

**Chno bghina**: l-app khassha t-kellem l-backend. W l-subject kay9ol bli **kol action** khass tt-sjjl f l-backend m3a 3 7ajat: **platform**, **device**, **version dyal l-app**. Kan-sifto hado ka 3 **headers** (stor sghar li kayms7bo m3a kol request). W bghina bouton **Test connection** f Settings.

**Achno tzad**
- **Packages jdad**: `dio` (kay-dir HTTP calls), `device_info_plus` (model dyal telefon), `package_info_plus` (version dyal l-app). **Device_info w package_info homa plugins** → khass **twqqaf `flutter run` (`q`) w t3awd lanci** (chof mochkil #5 f 0.8).
- `lib/core/api/client_info.dart`: **`ClientInfo`** (platform, deviceModel, appVersion) w `loadClientInfo()` (kat-t-nada mra wa7da f `main()`).
  - Platform: `Android`, `iOS` wla `Web`.
  - Device: `Pixel 8` f telefon, w f Chrome kayban `Chrome on Linux x86_64` (smiyt l-browser + l-système).
  - Version: men `package_info_plus`. F Chrome m3a `flutter run` ma kayn version → kan-st3mlo `fallbackAppVersion` (`0.1.0`); test kay-t2akkd bli howa nfs version li f `pubspec.yaml`.
  - Kol 9ima **kat-tnadef** (`cleanHeaderValue`): ghir 7orouf 3adiya (ma kayn la accent, la emoji, la retour l-ligne), w **ma katfoutch l-7ad** li y9dr l-backend y-7fdo (50 / 100 / 50 7arf).
- `lib/core/api/api_client.dart`:
  - `createDio(...)` kay-sna3 client Dio l-adresse wa7d. L-base howa `<server>/api/` (mataln `http://localhost:8000/api/`), w l-3 headers f `BaseOptions` → **kol call** kay7mlhom (GET, POST, PATCH, DELETE...), w ila request zadet headers dyalha, kay-b9aw.
  - `dioProvider` = client dyal l-app: kay-khdem b l-adresse l-mahfoud w **kayt-3awd kay-tsna3 mli kat-tbddel l-adresse**.
  - `dioFactoryProvider` = fonction kat-sna3 Dio l-**ay** adresse (Test connection kat-st3mlha).
  - `clientInfoProvider` w `httpClientAdapterProvider` (bach f tests nkhdmo b "chbaka" mzeyyfa).
  - Timeouts: 5 tawani bach ywsl l-server, 10 l-jawab.
- `lib/core/api/connection_check.dart`: `checkConnection(dio)` kat-sowl `GET auth/me/`. **Ay jawab** men l-backend (200, 401, 404, 500...) = `connected` (l-backend kay9ol 401 7it ma dkhlnach, hada howa jawab). Ghir ila **ma jawb walou** (server mtfi, adresse ghalat, bla internet, bti2) = `unreachable`.
- `settings_page.dart`: f card Server tzad **row dyal Connection** kif f Figma, bin l-champ w l-boutons Save:
  - bouton **Test connection** (l-isar) w pill (l-lymen): `Testing…` (spinner) → `Connected` (akhdar + check) wla `Can't reach the server` (couleur dyal error + x).
  - Bouton kay-testi **l-adresse li f l-champ**, 7ta ila ma t-sjjlatch: t9dr ttesti 9bel Save. Mli tkteb chi 7aja jdida, n-natija l-9dima kat-tms7, w ila kan test mazal kay-stenna jawabo, jawabo l-9dim kayt-jahl.
- `main()`: kat-7ell `loadClientInfo()` 9bel `runApp`.
- Icons men Figma: `assets/icons/check.svg` w `x.svg` (12×12).
- Tests: `client_info_test.dart`, `api_client_test.dart`, `connection_check_test.dart`, tests jdad f `settings_page_test.dart`, w helpers `fake_http_adapter.dart` (chbaka mzeyyfa: **ta test ma kay-st3mel l-vrai réseau**) w `load_fonts.dart` → **114 tests** (men 69).

**Achno tsl7 (mochkil → 7all)**
1. *Mochkil f l-backend*: table `AuditLog` 3ndha l-7ad: platform 50, device 100, version 50 7arf. Ila header tal, database kat-rfd l-ligne w l-middleware kat-khbi l-ghalat (`except Exception: pass`) → **l-log kaydouz bla ma t3ref**. *7all*: l-app kat-9ass l-9iyam (`cleanHeaderValue`) w test kay-tchecki l-7oudoud. (Dernah note f `plan.md` 2.6; mor n9dro n-sle7o l-backend nafso.)
2. *Mochkil*: `package_info_plus` f web kay9ra fichier `version.json`, li **ma kaytsawbch** m3a `flutter run` (ghir m3a `flutter build web`). *7all*: `fallbackAppVersion` w test li kay9ra `pubspec.yaml` bach ma ykhtalfouch.
3. *Mochkil f tests*: row "Test connection + Connected" ban "overflow" (zayd men l-3ard). *Sbab*: f tests kol 7arf kay-khdem b font dyal test fin l-3ard dyal kol 7arf = size dyalo (Ahem), donc l-text kbir bzaf 3la l-7a9i9a. *7all*: `loadAppFonts()` kat-7ell Inter w Plus Jakarta Sans f tests.
4. *Ghalat dyali f tests*: kteb f l-champ **nfs l-adresse li kayna** → Flutter ma kay-3ayyt-ch `onChanged` (l-text ma tbddlch). *7all*: nktbo adresse mkhtalfa.
5. `pumpAndSettle` ma kayb9ach y-khdem mli kayn spinner (kaydwwer dima) → kan-st3mlo `pump` b ch7al men frame.
6. **Figma ma fihch pill dyal "Can't reach the server"** (ghir "Connected" l-akhdar). Khdemt b couleurs dyal error dyal design (`text/error` 3la `surface/error`) + icon `x` men pill akhor. W f theme teal had l-"error" kaybane b7al info (chof `plan.md` 4.3).

**Kifach tchecki**
0. **Twqqaf `flutter run`** (`q` f terminal) — 7it zdna plugins.
1. `make backend-up` (kay-lanci backend + Mailhog; kay9bel chwiya d l-wa9t).
2. `make mobile-run` → Chrome f `http://localhost:5000` → tab **Profile** → **Settings** → **Test connection** → pill **Connected** (akhdar).
3. `docker stop musicroom_backend` → **Test connection** → **Can't reach the server**. Mor `docker start musicroom_backend` → **Test connection** → Connected men jdid.
4. `http://localhost:8000/admin/` (`admin@musicroom.local` / `<SEED_ADMIN_PASSWORD>`) → **Audit logs** → l-ligne l-jdida: Platform `Web`, Device `Chrome on Linux x86_64`, Version `0.1.0`.
5. Mor ma tkmel: `docker stop musicroom_backend musicroom_mailhog` (tfi).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i):
- Backend khddam → **Connected**.
- `docker stop` → **Can't reach the server**. `docker start` → **Connected** men jdid.
- L-ligne l-jdida f `AuditLog`: `Web | Chrome on Linux x86_64 | 0.1.0 | GET /api/auth/me/ 401`. (L-lignes li fihom `Unknown` kanu men `curl` dyali: bla headers, l-backend kay7ot `Unknown`.)
- Test connection **ma kay-7fedch** l-adresse.
- Row dyal Connection m3a Figma: farq **1 pixel**.

**Kelmat jdad**
- **header**: stor sghar li kayms7bo m3a request (mataln `X-App-Version: 0.1.0`).
- **Dio**: package li kay-dir HTTP calls (GET, POST...). **`BaseOptions`**: l-settings l-3amma dyalo (adresse, timeouts, headers).
- **timeout**: aqsa wa9t li kanstenaw (5 tawani l-ittissal, 10 l-jawab).
- **adapter**: l-joz2 dyal Dio li kay-kellem chbaka. F tests kan7to wa7ed **mzeyyef** (fake).
- **CORS / preflight**: Chrome 9bel request fih headers khassa, kay-sowl l-backend ("wach 3ndi l7a9 nsift had l-headers?") b request `OPTIONS`; l-backend kay-jaweb b `Access-Control-Allow-Headers`. Ila ma jawbch b "iyeh", Chrome kay-7bs l-request.
- **AuditLog**: jadwal f database fih kol action: user, platform, device, version, method, path, status.
- **fake**: 7aja mzeyyfa f test (chbaka, preferences...) bach l-test ykoun sari3 w bla réseau.

---

## Mini phase 0.10: Android emulator

**Chno bghina**: nchoufou l-app khddama f **telefon Android virtuel** (*emulator*), machi ghir f Chrome, w pill **Connected** tkoun khdra m3a `http://10.0.2.2:8000`. Android **kay-mna3 `http://`** (bla S) b default, w l-backend dyalna bla HTTPS f development → khass nsm7o b `http://` **ghir f l-build debug**.

> **Tasji7 (mor 0.11)**: had l-flag (`usesCleartextTraffic`) kay-t3ml ghir 3la l-7ajat li kay-st3mlo network dyal Android nafso (WebView, video...). L-**HTTP client dyal Dart** (Dio) ma kay-chofouch. 9ayyst: l-app dyal **release** (bla flag) mazal kat-twsl l `http://10.0.2.2:8000`. Ya3ni l-flag s7i7 f l-manifest, walakin ma kay-mn3ch Dart. Chof 0.11 w l-qrar D4.

**Achno tzad**

*Installation (kolchi f l-home dyalk, bla `sudo`, w t9dr tms7ha mor; jawabti "Install now")*:
- **Android SDK** f `~/Android/Sdk` (platform 36, build-tools, NDK, emulator, system image **Android 14** `google_apis x86_64`) ≈ **8 GB**.
- **Java 21** (Temurin) f `~/develop/jdk-21` ≈ 350 MB.
- **Cache dyal Gradle** f `~/.gradle` ≈ 4 GB (kayt-t7mmel men Internet mli kan-buildiw l-app l-lowla).
- **Telefon virtuel `musicroom_pixel`** f `~/.android` ≈ 5 GB (b7al Pixel 6, Android 14, 2 GB RAM, 10 GB disque).
- L-**licences** dyal Android t9blat (`flutter doctor`: *all licenses accepted*). `flutter config --android-sdk` w `--jdk-dir` kay-9olo l-Flutter fin homa.
- **Mlla7ada mohimma**: kont 9olt *"~3 GB"* w l-wa9i3 kan **~17 GB** (SDK 8 + Gradle 4 + telefon 5 + Java 0.35). Smahli 3la had l-farq. Kifach t7ayd kolchi kayn f `plan.md` 2.5.

*F l-repo*:
- `mobile/android/app/src/debug/AndroidManifest.xml`: zedt `<application android:usesCleartextTraffic="true" />` → `http://` mchrou3 **f debug bo7do**. (Manifest = fichier XML li kay9ol l-Android chno hiya l-app: permissions, page l-lowla...)
- `mobile/android/app/src/main/AndroidManifest.xml` (li kay-st3mlo l-app l-7a9i9iya, **release**): zedt permission `INTERNET`. Bla-ha l-app dyal release **ma t9dr tkhdem b internet**. (F debug w profile Flutter kay-zidha wa7do.) Hna **ma zedtch** `usesCleartextTraffic`.
- `mobile/test/android/manifest_test.dart` (**3 tests**): 1) debug fih `usesCleartextTraffic="true"`; 2) `main` w `profile` **ma fihomch**; 3) `main` fih `INTERNET`. Ila chi wa7ed zad `http://` l release b ghalat, l-test kay-tfshel. → **117 tests** (men 114).
- `Makefile`: `make mobile-emulator` kay-lanci l-telefon virtuel (variable `AVD`, default `musicroom_pixel`).

**Achno tsl7 (mochkil → 7all)**
1. *Mochkil*: Gradle ma bgha-ch y-build: `Toolchain installation '/usr/lib/jvm/java-25-openjdk' does not provide the required capabilities: [JAVA_COMPILER]`. *Sbab*: Java 25 dyal Fedora fiha ghir **JRE** (kat-khdem programmes) w **bla compiler** (`javac`). *7all*: **JDK 21** f `~/develop/jdk-21` (7mlto men Temurin w tchekkit l-checksum) + `flutter config --jdk-dir`.
2. *Mochkil kbir*: l-emulator **kay-tfi bla ma y-9ol walou** (signal 11, `SIGSEGV`). Chft l-crash b `coredumpctl`. *Sbab*: f mode `auto` l-emulator kay-9ra l-GPU dyal had l-kompyuter (Intel + NVIDIA), kay-chouf bli Vulkan driver dyal NVIDIA (**NVK**) ma mosta7ibch, kay-dwwer l **Vulkan software dyalo (lavapipe)** w kay-crashi. *7all*: f `~/.android/avd/musicroom_pixel.avd/config.ini` bddlt **2 stor**: `hw.gpu.enabled=yes` w `hw.gpu.mode=host` → kay-st3ml **OpenGL l-7a9i9i** dyal kompyuter. Daba `make mobile-emulator` kay-lanci l-telefon w kayt-7ell f ~15 tawani, bla crash.
3. *Mochkil (tkhlla l-fahm)*: 9bel ma n-lqa had l-7all, jerrebt emulator **bla window** (`-no-window`) b modes software dyal graphics: l-app kant **tb9a f splash** w f `adb logcat` kan kayn `Can't load Kernel binary: Invalid kernel binary: Indicated size is invalid`; w m3a app "hello world" jdida **l-emulator kan-crashi**. Dert bzaf ta7a9u9at (l-fichier dyal kernel sa7i7, version dyal Dart nfs chi...). *L-khola9a*: **l-mochkil ma kanch f l-app**: m3a window w `host`, **nfs l-APK** khddam mzyan. Ya3ni: f had l-kompyuter **dima khdem b window** (machi `-no-window`).
4. *Mlla7ada*: l-dossier `~/.android/avd/musicroom_pixel.avd/snapshots` (2.5 GB) kay-tzad mli kan-sddo l-emulator (kay-7fd l-7ala bach y-bda b sra3a). Ila bghiti t7ayd l-blasa: sdd l-emulator w ms7 had l-dossier (ghadi y3awd y-tsna3 mor).

**Kifach tchecki**
1. Backend: `docker start musicroom_backend` (wla `make backend-up`).
2. `make mobile-emulator` → tsna l-home screen dyal telefon (~15 tawani).
3. `make mobile-run DEVICE=emulator-5554` (l-mra lawla ghadi y-build ~3 dqayq).
4. F telefon: tab **Profile** → **Settings** → l-adresse hiya `http://10.0.2.2:8000` → **Test connection** → pill **Connected** (akhdar).
5. `http://localhost:8000/admin/` → **Audit logs** → l-ligne l-jdida: Platform `Android`, Device `sdk_gphone64_x86_64`, Version `0.1.0`.
6. Mor ma tkmel: `q` f terminal dyal `flutter run`, `adb emu kill` (kay-tfi l-telefon), `docker stop musicroom_backend` (tfi).

**Natija dyal t-jriba dyali** (emulator 7a9i9i b window, backend 7a9i9i):
- L-app tlanat f telefon: Home + bottom bar; Profile → Settings fiha `http://10.0.2.2:8000` (l-default dyal Android).
- **Test connection** → **Connected** (akhdar).
- L-ligne l-jdida f `AuditLog`: `Android | sdk_gphone64_x86_64 | 0.1.0 | GET /api/auth/me/ 401`.
- `flutter devices` kay-chouf l-emulator: `sdk gphone64 x86 64 (mobile) • emulator-5554 • Android 14 (API 34)`.
- Jerrebt `make mobile-emulator` b nafsha (kif ghadi tdir nta): l-telefon bda f ~15 tawani w b9a khddam.
- **Ma jerrebtch `make mobile-run DEVICE=emulator-5554`** (7it ma kan-lanci-ch `flutter run` bach ma nkhlli-ch server khddam): l-app tlanat b `adb install` dyal nfs l-APK debug (`flutter build apk --debug`). Hadi hiya l-check li bqat lik.

**Kelmat jdad**
- **emulator / AVD**: telefon virtuel li kaykhdem f window f kompyuter. AVD = fichier l-i3dadat dyalo (`config.ini`).
- **Android SDK**: l-adawat dyal Android (compiler, platform-tools, emulator...). **adb** = l-commande li kat-kellem biha telefon (install app, screenshot, logs).
- **`10.0.2.2`**: l-adresse dyal **kompyuter** men dakhel l-emulator (`localhost` f emulator = l-emulator nafso).
- **cleartext / `usesCleartextTraffic`**: traffic bla chiffrement (`http://` machi `https://`). Android kay-mna3o b default.
- **manifest** (`AndroidManifest.xml`): fichier li kay9ol l-Android chno hiya l-app: smiya, permissions (`INTERNET`...), l-page l-lowla.
- **debug / profile / release**: 3 anwa3 dyal build. Debug = l-development (hot reload). Release = li kayt-nchr.
- **Gradle**: l-outil li kay-build l-app dyal Android. **JDK**: Java li kay-khdem bih Gradle.
- **GPU mode / Vulkan**: kifach l-emulator kay-rsem l-écran (b l-carte graphique dyal kompyuter = `host`, wla b software).

---

## Mini phase 0.11: Phase 0 check (fta7 sarim)

**Chno bghina**: gelti *"go 0.11 w dir strict check l kol l-phases li fatu"*. Ya3ni ma kan-zidouch feature jdida: kan-3awdo **kol check dyal Phase 0 (men 0.1 7ta 0.10) b sarama w 3la l-vrai**, w ila l9ina chi ghalat n-sle7ouh. Hadi hiya l-phase li kat-sdd Phase 0.

**Achno dert (kifach tchecka b sarama)**
- **Backend (0.1, 0.2)**: `make backend-up`; `.env` ma f git w ma kan 3umro f l-historique; Docker kay9ra `.env` (l-`SECRET_KEY` f container random, machi dyal l-example); `make backend-seed`; Swagger w Mailhog 200; login dyal alice; `make backend-test` (**25 tests**).
- **Makefile (0.4)**: kol target b dry run (`make -n`), w mli Flutter ma kaynch kayjib message wad7.
- **Figma (0.5, 0.6)**: 9rit men jdid men Figma l-**27 couleur** (smiyat w qiyam, w 7ta l-6 li fihom transparency: l-couleur l-asliya + opacity) w l-**22 text style**, w 9arnthom m3a l-code w m3a **dak li kayban f page `/dev` f Chrome 7a9i9i**: kolchi b nfs l-qiyam.
- **Chrome 7a9i9i (0.7, 0.8, 0.9)**: script kay-fta7 Chrome headless, kay9ra l-écran men **l-accessibility tree** dyal Flutter (kol text w bouton m3a blasto), w kay-dir clics w typing 7a9i9iyin. **50 check, kolhom nj7o, w 0 ghalat f l-console dyal Chrome.** Chno tchecka: tabs w l-adresse w Back; deep link; Settings w Back; Save / reload / Use default; **7 adresses ghalat** (kol wa7da b message dyalha) w 2 s7a7; Connected; `docker stop` → *Can't reach the server*; `docker start` → Connected; adresse ghalat; Test connection **ma kay-7fedch**; l-ligne f `AuditLog` (`Web | Chrome on Linux x86_64 | 0.1.0`) w nfs chi f `/admin`; w f **build release dyal web** ma kayn la `/dev` la link dyalo.
- **Tswira m3a Figma**: jbt men jdid renders men Figma. Figma ma tbddel walou men l-barima (frame dyal Settings pixel b pixel nfsha). L-bottom bar (l-4 tabs) w Connection row: farq **1 pixel** akther chi. L-card dyal Settings kbira b 16 px 3la Figma **3amdan** (zdna row dyal Save / Use default).
- **Android (0.10)**: 9rit l-**manifest mn dakhel l-APK**: debug fih `usesCleartextTraffic` w `debuggable`, release la. Chghalt l-app **debug** w **release** f l-emulator.
- **Code**: `flutter analyze`, `dart format`, **124 tests b tartib 3chwa2i**, `pubspec.lock` m7rm, 95% men stor dyal `lib/` kat-tlanca l-tests.

**Achno tsl7 (mochkil → 7all)**
1. **App dyal release dyal Android ma kat-bdach (l-mochkil l-kbir)**. Kat-b9a f l-splash (logo dyal Flutter) 3la tool. F logcat: `NoSuchMethodError ... SharedPreferencesApiRegistrar.getAll(... kotlin/coroutines/Continuation)`. *Sbab*: build release kay-lanci **R8** (outil kay-sghr w kay-bddl smiyat l-code dyal Java/Kotlin). R8 bddl smiyt `Continuation` l `t4`. Plugin `shared_preferences_android` 2.5 kay-nadi l-method b smiyatha l-aslia (JNI), ma l9atha-ch → `main()` tfshl 9bel `runApp`. **Debug ma fih R8**, donc ma ban-ch 7ta f debug, la f tests, la f Chrome. *7all*: `isMinifyEnabled = false` w `isShrinkResources = false` f `android/app/build.gradle.kts` (l-APK kber b 3 MB) + test `release_build_test.dart` (t2akkdt belli kayfshl ila bddlt l-valeur). Mor l-7all: l-app dyal release f l-emulator → Home → Settings → **Connected** w l-ligne f `AuditLog`: `Android`. 9a3ida jdida (plan 4.4 #13): **mor kol phase li kat-zid plugin awla permission, jerreb l-app dyal release f l-emulator**.
2. **Shadows ma m9arbinch Figma**. Figma: cards `0 4 12` 15%, bar `0 -4 20` 40%. L-code kan fih blur **6** w **10**. *Sbab*: Figma (b7al web) kay-st3ml sigma = blur ÷ 2, walakin f Flutter `blurRadius` machi nfs l-raqm: sigma = `0.57735 × blurRadius + 0.5`. Ana kont kan-st3ml l-sigma b7al blurRadius, donc l-blur kan **sghir b ~40%**. *7all*: `AppShadows` (`lib/app/theme/app_shadows.dart`) w `_radius(figmaBlur)` li kat-7awwel (12 → 9.5, 20 → 16.5). 9yyst sigma dyal Flutter b test mu2aqqat (kan-rsm shadow w kan-9is) bach n-t2akkd men l-formule. Tests jdad.
3. **Couleurs kharj l-theme**: `Colors.black` f `PhoneColumn` w 2 couleurs dyal shadows. Hadchi kay-khalef l-qa3ida "couleurs ghir men theme". *7all*: dkhlnahom l-`lib/app/theme`, w test `theme_rules_test.dart` kay9ra kol fichier f `lib/` w kayfshl ila chi page ktbat `Color(0x…)` wla `Colors.…` wla `TextStyle(…)` wla `fontSize:` wla `BoxShadow(…)` b nafsha. (Jerrebtou: zedt ghalat mu2aqqat w t2akkdt belli kayfshl.)
4. **L-app smitha `app`**: tah7t l-icon f telefon kayban "app", f iOS "App", w f tab dyal browser "app" (7it `flutter create` kay-st3ml smiyt l-project). *7all*: daba `Music Room` f kolchi (`android:label`, `CFBundleDisplayName` w `CFBundleName`, `<title>` w `manifest.json` dyal web) + test `platform_names_test.dart`.
5. **Tasji7 dyal 0.10**: gelt "http:// mchrou3 ghir f debug". L-manifest s7i7, walakin l-app dyal **release** mazal kat-twsl l `http://10.0.2.2:8000` (jerrebtha), 7it Dio (HTTP client dyal Dart) ma kay-chouf-ch l-flag dyal Android. Ila bghina release ykrf `https` ghir, khass l-**app nafsha** t-rfdh. Hadchi howa l-qrar **D4**.
6. **Ghalat dyali f l-test (machi f l-app)**: 3 checks dyal l-champ fshlo f lowel 7it kont kan9ra l-champ b class ghalat. *7all*: kan9ra `input` nafso. L-app kant s7i7a.
7. **RAM (mochkil dyal kompyuter)**: l-kompyuter fih 15 GB. Lanceit f nfs l-wa9t Gradle (build release) + Chrome + `flutter test --coverage`. Linux (**OOM killer**) 9tl process dyal Java (2.4 GB), w tsddat l-session. Daba kandir l-khdma l-tqila **wa7da b wa7da**.

**Kifach tchecki** (b rassk, ila bghiti)
1. `make mobile-test` (124 tests) w `make mobile-analyze`.
2. L-app dyal **release** f l-emulator (hadi hiya li kanet ghalat): `docker start musicroom_backend`; `cd mobile && flutter build apk --release --target-platform android-x64`; `make mobile-emulator` (tsna l-home screen); `~/Android/Sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-release.apk`; fta7 l-app **Music Room** → Profile → Settings → Test connection → **Connected**.
3. Mor ma tkmel: `~/Android/Sdk/platform-tools/adb emu kill` (kay-tfi l-telefon) w `docker stop musicroom_backend musicroom_mailhog`.

**Natija**: Phase 0 kamla w khddama (Chrome, Android debug w Android release), m3a **4 mochkilat tsl7o** w **1 tasji7**. L-mohimma l-jaya: **1.1 Error messages**.

**Kelmat jdad**
- **R8 / minify**: outil f build release kay-sghr l-app w kay-bddl smiyat l-code. Kay9der y-khrb plugins li kay-t9ad b smiyat l-methodes.
- **JNI**: tari9a bach Dart ynadi code Java/Kotlin b smiyto l-aslia.
- **release vs debug**: debug = l-development; release = li kayt-nchr. 7ajat kat-khdem f debug w ma kat-khdemch f release (b7al hadi) → khass tjerreb **joj**.
- **accessibility tree (semantics)**: chajara dyal l-écran (kol text w bouton m3a blasto) li Flutter kay-sna3 l-naas li ma kay-chofouch; ana kan-st3mlha bach n9ra l-écran f l-test.
- **sigma (blur)**: l-3ard dyal l-flou. Figma w web: sigma = blur ÷ 2. Flutter: `0.57735 × blurRadius + 0.5`.
- **OOM killer**: Linux kay-qtl process mli l-RAM kaysaly.
- **coverage**: ch7al men stor dyal l-code kat-tlanca l-tests (95%).

---

## Mini phase 1.1: Error messages (`ApiException`)

**Chno bghina**: mli l-backend kay-jib ghalat (password ghalat, champ naqs, server mtfi...), l-jawab kaykhtalf: **mra** `{"error": "..."}`, **mra** `{"detail": "..."}`, **mra** `{"email": ["..."]}`, **mra** page HTML, w **mra** walou (server mtfi). Ma bghinach kol page dyal l-app t9ra had l-ashkal b nafsha. Bghina **class wa7da**, `ApiException`, li kat-3tik dima: **no3 dyal l-mochkil**, **jomla** l-user, w **ghalat dyal kol champ**. Hadi **ma fiha ta page**: ghir code w tests (kol page mor hadi ghadi t-st3ml-ha).

**Achno tzad**
- `lib/core/api/api_exception.dart`:
  - **`ApiErrorKind`** (enum): `invalid` (400/422), `unauthorized` (401), `forbidden` (403), `notFound` (404), `conflict` (409), `server` (5xx), `noNetwork` (ma jawb walou), `timeout` (bti2), `unknown`. L-page kat-chouf had l-no3 w t-decider (tdkhl l-login, tdir Retry...).
  - **`ApiException`**: `kind`, **`message`** (jomla l-user, **dima 3amra**), `statusCode` (wla `null` ila ma jawb walou), w **`fieldErrors`** (awel ghalat dyal kol champ, mataln `{'email': 'Enter a valid email address.'}`; `non_field_errors` = ghalat li ma dyal ta champ).
  - **`ApiException.from(error)`**: kat-9bel ayy chi tra (`DioException`, `ApiException`, wla ayy ghalat akhor) w kat-rjje3 `ApiException`. L-page ghir t-dir `catch (error) { final problem = ApiException.from(error); ... }`.
- **Ashkal li kat-9ra** (jerrebthom 3la l-backend l-7a9i9i b `curl`, ma khmmnach):
  - `{error}`: `{"error":"Invalid email or password."}` (401), 403, 400, w 409 (fih zayd `conflict` w `current_server_version`: kan-tjahlohom).
  - `{detail}`: 401 `Authentication credentials were not provided.`, 403, 404 `No Playlist matches the given query.`, 405, 400 `JSON parse error...`.
  - `{champ: [messages]}`: Register ghalat → `{"email":["Enter a valid email address."],"password":[...],"display_name":["This field is required."]}`.
  - **liste**: `["You cannot send a friend request to yourself."]`.
  - **page HTML** (404 dyal URL ma kayn-ch, w 500) w **body khawi**.
  - **ma jawb walou** (server mtfi, adresse ghalat) → `noNetwork`; **bti2** → `timeout`.
- **9awa3id**:
  - 401 b `{error}` → kan-st3mlo jomlat l-server (mataln "Invalid email or password."). 401 b `{detail}` → "Please log in again." (7it l-text dyal Django technical).
  - **404** → dima "Not found." w **5xx** → dima "The server has a problem. Try again in a moment." (ma kan-ban-ouch text dyal l-server).
  - `message` **ma kaykounch khawi** 7ta ila l-body ghrib.
- `test/core/api/api_exception_test.dart`: **36 tests**: kol shkl (b l-bodies l-7a9i9iyin), l-timeouts, `noNetwork`, `ApiException.from`, w 4 tests **mn l-lowl l-lekhr** b Dio 7a9i9i w chbaka mzeyyfa. Tests kolhom **160** (men 124).

**Achno tsl7 (mochkil → 7all)**
- Ma kan 7ta ghalat f l-app hnaya (class jdida). Walakin 9bel ma nktb l-code, **sowlt l-backend l-7a9i9i** (`docker start musicroom_backend` w `curl`) w chft ashkal l-ghalat l-7a9i9iyin, bach l-parser ykoun 3la **dak li kay-siftou l-backend**, machi 3la dak li kan-dhenn. Mataln `409` fih keys zayda (`conflict: true`, `current_server_version`): ila kont khmmant bli kol key = smiyt champ, kan-ghadi n-khrb; daba l-parser kay-jahlhom.
- Jerrebt nkhrb l-parser (7ydt l-7ala dyal 404/5xx w l-7ala dyal 401) → **4 tests fshlo** (ya3ni l-tests kay-chedo l-ghalat). Mor ma rje3t l-code kolhom nj7o.

**Kifach tchecki**
1. `make mobile-test` → **160 tests** (nqi `+160: All tests passed!`).
2. `make mobile-analyze` → `No issues found!`.
3. (Ila bghiti tchouf l-ashkal b 3inik) `docker start musicroom_backend`, mor `curl -s -X POST http://localhost:8000/api/auth/login/ -H 'Content-Type: application/json' -d '{"email":"alice@42.fr","password":"x"}'` → `{"error":"Invalid email or password."}`; w `curl -s http://localhost:8000/api/auth/me/` → `{"detail":"Authentication credentials were not provided."}`. Mor: `docker stop musicroom_backend` (tfi).

**Kelmat jdad**
- **exception**: chi 7aja kat-tra ghalat f l-code w kat-twqqaf l-khdma 7ta chi wa7ed ya-chd-ha b `catch`.
- **`try` / `catch`**: "jerreb had l-khdma; ila tra ghalat, dkhl hna".
- **enum**: liste dyal khiyarat mohaddada (hna: no3 dyal l-mochkil).
- **`factory`**: constructeur kay-qdr yrje3 object b tari9a mkhtalifa (hna: `ApiException.from(error)`).
- **status code**: raqm dyal l-jawab dyal l-server (200 mzyan, 400 input ghalat, 401 ma dkhltich, 403 mamnou3, 404 ma kayn, 500 l-server fih mochkil).
- **body**: l-text li kayjib l-server f l-jawab (JSON, HTML...).
- **JSON**: tari9a bach l-server kay-ktb data (`{"cle": "9ima"}`).

---

## Mini phase 1.2: Buttons (Primary, Secondary, Social w l-ligne "OR CONNECT WITH")

**Chno bghina**: l-app khassha **boutons mwa77din**. Figma fih 3 components: **Primary** (cyan, l-action l-asasiya), **Secondary** (hadi sghira wla kbira, b couleurs mkhtalfin) w **Social** (Google / Facebook). Bghina nkhdmouhom **mra wa7da** b 4 7alat (**normal, pressed, disabled, loading**) w nbyyniwhom f page `/dev`, bach ay page mor hadi t-st3mlhom bla ma t3awd tsawb bouton b nafsha. W ligne dyal **"OR CONNECT WITH"**.

**Achno tzad**
- **3 boutons** f `lib/shared/widgets/`:
  - `PrimaryButton`: kbir (`52` px, cyan, m3a **glow** cyan tahtu) wla sghir (`32` px, pill). Imkn y-kon m3ah icon (`iconAsset`).
  - `SecondaryButton`: 4 **no3** (`kind`): `chip` (pill sghira kahla: "Reject", "Test connection"), `outline` (pill b khat cyan), `danger` (kbir, khat w text b couleur l-error: "Log out"), `card` (kbir b7al card, 50 px).
  - `SocialButton`: `SocialProvider.google` wla `.facebook` (48 px, card, logo + smiya).
  - `LabeledDivider`: khat — text — khat ("OR CONNECT WITH", 15 px).
- **`AppButtonBase`** (`app_button.dart`): had l-"moteur" li kay-dir l-khdma lli kat-tkoun nfs-ha l-kol: l-7alat, l-icon, l-9iyasat. L-3 boutons kay-3tiwh ghir l-look dyalhom (couleurs, text style, 7ajm). Mabnia 3la **`FilledButton`** dyal Flutter (nta bla ma t3awd tsawb l-focus w l-clavier w l-semantics).
- **L-7alat** (Figma kat-rsm ghir *normal*; l-7alat l-okhra **9rar dyali**, w kayn 7a9 t9olli "bddlhom"):
  - **pressed** (w hover w focus): couleur l-bouton katswa b **voile** men couleur dyal l-text (12% mli kat-dghat, 8% mli kat-douz l-souris).
  - **disabled** (`onPressed: null`): l-bouton kollou b **40%**.
  - **loading** (`isLoading: true`): **spinner** blast l-text, l-bouton kayb9a **b nfs l-7ajm**, ma kaydrch pale, w **l-tap ma kay-dir walou**.
- **Text twil bzaf**: kay-sali b `…`, ma kay-khrb ch l-bouton.
- **`/dev`**: section jdida **Buttons**: kol bouton f l-4 7alat (pressed kat-banlk b7al ila kan sba3 3lih, 7it kan-3tiw l-bouton `WidgetStatesController` fih "pressed").
- **Settings page**: **bddlt** l-3 boutons sghar li kano privés (`_PillButton`) b `SecondaryButton` (Test connection, Use default) w `PrimaryButton` sghir (Save).
- 4 icons men Figma f `assets/icons/`: `user_round_plus.svg`, `log_out.svg`, `google_logo.svg`, `facebook_logo.svg`.
- `AppShadows.primaryGlow`: l-glow cyan (`0 5 14`) b nfs l-formule dyal 0.11.
- **Tests**: **242** (men 160). `app_button_test.dart` kaydir nfs 8 checks l **7 anwa3** dyal boutons (tap, disabled, loading, spinner, voile, sba3 3la l-bouton, controller, text twil); w l-ma3loumat dyal kol wa7d (7ajm, couleurs, text style, icon, khat, glow).

**Achno tsl7 (mochkil → 7all)**
1. **"pressed" ma kan-ban-ch f `/dev`**: l-bouton "pressed" kan b7al "normal". *Sbab*: l-voile dyal Flutter ("ink") kaytrsm ghir mli kayn **sba3 7a9i9i** 3la l-bouton; ila 3tito l-controller "pressed" bla sba3, ma kay-rsm walou. *7all*: dkhlt l-voile **f couleur dyal l-bouton nafso** (`backgroundColor` kay-t7sab 7sab l-7ala); hakka tkhdem b sba3 7a9i9i **w** f `/dev`. Test jdid: kan-dir `startGesture` (sba3 fictif) w kan-chouf belli l-7ala `pressed` dkhlat w l-couleur tbddlat.
2. **Tests dyal page `/dev` ma b9aw-ch y-sali**: `pumpAndSettle` kay-stenna "ma b9a ta 7aja kat-t7rrk", w **spinner dyal loading kay-dour dima** (`/dev` fiha 5). *7all*: `pumpApp(..., settle: false)` (kay-stenna ghir tanya) w `pump(Duration(seconds: 1))` f tests dyal router. (9a3ida: page fiha spinner = **ma t-st3mlch** `pumpAndSettle`.)
3. **Ghalat f l-test dyali (machi f l-app)**: l-boutons sghar kanu ban 350 px (kbar) f l-test, 7it `SizedBox(width: 350)` kay-3ti l-bouton 3ard **ma7sour**. *7all*: `ConstrainedBox(maxWidth: 350)` (l-bouton kbir kayjm3 l-3ard, sghir kayb9a 3la 9ad l-text).
4. **Chrome ghalat (7it ana)**: jerrebt nkhdem b **window 8200 px**: Chrome kay-s7ab canvas 3la **8192** ma9d, w l-picture tkhrbt chwiya (l-boutons tzahzhto b 3-8 px w ban bli khat l-fo9 dyal "Log out" mqt3). Mor ma 9allt l-window l **6400**, kolchi t-lahm (**shift 0**). *Dars*: ma t-dir-ch window te7t b 8192 px f tests dyal Chrome.
5. **`AppButtonBase`**: Material `FilledButton` kan-3ti 48 px 3la l9al (tap target) w ripple kbir; **7ydt-hom** (`tapTargetSize: shrinkWrap`, `NoSplash`) bach l-7ajm ykoun **b dik Figma** (32 / 52 / 50 / 48).

**Kifach tchecki**
1. `make mobile-test` → **242 tests** w `make mobile-analyze`.
2. `make mobile-run` → Chrome → tab **Home** → "Open the style guide (/dev)" → **ndzl 7ta "Buttons"**: kol bouton f normal / pressed / disabled / loading.
3. Tab **Profile** → **Settings**: l-3 boutons (Test connection, Use default, Save) b nfs dak l-look.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma):
- 9arant kol bouton m3a l-render dyal Figma: **text, icon w khat: farq ≤ 1 pixel** f kol l-boutons; l-glow cyan tahta l-bouton l-kbir: farq **1 niveau** f couleur (mean 1.1, max 3). Tswira: Figma | Flutter | farq (x4).
- Hadchi li bqa b farq 1 px: "Accept" 65 px 3ard w Figma 66 (7it kelma "Accept" f Flutter 1 px a9sar).
- Settings: l-bouton "Test connection" b nfs l-9iyas dyal 0.9 (≤ 1 px m3a Figma).

**Kelmat jdad**
- **`StatelessWidget`**: widget bla 7ala dakhliya (kay-rsm 3la 7ssab dak li 3titih).
- **`enum` b qiyam**: `SocialProvider.google` fih smiya w logo.
- **`WidgetState` / `WidgetStatesController`**: l-7alat dyal bouton (pressed, hovered, focused, disabled); l-controller kay-7fedhom w imkn t-3tih 7ala bla sba3.
- **`FilledButton`**: bouton Material mamlou2 (lawn) li Flutter kay-3tik, w n7na kan-bddlo l-look dyalo.
- **tap target**: l-mantiqa li kay-9dr l-sba3 y-dghat 3liha (Material kay-bghiha 48 px).
- **spinner (`CircularProgressIndicator`)**: dayira kat-dour mli kay-kayn chi 7aja kat-t7ml.
- **`Opacity`**: kat-khlli l-widget kollou chfaf b 7ssab raqm (0.4 = 40%).

---

## Mini phase 1.3: Text field (`AppTextField`)

**Chno bghina**: l-champ fin kayktb l-user (email, password, smiya...). Figma fih component **Text field**: **label** fo9, **box** (48 px) fiha **hint** wla text, **message** te7t (helper wla ghalat), **khat cyan** mli kayn l-focus, **khat l-error**, w f password **l-3in** (eye) bach tban/tkhfi l-kelma. Bghina widget wa7ed, `AppTextField`, w nkhdmoh f page `/dev` w f Settings (blast l-champ l-bsit dyal 0.8).

**Achno tzad**
- `lib/shared/widgets/app_text_field.dart` → **`AppTextField`**:
  - **label** (Body/12/Medium, couleur soft) → 6 px → **box** (48 px, radius 12, couleur `surface/text-field`, l-text 16 px men l-isar w 14 men l-limn) → 6 px → **message**: `errorText` (couleur error) wla `helperText` (couleur soft). L-error kaybddl l-helper.
  - **khat 1.5 px dakhel l-7afa** (b7al Figma): **cyan** mli kayn l-focus, **couleur error** mli kayn `errorText` (l-error kayghleb 3la l-cyan).
  - **hint** b couleur soft; l-text li kaktb l-user b couleur l-asasiya.
  - **Password** (`isPassword: true`): l-text mkhbbi (• • •), w **l-3in** f l-limn: `eye.svg` (maftou7a = "bayyen") w `eye_off.svg` (m3rrda = "khbbi"). Kol l-mintaqa (40×48 px) hiya l-bouton, w l-screen reader kay9ra "Show password" / "Hide password". Password ma 3ndou 7ta spelling help.
  - Options okhra: `controller`, `focusNode`, `keyboardType`, `textInputAction`, `autocorrect`, `onChanged`, `onSubmitted`, `enabled` (false = kollou b 40%).
  - **Tap f ay blasa** dyal l-box (machi ghir 3la l-text) kay-dkhl l-cursor.
- **Settings**: l-champ dyal "Server address" daba `AppTextField` (l-message dyal "Saved." b9a f l-page 7it hiya khbar mzyan, machi ghalat). Tests dyal Settings (l-box 48 px, l-text 16 / 14 / 13, f android w f linux) **nj7o b nfs l-arqam**; bddlt ghir kifach kan-lqa l-box (daba `DecoratedBox` b couleur `surface/text-field`, machi `TextField`).
- **`/dev`**: section **Text fields**: 8 nmadij (hint, text, **focused**, error, password b hint w helper, password b text, password b error, disabled).
- `assets/icons/eye.svg` (men Figma) w `eye_off.svg` (**Figma ma fihch l-3in l-m3rrda**: khditha men nfs l-icon set `lucide` w rsmtha b nfs l-style).
- Tests: **268** (men 242). `app_text_field_test.dart` (**25**): l-look, l-focus, l-messages, l-3in, l-kitaba, l-disabled.

**Achno tsl7 (mochkil → 7all)**
1. **Plan kan 9al "inputGap"** (Flutter kayzid 4 px f kol janib dyal l-text, donc `contentPadding` = Figma − 4). Ana **ma st3mltch hadchi**: dert l-box b nfsi (`DecoratedBox` 48 px) w dkhlt fih `TextField` b `InputDecoration.collapsed` (bla padding w bla khat dyalo). Hakka l-arqam dyal Figma **kayt-st3mlo kif ma homa**, f telefon w f kompyuter.
2. **Mochkil dyal accessibility (7ddedha test dyali)**: l-tap dyal l-box (li kay-dkhl l-cursor) kan **kay-ddmj** m3a l-3in f nfs l-"node" dyal l-screen reader. Ya3ni 7ta l-3in ma kanch bouton mstqill. *7all*: `excludeFromSemantics: true` 3la tap dyal l-box, w l-3in `Semantics(container: true, button: true, label: ..., onTap: ...)`. Test: `find.bySemanticsLabel('Show password')` kay-lqa l-3in nafsha.
3. **`Column` kan kaydkhl kolchi l-3ali**: f test, `AppTextField` ban 600 px 7it `Column` b `mainAxisSize.max`. *7all*: `mainAxisSize: MainAxisSize.min` (kay-akhud ghir li ye7taj: label + box + message = 72 px).
4. **Tap 3la l-3in kan-ghadi y-7yyd l-focus** (f web kay-3tbr "tap kharij l-champ"). *7all*: kol l-box f `TextFieldTapRegion`; test: l-focus kay-b9a mli kndghat 3la l-3in.
5. **"disabled"** ma kaynch f Figma: dert b nfs 9a3ida dyal l-boutons: **40%**.
6. Page `/dev` b9at kat-khdem b spinners (dyal l-boutons) → tests kaynin dkhlt `settle: false`. Hna ma tzadch walou jdid.

**Kifach tchecki**
1. `make mobile-test` (**268 tests**) w `make mobile-analyze`.
2. `make mobile-run` → Chrome → Home → "Open the style guide (/dev)" → ndzl 7ta **Text fields**: 8 nmadij. Dghat f champ → **khat cyan**; kteb; f password dghat 3la **l-3in**.
3. Profile → Settings: l-champ dyal l-adresse: ktb `localhost:8000` w dghat **Save** → l-khat w l-message dyal l-ghalat.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma):
- 6 variantat dyal Figma (label+hint, text, password b hint w helper, password b text, error, password error): **l-box nfs-ha b l-pixel** (0 px farq), l-3in nfs-ha, l-helper nfs-ha, l-label w l-text **≤ 1 pixel**.
- **Khat cyan dyal l-focus**: nfs l-pixels (`95,168,179` w `61,98,105` f tani pixel) b7al Figma.
- Settings: l-label, l-box w l-text **nfs l-9iyasat dyal Figma** (variant "Server address").
- Chrome 7a9i9i: click → l-cursor w l-khat; kteb "Maya" → l-text b couleur l-asasiya; l-3in → l-kelma btan (`secret1234`) w l-icon m3rrda; mra tanya → mkhbbya.

**Kelmat jdad**
- **`TextField`**: l-widget dyal Flutter li kayktb fih l-user.
- **`TextEditingController`**: kay7fed l-text dyal l-champ w kay-khlli l-code y9rah wla ybdlo.
- **`FocusNode`**: kay9ol wach l-champ fih l-cursor (focus).
- **hint / helper / error**: hint = text rmadi f l-champ khawi; helper = text sghir te7t; error = ghalat te7t.
- **`obscureText`**: kay-khbbi l-text b ••••.
- **`InputDecoration.collapsed`**: l-champ b la padding w la khat dyalo (7na kan-rsmo l-box b nfsna).
- **`Semantics`**: ma3lomat l-screen reader (smiya, nw3 "bouton"...).
- **`TextFieldTapRegion`**: kay9ol l-Flutter "had l-mintaqa ma7sba mn l-champ" (tap fiha ma kay-7yydch l-focus).

---

## Mini phase 1.4: Top bar w Banner

**Chno bghina**: l-fo9 dyal kol page (bouton **back**, "MUSIC ROOM" sghira, **smiyt** l-page, w bouton **profile** f l-limn) w l-**bannières** li kay-qolo l-user chi 7aja ("Wrong email or password.", "Reset code was sent"...). Figma fiha component **Top bar** w component **Banner** (4 anwa3). Bghina nkhdmouhom **mra wa7da**, nbyyniwhom f `/dev`, w page Settings t-st3ml l-top bar l-7a9i9i blast dyal l-bsit.

**Achno tzad**
- `lib/shared/widgets/app_top_bar.dart`:
  - **`AppTopBar`** (`title`, `onBack`, `trailing`): 64 px, 20 px mn kol janib. F l-isar bouton **back** (44×44, radius 12, couleur chip, sahm `chevron_left`), f l-wst "**MUSIC ROOM**" fo9 **smiyt l-page** (Plus Jakarta Sans 22, f l-wst), f l-limn blasa 44×44 l `trailing`. L-blasatin l-jouz **dima 44** (7ta ila khawyin) → smiyt l-page **dima f wst l-écran**. **Smiya twila bzaf** → kat-sali b `…` (satr wa7ed, ma kat-t9t3ch b nos 7arf).
  - **`TopBarProfileButton`**: dayira cyan (32 px) fiha bnadem (`user_round.svg`), f mintaqa 44×44 li kat-jawb l-tap.
  - L-bouton jouz mabniyin 3la **`IconButton`** (clavier, souris, smiya l-screen reader: *Back*, *Profile*, tooltip) w kay-st3mlo **nfs l-voile** dyal l-boutons (pressed/hover/focus).
- `lib/shared/widgets/app_banner.dart`:
  - **`AppBanner`** (`kind`, `message`, `linkLabel`, `onLinkPressed`): 12 px dakhel, radius 12, icon 18 px, 10 px, w l-message (Inter 12). Kber 3la 7ssab l-3ard, w 3ali 7ssab l-message (42 px f satr wa7ed, 66 m3a link).
  - 4 **anwa3**: `error` (khdra-zr9a ghamqa), `warning` (m3a triangle), `success` (khdr), `info` (rmadi, icon cyan). Link cyan ikhtiari te7t l-message.
  - L-screen reader **kay-9ra l-message mli kat-ban** l-banner (`liveRegion`).
- 4 icons men Figma: `circle_alert.svg`, `triangle_alert.svg`, `circle_check.svg`, `user_round.svg`.
- **`withStateVeil`** (f `app_button.dart`): fonction wa7da li kat-7seb couleur l-bouton f kol 7ala (pressed/focus 12%, hover 8%); l-boutons w l-top bar kolhom kay-st3mloha.
- **Settings**: kat-st3ml `AppTopBar` (b bouton **profile** f l-limn, kif f Figma); 7ydt `_SettingsTopBar` w `_BackButton` l-privés. L-back w l-profile **kay-mchiw l `/profile`**.
- **`/dev`**: section **Top bar and banners** (3 top bars w 5 banners).
- Tests: **309** (men 268): `app_top_bar_test.dart` (**18**) w `app_banner_test.dart` (**22**) w test jdid l page `/dev`.

**Achno tsl7 (mochkil → 7all)**
1. **`AppBanner` kan tal 600 px** f l-test (machi 42): l-`Column` dakhel `Expanded` kan b `mainAxisSize.max` → kay-akhud kol l-3ali li kayn. *7all*: `mainAxisSize: MainAxisSize.min`. (Nfs mochkil li kan f `AppTextField` f 1.3: **9a3ida**: `Column` f widget kbir dima `min`.)
2. **Test dyal l-voile kan-fshl** f l-top bar: `startGesture` + `pump()` ma kaybddl walou. *Sbab*: l-bouton 3ndo **Tooltip**, w Tooltip **kay-sm3 l-sba3 tani** (long press), donc `onTapDown` kay-jji **mor 100 ms**. *7all*: `pump(Duration(milliseconds: 150))`.
3. **Test dyal "title ma t9t3ch"**: kan-fshl 7it font dyal test (Ahem) 3ard bzaf (kol 7arf = 22 px) → "Create account" kat-sali b `…`. *7all*: `setUpAll(loadAppFonts)` (l-fonts l-7a9i9iya).
4. **Dyal Chrome**: page `/dev` tgellet **kter men 8192 px** (7udud dyal Chrome) → 7ydt t-sawer kolha b window kbira, w **kan-scroll** l l-section b l-wheel dyal l-souris. W l-top bar f `/dev` ban b farq **1 px** (ghalban 7it l-blasa f page twila ma-kaynach 3la pixel kamel; ma t2akkdtch men l-sbab). *Tchekkit f l-blasa l-7a9i9iya* (fo9 page Settings, y=0): **farq 0 px**.
5. Tests dyal `/dev` li kan-9ado "MUSIC ROOM" **mra wa7da** → daba **4** (l-label style + 3 top bars).

**Kifach tchecki**
1. `make mobile-test` (**309 tests**) w `make mobile-analyze`.
2. `make mobile-run` → Chrome → Home → "Open the style guide (/dev)" → ndzl 7ta **Top bar and banners**: 3 top bars (l-tal3a: smiya twila b `…`) w 5 banners.
3. Profile → Settings: l-top bar l-jdida fiha **bouton profile**; dghat 3lih wla 3la **back** → rj3ti l-tab Profile.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma):
- **Top bar** (f blastu l-7a9i9iya, fo9 Settings): back button, "MUSIC ROOM" w dayira profile f nfs l-blasa dyal Figma, **0 px farq**.
- **4 banners**: l-box **b l-pixel** (350×42, w 350×66 m3a link), l-icon w l-text **≤ 1 pixel** (l-text kayban b 1 px azyad f l-3ard f 3 men 4).
- Chrome: **klik 3la profile** → `/profile`; **klik 3la back** → `/profile`.

**Kelmat jdad**
- **`IconButton`**: bouton Flutter sghir li fih icon (w kay-3tik tooltip, clavier, 7alat).
- **`Tooltip`**: kelma sghira kat-ban mli kay-bqa l-sba3/souris 3la l-widget; kat-khdem 7ta ka smiya l-screen reader.
- **`TextOverflow.ellipsis`**: ila l-text twil bzaf kay-sali b `…`.
- **`mainAxisSize.min`**: l-`Column`/`Row` kayakhud ghir l-3ali/l-3ard li y7taj (machi kolchi).
- **`OverflowBox`**: kay-khlli widget y-kber 3la l-blasa li 3titih (hna: top bar 390 px f page 350).
- **`liveRegion`**: l-screen reader kay9ra l-widget mli kayban wla kay-tbddel.
- **`withStateVeil`**: fonction li kat-7seb couleur l-bouton f kol 7ala.

---

## Mini phase 1.5: Register (l-look)

**Chno bghina**: page **Register** (sna3 compte) kif f Figma (frame `17:48555`), mbniya b l-qita3 li drna f 1.2 → 1.4. **Ghir l-look**: l-bouton kbir w Google/Facebook **kaybano khddamin walakin ma kaydirou walou**. L-checks f 1.6 w l-backend f 1.7.

**Achno tzad**
- `lib/features/auth/register_page.dart` → **`RegisterPage`**:
  - **Top bar** (`AppTopBar`, "Create account", b bouton back w **bla bouton profile**: chkhs li ma 3ndouch compte ma 3ndouch profile).
  - **Introduction**: "Join the room" (Title 28; l-kelma **room** b italic w couleur cyan) → 10 px → text sghir soft f 2 stor.
  - **3 champat** (`AppTextField`), 16 px binathom, **b tartib Figma**: Display name ("Your name"), Email ("you@example.com"), Password ("Create a password" + helper "At least 8 characters" + l-3in). Email: keyboard dyal email w bla spelling help. L-lowlin: "next", password: "done".
  - **Bouton kbir** "Create account" (`PrimaryButton`): **kayban nachit** (machi disabled) walakin `onPressed: () {}` (khawi).
  - **"OR CONNECT WITH"** w **Google / Facebook** (`LabeledDivider` + 2 `SocialButton`): 20 px bin l-khat w l-boutons, 12 px binathom. Homa khawyin tani.
  - **"Already have an account? Log in"** (l-kelma "Log in" Medium w cyan) w **"By continuing, you agree to our Terms and Privacy."** ("Terms" w "Privacy." b couleur l-asasiya). Homa **ghir text**: Login mazal ma kayn-ach, w f l-plan ma kayn-ach page Terms.
  - **Scroll**: l-page fiha `SingleChildScrollView`. F 390×844 kolchi kaydkhl w kayb9a **63 px** zayda; f écran sghir wla mli kayban l-keyboard, l-page kat-scrolli.
  - **Bouton back** → Home (7it Welcome mazal ma kayn-ach; f 1.17 ghadi yrj3 l Welcome).
- **Router**: `AppRoutes.register = '/register'` w route f `app_router.dart` (khariq l-tabs, bla bottom bar, b7al Settings).
- **Home** (ghir f debug): link jdid "**Open the Register page (/register)**" fo9 l-link dyal style guide, 7it mazal ma kayn chi tari9 men l-app l Register. F release ma kaybanch.
- Tests: **320** (men 309): `register_page_test.dart` (**9**) w 2 tests f `app_router_test.dart`.
  - Test kay-9is **l-blasa w l-7ajm dyal kol box** (title, text, 3 champat, bouton, l-khat, Google, Facebook, 2 stor) b l-arqam dyal Figma (390×844).
  - Test dyal l-kelmat l-mkhtalfin (`room` italic cyan, `Log in` Medium cyan, `Terms` / `Privacy.` couleur l-asasiya).
  - Test dyal l-keyboards w password mkhbbi; f 390×844 l-page ma kat-scrollich; f 360×640 kat-scrolli w ma kayn overflow; l-boutons ma kaydirou walou; back → Home.

**Achno tsl7 (mochkil → 7all)**
1. **Tartib l-champat**: `plan.md` (6.1) kan 9al "email, display name, password" walakin **f Figma**: display name → email → password. *7all*: tba3t Figma (w ktebt hadchi f `plan.md`).
2. **Test dyal `Text.rich` kan-fshl** ("Expected 'room', Actual null"): `find.text(..., findRichText: true)` kayrj3 l-`RichText` (machi `Text`), w `Text.rich` kayzid **span wa7ed** fo9 dyalna. *7all*: n9ra l-`Text` nafsou b `find.byWidgetPredicate` w nchouf `textSpan.children`.
3. **Chrome (build release)**: l-links dyal dev **ma kaybanouch f release** (b l-qasd). Donc ma jrrebtch link dyal Home f Chrome; **test f `app_router_test.dart`** kaydir nfs l-khatawat (klik → Register → back → Home).
4. **Joj titles b 1 pixel o3la** (mochkil sghir, **ma sle7tuhch**). F Chrome, l-9iyas kay-gol: l-box w l-couleurat **b l-pixel**, w l-texts dyal Inter **≤ 0.2 px**. Walakin "Join the room" w smiyt l-top bar **tal3in b 1 pixel** men Figma, b nfs l-7ajm w nfs l-chakl. *Sbab* (l-ghalib): font Plus Jakarta Sans li f l-app (2.7.1) 3ndou ascent / descent `972 / 228`, w dyal Google Fonts (li Figma kay-akhd menha) `1038 / 222` → l-7orouf f Figma nazlin chwiya f satrhom. Ktebtha f `plan.md` 4.6 w ma bddlt walou (1 pixel ma kayban-ch l-3in). Ila bghiti n-sle7ouha: font dyal Google, wla n-nzzlou l-4 Title styles b 1 pixel.

**Kifach tchecki**
1. `make mobile-test` (**320 tests**) w `make mobile-analyze`.
2. `make mobile-run` → Chrome → Home → "Open the Register page (/register)" (wla ktb `localhost:5000/register` f l-adresse). 9arn m3a Figma `17:48555`.
3. Dghat 3la l-3in dyal Password; kteb f l-champat; dghat 3la "Create account", Google w Facebook (**walou ma kayw9a3**); dghat 3la **back** → Home.
4. Sghr l-window (wla zid zoom) → l-page **kat-scrolli**.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma, 390×844):
- **Kol box f nfs l-blasa dyal Figma**: title (20, 96), text (20, 142), champat f y = 210 / 298 / 386, bouton (20, 506, 350×52), l-khat y = 582, Google w Facebook (169×48) f y = 617, l-stor l-lkhrin f y = 689 w 731.
- **Couleurat nfs-ha b l-pixel** (fond, champat, bouton, Google / Facebook, `room`, `Log in`, `Terms`).
- Farq jami3 3la l-page: **2.35 men 255** (ghir hawafi dyal l-7orouf); l-texts ≤ 2 px.
- Chrome: l-adresse `/register` kat-fta7 l-page; **back** → `/home`.

**Kelmat jdad**
- **`Text.rich` / `TextSpan`**: text fih qita3 b styles mkhtalfin (mataln "room" italic w cyan).
- **`SingleChildScrollView`**: kaykhlli l-page tscrolli ila kanet kbira 3la l-écran.
- **ascent / descent**: l-3ali li kat-akhud l-font fo9 w te7t l-7arf (kayjiw men fichier dyal l-font); homa li kay-7ddo fin kay9of l-7arf f satr.

---

## Mini phase 1.6: Register (l-checks 3la t-telifoun)

**Chno bghina**: page Register daba **kat-checki** l-qiyam 9bel ma tsift chi 7aja l-backend: **smiya khassha tkon**, **email khassu y-chbeh email**, **password 8 7orouf 3la l-a9al**. Ila kant chi 9ima ghalat, kayban **message te7t l-champ**, w l-bouton kbir "Create account" **kayb9a pale (mtfi)** hta tkon l-3 qiyam salhin. (L-backend hwa li 3ndou l-kelma l-lekhra; hadchi ghir bach l-user y-chouf l-ghalat men dghya, bla ma yntndr jawab dyal l-server.)

**Achno tzad**
- `lib/core/validation/field_rules.dart`: 3 fonctions bsita, kol wa7da kat-rje3 **jomla 9sira** wla `null` ila kolchi mzyan:
  - `displayNameError`: l-smiya ma tkounch khawya ("   " b ghir fraghat = khawya, w l-backend kay-rfdha).
  - `emailError`: khawi → "Write your email address."; ma-chbehch email → "This is not a valid email address." (chi 7aja, `@`, chi 7aja, nqta, w **7arfin 3la l-a9al** f lekher; bla faragha f l-wst. L-fraghat f l-bidaya w nihaya ma kay-t7sbouch).
  - `passwordError`: **8 7orouf 3la l-a9al** ("Use at least 8 characters."). **L-fraghat f l-bidaya w nihaya ma kay-t7sbouch** (l-backend kay-7aydhom 9bel ma y-7seb), walakin l-fraghat f l-wst kay-t7sbo. Emoji = 7arf wa7ed.
- `register_page.dart`: kant `StatelessWidget`, daba **`StatefulWidget`** (khassha t-7fed l-text dyal l-3 champat):
  - **`_FormInput`** (class sghira privée): l-controller + l-focusNode + l-9a3ida + `left` (wach l-user khrj men l-champ).
  - **Imta kayban l-message**: **mor ma l-user ykhrj men l-champ** (touche *next*, wla tap 3la champ akhor). 9bel hadchi walou: ma n-sr5ouch 3la chkhs mazal kaykteb awel 7arf. Mor hadchi, l-message **kay-tab3 l-kitaba**: kay-mchi mli l-9ima tswa, w kayrj3 ila tghlatat mra okhra.
  - Champ ma dkhlnach lih ma kayban fih walou.
  - Message dyal password **kay-7ell blast** "At least 8 characters" → l-page ma kat-t7rrekch. Message te7t smiya wla email **kay-nzzel** l-ba9i b **24 px**.
  - **L-bouton kbir pale (40%) hta tkon l-3 qiyam salhin**: `onPressed: null`. **Figma kat-rsem ghir l-bouton nachit**, donc f l-lowl l-page **mkhtalfa chwiya 3la Figma f had blasa wa7da**; mli l-qiyam salhin, nfs Figma.
- Tests: **353** (men 320): `field_rules_test.dart` (**15**: l-9awa3id) w `register_checks_test.dart` (**18**: imta kayban l-message, l-blasa, l-bouton), w test wa7ed tbddel f `register_page_test.dart` (l-bouton kbir ma b9ach nachit f l-lowl).

**Achno tsl7 (mochkil → 7all)**
1. **Jrrebt l-9awa3id 3la l-backend l-7a9i9i** (b requests li ma yjibouch user: kol request fiha chi 7aja ghalat 3la qasd). Natija:
   - **Smiya**: "   ", "" w tab → 400 "This field may not be blank." (kif ktebt). L-backend kay-rfd 7ta smiya **> 150 7arf**: ana ma chekkitch hadchi f telifoun, w l-message dyal l-backend ghadi yban te7t l-champ f 1.7.
   - **Password**: 7 7orouf ✗, 8 ✓, 7 emojis ✗ (14 f UTF-16 walakin 7 7orouf), 8 emojis ✓. **Walakin** `1234567 ` (7 + faragha) ✗ w 8 fraghat = "blank": **l-backend kay-7ayd l-fraghat f l-bidaya w nihaya**. 9bel hadchi 9a3idtna kant t-7sb l-fraghat (**ghalat**): **sle7tha** w zdt tests.
   - **Email**: l-9a3ida dyalna w dyal l-backend **mwafqin** ila f 2 7alat nadra: `maya@localhost` (l-backend ka-y9blha, ana la: user 7a9i9i 3ndou nqta, w nsyan `.com` howa l-ghalat l-mchhour) w `maya@studio..cc` (l-backend kay-rfdha, ana kan-9blha: l-backend ghadi y9ol f 1.7). Zdt test li kay-wtta9 had joj 7alat.
2. **Ghalta dyali**: f t-jriba l-lawla dert request m3a smiya "Maya" w email jdid **bach n-chouf wach kaykhdem**. L-backend **sna3 user** f DB dyal dev (`never-created-1@example.com`), w mor-ha tfshl b3t l-email (Mailhog mtfi) → 500. **7aydt dak user b l-email dyalo (ghir wa7ed; l-DB rj3at 3 users: alice, bob, admin)**. L-ba9i dertou b requests li ma yjibouch user.
3. **L-backend kayb9a ykhli user mor ma yfshl l-email** (hadchi li lqit b had t-jriba): `RegisterView` kay-sna3 l-user **9bel** ma y-sift l-email, bla transaction. Ila Mailhog mtfi → **500**, w l-compte **deja kayn** (mor-ha "already exists"). Ktebtha f `plan.md` **G17** (7all: n-qbdo ghalat l-mail w n-rj3o 201, wla `transaction.atomic()`), w zdt f row dyal 1.7 bli khassna Mailhog khddam.
4. **Tests**: tjrrbt **n-kssr l-code 3la qasd** 3 mrat (message kayban f nafs l-wa9t, l-bouton dayman nachit, l-page ma kat-sm3ch bli l-champ khrj) → **kol mra tests tfshlo** (6 w 3 w 8). Ya3ni ma-houmch khawyin. Rj3t l-fichier kif kan.

**Kifach tchecki**
1. `make mobile-test` (**353 tests**) w `make mobile-analyze`.
2. `make mobile-run` (ila kan **khddam**, dghat **`R`** machi `r`: l-page tbddlat men `StatelessWidget` l `StatefulWidget`) → Home → "Open the Register page (/register)".
3. Ktb "abc" f **Email** w dghat 3la Password → "This is not a valid email address."; ktb "1234567" f Password w dghat **Enter** → "Use at least 8 characters."; khlli Display name khawi w dghat 3la champ akhor → "Write your name."
4. Sle7 l-qiyam ("Maya", "maya@studio.cc", "secret1234") → l-messages kaytmsho w l-bouton **kayb9a nachit**. Dghat 3lih: walou ma kayw9a3 (l-backend f 1.7).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma):
- **Fl-lowl**: walou message, "At least 8 characters" kayn, w l-bouton `aria-disabled=true`.
- Smiya khawya w khrjt → message. Email "abc": **9bel ma nkhrj ma kayn message**; mor `Tab` kayban. Password "1234567" + `Enter` → message, w "At least 8 characters" ghab.
- L-messages f blastom: y = 288 (te7t smiya), 400 (te7t email), 512 (te7t password); l-bouton nzel men 506 l 554 (+48). Message dyal password ma 7rrek walou.
- Mli sle7t kol qima, l-messages tmsho wa7d b wa7d, w "At least 8 characters" rja3. L-bouton rj3 nachit; dghat 3lih → l-page **b9at** f `/register`. Qssart password l 7 7orouf → l-message w l-bouton pale rj3o.
- **Khat l-error** (l-box f 7alat error): **pixels nfs-ha b l-pixel** m3a variant "error" dyal Figma (`169,220,229` f l-satr lowl w `98,124,130` f tani); l-ziyawat 0.84/255 (anti-aliasing).
- L-bouton mli l-3 qiyam salhin: farq m3a Figma **1.18/255**, b7al f 1.5.

**Kelmat jdad**
- **validation / rule**: 9a3ida kat-chof l-text w kat-qoul "mzyan" (`null`) wla "ghalat" (jomla).
- **`StatefulWidget` / `State`**: widget kay7fed 7ala (data) li kat-tbddel (hna: l-text dyal l-champat w "khrj men l-champ").
- **`FocusNode` listener**: kay-n9ol l-code mli l-cursor kaydkhl wla kaykhrj men champ.
- **`onPressed: null`**: l-bouton **mtfi** (b l-look dyalna: 40%).
- **transaction**: groupe dyal 3amaliyat f DB li kay-nj7o kollhom wla kay-rj3o kollhom.

---

## Mini phase 1.7: Register (live, kat-kellem l-backend)

**Chno bghina**: l-bouton kbir "Create account" **kay-sift l-formulaire l-backend** (`POST auth/register/`). Mli kaykhdem: l-compte kayt-sna3, l-backend kay-sift l-email, w l-app kat-fta7 page **Verify** (placeholder daba) m3a l-email. Mli kayfshl: l-ghalat kayban **te7t l-champ li 9alha l-backend**, wla f **banner** ila ma-smmach champ (ma kayn chbaka, l-server t7arrak...).

**Achno tzad**
- `lib/data/auth_repository.dart` → **`AuthRepository`** (`register(...)`): l-page ma kat-kellemch Dio mn 3andha, kat-ssal had l-class. Kol fchal kay-tbddel l `ApiException` (b7al 1.1), donc l-page kat-qbd ghir hadi. L-password kayt-sift kif ktbo l-user. L-jawab dyal l-backend (`user.email`) = l-email li tkhzn, w hwa li kaymchi l Verify.
- **`cleanEmail`**: l-email dima kayt-sift **bla faraghat w b l-7orouf s-sghar** (chof G18 te7t).
- `register_page.dart`: daba **`ConsumerStatefulWidget`** (Riverpod: `ref.read(authRepositoryProvider)`):
  - **Loading**: l-bouton kaybyyn **spinner**, l-3 champat **pale w ma-kaytbddlouch** (`enabled: false`), w ila dghti mra tanya ma kayt-siftch tani (`_isLoading`).
  - **Touche *done*** f password kat-sift l-formulaire (ila l-qiyam salhin).
  - **201** → `context.go('/verify-email?email=...')`. `go` kay-bddel l-page, donc **back** ma kayrj3ch l formulaire mlian.
  - **400** → l-message dyal l-backend te7t l-champ (`email` / `password` / `display_name`), b **7arf kbir f l-lowl** ("User with this email already exists.").
  - **Mochkil bla champ** (`non_field_errors`, ma kayn chbaka, server crash, too slow) → **banner** te7t smiyt l-page (b7al Figma Log in: 24 px men l-smiya w men l-champat), w l-page **kat-rj3 l fo9** bach l-user ychouf l-banner (7ta f telifoun sghir).
  - L-7awla l-jdida **kat-nsa l-mochkil l-9dim** (l-banner w l-messages dyal l-backend), w ila bddlti l-text dyal champ, **kaytmsa l-message dyalo**.
  - `_FormInput` zdna lih `serverError` (l-message dyal l-backend kayghleb 3la 9a3idtna).
- `features/auth/verify_email_page.dart` → **`VerifyEmailPage`** (placeholder, 1.8 ghadi ybniha s7i7): "Check your email … This page is built in mini phase 1.8." w bouton "Back to Home".
- Route jdida: `/verify-email?email=...` (`AppRoutes.verifyEmailFor(email)`). L-email f **l-adresse** (machi `extra`), bach ila 3awdti charja l-page f Chrome ma ydi3ch.
- Tests: **381** (men 353): `auth_repository_test.dart` (**8**), `register_live_test.dart` (**18**), 3 tests dyal router, w 7ydt test wa7ed men 1.6 ("does nothing yet": daba l-bouton kay-dir chi 7aja).

**Achno tsl7 (mochkil → 7all)**
1. **Test dyal 500 kan-fshl**: `FakeHttpAdapter.answers(500, '<html>...')` kan-sift `Content-Type: json` m3a body HTML → Dio ma-ywsl-ch y9rah. *7all*: zdt parametre `contentType` (`'text/html'`, b7al Django l-7a9i9i).
2. **Tests li kanu kaykhdmo w ma-kan-ou-ch kay-tchekkou** (b nfs t-tari9a dyal 1.6: **n-kssr l-code 3la qasd**): men 7 kssrat, **2 ma-tfshlch**. (a) "nsyan n-msah l-mochkil l-9dim": l-test kan kay-sali f page Verify (Register kat-tmsh), donc ma kan-chouf-ch l-banner. *7all*: l-try tani **kay-st-nna** (`Completer`) w nchouf **w hwa kayst-nna** bli l-banner tmsa7. (b) "garde dyal tap tani": l-bouton w l-champat kay-7mio men tap tani, donc l-garde (`_isLoading`) ma kan-ch kayt-tjrreb. *7all*: **joj taps bla frame binathom** (l-bouton mazal ma b9ach "loading"). Daba kol kssra kaytfshl test.
3. **T-jriba 3la l-backend l-7a9i9i** (b requests li ma yjibouch user; l-wa7da li tsna3at msahtha mor-ha) lqat **G18** (mochkil f l-backend): l-email **ma-kaytqarnch b l-7orouf l-kbar/s-sghar**:
   - `ALICE@42.fr` **tsna3at ka compte jdid** jnb `alice@42.fr` (jrrebt w msaht-ha).
   - `alice@42.FR` (l-domain b l-7orouf l-kbar) kay-dir **500** (`IntegrityError`): l-backend kay-kteb l-domain sghir w kay-lqa `alice@42.fr` deja kayn.
   - L-login tani **7arf b 7arf**: ghir `alice@42.fr` kay-khdem, `ALICE@42.fr` wla `Alice@42.fr` → 401.
   *7all f l-app*: **`cleanEmail`** f kol call li kay-sift email (rule 14 f `plan.md` 4.4). *7all f l-backend* (mazal): ktebto f `plan.md` **G18**.
4. **Mochkil l-9dim (G17) tchaf f l-app**: Mailhog mtfi + backend khddam → l-backend kay-sna3 l-compte w kay-dir **500**. L-app kat-bayyen banner "The server has a problem. Try again in a moment." w l-compte **kayn**.
5. **Chrome (build release)**: l-link dyal Home ma kaybanch f release, donc fta7t `/register` mn l-adresse.

**Kifach tchecki**
1. `make mobile-test` (**381 tests**) w `make mobile-analyze`.
2. **Chghl l-backend w Mailhog**: `make backend-up` (khassek Docker). Mailhog: `http://localhost:8025`.
3. `make mobile-run` (dir **`R`**: zdna route jdida w l-page tbddlat) → Home → "Open the Register page (/register)".
4. Kteb smiya, email **jdid** (mataln `maya1@example.com`), password 8+ → dghat **Create account** (wla Enter f password): **spinner** → page "Check your email". F Mailhog: message "Verify your Music Room Account".
5. Raje3 l Register w 3awd **nfs l-email**: te7t l-champ "User with this email already exists."
6. Tfi l-backend (`docker stop musicroom_backend`) w jrreb: banner "Can't reach the server…". (Mailhog mtfi + backend khddam: banner "The server has a problem…" **walakin l-compte tsna3**: G17.)
7. Bach tmse7 l-users dyal t-jarib: `docker exec musicroom_backend python manage.py shell` w `User.objects.filter(email__startswith='maya1').delete()`.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Mailhog):
- Ktebt l-email `Maya.T17.…@Example.COM` (b 7orouf kbar): l-app **sifto b 7orouf sghar**, w l-adresse kanet `/verify-email?email=maya.t17.…@example.com`.
- **Spinner**: 3la network bti2a (1.5 s) l-bouton kayban fih spinner w l-3 champat pale.
- Mailhog: **1 message** "Verify your Music Room Account" fih `Token:`.
- Nfs l-email tani mra: "User with this email already exists." te7t l-champ (y = 376: l-box men 322 l 370, w 6 px).
- Backend mtfi: banner "Can't reach the server. Check your connection and the server address." (y = 210, 350 × 60, 24 px men l-smiya). Mailhog mtfi: "The server has a problem. Try again in a moment." (350 × 42), w l-compte **kayn** f DB (**G17**).
- **7aydt l-users dyal t-jriba** (`maya.t17.…` joj, w `ALICE@42.fr`): l-DB rj3at **3 users** (alice, bob, admin).

**Kelmat jdad**
- **repository (`AuthRepository`)**: class fiha l-calls l-backend dyal chi mawdou3, bach l-pages ma ykellmouch Dio.
- **`Completer`**: "3ahd" f test: l-fake backend kay-stenna hta n9ol lih "jawb daba".
- **query parameter (`?email=...`)**: l-9ima f l-adresse, mor `?`.
- **`go` vs `push`**: `go` kay-bddel l-page; `push` kayzid page foq l-9dima.
- **`ConsumerStatefulWidget`**: `StatefulWidget` li y9der y9ra providers b `ref`.
- **normalisation (`cleanEmail`)**: n-rddo l-email l chakl wa7ed (bla faraghat, 7orouf sghar).
- **IntegrityError**: l-DB kat-9ol "had l-9ima deja kayna" (unique).
- **kssr 3la qasd (mutation)**: nbddlo l-code b ghalat 3la qasd w nchoufo wach l-tests kaytfshlo.

---

## Mini phase 1.8: Verify email (l-look)

**Chno bghina**: page **Verify email** kif f Figma (`17:48746`): dayira m3a icon l-mail, l-3onwan "Check your inbox.", jomla fiha l-email, champ dyal l-code m3a **Paste**, l-bouton kbir, w "Resend email" m3a l-wa9t. **Ghir l-look**: l-bouton kbir w "Resend email" ma kaydirou walou (1.10).

**Achno tzad**
- `features/auth/verify_email_page.dart` → **`VerifyEmailPage`** (7ellat blast l-placeholder dyal 1.7):
  - top bar "Verify email" (back → Register, bla bouton profile).
  - **badge**: dayira 96 px (couleur chip) fiha **mail** 40 px b cyan (`assets/icons/mail.svg`, men Figma).
  - **"Check your inbox."** ("inbox." italic w cyan), w jomla: "We sent a verification code to **maya@studio.cc**. Copy the code ..." (l-email b Medium). L-email kayji men **l-adresse** (`?email=`); ila ma kaynch kayktb "your email".
  - **champ l-code**: `AppTextField` m3a **Paste** w `autofocus` (l-cursor f l-champ men l-lowl, donc l-khat cyan b7al Figma).
  - bouton kbir "Verify email"; "Resend email" + "You can resend in 0:30." (ma-kaytnqsch mazal); "Use a different email" → Register.
  - `formatCountdown(75)` kay-3ti `1:15`, w `resendWaitSeconds = 30` (jahzin l 1.10).
- `AppTextField` zdna lih: **`actionLabel` + `onActionPressed`** (action sghira cyan f l-limn: **8 px** men l-text, **14 px** men l-7afa, bouton b 3ali 48 px, w screen reader kay-9rah "Paste, button") w **`autofocus`**. L-3in dyal password kayghleb 3la l-action. Zdt `assert`: l-action khassha `onActionPressed`.
- **Paste**: kay9ra l-clipboard (`Clipboard.getData`), kay-7ayd l-fraghat, w kay-hot l-text f l-champ (l-cursor f l-lkhr). Ila l-browser rfd l-clipboard, walou ma kayw9a3.
- `/dev`: sample jdid "a small action (Paste)".
- Tests: **404** (men 381): `verify_email_page_test.dart` (**12**), 11 jdad f `app_text_field_test.dart` (l-action w l-autofocus), w 3 tests dyal router tbddlo (l-page ma b9atch placeholder).

**Achno tsl7 (mochkil → 7all)**
1. **Test dyal `/dev` kan-fshl**: label dyal sample jdid "Verification code" kan nfs mital dyal text style (`body12Medium`), donc `findsOneWidget` lqa jouj. *7all*: label jdid "Code from the email".
2. **Test dyal l-action**: `find.ancestor(... GestureDetector)` lqa **jouj** (l-box w l-action). *7all*: `.first` (l-a9rab).
3. **Test dyal router**: l-window dyal test (800×600) kat-khbbi "Use a different email" (y = 715) → tap ma kay-wsslch. *7all*: window 390×844.
4. **Clipboard f Chrome headless**: "Document is not focused". *7all*: f t-jriba dyali `Emulation.setFocusEmulationEnabled` w `Browser.grantPermissions` (clipboard).
5. **Titles b 1 pixel o3la** (nfs mochkil dyal 1.5: -0.98 px l smiyt top bar w -1.41 px l "Check your inbox."): ma bddelthch (chof `plan.md` 4.6).

**Kifach tchecki**
1. `make mobile-test` (**404 tests**) w `make mobile-analyze`.
2. `make mobile-run` (dir **`R`**), w f Chrome ktb f l-adresse `localhost:5000/verify-email?email=maya@studio.cc`. 9arn m3a Figma `17:48746`.
3. Copier chi text, dghat **Paste**: kayban f l-champ. Dghat "Use a different email" wla **back** → page Register.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma, 390×844):
- **Kol box f nfs l-blasa dyal Figma**: badge (147, 124, 96×96), "Check your inbox." y = 244, jomla y = 304 (44 px), champ y = 376 (72 px), bouton (20, 476, 350×52), "Resend email" y = 556, "You can resend..." y = 580, "Use a different email" y = 626.
- Farq jami3 3la l-page: **1.68 men 255** (ghir hawafi dyal l-7orouf); l-texts ≤ 2 px. **Couleurat nfs-ha b l-pixel** (champ, khat cyan dyal l-focus, bouton).
- **Paste** f Chrome: l-clipboard kan fiha `  Xk3-9fT_abc-demo-code  ` → l-champ fiha `Xk3-9fT_abc-demo-code`. "Use a different email" w **back** → `/register`.

**Kelmat jdad**
- **`autofocus`**: l-cursor f l-champ mli kat-fta7 l-page.
- **clipboard**: l-blasa dyal l-systeme fin kayt-7fed l-text li copiti (copier/coller).
- **`assert`**: chart f code li kat-fshl l-app (f debug) ila ma t-7a99a9ch.

---

## Mini phase 1.9: Saved login (bla screen)

**Chno bghina**: l-app tfkr **l-login** (l-joj tokens: access w refresh) mli tsedd w t7ell men jdid, bla ma t3awd tdkhel l-email w l-password. L-tokens asrar, donc ma-kan-7ottohomch f `shared_preferences` (text 3adi): kan-st3mlo **secure storage** (Keystore dyal Android, Keychain dyal iOS). W bghina objet wa7ed y9ol "wach l-user dakhel": **`AuthController`**. **Bla screen** f had l-phase.

**Achno tzad**
- Package jdid: **`flutter_secure_storage`** (**plugin**!) f `pubspec.yaml`.
- `lib/data/auth_session.dart` → **`AuthSession`** (accessToken + refreshToken). `toString()` **ma-kay-kteb-ch l-tokens** (ila t7at session f log wla f message dyal ghalat).
- `lib/data/token_store.dart`:
  - **`TokenStore`** (chkl: `read`, `write`, `clear`) w **`SecureTokenStore`** (l-7a9i9i, f secure storage).
  - Ila l-storage ma-t9drch t-t9ra (mataln telifoun trja3 men backup): l-login = **ma-kaynch**, kan-7aydo l-data l-mkesra, w kan-ktbo satr f l-log (bla tokens).
  - Token wa7ed bo7do **machi login**.
  - `tokenStoreProvider`: l-app kat-st3mel `SecureTokenStore`; l-tests kay-7ettou store f l-memoire.
- `lib/data/auth_controller.dart` → **`AuthController`** (`AsyncNotifier`):
  - **Notifier** = objet kay7fed 9ima w 3ndou methodes li kat-bddlha. **Async** = l-9ima ma-jahzach f tawa (kat-t9ra men telifoun), donc l-7ala: `AsyncLoading` → `AsyncData(session)` (dakhel) wla `AsyncData(null)` (khrij).
  - `build()`: kat-9ra l-login l-m7foud (b **wa9t a9sa 5 tawani**).
  - `signIn(session)`: kat-7fed w kat-9ol "dakhel". `signOut()`: kat-mse7 w kat-9ol "khrij".
  - Ila l-storage fshlat, l-app **ma-kat-wqafch**: `signIn` kayb9a dakhel hta tsedd l-app; `signOut` kaykhrj.
- `main.dart`: `ProviderContainer` w **`await container.read(authControllerProvider.future)`** 9bel `runApp` (l-lowla page kat3ref wach l-user dakhel) → `UncontrolledProviderScope`.
- `AndroidManifest.xml`: **`android:allowBackup="false"`**. Android kay-n9el data l Google Drive; l-login mqefel b clé li kat-b9a f telifoun l-9dim, donc f telifoun jdid ma-ytfta7ch w l-storage kat-fshl ("Failed to unwrap key"). Zdt test li kay-tchecki.
- Tests: **430** (men 404): `auth_session_test.dart` (**3**), `token_store_test.dart` (**9**), `auth_controller_test.dart` (**13**), test wa7ed f `manifest_test.dart`; w `MemoryTokenStore` f `test/helpers` (`pumpApp` kay-3tih b default, donc ma-kayn test li kay-lmes storage 7a9i9i).

**Achno tsl7 (mochkil → 7all)**
1. **Rule 13 (plugin → t-checki l-app release)**: zdt plugin, donc t-checkit l-app **release** f emulator. Mochkil: f release **ma kayn-ch tari9 l UI** li kay-st3mel l-storage (Register mazal ma-kaybanch f release). *7all*: **kod mo2a99at** f `main.dart` (**ma-tcommitach**, rjjt l-fichier mor ma sala): kay-ktb w kay-9ra w kay-msah 9ima f l-storage w kay-tba3 natija f `logcat`. Natija f emulator: `SECURE_STORAGE_PROBE write+read ok=true` w `after clear: null`. Mor hadchi: Home, Profile, Settings, **Test connection → Connected**.
2. **L-`try/catch` f l-9raya dyal l-start kay-khbbi ghalat dyal plugin**: ila plugin ma-khdamch, l-app kat-bda b "khrij" w ma-ybanch walou. Donc "l-app bdat" **ma-kafich**: khass n-chouf **l-kitaba w l-9raya l-7a9i9iya**. Hadchi 3lach dert l-probe l-mo2a99at.
3. Zdt `debugPrint` f l-`catch` (**ghir l-ghalat, ma-kayn-ch token**) bach ila w9a3 mochkil f telifoun 7a9i9i n9dro nchoufouh f `logcat`.
4. **Web**: l-secure storage f l-browser kat-khdem ghir f `https` wla `localhost` (kat-st3mel WebCrypto). Ghadi n-checkiw l-browser f 1.10 (awel khtwa kat-ktb l-login).
5. L-machine tt3awdat (uptime 8 min) w `/tmp` tmsa7: 3awdt l-outils dyal Chrome (ma-3ndhom 3laqa b l-repo).

**Kifach tchecki**
1. **Dir `q` w 3awd `make mobile-run`** (l-package fih plugin: `r` w `R` ma-kay-kfiw-ch).
2. `make mobile-test` (**430 tests**) w `make mobile-analyze`.
3. L-app kat-bda kif l-3ada (7it ma-kayn-ch login m7foud). L-login l-7a9i9i ghadi n-chofouh f 1.10.
4. (Ikhtiari) release f emulator: `cd mobile && flutter build apk --release --target-platform android-x64`, `make mobile-emulator`, `adb install -r build/app/outputs/flutter-apk/app-release.apk`, w fta7 l-app → Profile → Settings → Test connection.

**Natija dyal t-jriba dyali** (emulator Android, build release):
- Probe l-mo2a99at: `write+read ok=true`, mor `clear`: `null`.
- L-app tft7at 3la Home (ma-b9atch f splash); **Test connection → "Connected"** (backend 7a9i9i).
- **430 tests**, w `flutter analyze` nqi.

**Kelmat jdad**
- **secure storage**: blasa f telifoun fin kayt-7fdo l-asrar mchffra (Keystore / Keychain).
- **token**: 9ima sirriya li kat-3ti l-7a9 (access: kol call, 60 min; refresh: 7 iyam).
- **notifier / `AsyncNotifier`**: objet kay7fed 9ima w kay-bddelha; async = ma-jahzach f tawa.
- **`AsyncLoading` / `AsyncData`**: l-7alat dyal 9ima async (kat-t7ml / jahza).
- **`ProviderContainer`**: s-sandouq li fih l-providers (Riverpod); `UncontrolledProviderScope` kay-3tih l l-app.
- **timeout**: l-wa9t l-a9sa li kan-stennaw.
- **plugin**: package fih code dyal Android/iOS (khass `q` w `make mobile-run` mor ma tzad).
- **logcat**: l-log dyal Android (`adb logcat`).

---

## Mini phase 1.10: Verify email (live)

**Chno bghina**: l-bouton "Verify email" **kay-sift l-code l-backend** (`POST auth/verify-email/`). Ila l-code s7i7: l-email kayt-verifa **w l-user kaydkhl** (l-backend kay3ti l-tokens), `AuthController.signIn` kay-7fed l-login, w l-app kat-fta7 **Home**. Ila l-code ghalat wla 9dim: l-message dyal l-backend kayban te7t l-champ. W "Resend email" kat-tlb email jdid, b **tsnna dyal 30 tanya** w 3dad kay-nqs.

**Achno tzad**
- `AuthRepository`: **`verifyEmail(code)`** (kay-sift `{token}` bla fraghat; kay-9ra `{tokens: {access, refresh}}` b `AuthSession.fromAnswer`; ila l-jawab bla tokens → `ApiException`) w **`resendVerification(email)`** (m3a `cleanEmail`). L-`_post` mchtarak bin l-calls.
- `AuthSession.fromAnswer(body)`: kat-9ra l-tokens men jawab dyal l-backend (kat-3ti `null` ila ma-chbehch).
- `VerifyEmailPage` daba `ConsumerStatefulWidget`:
  - **L-bouton kbir pale** hta ykon fih code (l-fraghat ma-kay-t7sbouch); touche *done* = l-bouton. **Spinner** w l-champ pale mli kayt-sna l-backend; tap tani ma-kayt-siftch.
  - **Code s7i7**: `signIn(session)` (kat-7fed tokens) → `context.go('/home')`.
  - **400** ("Invalid verification token." / "Verification token has expired.") → te7t l-champ. **Mochkil okhra** (ma kayn chbaka, crash) → **banner** te7t l-introduction. L-banner kaytmsa mli l-user kayktb, w l-try jdid kay-nsa l-messages l-9dam.
  - **Resend email**: pale 30 tanya (men mli kat-fta7 l-page, 7it Register tawa sift l-email); "You can resend in 0:30." **kay-nqs kol tanya**; mor 30 s l-link kay-khdem w l-text kaytmsa (l-blasa tb9a, donc l-page ma-kat-t7rrekch). Tap → request + **banner khdr** "A new email is on its way." + 30 tanya mn jdid. Ila fshl → banner dyal ghalat w y9der y3awd f tawa. Bla `?email=` f l-adresse → l-link pale dima.
  - Ila l-user khrj men l-page 9bel ma ywsl l-jawab: l-page **kat-ignori** l-jawab (l-email t-verifa; ymchi login 3adi).
- Tests: **463** (men 430): `verify_email_live_test.dart` (**24**), repository (**6**), session (**2**), controller (**1**). `pumpApp` zdna lih `settleTime`: page fiha countdown ma-kat-sta7el-ch `pumpAndSettle` (kay-stenna 30 tanya).

**Achno tsl7 (mochkil → 7all)**
1. **Bug 7a9i9i lqah test**: ila l-user khrj men l-page w jawab l-backend ja mor-ha → `StateError: Using "ref" when a widget is about to or has been unmounted is unsafe`. *7all*: `if (!mounted) return;` 9bel ma nst3mlo `ref` mor `await`.
2. **Kssr 3la qasd (mutation)**: 9 kssrat, **8 tfshlo test**; wa7da (`verifyEmail(_code.text + " ")`) **ma-tfshlch** 7it l-repository kay-9te3 l-fraghat (w 3ndo test dyalo), donc ma-bddlat walou.
3. **`pumpAndSettle` m3a countdown**: kay-stenna 30 tanya kamlin w l-text "0:30" kaytmsa. *7all*: `settle: false` + `settleTime: Duration.zero` (tests dyal l-look dyal 1.8 tbddlo).
4. **L-email twil** f l-jomla (`maya.t110.…@example.com`): l-jomla kat-dkhl 3la 3 stor (66 px) w kolchi kayhbet b 22 px. Machi bug (kif Figma ila l-email twil).
5. **Check dyal l-clipboard f Chrome**: l-`input.value` (DOM) ma-kan-ch m-synchronisé f dak l-wa9t, donc test dyali kayn "False". L-picture w nj7 l-verify (b nafs l-code) bayynou bli **Paste khddam**. (L-code f Mailhog bda b `0x0x…` 3la 7ssab sodfa.)
6. Probe l-mo2a99at f `main.dart` (print dyal "SAVED_LOGIN present=…"): **ma-tcommitach**, rjjt l-fichier mor l-build.

**Kifach tchecki**
1. `make mobile-test` (**463 tests**) w `make mobile-analyze`.
2. `make backend-up` (backend + Mailhog) w `make mobile-run`: Home → Register → email jdid → **Verify**: l-bouton pale w "You can resend in 0:30.". Ktb code ghalat → "Invalid verification token." te7t l-champ.
3. Fta7 Mailhog (`http://localhost:8025`), copier l-code men "Token: …", dghat **Paste** w **Verify email** → **Home**.
4. Nsa 30 tanya → dghat **Resend email** → banner khdr + email tani f Mailhog.
5. Mse7 l-users dyal t-jarib men DB (b l-email dyalhom).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Mailhog):
- Register → Verify: l-bouton w Resend `aria-disabled`; "0:29" mor tanya.
- Code ghalat → "Invalid verification token." te7t l-champ. Code s7i7 (43 7arf men Mailhog) b **Paste** → **Home** (`/home`).
- **Storage dyal l-browser**: `FlutterSecureStorage.access_token` (409 7arf), `.refresh_token` (413) w `FlutterSecureStorage` (l-clé, 44): **mchffrin**, ma-kayn ta token mqrou2 (`eyJ`).
- **Reload**: l-console kat-9ol `SAVED_LOGIN present=true` → l-app **9rat l-login men jdid**; f awel start kant `false`.
- Resend: pale w kay-nqs (0:29 → 0:24 mor 5 s), mor 28 s kay-khdem; mor tap: banner khdr, "0:30" mn jdid, w **joj emails** f Mailhog.
- **7aydt l-2 users dyal t-jriba**: l-DB rj3at **3 users**.

**Kelmat jdad**
- **`Timer.periodic`**: timer li kay-khdem kol mouda (hna kol tanya) w kay-nqs l-3dad.
- **`mounted`**: wach l-page mazal 7aya (9bel ma nst3mlo `ref`/`context` mor `await`).
- **`localStorage`**: blasa f l-browser li kay7fed data sghira dyal l-site.
- **`aria-disabled`**: 3alama f l-accessibility tree: l-bouton mtfi.

---

## Mini phase 1.11: Log in (l-look)

**Chno bghina**: page **Log in** kif f 3 frames dyal Figma: l-3adiya (`17:48605`), **wrong password** (`17:48649`) w **email not verified** (`17:48697`). **Ghir l-look**: l-bouton kbir w l-links ma-kaydirou walou (1.12). Zdna chi 7aja: l-kelma "Log in" f lekher dyal Register **walat link**.

**Achno tzad**
- `features/auth/login_page.dart` → **`LoginPage(problem)`**:
  - top bar "Log in" (back → Home daba; f 1.17 ghadi ykon Welcome).
  - **"Welcome back"** ("back" italic w cyan); champat **Email** w **Password** (l-hints dyalna: `you@example.com` / `Enter your password`, 7it Figma kat-rsem 9iyam mektouba); link **"Forgot password?"** f l-isar; bouton **Log in**; `SocialSignIn`; **"New here? Create account"** (link l Register).
  - **`LoginProblem`** (`wrongPassword`, `notVerified`): kat-ban **banner te7t l-3onwan**. *Wrong password*: banner **error** "Wrong email or password." w **l-joj champat 3ndhom khat l-error bla message** (`hasError`). *Not verified*: banner **warning** "Your email is not verified yet. Check your inbox." m3a link "Verify now".
  - Bach nchoufo l-banners bla backend: f debug wla profile l-adresse `/login?problem=wrong-password` wla `/login?problem=not-verified`; f release ma-kayt-9rach (`kReleaseMode`). F 1.12 jawab dyal l-backend ghadi ykhtar.
- **Widgets mchtarka jdad**:
  - **`TextWithLink(text, linkLabel, onPressed)`**: jomla fiha link cyan f lekher ("Already have an account? **Log in**"). Text wa7ed (`Text.rich`), ghir l-link 3ndou tap (`TapGestureRecognizer` li kay-mse7ha l-widget b nafsou).
  - **`SocialSignIn(onGoogle, onFacebook)`**: "OR CONNECT WITH" + Google / Facebook (350×83). Kan private f Register, daba mchtarak m3a Login.
  - **`linkButtonStyle`**: chkl dyal l-links sghar ("Forgot password?", "Resend email", "Use a different email").
  - **`AppTextField(hasError: true)`**: khat l-error bla message te7t.
- Register: "Log in" daba **link** → `/login`. Route `AppRoutes.login`. Home (debug): link jdid "Open the Log in page (/login)".
- Tests: **498** (men 463): `login_page_test.dart` (**19**: l-3 frames), `text_with_link_test.dart` (**6**), `social_sign_in_test.dart` (**3**), 4 f `app_text_field_test.dart`, 1 f Register, 2 f router.

**Achno tsl7 (mochkil → 7all)**
1. **`SocialSignIn` kan tal 600 px f test** (`Column` b `mainAxisSize.max` f parent li 3ndo 7dd): nafs mochkil dyal 1.3 w 1.4. *7all*: `mainAxisSize: MainAxisSize.min`.
2. **L-"Log in" f Register**: 7ellt `_LogInLine` b `TextWithLink`; tests dyal 1.5 (l-kelmat li 3ndhom look) **b9aw kay-nj7o** 7it l-chkl nafs-ha (`Text.rich` b joj spans).
3. **Tap 3la l-link f test**: `tester.tap(...)` kay-dghat 3la **wst** l-text kamel, machi 3la l-link. *7all*: `tester.tapOnText(find.textRange.ofSubstring('Create account'))`.
4. **L-banners f Chrome** kay-bghiw build **profile** (`flutter build web --profile -o build/web-profile`): f build release `?problem=` ma-kayt-9rach.
5. **Figma kat-rsem 9iyam mektouba** f l-champat (`maya@studio.cc` w 10 nqat): f Chrome ktebt nafs l-9iyam (CDP) bach n9arn.
6. **Kssr 3la qasd**: 6 kssrat (password bla khat l-error, 16 blast 24, msa7t link "Verify now", "Create account" ma-kaydir walou, msa7t l-recognizer, l-jomla kamla wellat link): **kolhom tfshlo test**.
7. Titles b 1 pixel o3la (nafs l-ma3rouf men 1.5): "Welcome back" w smiyt l-top bar (ink bottom −2 px). Ma-bddelthch.

**Kifach tchecki**
1. `make mobile-test` (**498 tests**) w `make mobile-analyze`.
2. `make mobile-run` (dir `R`: route jdida) → Home → "Open the Log in page (/login)". F Chrome ktb f l-adresse `localhost:5000/login?problem=wrong-password` w `...?problem=not-verified` (9arn m3a Figma `17:48649` w `17:48697`).
3. Dghat "Create account" → Register; f Register dghat "Log in" → Log in.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, build profile, nafs l-9iyam li f Figma):
- Kol box f nfs l-blasa dyal Figma f l-3 pages (mataln wrong password: banner (20, 168, 350×42), champat y = 234 / 322, bouton y = 452, "New here?" y = 635).
- Farq jami3: **1.19 / 1.38 / 1.55 men 255**; l-texts ≤ 2 px; l-khat l-error (`169,220,229` w `98,124,130`) w l-banner **nfs l-pixels**.
- Links f Chrome: "Create account" → `/register`; "Log in" f Register → `/login`; back → `/home`.

**Kelmat jdad**
- **`TapGestureRecognizer`**: kay-sm3 tap 3la juz2 men text (l-link).
- **profile build**: build `--profile` (b7al release walakin `kReleaseMode` = false) bach nchoufo f Chrome l-7ajat dyal debug.
- **`kReleaseMode`**: `true` f release: kan-st3mlouha bach nkhbbiw l-7ajat dyal debug.

---

## Mini phase 1.12: Log in (live)

**Chno bghina**: l-bouton "Log in" **kay-sift l-email w l-password l-backend** (`POST auth/login/`). Ila s7a7: l-login kayt-7fed (`AuthController.signIn`) w l-app kat-fta7 **Home**. Ila ghalat (401): banner "Wrong email or password." w **l-joj champat 3ndhom khat l-error**. Ila l-email ma-t-verifach (403): banner "not verified" w "Verify now" kat-fta7 page Verify m3a l-email.

**Achno tzad**
- `ApiException`: no3 jdid **`emailNotVerified`** (403 m3a `needs_verification: true`). L-jomla dyal l-backend kat-dkker "Mailhog", donc l-app kat-st3mel jomlatha: "Your email is not verified yet. Check your inbox.".
- `AuthRepository.login(email, password)`: kay-sift `cleanEmail` + l-password kif ktbo l-user; kay-9ra `{tokens, user}` b `AuthSession.fromAnswer`.
- `loginPasswordError`: l-password khassha **tkon ktouba** (ghir hadchi: compte 9dim y9der ykon 3ndou 9a3ida okhra, w l-backend hwa li kay3ref).
- **`FormInput`** (controller + focusNode + 9a3ida + `left` + `serverError`) tn9lat men Register l fichier mchtarak `features/auth/form_input.dart` (Register w Login kay-st3mlouh).
- `LoginPage` daba `ConsumerStatefulWidget`:
  - **L-bouton kbir pale** hta ykon l-email mzyan w l-password ktouba; l-messages te7t l-champat mor ma l-user ykhrj men l-champ (b7al Register); touche *done* = l-bouton. Spinner + champat pale mli kayt-sna l-backend.
  - **Login s7i7** → `signIn` → `context.go('/home')`.
  - **401** → banner error + `hasError` 3la l-joj champat. **403** → banner warning + "Verify now" → `/verify-email?email=...` (m3a l-email nqi). **Mochkil okhra** (ma kayn chbaka, crash, jawab bla tokens) → banner error b jomla dyal l-app.
  - L-banner w l-khtout kaytmsaw mli l-user kayktb; l-try jdid kay-nsa l-9dim; l-page kat-rj3 l fo9 bach t-bayyen l-banner; ila l-user khrj 9bel l-jawab, l-page kat-ignori.
  - "Verify now" **ma-kay-siftch email jdid**: l-user 3ndou dak li tsift mli sjjel (wla **Resend email** mor 30 s).
- Tests: **523** (men 498): `login_live_test.dart` (**16**), repository (**5**), rules (**2**), `ApiException` (**2**).

**Achno tsl7 (mochkil → 7all)**
1. **Test dyal 1.11** ("l-bouton nachit w ma-kaydir walou") ma b9ach s7i7: daba l-bouton pale f l-lowl. *7all*: bddelt l-test (l-bouton kbir daba f `login_live_test.dart`).
2. **Kssr 3la qasd**: 9 kssrat (401 → banner 3adi, 403 → banner dyal 401, ma-kayt-7fedch l-login, bla garde, l-banner ma-kaytmsach, l-try jdid ma-kay-nsach, nsit `if (!mounted)` (bug dyal 1.10), "Verify now" b l-email ma-nqich, l-champat bla khat error): **kolhom tfshlo test**.
3. **Chrome**: l-9iyam dyal Figma (`maya@studio.cc` + 10 7orouf) → sna3t compte **ma-t-verifach** b l-API, w b **password ghalat** (401) w b **s7i7** (403) 7ssalt 3la l-joj states b nafs l-9iyam, donc 9arant m3a Figma (1.38 w 1.55 men 255).
4. **Alice** ktebt `Alice@42.FR` (7orouf kbar 3la qasd): l-app sifto `alice@42.fr` w l-backend (li kay-9ren 7arf b 7arf) 9blo → **rule 14** kat-khdem.
5. L-comptes dyal t-jriba: **7aydt** `maya@studio.cc` (l-DB rj3at 3 users).

**Kifach tchecki**
1. `make mobile-test` (**523 tests**) w `make mobile-analyze`.
2. `make backend-up` (backend + Mailhog) w `make mobile-run`: Home → "Open the Log in page (/login)": dkhl `alice@42.fr` / `<SEED_USER_PASSWORD>` → **Home**. 3awd b password ghalat → banner + khat error.
3. Sjjel compte jdid (Register) w **ma-t-verifih**; mor-ha Log in b nafs l-email → banner "not verified" → **Verify now** → page Verify.
4. Tfi l-backend (`docker stop musicroom_backend`) w jrreb: "Can't reach the server…".

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i):
- 401: banner "Wrong email or password." w l-joj champat 3ndhom khat l-error (`169,220,229`).
- 403: banner warning m3a "Verify now" → `/verify-email?email=maya@studio.cc`.
- Backend mtfi: "Can't reach the server…".
- `Alice@42.FR` → **Home** (`/home`), w l-tokens mchffrin f l-browser.
- Mo9arana m3a Figma: wrong password **1.38/255**, not verified **1.55/255**, l-texts ≤ 2 px.

**Kelmat jdad**
- **`emailNotVerified`**: no3 mochkil: l-password s7i7 walakin l-email ma-t-verifach.
- **`FormInput`**: sandouq sghir li fih controller + focus + 9a3ida dyal champ.

---

## Mini phase 1.13: Token f kol call w refresh (interceptor)

**Chno bghina**: kol call l-backend li machi public khassha tkon fiha **`Authorization: Bearer <access token>`**. W ila l-backend jaweb **401** (l-access token 9dim: kayb9a 60 d9i9a), l-app **t-jded l-login b7aloha**: `POST auth/refresh/` **mra wa7da**, t-7fed **refresh token jdid**, w t3awd l-call li fshlat. Ila l-backend rfd l-refresh: l-user kaykhrj.

**Achno tzad**
- `lib/core/api/auth_interceptor.dart` → **`AuthInterceptor`**. **Interceptor** = mosa3ed kay-chouf kol call dyal Dio: 9bel ma tkhrj (`onRequest`) w mli kat-fshl (`onError`).
  - **F l-khrouj**: l-call li machi public kat-akhd l-token (ila l-user dakhel). Public (7 calls): `register`, `verify-email`, `resend-verification`, `login`, `refresh`, `forgot-password`, `reset-password`. `auth/social/` machi public: bla login ma-kayn token, w m3a login kay-rbT compte l l-user.
  - **Mli kayji 401**: 
    1. **Refresh wa7ed bs** l-kol l-calls li fshlo m3a ba3d (kay-stennaw nafs l-jawab). 3lach? **L-backend kay-7bs l-refresh token l-9dim mn awel ma kay-t-st3mel** (rotation): refresh tani b nafs l-token kayt-rfd w kay-khrj l-user bla sabab.
    2. Kat-7fed **l-access jdid w l-refresh jdid** (`AuthController.signIn`, donc t-bqa f telifoun).
    3. Kat3awd l-call **mra wa7da** b l-token jdid.
  - Call li tsifto b l-token l-9dim walakin l-401 dyalha jat **mor** l-refresh: kat-t3awd b l-token jdid **bla refresh tani**.
  - **Ila l-backend rfd l-refresh** (400/401/403): l-login mat → `signOut`. **Ila ma-jawbch** (ma kayn chbaka, crash, 429): l-login kayb9a (y9der ykon ghir offline) w l-call kat-fshl b "Can't reach the server", machi "log in again". Jawab 200 bla access token: ma-kayt-7fedch walou. L-call li t3awdat w jat 401 mra tanya: ma-kat-t3awdch.
  - **`SessionAccess`** (read/save/clear): l-bab sghir bin l-interceptor w l-login. `dioProvider` kay3tih `AuthController`; l-test kay3tih fake.
- `api_client.dart`: `dioProvider` daba fih l-interceptor + Dio tani **bla interceptor** l-refresh (l-refresh ma-ykhssouch ytlb refresh).
- Tests: **556** (men 523): `auth_interceptor_test.dart` (**27**), `dio_provider_auth_test.dart` (**6**, m3a `AuthController` l-7a9i9i). **Backend fake dyal test kay-dir rotation b7al l-7a9i9i** (`test/helpers/fake_auth_backend.dart`): refresh tani b nafs l-token kay-fshl l-test.

**Achno tsl7 (mochkil → 7all)**
1. **T-jriba 3la l-backend l-7a9i9i** (bash script): `refresh` kay-3ti `{access, refresh}` jdad; l-refresh l-9dim mor l-isti3mal → `401 {detail: "Token is blacklisted"}`; garbage → 401; body khawi → `400 {refresh: [...]}`; access token m-st3mel ka refresh → 401. Ktebtha f `plan.md` 3.1. (L-script 3mel tzjir dyal refresh tokens dyal alice: 7ala 3adiya f l-backend.)
2. **Test dyal "401 tani ma-ydirch boucle"** kan-fshl: l-backend dyali l-fake kan-9bl l-access jdid mor refresh, donc l-call li t3awdat njhat. *7all*: `refreshAnswer` kay-3ti tokens jdad walakin l-backend **ma-kay-9blhom-ch**.
3. **Kssr 3la qasd**: 8 kssrat (refresh l-kol call, token 3la public, ma-7fdnach l-jdid, ma-9ren-ach l-token l-9dim, ma-msa7nach l-login mli yrfd, network kay-khrj l-user, l-user ychouf 401 blast network, forgot-password machi public): **kolhom tfshlo test**. (Kssra 9: "t3awd mra tanya" ma-jrrebtha: kat-dir boucle bla nihaya.)
4. L-check l-kamel f l-app (access token 9dim → refresh → l-call kat3awd) ghadi ykon f **1.14**, awel mini phase fiha call b token (`GET auth/me/`).

**Kifach tchecki**
1. `make mobile-test` (**556 tests**) w `make mobile-analyze`.
2. Ma-kayn chi 7aja jdida tban f l-écran daba (ma-zal ma-kayn page katkhdem b token). L-9issa l-kamla f 1.14.

**Natija dyal t-jriba dyali**
- 556 tests; 5 calls li fshlo m3a ba3d → **refresh wa7ed**; l-refresh jdid t-7fed (f `AuthController` w f l-storage).
- Backend 7a9i9i: shape dyal jawabat (chof 3.1) w rotation.

**Kelmat jdad**
- **interceptor**: mosa3ed li kay-chouf kol call dyal Dio (9bel / mor / mli kat-fshl).
- **rotation**: l-backend kay-7bs l-refresh token mn awel isti3mal w kay3ti jdid.
- **single-flight**: bzaf dyal calls kay-stennaw refresh wa7ed.

---

## Mini phase 1.14: Splash, keep me signed in w route guard

**Chno bghina**: mli l-user kay-fta7 l-app w 3ndou **login m7foud**, l-app kat-wri **splash** (logo) w kat-ssewl l-backend (`GET auth/me/`) wach l-login mazal khdam; mor-ha kat-dkhl l-user l **Home** (wla l-page li tlb f l-browser). Ila ma-3ndouch login: **Welcome** mn l-lowl. W **chkon ma-dkhlch ma-y9drch yfta7 l-tabs**.

**Achno tzad**
- **Splash** (`features/splash/splash_page.dart`, Figma `17:48873`): tile 64 + "Music Room" + noqta khdra + "Music sounds better together." + glow + bar sghira f l-te7t li kat-t7rrk (Figma rassmha tabta; f telifoun li fih "animations off" kat-bqa tabta).
- **`AuthRepository.checkLogin()`** = `GET auth/me/` (l-token kayt-zad b rassou: interceptor dyal 1.13, w ila l-access 9dim kayt-jdd).
- **`loginCheckProvider`**: kaykhdem **mra wa7da** f l-bdaya. Ma-kayn login → walou. Kayn login → `GET auth/me/`: ila b9a **401** (7ta mor refresh) → l-login mat → `signOut`. Ay mochkil okhra (ma kayn chbaka, crash, timeout) → **l-login kayb9a** w l-user kaydkhl (y9der ykon ghir offline).
- **`LoginStatus`** (`checking` / `signedIn` / `signedOut`) w **`loginStatusProvider`**: kay-jm3 l-login w l-check f 7aja wa7da.
- **`routeGuard`** (`app/router/route_guard.dart`): **fonction 3adiya** (bla widget) kat-akhod l-status w l-adresse li bgha l-user, w katqol fin ymchi (`null` = ybqa). L-9awa3id (chof `plan.md` 4.5):
  - **checking** → koulchi f splash (`/?from=...`: kat-tdkker l-adresse li bgha).
  - **signedOut** → y9der yfta7 Welcome, Log in, Register, Verify, **Settings** (7it fiha l-server address w telifoun 7a9i9i kaybghiha 9bel l-login) w style guide; ay 7aja okhra (tabs, adresse majhoula) → `/welcome`.
  - **signedIn** → kolchi, ghir Welcome / Log in / Register / Verify → `/home`.
  - Splash mor l-check: kat-siyyft l-user l `from` (reload 3la `/events` kayb9a f `/events`) wla Home; `from` khassha tbda b `/` wa7da (ma-t9blch `https://...` wla `//host`).
- **Router**: `createRouter(ref)` w `routerProvider`; `MusicRoomApp` daba `ConsumerWidget`. `redirect` kay-n3ada l-guard, w `ref.listen(loginStatusProvider, ... router.refresh())` kay-7rrk l-user f l-7in mli ydkhl wla ykhrj (wla ila l-login mat f ay call).
- **Welcome (placeholder)**: "Create account", "Log in with Email" (w f debug: Settings w style guide). L-links dyal Register w Login li kano f Home tn9lo l Welcome; l-fleche dyal Login w Register kat-rj3 l Welcome.
- `pumpApp` (helper dyal tests): daba kayb9a **signed in** ila l-adresse kat7taj login (Home...), w signed out l Login/Register/Verify/Settings; `signedIn: true/false` ila bghiti.
- Tests: **626** (men 556).

**Achno tsl7 (mochkil → 7all)**
1. **Logo f Figma ghalat**: l-"Broadcast symbol" f frame dyal Splash mrsoum sghir w f l-foug-lisr dyal tile (l-vectors 3ndhom scale ghalat); f Welcome (`1:2517`) nafs l-logo mrsoum mzyan. *7all*: rssemto f l-west b l-9iyam dyal Splash (arcs 32 w 16, noqta 4, khat 2), w ktebt l-mochkil f `plan.md` 4.6 bach t-3rf.
2. **Kssr 3la qasd**: 15 kssra (l-tabs mftou7in bla login, signedIn y9der yfta7 Login, ma-kayn splash, nsa `from`, Settings msdod, `from` b `//`, `from` bla `/`, l-check ma-kay-7yydch l-login, l-check kay-7yyd 7ta ila ma kayn chbaka, l-check kaybda ghir mli kayn login, router ma-kay3awdch ychouf, ma kayn guard, bar ma-kat-t7rrkch, mosafa 20 bdal 22, adresse ghalat) — **kolhom tfshlo test**. Wa7da fl-lowl ma-tfshlatch (check dyal `hasScheme`/`hasAuthority` f `from`) 7it **ma-kaynch tari9a tkhlih ytsawb**: `from` li kaybda b `/` wa7da ma-ykounch 3ndou scheme wla authority → **code mayyet**, 7aydto.
3. **Test dyali kan-bda l-check b rassou** (l-helper kan-9ra `loginCheckProvider.future`) w hadchi kan-khbbi bug (l-check kaybda ghir mli kayn login). *7all*: l-helper daba kay-stenna ghir l-status ykhrj men `checking`, b7al l-router.
4. Tests dyal l-fleche dyal Login w Register kano m3a Home: daba m3a **Welcome** (l-user bla login ma-ymchich l Home).

**Kifach tchecki**
1. `make mobile-test` (**626 tests**) w `make mobile-analyze`.
2. `make backend-up` w `make mobile-run`: bla login (Chrome DevTools → Application → *Clear site data*) → `/` kay-dkhlk l **Welcome**; `/home` w `/events` kay-rjj3ouk l Welcome.
3. Log in b `alice@42.fr`: `/home`. 3awd reload (F5): b9iti signed in w b9iti f nafs l-page (`/events` kayb9a `/events`).
4. W nta signed in: jrreb `/login` → kay-rj3ek l `/home`.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + audit log):
- Bla login: `/` → `/welcome`, **l-backend ma-t-3ayyet 3lih walou**; tabs w adresse majhoula → `/welcome`; `/login`, `/register`, `/verify-email`, `/settings` kay-bqaw.
- Alice: reload 3la `/home` wla `/events` → kayb9a, w f audit log: **`GET /api/auth/me/ 200`** (Platform *Web*). `/login`, `/register`, `/welcome`, `/`, `/verify-email` → `/home`.
- Backend **mjmmed** (`docker pause`): splash kat-bqa (`/?from=/events`) w mor ~**5.5 s** (connect timeout dyal Dio) l-app katkmml b l-login l-m7foud.
- Server **mtfi** f l-bdaya: l-login kayb9a w Home kayt-fta7.
- **Hook mou2a99at** (ma-bqach f l-code) li kay-khrb l-access token: audit log **`GET me 401` → `POST refresh 200` → `GET me 200`**, tokens jdad tm7fdo, w reload mor-ha: call wa7ed `GET me 200`. Ila khrbt **l-joj**: `GET me 401` → `POST refresh 401` → tokens tm7aw mn l-browser → **Welcome**.
- Mo9arana m3a Figma: l-tswira kamla **0.86/255**; l-boxes f blastom (noqta w tagline f 1 px); l-isem 1 px l-fo9 (b7al l-titres kolhom, chof 4.6); l-logo mkhtalif 3la qasd.

**Kelmat jdad**
- **splash**: l-page dyal l-bdaya (logo) li kat-bqa hta l-app t3ref wach l-user dakhel.
- **route guard**: 9a3ida li katqol wach l-user y9der yfta7 had l-page wla la, w fin ymchi.
- **redirect**: f go_router, fonction kat-bddel l-adresse 9bel ma tban l-page.
- **placeholder**: page mo2a99ata (ghir bach l-app tb9a tkhdem) li ghadi tbddlha l-page l-7a9i9iya mor.
- **`from`**: l-adresse li bgha l-user (kat-tkteb f splash bach nrj3o liha mor l-check).

---

## Mini phase 1.15: Forgot password (l-look w live)

**Chno bghina**: l-user li nsa l-password ykteb l-email dyalou, l-backend kay-sift lih **email fih code** (token) bach ybddl l-password. L-page **dima kat-qol nafs l-7aja** ("If this email exists, a reset code was sent."), 7ta ila l-email ma-3ndouch compte: hakka **ma-kayn 7ta wa7d y9der y3ref chkon 3ndou compte** (enumeration).

**Achno tzad**
- **`ForgotPasswordPage`** (`features/auth/forgot_password_page.dart`, `/forgot-password`, Figma `17:48774` w `17:48795`): top bar "Forgot password" (fleche l Login), titre "Forgot your *password?*" + jomla, champ **Email**, bouton kbir **Send reset code**. 60 px te7t l-top bar w 28 px bin l-groupat.
- **`AuthRepository.forgotPassword(email)`** = `POST auth/forgot-password/ {email}` (l-email b `cleanEmail`: nqi w b 7orouf sghar).
- L-bouton **pale** hta ykon l-email 3ndou chkl email (Figma rassmo active; nfs 9a3ida dyal Log in). Mor l-send:
  - **banner khdar** "If this email exists, a reset code was sent." (l-page **ma-kat9ra7ch** jawab l-backend: koulchi 200 = nfs l-jomla), w **link** "I already have a code" kayban te7t l-bouton (ma-kaydir walou hta l-page dyal Reset f 1.16).
  - Ila l-user bddel l-email: l-banner kaymsa7 (7it kan-hder 3la l-email l-9dim), l-link kayb9a. Y9der y3awd ysift.
  - **400** (l-backend ma-kay9blch had l-email, b7al `maya@studio..cc` li l-telifoun kay9blo): jomlat l-backend te7t l-champ. **Mochkil okhra** (ma kayn chbaka, crash): banner 7mer.
  - Mli l-backend kaykhdem: l-champ pale, spinner f l-bouton, w send tani **ma-kayt-sifetch**.
- Link **"Forgot password?"** f Log in daba kayfta7 l-page; l-guard: had l-page **dyal user bla login** (user dakhel kay-rj3o l `/home`).
- **`PageIntroduction`** (widget mchtarak): titre (b kelma italic cyan) + 10 px + jomla. Kan 3and Register bohdou (private); mli bghina nfs 7aja f Forgot (w Reset f 1.16) nqltou l `shared/widgets/` (9a3ida: l-page **ma-kat-sna3ch copy dyalha**).
- Tests: **660** (men 626): look (**11**), live (**14**), repository (**3**), PageIntroduction (**4**), guard/router.

**Achno tsl7 (mochkil → 7all)**
1. **Kssr 3la qasd**: 16 kssra (l-email ma-kayt-nqach, l-link ma-kayban-ch, l-banner ma-kaymsa7ch, "done" kayskiyft email khayb, send tani bla 7ssa, 400 ma-kayban-ch te7t l-champ, l-mochkil ma-kay-banch, fleche l Welcome, link dyal Login ma-kaydir walou, l-guard nsa l-page, 8 bdal 10, 56 bdal 60, jomla ghalat, banner machi khdar, spinner ma-kayw9efch, route ma-kaynch). **2 men-hom ma-tfshlouch** f l-lowl: tests dyali (**N4** w **N5**) kay-chkou f l-**request** bkri (l-request kaywsl l fake network mor chwiya dyal microtasks) → ma-kay-chofouch request li tsifet. *7all*: zedt `pump(50 ms)` 9bel l-check; daba kolhom tfshlo.
2. **"Send reset code"** f Figma = "code", walakin l-email dyal l-backend kay9ol **"Token"** (43 7arf) w fih link `.../api/auth/reset-password/?token=...` li **ma-kaykhdemch f browser** (kaybghi POST). L-user kay-copi l-token (b7al Verify). Ktebt hadchi f `plan.md`.
3. **Link "I already have a code"** ma-kaydir walou 7ta 1.16 (7it page dyal Reset ma-kaynach mazal).

**Kifach tchecki**
1. `make mobile-test` (**660 tests**) w `make mobile-analyze`.
2. `make backend-up` (backend + Mailhog) w `make mobile-run`: `/login` → "Forgot password?" → ktb `alice@42.fr` → **Send reset code** → banner khdar. F Mailhog (`http://localhost:8025`) kayn email jdid l alice: "Reset your Music Room Password" b "Token: ...".
3. Jrreb email ma-3ndou compte (`nobody@nowhere.cc`): **nfs banner**, w **ma-kayn email jdid** f Mailhog.
4. `maya@studio..cc` → jomla dyal l-backend te7t l-champ.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Mailhog):
- `maya@studio.cc` (ma-3ndouch compte) → banner khdar, **0 email** jdid; `Alice@42.FR` → banner, **email wa7ed** l `alice@42.fr` (token 43 7arf); audit log: `POST /api/auth/forgot-password/ 200` (Platform *Web*).
- `maya@studio..cc` → 400 + jomla "Enter a valid email address." te7t l-champ, bla banner khdar.
- Backend mtfi: banner 7mer "Can't reach the server…". Fleche → `/login`. Alice dakhla → `/forgot-password` kat-rjj3ha l `/home`.
- Mo9arana m3a Figma: l-hala "sent" **1.82/255** (kol box f blastou, l-texts f 1 px, l-titres 1 px l-fo9 b7al dima); l-form khawi: l-far9 ghir f l-bouton (pale 3la qasd).
- L-token dyal alice li tsna3 f t-jriba **tms7** mn l-DB.

**Kelmat jdad**
- **enumeration (user enumeration)**: hajoum fih l-mouhajim kayjarreb emails bach y3ref chkon 3ndou compte; l-7all: dima nfs jawab.
- **`PageIntroduction`**: widget mchtarak: titre + jomla f fo9 l-page.

---

## Mini phase 1.16: Reset password w Password updated

**Chno bghina**: l-user 3ndou **code mn l-email** (li sifto "Forgot password"), kayktbo w kayktb **password jdid mrtayn**; l-backend kaybddel l-password. Mor-ha page **"Password updated"** w bouton "Back to log in". Mor had l-9issa: l-password jdid kaydkhl, l-9dim **la**.

**Achno tzad**
- **`ResetPasswordPage`** (`/reset-password`, Figma `17:48821`): top bar "Reset password" (fleche l Forgot), titre "A fresh *start*" (titre bohdou, bla jomla), **3 champat** 20 px bin-ethom: **Reset code** (m3a "Paste" cyan), **New password** ("At least 8 characters" + 3in), **Confirm new password** (3in), w bouton kbir **Reset password**.
- **L-bouton pale** hta ykono l-3 9iyam mzyanin: code ktoub, password 8 7orouf (l-fra8at f l-bdaya w l-akhir ma-kay7sbouch, b7al l-backend), w **l-password tani nafs l-ewel** (`confirmPasswordError`). Jomlat "The passwords do not match." dyali (Figma ma-3ndhach).
- **Paste** (`readClipboardText`): kay9ra l-clipboard w kay9ss l-fra8at. Had l-code kan 3and Verify bohdou; mli bghinah hna **nqltou l `core/clipboard/`** (Verify w Reset kay-st3mloh).
- **`AuthRepository.resetPassword`** = `POST auth/reset-password/ {token, new_password}` (l-code bla fra8at, l-password kif ktbo l-user).
- **Mli yjib 200** → `context.go('/password-updated')`: l-form **ma-kaybqach f l-historique**, donc fleche ma-t-rjj3ch l code deja mst3mel.
- **Mli l-backend yrfd** (400): jomla kat-banet **te7t l-champ li tkhsou**: `{error: "Invalid reset token."}` w `"...token expired."` te7t **l-code**; `{token: [...]}` te7t l-code; `{new_password: [...]}` te7t l-password. Mochkil okhra (ma kayn chbaka, crash) → banner 7mer. Mli l-backend kaykhdem: champat pale, spinner, w send tani ma-kayt-sifetch.
- **`PasswordUpdatedPage`** (`/password-updated`, Figma `17:48854`): dayra khadra (96) fiha **3alama "check"** (40) li rssemtha mn l-vector dyal Figma (`assets/icons/check_badge.svg`), titre "Password *updated*", jomla, bouton "Back to log in" (fleche dyal top bar tmchi l Login).
- Link **"I already have a code"** f Forgot daba kayfta7 Reset.
- L-guard: Reset w Password updated **pages dyal user bla login**.
- **`PageIntroduction`**: jomla t7t l-titre **optional** (Login w Reset 3ndhom titre bohdou); Login tn9l lih titre dyalo l had l-widget. W l-widget daba **ghir bqdr l-textat** (ma-kayakhodch kolchi l-3ali).
- Tests: **719** (men 660).

**Achno tsl7 (mochkil → 7all)**
1. **Jarrabt l-backend l-7a9i9i 9bel ma nktb l-code** (compte mo2a99at, tms7ou mor): ma-kayn code → `{token: [...]}`, password 9sir → `{new_password: [...]}` (b7al `1234567 `), code ghalat → `{error: "Invalid reset token."}`, code 9dim → `{error: "Password reset token expired."}`, code s7i7 m3a fra8at 7waleh → **kaykhdem** (l-backend kay9ss), **mra tanya b nafs l-code → refus**, mor reset: password jdid **kaydkhl** w l-9dim **401**. Hakka tests dyali b l-jawabat l-7a9i9iya.
2. **Test dyal `PageIntroduction`** (bla jomla) kan-fshl: l-widget kan Column kat-akhod **kol l-3ali** li t3ta. *7all*: `mainAxisSize: min`.
3. **Kssr 3la qasd**: 22 kssra (code b fra8at, smiyt l-champ "code" bdal "token", joj passwords mkhtalfin 9bolhom, bouton ma-kaykhdemch 3la l-password tani, success kaymchi l Login, l-message dyal code ma-kayban-ch, message dyal password te7t l-code, network bla banner, send tani bla 7ssa, Paste ma-kay9ssch l-fra8at, l-guard nsa Reset, nsa Password updated, link dyal Forgot ma-kaydir walou, "Back to log in" l Home, 44 bdal 48, 16 bdal 20, dayra 90 bdal 96, fleche l Login, intro kat-akhod l-3ali, n9arno l-password tani b l-fra8at, bla Paste, bla jomla) — **kolhom tfshlo test** mn awel mra.
4. L-check "Paste": l-script dyali 9ra `input.value` w jab l-code l-9dim (7it Flutter kay-syncy l-DOM ghir l champ li 3ndou l-focus), walakin **l-reset njh b 200** m3a l-code l-7a9i9i = Paste khdem. (Ma-nbdlch l-code 3la hadchi.)

**Kifach tchecki**
1. `make mobile-test` (**719 tests**) w `make mobile-analyze`.
2. `make backend-up` w `make mobile-run`: sjjel compte w verifih (wla stkhdem compte jrrb), `/login` → "Forgot password?" → ktb l-email → **Send reset code** → "I already have a code".
3. F Mailhog (`http://localhost:8025`) 7ell l-email w **copi "Token: ..."**. F l-page: **Paste** (wla ktb), password jdid mrtayn → **Reset password** → "Password updated" → "Back to log in".
4. Dkhl b l-password jdid (kaydkhl). Jrreb **nfs l-code mra tanya** → "Invalid reset token.".
5. Jrreb joj passwords mkhtalfin → "The passwords do not match.".

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Mailhog, compte mo2a99at):
- Forgot → email jdid b token dyal 43 7arf → link → Reset. Code ghalat → "Invalid reset token." te7t l-code (`POST ... 400`). Code s7i7 b **Paste** + password jdid → `/password-updated` (`POST ... 200`). L-password jdid **200**, l-9dim **401**.
- Nfs l-code mra tanya → "Invalid reset token."; code 9dim (sna3to b yedi) → "Password reset token expired."; backend mtfi → banner "Can't reach the server…". Fleche dyal Reset → `/forgot-password`; "Back to log in" → `/login`; dkhlt b l-password jdid → `/home`.
- Mo9arana m3a Figma: **Password updated 1.35/255** (dayra b 0.5); l-form khawi 5.7 (kolchi f l-bouton li pale 3la qasd; kol champ ≤ 2 men 255).
- L-compte l-mo2a99at **tms7** mn l-DB; password dyal alice ma-tmssch.

**Kelmat jdad**
- **clipboard**: l-blasa dyal telifoun li kaykhzzen fiha dak li copiti (3la 7ssab "Paste").
- **code mra wa7da (single-use)**: l-backend kaymsa7 l-code mor ma-ystkhdm, donc ma-kaykhdemch tani.

---

## Mini phase 1.17: Welcome (l-look w l-links)

**Chno bghina**: l-page dyal **Welcome** l-7a9i9iya (mn Figma `1:2487`) kat-tbddl l-page l-mo2a99ata dyal 1.14: carte kbira dyal tswira, titre "Music sounds better together.", carte dyal "NOW STREAMING NEARBY", boutonat "Create account" w "Log in with Email", Google/Facebook, w l-kteba sghira. "Create account" kayfta7 Register w "Log in with Email" kayfta7 Login.

**Achno tzad**
- 3 fichiers f `features/welcome/`: `welcome_page.dart` (l-page, l-titre, l-kteba), `welcome_hero.dart` (carte dyal tswira) w `welcome_teaser_card.dart`.
- L-page **tawila (929.5 px)**, 3la hadchi kat-**scroll**.
- **Hero card** (350 × 320): tswira (mkt3a mn l-west = `BoxFit.cover`) + **voile** b lon dyal l-page (100% f te7t, 75% f l-west, 30% f foug) + 2 pills dyal **zjaj** (blur) + logo (tile 40 + noqta khdra + "Music Room" + "Session Hub v2.4").
- **Teaser card** (350 × 82), **tswira ma-3ndhach data 7a9i9i**: user bla login ma-y9drch yqra l-events (plan 5.1), donc dima kat-wri nfs l-room, w ma-kat-dir walou mli tdghat 3liha.
- **Assets jdad**: dossier `assets/images/` (5 tsawer li f Figma: hero + 3 wjouh + miniature), 6 icons SVG mn Figma, w **font Plus Jakarta Sans Bold** (Figma kat-st3mlha f had l-frame l-titre w "Music Room").
- 2 ombres jdad f theme: `AppShadows.heroCard` w `AppShadows.floating`.
- **Options jdad f widgets mchtarkin** (l-frame dyal Welcome mn l-frames l-9dom w fiha chwiya dyal 7ajat mkhtalfa): `LabeledDivider(color, gap)`, `SocialButton(background)`, `SocialSignIn(dividerColor, dividerGap, buttonBackground)`, `PrimaryButton(gap, letterSpacing)`, `SecondaryButton(gap, letterSpacing, iconColor)`. L-9iyam l-default hiya dyal l-component, donc l-pages l-okhra ma-tbdlch.
- Tests: **761** (men 719): `welcome_page_test.dart` (**30**) + tests dyal l-options.

**Achno tsl7 (mochkil → 7all)**
1. **Miniature dyal teaser kant zr9a**: f Figma l-layer "Overlay" kay-st3mel **blend mode overlay**, w ana dert voile 3adi. *7all*: `ColorFiltered(... BlendMode.overlay)`; daba l-lon l-moyen dyal miniature **b7al Figma** (45.9, 37.1, 25.8 mo9abil 46.2, 37.2, 25.6).
2. **Boutonat dyal Welcome 9sar b 6 px**: Figma 3ndha `letter spacing` (0.35 w 0.14) li ma-kaynch f l-component → zedt `letterSpacing` option.
3. **Khat sghir fatah 7ol l-carte** (tahta): l-`fill` li kan ta7t l-tswira kayban f l-7afa l-mdawra (anti-aliasing) 7it l-9a3 dyal l-tswira kaykhwi 3la lon l-page → 7aydt l-fill (b9at ghir l-ombre).
4. **L-gap 25.125 ghalat**: Flutter kay-7ssb stor l-copy b **23 px** (b7al Figma: 46 l-2 stor) w machi 22.75 → l-gap sar **24.625**.
5. **L-lockup (logo + smiya) kan 2.5 px ta7t Figma**: Figma 3ndha 2.5 px dyal fra8 te7t l-kteba (46 m3a l-fra8) → zedt padding.
6. **Kssr 3la qasd**: 27 kssra (titre SemiBold, gap, Create account kayfta7 Login, ma-kayfta7ch, tswira mmdoda, voile 50%, corners 12, "12 active" machi khdra, wjouh 14 px, wjouh mbddlin, lockup, noqta, boutonat Google ma-ghm9ine-ch, gap dyal l-ligne, ma-kayn underline, kteba 2 px, gap dyal icon, envelope, lock ma-kayt-lfach, voile dyal miniature, label ma-khdarch, guests ma-cyan, lockup 10 px, zjaj bla blur, badge kharj...) — **kolhom tfshlo test**. **2** ma-tfshlouch f l-lowl (blur w transparence dyal l-pills) → zedt assertion.
7. **L-scratchpad tms7** (les scripts dyal Chrome li kunt sna3t): 3awdt sna3t-hom (ma-3ndhom 7ta 3laqa b l-repo).

**Kifach tchecki**
1. `make mobile-test` (**761 tests**) w `make mobile-analyze`.
2. `make mobile-run`: bla login (Clear site data) → `/welcome`: scroll l-te7t, "Create account" → Register, "Log in with Email" → Login, Google/Facebook ma-kaydiru walou.
3. Qarn m3a Figma `1:2487` (390 × 930 f Chrome).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, build profile, 390 × 930):
- Bla login: `/` → `/welcome`. "Create account" → `/register`, "Log in with Email" → `/login`, les fleches kat-rj3o l `/welcome`; Google w Facebook walou.
- Mo9arana m3a Figma: **3.7/255** f l-tswira kamla (carte kbira 1.8, teaser 6.5, Create account 1.3, Log in 1.7); l-textat f 1-2 px (l-titre 1-2 px l-fo9 b7al dima, chof 4.6).

**Kelmat jdad**
- **hero card**: l-carte kbira dyal tswira f foug l-page.
- **voile (scrim)**: tbaqa dyal lon 3la tswira bach l-ktaba tban mzyan.
- **blend mode (overlay)**: tari9a bach 2 alwan yt7ddo (overlay kat-khelli l-tswira dakna).
- **zjaj (frosted glass / blur)**: khalfia mdababa mn wra.
- **raw values**: 9iyam mktouba b yedd f Figma bla style m3rouf.

---

## Mini phase 1.18: Social login b l-token dyal dev (Google w Facebook)

**Chno bghina**: l-boutonat **Google** w **Facebook** f **Welcome, Register w Log in** kaykhdmo: kay-siftou token l `POST auth/social/`, l-backend kayrdd `{tokens, user}`, l-login kayt-7fed w l-user kaydkhl l **Home**. Daba kan-st3mlo **token dyal dev** (`dev-google-token:alice@42.fr`) li l-backend kay9blo ghir mli `DEBUG=True`; l-Google l-7a9i9i f **1.20**.

**Achno tzad**
- **`AuthRepository.socialLogin(provider, token)`** = `POST auth/social/ {provider, token}`.
- **`SocialTokenSource`** (`data/social_token_source.dart`): mnin kayji l-token. `DevSocialTokenSource` kay3ti `dev-google-token:alice@42.fr` wla `dev-facebook-token:alice@42.fr` (bach tdkhl b user akhor: `--dart-define=DEV_SOCIAL_EMAIL=bob@42.fr`), w `NoSocialTokenSource` ma-kay3ti walou. **App dyal release ma-3ndha l-token dyal dev abadan** (`kReleaseMode`); lli 3ndha: debug w profile.
- **`SocialLogin`** (`data/social_login.dart`): kat-dir koulchi (l-token → l-backend → t-7fed l-login) **bla `ref`**, bach page msdoda ma-t-khrb walou. Natija: `signedIn`, `unavailable`, `failed` (m3a jomla), wla `abandoned` (l-page tsdet 9bel l-jawab: **l-user ma-kaydkhlch b ghafla**).
- **L-pages**: spinner 3la l-bouton li tdghat 3lih, joj boutonat kayw9fou; f Register w Login l-form **pale** w l-bouton kbir ma-kaydir walou f had l-wa9t. L-mochkil: **banner** f Register/Login, w **snack bar** f Welcome (l-design dyalha ma-fihch banner). Zedt `snackBarTheme` f theme (b7al carte).
- `SocialSignIn` (widget): `loading` w l-actions y9dro ykono `null` (disabled).
- Tests: **812** (men 761).

**Achno tsl7 (mochkil → 7all)**
1. L-jomla dyal l-backend ("Failed to verify google token.") technique → ktebt jomla dyalna: "Could not sign in with Google. Try again." (400).
2. **Kssr 3la qasd**: 17 kssra (Facebook kay3ti token dyal Google, release 3ndou l-token, smiya ghalat dyal provider, page msdoda kat-dkhl l-user, token khawi kaytsift, jomla technique, boutonat ma-kayw9fouch, ma-kayn spinner, ma-kayn message f Welcome / Register, l-form ma-kayt-pale-ch, l-bouton kbir kaykhdem, spinner 3la joj, jawab bla tokens, snack bar...). **2** ma-tfshlouch f l-lowl: (a) f Login l-form kan khawi, donc l-bouton kbir ma-kaykhdemch 3la ayy 7al → ddert l-form s7i7 9bel; (b) l-7imaya dyal l-page 3la 2 tap f nafs l-frame → test jdid: tapi joj mrrat bla `pump`.
3. Test dyal "les boutons ma-kaydiru walou" (1.5/1.11/1.17) kan **msmmi ghalat** daba → bddlto l "kayban active".
4. Mli l-user kaydkhl b social, **l-guard kayrddou l `/home` b rassou** (zid `context.go(home)` mn l-page): redundant walakin b9ito.

**Kifach tchecki**
1. `make mobile-test` (**812 tests**) w analyze.
2. `make backend-up` w `make mobile-run` (debug): bla login → Welcome → **Google** → **Home** (alice). 3awd b Facebook 3la Register wla Login.
3. Tfi l-backend (`docker stop musicroom_backend`) w dghat Google: Welcome kat-wri snack bar, w Register/Login banner "Can't reach the server…".

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend `DEBUG=True`):
- Welcome > Google: `POST /api/auth/social/ 200`, tokens tm7fdo, Home. Mor reload: `GET /api/auth/me/ 200` dyal **alice@42.fr**. Register > Google w Login > Facebook: nfs l-7aja.
- Backend mtfi: Welcome snack bar, Register w Login banner "Can't reach the server…".
- L-comptes social li sna3 l-backend l alice (2 rows) **tm7aw** mn l-DB.

**Kelmat jdad**
- **dev token**: token mzywr li l-backend kay9blo ghir mli `DEBUG=True`, bach nbniw bla Google Cloud.
- **snack bar**: message sghir kayban f te7t l-ecran w kaytm7a b rassou.
- **abandoned**: l-page tsdet 9bel ma-jat l-natija.

---

## Mini phase 1.19: Too many tries (backend w app)

**Chno bghina**: awel mra kan-bddlo **l-backend** f Phase 1. Zedna **7add** (limit) 3la l-calls li y9dro yt-st3mlo l-brute force (jarreb 100 password) wla y-spamiw l-emails: `login`, `register`, `forgot-password` w `resend-verification`. Mli l-user kayfoq l-7add, l-backend kayrdd **429**, w l-app kat-wri "Too many tries. Wait a minute." f l-4 pages (Log in, Register, Forgot password w "Resend email" dyal Verify email). Hada howa **gap G6** mn `plan.md`.

**Achno tzad**
- **Backend** (`backend/core/settings.py`): `CACHES` = **Redis** (database 1; l-WebSocket kay-st3mel database 0), w `DEFAULT_THROTTLE_RATES`: `login` w `register` **5 f d-d9i9a**, `forgot_password` w `resend_verification` **3 f d-d9i9a**. L-counters f Redis, donc kaybqaw ila t3awd l-backend w kol containers kaychofhom.
- **Backend** (`apps/authentication/views.py`): 4 views zdt `throttle_classes = [ScopedRateThrottle]` w `throttle_scope`. Kol call **kayt7seb** (s7i7 wla ghalat: 7ta login s7i7 kayt7seb). Mli kayfoq l-7add: **429** m3a header `Retry-After` (chhal mn tania), w l-call **ma-kaydir walou** (ma-kaytsna3-ch compte, ma-kaytsift-ch email).
- Ila **Redis mtfi**, had l-4 calls kayrddo **500** (l-calls l-okhra kaykhdmo 3adi; jarrebtha). `docker-compose.yml` kay-bda Redis 9bel l-backend, donc f l-7ala l-3adiya ma-kayt-sra walou.
- L-7add **b l-address dyal l-connexion**. `NUM_PROXIES: 0` = l-backend **ma-kayt-9ch** f header `X-Forwarded-For` (7it wa7ed y9dr y-bddlo f kol call w yhrb mn l-7add).
- **Tests dyal backend**: fichier jdid `test_throttling.py` (**10 tests**: 5 ghalat → 6 = 429 7ta b password s7i7, kol call w 7addo, `Retry-After`, call mrfoud ma-kaydir walou, mor d9i9a kaydkhl, kol call 3ndou count dyalo, kol address 3ndha count dyalha, X-Forwarded-For ma-kayhrbch, l-calls l-okhra ma-3ndhomch 7add). `make backend-test` = **35** (men 25).
- **App**: `ApiErrorKind.tooManyRequests` (429) w l-jomla "Too many tries. Wait a minute." (l-jomla dyal l-backend, "Request was throttled. Expected available in 60 seconds.", technique w kat-tbdl, donc l-app 3ndha jomlatha). L-4 pages kay-st3mlo `problem.message` dima, donc **ma-tbddlo walou**: ghir zedt test l kol page. Tests dyal Flutter: **819** (men 812).

**Achno tsl7 (mochkil → 7all)**
1. **L-tests dyal l-backend kano ghadi ykhrbo b rassom**: `test_auth.py` kay-dir bzaf dyal register/login mn nfs l-IP (`127.0.0.1`), w l-counters f Redis kaybqaw bin tests w bin runs. *7all*: l-tests kay-st3mlo cache f **memory** (`override_settings`) w kay-clear-ew 9bel kol test, donc ma-kay-lms-och Redis dyal l-server.
2. **Header `X-Forwarded-For`**: DRF b default kay-tqi fih. *7all*: `NUM_PROXIES: 0` + test (5 ghalat b `X-Forwarded-For` mkhtalf kol mra, w 6 = 429).
3. **Kssr 3la qasd**: **16 kssra** (12 f backend: 7aydt l-7add mn kol view, bddlt kol 9ima, "min" → "hour", nfs scope l joj views, `NUM_PROXIES` None; 4 f app: 429 ma-kaytm7ach, jomla okhra, kayban text dyal server, kayt3awd server). **Kolhom tfshlo test.**
4. **L-IP f dev**: mn l-laptop kolchi (Chrome, emulator) kayban b `172.18.0.1` (l-gateway dyal Docker), donc f dev kolchi f nfs l-count. F production, ila 7titi proxy (Caddy/Nginx) khass `NUM_PROXIES` = **1**, wla kolchi ghadi yban b7al l-proxy (mktouba f `plan.md` 2.x).

**Kifach tchecki**
1. `make backend-test` (backend, **35 tests**), `make mobile-test` (**819**) w `make mobile-analyze`.
2. `docker restart musicroom_backend` (daphne ma-kaydir-ch reload mli kat-bddel Python), w mn **Log in** dir 6 mrrat password ghalat: f 6 kayban "Too many tries. Wait a minute.".
3. Tsna d9i9a, w dkhl b password s7i7: kaydkhl.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i):
- Log in b `alice@42.fr`: 5 mrrat "Wrong email or password." (401), l-6 = "Too many tries. Wait a minute." (429). Password s7i7 mor chwiya **mrfoud tani** (429). Mor ~60 s: kaydkhl l `/home`.
- Forgot password b email li ma-kaynch: 3 mrrat "If this email exists, a reset code was sent.", l-4 = "Too many tries. Wait a minute.".
- `curl`: register 5 × 400 w l-6 = 429; resend-verification 3 × 200 w l-4 = 429; `verify-email` (bla 7add) 8 mrrat bla 429.
- L-counters tm7aw mn Redis mor t-tjriba (alice ma-b9atch mqfla).

**Kelmat jdad**
- **rate limit (throttling)**: 7add 3la 3dad l-calls f modda mo7adda.
- **429**: code dyal HTTP "Too Many Requests" (bzaf dyal tries).
- **cache**: dakira sri3a (hna Redis) fiha l-counters.
- **proxy**: server wast bin l-user w l-backend (b7al Caddy wla Nginx).

---

## Mini phase 1.20: Google sign-in 7a9i9i (Chrome w telifoun)

**Chno bghina**: l-bouton **Google** ykhdem b Google l-7a9i9i (machi ghir l-token dyal dev): l-user kaykhtar compte dyalo, Google kay3ti l-app **ID token**, l-app kat-siftou l `POST auth/social/`, w l-backend kay-t2akkad m3a Google. Kolchi **mrbout b client ID** (mn Google Cloud): **bla client ID kolchi kayb9a kif kan** (token dyal dev).

**Achno tzad**
- 2 packages jdad: `google_sign_in` w `google_sign_in_web`.
- **`GoogleSignInService`** (`data/google_sign_in_service.dart`) = l-bab sghira l l-plugin. `PluginGoogleSignInService` hiya l-7a9i9iya; f tests kan-st3mlo `FakeGoogleSignInService`, bach ma-nfta7ch window dyal Google f test.
- **Telifoun**: l-bouton dyalna kay-fta7 window dyal Google (`authenticate()`), w kayrj3 l-ID token. L-client ID (dyal **web**) kan-st3mlouh b7al `serverClientId`: hiya li kat-khelli Google t3ti ID token li l-backend y9dr y-chekkih.
- **Web (Chrome)**: Google **ma-kay-sma7ch** l-app tbda l-sign-in mn bouton dyalha (`authenticate()` ma-kaykhdemch f web). Ghir l-bouton li **Google kat-rsmo** hiya li kat-bda. Donc f Chrome, f blast l-bouton dyalna kayban l-bouton dyal Google (kahl, "Sign in", 40 px) (`GoogleWebButton`), w kol ID token kay3tih kaymchi l l-page, li katdkhel l-user.
- `SocialLoginOutcome.cancelled`: ila l-user sedd window dyal Google, **ma-kayban ta message** (ghir l-spinner kaytw9ef).
- `make mobile-run` kay9ra `GOOGLE_CLIENT_ID` mn `.env` (wla `make mobile-run GOOGLE_CLIENT_ID=...`) w kay3tih l l-app b `--dart-define`.
- Tests: **899** (men 819). Backend: 35 (ma-tbddlch).

**Achno tsl7 (mochkil → 7all)**
1. **L-plan kan ghalat 7ta chwiya**: "google_sign_in kay3ti ID token w ntsifto" — f web ma-kaynch `authenticate()`. L-7all: l-bouton dyal Google (Google hiya li kat-rsmo).
2. **L-bouton dyal Google f web 40 px (machi 48)** w l-lugha dyal l-ktaba katb9a b9arar dyal Google (3ndi f-Chrome tbayn b l-fransiya mn 9bel ma-n-7tt `locale: en`). Ma-n9drch n-bddlhom.
3. **Google kat-7mmel script dyalha mli kat-bda l-app f web**, 7ta ila ma-kayn client ID (talab sghir l `accounts.google.com`). Jerrbt b `accounts.google.com` mmnou3: l-app kat-khdem 3adi.
4. Plugin kay-bda **mra wa7da** ghir: ila ma-bdach (ma-kayn l-net) khassk t3awd t-lanci l-app.
5. L-bouton dyal Google ma-y9drch ykoun pale wla y-wri spinner: mli kayn chi 7aja khdama, kan-7ett l-bouton dyalna (pale/spinner) f blastou, w mli tssala kayrj3 dyal Google.
6. **Kssr 3la qasd**: 46 kssra (service: clientId/serverClientId, scope, cancel, web ma-kaybdach mn bouton dyalna, plugin kay-bda mra b mra, error kay-w9ef stream, stream jdid kol mra, token khawi, sign-out kay3ti token, service dima kayn; source: Facebook kayssewl Google...; SocialLogin: cancel = failure, user kaydkhl b ghafla; widgets: bouton dyal Google mli kayn spinner, mli l-page mchghola, l-onToken l-qdim, ma-kay-tw9ef-ch mli kayzoul, 3 pages (web/phone mbddlin, token l Facebook...)). **Wa7da ma-tfshlch (W1)**: l-bouton dyal Google mli kayn spinner w l-page ba9ia 3ndha action → zedt test jdid. Daba **kolhom tfshlo**.

**Kifach tchecki**
1. `make mobile-test` (**899**) w `make mobile-analyze`.
2. **Bla client ID**: `make mobile-run` → Welcome → Google → kaydkhl Home (alice, b token dyal dev) b7al dima.
3. **B client ID dyalk** (chof l-khatawat f `plan.md` 5.1): kteb f `.env` `GOOGLE_CLIENT_ID=...`, `make backend-up`, `make mobile-run`. F Welcome w Register w Login l-bouton dyal Google daba **hiya li Google rsmat** ("Sign in"): dghat 3lih, khtar compte dyalek, w l-app kaydkhl l Home b had l-compte.

**Natija dyal t-jriba dyali**
- Chrome 7a9i9i, **bla client ID**: Welcome > Google > `POST /api/auth/social/ 200` > `/home`. Ila `accounts.google.com` mmnou3: nfs l-7aja (l-app ma-t7ssach).
- Chrome 7a9i9i, **b client ID mzywr**: Welcome, Register w Login kayban fihom l-bouton dyal Google f l-3amoud li lisar (Facebook b9a dyalna), kay-t7rrk m3a scroll, w mli ndghat 3lih tfta7 window dyal Google (jawab dyal Google howa "invalid_client", w hadchi howa l-sa7i7 l client ID mzywr).
- **App dyal release f emulator** (Android 14 m3a Google services; l-plan kay-9ol khass n-chekkiw mn release mli kan-zidou plugin): **bla client ID** → "Google sign-in is not available in this version yet."; **b client ID mzywr** → l-plugin bda, w Android sewlat Credential Manager 3la compte Google (l-emulator ma-3ndouch), w l-app 9alat "Could not start the sign-in with Google. Try again." w b9at tkhdem. Ma-kayn **ta crash** f `adb logcat`.
- **Mazal ma-t-jerrebch** (khassa wa7ed, nta): l-sign-in l-7a9i9i b client ID 7a9i9i w compte Google 7a9i9i.

---

## Mini phase 1.21: Phase 1 check (fta7 sarim) w 3lach `make mobile-emulator` ma-kaykhdemch lik

**Chno bghina**: nrja3 nchekki **Phase 1 kamla** (1.1 → 1.20) b nafs tari9a dyal 0.11: kolchi 7a9i9i. Chrome 7a9i9i + backend 7a9i9i + Mailhog 7a9i9i + telifoun (emulator) + tests. W nchouf **3lach ma-t9drch tst3mel `make mobile-emulator`**.

**Achno tchekkit (kolchi nja7)**
- **Chrome (19 check)**: Register jdid → l-email f Mailhog (code dyal 43 7arf) → Verify → Home. Reload w sedd/7ell Chrome = mazal signed in. Bla login: `/` → Welcome w `/home` → Welcome; signed in: `/login` → Home. Login s7i7 → Home, ghalat → banner. Forgot → email f Mailhog → Reset → "Password updated" → l-password jdid kaydkhl, l-9dim 401, w nfs l-code ma-ykhdemch mra tanya (400). 5 ghalat → l-6 "Too many tries. Wait a minute.". Google (token dyal dev) → Home.
- **Telifoun** (app dyal **release** f emulator): Login b alice → Home → sedd l-app w 7ellha → **Home dghya** (l-login t7fed f Keystore dyal Android). **Register jdid** → l-email f Mailhog → kteb l-code f telifoun → Home. App dyal **debug**: Google (token dyal dev) → Home.
- Welcome m3a Figma: **3.71/255** (kant 3.73): ma-tbddel walou mor 1.18, 1.19, 1.20.
- Tests: **899** (app) + **35** (backend), `analyze` w `format` nqiyin, ma-kayn ta secret f git, ma-kayn `print` wla `TODO` f `lib/`.

**Achno tl9a (mochkil → 7all)**
1. **`make mobile-emulator` kay-lanci ghir t-telifoun, ma-kay-fta7ch l-app.** F history dyal terminal dyalk, mor kol mra bdit l-telifoun, kteb `make mobile-run` **bla `DEVICE=emulator-5554`**, w hadchi kay-fta7 **Chrome** (howa l-device d-default). L-app ma-jat-ch l-telifoun abadan.
2. **Mra tanya `make mobile-emulator` w t-telifoun mazal m7loul = ma-kaydir walou.** Android kay-refd ("Running multiple emulators with the same AVD is an experimental feature"), walakin Flutter kay-khbbi had l-message w `make` kay-9ol OK. *7all*: `make mobile-emulator` daba **kay-tsna t-telifoun ykoun jahez** (wla kay-9ol "The phone is already running") w kay-9ol achno t-dir mor-ha. Zedt **`make mobile-run-phone`**: kay-lanci t-telifoun ila ma-kaynch w kay-fta7 l-app fih (b7al `make mobile-run DEVICE=emulator-5554`).
3. **L-emulator kay-t-crashi mn wa9t l-wa9t** (signal 11 f `libgfxstream_backend`, l-code dyal l-GPU): 2 mrrat l-yom (wa7da mor `adb uninstall`), w ma-9drtch n3awd n-sna3ha b rassi (jerrebt `uninstall` joj mrrat, ma-t-crashach). Ma-9drtch n-7ellha: ktebt-ha f `plan.md` 2.5 (mor-ha n9dro njerrbou `Vulkan = off`). Kol crash kaykhelli fichier ~1 GB f `/var/lib/systemd/coredump` (Linux kaymse7hom b rassou mor chwiya d-iyam).
4. **L-check "too many tries" fshel mra**, walakin **ghalat f script dyali**: l-page kat-wri l-message mra wa7da, walakin f l-accessibility tree kaybano mrrten, w script kan-9ssed mra. L-backend kay-3ti `429` s7i7 (chof l-log). Sla7t l-script w 3awdt: nja7.
5. **Nta dert `make backend-down`** (7ta Postgres w Redis tfaw) wst l-check: 3awdt `make backend-up` bach n9dr nkmml, w f l-lekhr n-dir `make backend-down` (kif tfitihom nta).
6. **Ma-lancit-ch `flutter run`** (7it howa l-amr dyalk): bnit l-app dyal debug (172 MB), tlancat b `adb install`, nfs t-tari9a dyal 0.10.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome): Register jdid, fta7 Mailhog (`http://localhost:8025`), nsekh l-code, Verify → Home.
2. `make mobile-emulator` (kay-tsna w kay-9ol "The phone is ready."), mor-ha `make mobile-run-phone` (3 dqayq f l-mra lawla).
3. 3awd `make mobile-emulator` w t-telifoun mazal m7loul: kaydir "The phone is already running".

**Natija dyal t-jriba dyali**
- Chrome: **19 / 19** (18 f l-lowla w l-check dyal "too many tries" b script m-sle7 = nja7). Backend kaybayyen kol call (register 201, verify 200, login 200/401/429, forgot 200, reset 200/400, social 200).
- Telifoun: `POST auth/login/ 200`, `GET auth/me/ 200` mor restart, `POST auth/register/ 201`, `POST auth/verify-email/ 200`, `POST auth/social/ 200`: kolhom b `Android | sdk_gphone64_x86_64`.
- `make mobile-emulator`: mn telifoun tafi → "Starting the phone ... The phone is ready." f ~8 tawani; mra tanya → "The phone is already running".
- Mor l-check: mse7t l-comptes dyal test (`phase1-chrome@...`, `phase1-phone@...`), l-emails dyalhom f Mailhog w l-counters dyal l-7add. Mazal khassk **nta** t-jerreb Google 7a9i9i b client ID dyalk (`plan.md` 5.1).

**Kelmat jdad**
- **AVD**: smiyt t-telifoun virtuel (`musicroom_pixel`).
- **core dump**: fichier kbir kaykhdmou Linux mli chi programme kay-crashi (`coredumpctl list`).
- **device (flutter)**: fin kat-tlanca l-app: `chrome` (default) wla `emulator-5554` (t-telifoun).

---

## Tbdil bin 1.21 w 2.1: knssou l-bouton dyal Facebook (decision D2)

**Chno bghina**: nta 9olti: *"remove login using facebook option from app bcz no backend exist for it"*. Daba l-app **ma-3ndhach Facebook**: Google bohdou. (Hada machi mini phase mn l-plan: hiya decision dyalk, D2.)

**Achno tbddel**
- `SocialSignIn` daba fih ghir l-bouton dyal **Google**, **350 px** 3ric (f Figma kanou joj boutonat dyal 169 px). L-block bqa **83 px** l-3oloww, donc l-pages ma-t7rrkch.
- 7aydt: `SocialProvider.facebook`, `onFacebook`, l-logo `facebook_logo.svg`, w l-partie dyal Facebook f `GoogleSocialTokenSource` (hiya daba Google bohda).
- F Welcome, Register w Login: `_signingIn` sar `bool` (kan `SocialProvider?`), w `SocialSignIn(onGoogle, isLoading)`.
- Web: l-bouton li Google katrsmo daba **3ric 350 px** w kay-kteb "Sign in with Google".
- **Backend ma-tmssch**: l-code dyal Facebook mazal fih, walakin l-app ma-kat-st3mlou-ch. Ila bghiti n7aydouh mnnou, 9olha liya.
- Tests: **892** (men 899): 7aydt l-tests dyal Facebook w beddelt l-9iyam (350 f blast 169).
- `plan.md`: D2 = *Google bohdou* (l-subject kay-9ol Facebook **wla** Google), w beddelt l-ligne dyal 2.5 ("link Google").

**Kifach tchecki**: `make mobile-run` → Welcome, Register w Login: bouton wa7ed dyal Google 3ric. Ila 3ndk client ID: l-bouton dyal Google 3ric tani.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, 390 × 930): Welcome (771), Register (617) w Login (497): l-bouton 350 × 48 f nfs l-mkan, ma-kayn "Facebook" f l-page. B client ID mzywr: l-bouton dyal Google 3ric 350 px. **12 kssra** (spinner, bouton 3ric, `facebook` rje3 f l-enum...) kolhom tfshlo test.

---

## Mini phase 2.1: Settings, l-cards l-okhra (look)

**Chno bghina**: l-page dyal **Settings** (Figma `17:49316`) fiha daba, mor l-card dyal **Server** (dert-ha f 0.8): **Linked accounts**, **Security**, **This device** w l-bouton **Log out**. Hadchi look bark: l-boutonat kaybano khdamin walakin ma-kaydiru walou (kol wa7d kay-khdem f phase dyalo: Log out 2.2, Change password 2.3, Link 2.5).

**Achno tzad**
- 3 cards jdad f `features/settings/`: `linked_accounts_card.dart`, `security_card.dart`, `device_card.dart`.
- **`StatusPill`** (`shared/widgets/status_pill.dart`): l-"pill" l-khdar (**Linked**, **Email verified**, **Connected**), 26 px 3la tool. L-card dyal Server b9at tst3mlha.
- Icon jdida: `chevron_right.svg` (l-sahm f "Change password").
- **Linked accounts** = ghir **Google** (7it knssina Facebook, D2). Google **linked**: l-pill + l-email te7t smitou; Google **ma-linkedch**: l-bouton sghir **Link**. L-page kat-wri "Link" daba, 7it l-app ma-ta3rfch (l-backend ghadi y3ti `linked_providers` f 2.4, w 2.5 kay9raha).
- **Security**: "Change password" m3a sahm + pill "Email verified" (dima s7i7a: ma-kay-dkhl 7ta wa7ed bla email mverifié).
- **This device**: Platform / Device / App version. **L-9iyam hna dyal Figma bark** (Android, Pixel 8, 1.0.0): f 2.2 kan-7ottou l-9iyam l-7a9i9iya.
- **Log out** = l-bouton "danger" (350 × 52) m3a sahm.
- Tests: **921** (men 892). L-card dyal Server b9at b nfs l-tests.

**Achno tsl7 (mochkil → 7all)**
1. L-ligne "Change password" f Figma **22 px** (sghira 3la sbe3). Zedt **44 px** dyal tap-area, w n9set 11 px mn l-fra8 (16) foug w te7t, bach l-ktaba tb9a f nfs l-blasa dyal Figma.
2. **L-card dyal Server 48 px a7wel mn Figma** (zedna "Use default" w "Save"): l-note dyal 0.11 kant katqol 16, ghalta. S77t-ha.
3. **L-ktaba f Chrome ghlida chwiya mn Figma** (ratio ~1.4 f l-9iyam l-sghira, 1.17 f l-ktaba tqila): chrito b 6 textat, **kolhom** b nafs l-nisba, donc hiya tari9at Flutter ki-rsm l-ktaba, machi l-wazn.
4. **Kssr 3la qasd**: 25 kssra (pill 12 px, l-icon 6 px, mchi mdawr, l-card l-gadim linked/not linked, sahm l-lisar, 22 px bla tap-area, l-9iya dyal l-device 3la lisar, l-cards 12 px, Log out bla sahm...). **2** ma-tfshlouch f l-lowl: (a) l-card linked/not-linked mbdlin → zedt test, (b) l-9ima 3la lisar kant ghir t-tst l-"box" machi l-ktaba → daba kan9is l-ktaba nafsha.
5. L-Figma frame kan-7sbou b `y` b 64 px na9sa (l-top bar): 7it l-positions f l-dump relatives l-"Content". Sla7t l-9iyas.

**Kifach tchecki**
1. `make mobile-run` → Profile → Settings (wla `/settings`): chouf l-4 cards w Log out. Scroll l-te7t.
2. `/dev`: l-card dyal Linked accounts b joj looks.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i 390 px, m9arn m3a Figma): Security **1.4**/255, This device **2.4**, Log out **1.3**, l-card dyal Google "linked" **1.8** (f `/dev`), top bar 3.4. L-bouton "Link" b9a b 1 px sghir (3ric l-ktaba).

**Kelmat jdad**
- **pill**: label sghir mdawr (b7al "Linked").
- **tap area**: l-mnta9a li kat-tssta9bal l-sbe3 (khassha tkoun 44 px 3la l-a9all).

---

## Mini phase 2.2: Settings, l-9iyam dyal t-telifoun w Log out

**Chno bghina**: (1) l-card **This device** twri **l-9iyam l-7a9i9iya** (machi dyal Figma). (2) L-bouton **Log out** ykhdem 7a9i9a: ygol l-backend "7bs had l-login", y-nssa Google, ymsa7 l-login mn t-telifoun w yzidk l **Welcome**.

**Achno tzad**
- `lib/data/log_out.dart` (jdid): l-classe **`LogOut`** w `logOutProvider`. Kat-rje3 `done` (l-backend 7bs l-token) wla `onlyHere` (l-login tmsa7 ghir f t-telifoun).
- `AuthRepository.logout(refreshToken:)` = `POST auth/logout/` b `{refresh}` (l-Bearer kay-7ettou l-interceptor).
- `AuthController.session` (kay9ra l-login l-7ali) w `GoogleSignInService.signOut()` (bach Google ma-ytfakkarch l-compte).
- **This device** kay9ra `clientInfoProvider.headers`: **nafs l-9iyam li kan-sifto l-backend** (mnaddfin), donc l-card w l-audit log dima b nafs l-kalam.
- **Log out**: spinner mli kat-khdem, w joj taps f nafs l-wa9t = tap wa7da.
- Tests: **950** (men 921): 29 jdad, 15 menhom l `LogOut` b rassha.

**Kifach khdam Log out** (b t-tartib)
1. Kay9ra l-login l-7ali (access + refresh token).
2. Kay-sift `POST auth/logout/` m3a l-refresh token: l-backend kay-7ettou f **black list**, w b7akka ma-ymkn l-7ad ysna3 access token jdid bih.
3. Ila l-access token kan qdim, l-interceptor kay-jeddou f t-triq (w l-backend kay-7bs l-refresh token li sifetna, 7it kay-7bs l-qdim mli kay3ti jdid): hna kan-3awdo n-siftou b l-refresh token **jdid**.
4. Ila l-backend 9al **400** (l-token mat deja) wla **401** (l-login kolo mat): mzyan, ma-b9a walou n-7bsou.
5. Ila l-mochkil chi 7aja okhra (ma-kayn internet, 500...): `onlyHere`. Kan-mse7o l-login mn t-telifoun w kan-wriw snack bar: *"Logged out on this phone only: the server could not be told."* (l-token l-9dim mazal khdam 7ta 7 iyam f l-server, donc khssna n9olo l-user l-7a9i9a.)
6. Google: `signOut()` b **3 tawani max** (ila Google tqil, ma-n-7bssouch l-user).
7. **Dima** kan-mse7o l-login mn t-telifoun (7ta ila kolchi fshl): wa7ed li dghat **Log out** ma-khassou ybqa dakhel bsbb internet.
8. Kan-mchiw l **Welcome** b `router.go`, 7it **Settings maftou7a l kolchi** (l-user bla login ymken ybddel l-adresse dyal server), donc l-router ma-kay-tle3-ch mnha wa7ed.

**Achno tsl7 (mochkil → 7all)**
1. **Kssra wa7da ma-tfshlch f l-lowl**: joj rows f l-card (*Platform* w *Device*) mbdlin. L-test kan ghir y9ra l-9iyam, daba kay-chouf **fin** kol row. (Joj kssrat okhra ma-kanoch s7a7: l-code ma-kan-ch kay-t-compila, 3awdthom b tari9a okhra w tfshlo.) Natija: **24 mn 24** tfshlo.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b `alice@42.fr` / `<SEED_USER_PASSWORD>`.
2. Mchi l `/settings`: **This device** = Platform *Web*, Device *Chrome on ...*, App version *0.1.0*.
3. Dghet **Log out**: katwlli f **Welcome**. Fta7 `/home`: kayrdd lik l Welcome.
4. Bach tchouf 7alat "l-server ma-3rfch": tfi l-backend (`docker stop musicroom_backend`), dkhl, w dghet **Log out**: Welcome + snack bar. (Mor-ha: `docker start musicroom_backend`.)

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **24 mn 24**):
- L-card: *Web* / *Chrome on Linux x86_64* / *0.1.0* = nafs l-9iyam li kayn f audit log dyal backend.
- **Log out**: Welcome; l-black list mn 7 l **8**; `POST auth/refresh/` b l-token l-9dim → **401 "Token is blacklisted"**; `/home` mor Log out → Welcome; f storage dyal l-browser ma-b9ach l-access w l-refresh.
- **L-backend mtfi**: Welcome + snack bar; l-black list ma-tzadch (8 → 8); l-refresh token mazal khdam (**200**): hada howa 3lach l-snack bar khassou y9ol l-7a9i9a.
- Audit log: `POST /api/auth/logout/ 200 | Web | Chrome on Linux x86_64`.

**Mazal ma-jarrebnach**: sign-out dyal Google b compte 7a9i9i (khassk client ID, nafs l-7ala dyal 1.20). L-code dyalo 3ndo tests (Google tqil, Google fshl, w ma-kaynch Google).

**Kelmat jdad**
- **black list**: lista dyal tokens li l-backend ma-ba9ich y9blhom (mor Log out).
- **best effort (7sab l-jehd)**: n-jerrbo, w ila ma-tsala7ch ma-n-wa9fo-ch l-khidma (b7al Google hna).

---

## Mini phase 2.3: Change password (sheet)

**Chno bghina**: mli tdghat 3la **Change password** f Settings (card dyal Security), kat-tl3 **sheet** mn te7t (Figma `17:49383`): 3 champs (**Current password**, **New password**, **Confirm new password**) w l-bouton **Update password**, li kay-sift `POST auth/change-password/`.

**Achno tzad**
- `shared/widgets/app_bottom_sheet.dart` (jdid): **`AppBottomSheet`** = l-hayakel dyal ay sheet (l-ma9bad sghir, top bar b sahm li kay-nzl, w l-contenu) w `showAppBottomSheet(...)` li kay-fta7ha. L-sheet **kaybqa b tool dyal l-contenu walakin 644 px 3la l-a9all** (Figma: min height 644). Ila l-ecran sghir wla l-clavier mftou7, kay-wqf f l-blasa li 3ndo w l-contenu kay-scrolli.
- `AppTheme.bottomSheetTheme`: lon dyal l-carte, zwaya dyal 24 mn foug, bla dil, w l-page li mn wra-h mghtya b `overlay/dimmed` (60%).
- `features/settings/change_password_sheet.dart` (jdid): l-formulaire. L-bouton **pale** hta l-3 qiyam ykounou mzyanin (nafs 9awa3id dyal Reset password: l-password jdid 8 7orouf w t-tani nafs-ou). L-message kayban ghir mli l-user kaykhrj mn l-champ.
- `AuthRepository.changePassword(...)` w 9a3ida jdida `currentPasswordError` ("Write your current password.").
- `AppTopBar` daba kay9bl **sahm khor** (`backIconAsset`, `backLabel`): `chevron_down.svg`, smito *Close*.
- Settings: l-ligne "Change password" kat-fta7 l-sheet; mli kayjbd l-password, kayban snack bar **"Password updated."**.
- Tests: **1013** (men 950): 63 jdad.

**Kifach khdam**
1. L-user kay-ktb 3 qiyam w kay-dghet **Update password**.
2. L-app kat-sift `{old_password, new_password}` m3a l-Bearer. L-backend kay-chouf wach l-password l-7ali s7i7.
3. **S7i7**: l-sheet kay-tsed (m3a `true`), Settings kat-wri snack bar, w l-user **kay-b9a dakhel** (nafs tokens).
4. **L-password l-7ali ghalat**: l-backend kay-9ol `400 {"error": "Incorrect current password."}` → l-message kayban te7t l-champ lowl, w l-sheet kay-b9a m3a dak li ktbti.
5. Mochkil okhr (ma-kayn internet, 500, l-login mat): **banner** bin l-champs w l-bouton.
6. Mli kantsnaw l-jawab: spinner, l-champs pale, tap tani ma-kay-sift walou, w sahm / l-page l-mdlma / back dyal telifoun ma-kaysdouch l-sheet. (Swipe l-te7t kay9dr ysed-ha: l-jawab kayt-7aydd.)
7. L-bouton dyal profile (foug lymen) kay-fta7 l-Profile.

**Achno tsl7 (mochkil → 7all)**
Mn 65 kssra 3la qasd, **4 ma-tfshlouch f l-lowl**:
1. Kan-sift l-password t-tani bdl l-jdid (l-test kan-ysta3ml 2 qiyam mtsawyin) → zedt test b spaces mkhtalfin.
2. Banner mn no3 khor ("warning") → zedt test 3la no3 l-banner.
3. Champ kayban message-ou mli l-curseur kaydkhl (machi mli kaykhrj) → zedt test: mli l-curseur f l-champ, ma-kayn message.
4. `Navigator.pop()` 9bl `go(profile)`: go_router kay-7yd l-sheet bo7do, donc l-ligne ma-kanch khdama (kssra "équivalente") → 7aydtha.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b alice. Settings → Security → **Change password**.
2. Ktb `wrong` f Current → **Incorrect current password.** te7t l-champ.
3. Ktb `<SEED_USER_PASSWORD>` + password jdid (8 7orouf) mrratayn → **Update password**: l-sheet kaytsed w kayban **Password updated.**
4. Log out, w dkhl b l-password jdid. (Ma-nsach tdir Change password mra okhra bach trje3 `<SEED_USER_PASSWORD>`.)

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **25 mn 25**): l-sheet m9arn m3a Figma **2.1**/255 (foug l-bouton), l-bouton active **1.0**, top bar **4.3** (nafs 1 px dyal l-titres + l-ktaba Flutter tqila). Ghalat → l-message; s7i7 → "Password updated.", l-login b9a; l-password l-9dim **401**, l-jdid dkhl; w rje3t l-password dyal alice kima kan.

**Mochkil jdid li l9it (G19)**: mli kat-bddl l-password, l-backend **ma-kay-7bs 7ta login okhr**: l-login li kan 9bl b9a khdam (jarrabt: `refresh` b l-token l-9dim 3ta **200**). Ya3ni ila tsraq lik telifoun w bddlti l-password, dak t-telifoun mazal dakhel. Zedtha f `plan.md` (G19) w ma-bddltch l-backend: l9arar dyalk.

**Kelmat jdad**
- **bottom sheet**: l-ecran li kaytl3 mn te7t w kayt-7ett foug l-page.
- **dimmed**: l-page li mn wra-h kat-bqa mdlma (60%).
- **`PopScope`**: kay-9ol l-Flutter wach had l-page y9dr ytsed b sahm/back wla la.
- **min height / hug**: kaybqa b tool dyal l-contenu walakin ma-ykounch a9all mn 644.

---

## Mini phase 2.4: [BACKEND] `linked_providers` f `auth/me/` (G16)

**Chno bghina**: Settings khassha t-3ref wach Google **linked** wla la (bach t-wri "Linked" wla l-bouton "Link"). Ma-kan-ch hadchi f l-backend (gap G16). Daba `GET auth/me/` kay-wri **lista dyal l-comptes li mrbou6in**.

**Achno tbddel** (backend, `apps/authentication/serializers.py`)
- `UserSummarySerializer` zad fih champ **`linked_providers`**: lista dyal smiyat dyal l-providers, **kol wa7ed mra wa7da**, **b tartib alphabétique**. Mataln `["google"]`, wla `[]` ila ma-3ndou walou, wla `["facebook", "google"]`.
- Hada l-serializer homa li kay-st3mlou **kolchi** (register, verify-email, login, social, me), donc l-champ kayn f **kol jawab** fih l-user. L-muhim l 2.5: `POST auth/social/` **m3a Bearer** (rabt Google) kay-rje3 `user.linked_providers` jdid, donc l-app ma-khassha-ch t-3awd `GET auth/me/`.
- Query wa7da zayda (`user.social_accounts`). Ma-kayn-ch migration.
- Tests: **10 jdad** f `test_linked_providers.py` (w **45** f l-backend kolo): bla compte → `[]`; google → `["google"]`; 2 google + facebook → `["facebook", "google"]` (mra mra, b tartib); compte dyal chi wa7ed akhor ma-kaybanch; l-champs l-okhra mazal kaynin; `me` b la login mazal 401; jawab dyal link; awal sign-in b Google; jawab dyal login; query wa7da.

**Kifach tchecki**
1. `make backend-up`, w `make backend-test` → **45 tests OK**.
2. Dkhl b alice (Swagger `http://localhost:8000/api/docs/` → `POST /api/auth/login/`), copy l-`access`, w f **Authorize** dkhlo. `GET /api/auth/me/` → `"linked_providers": []`.
3. `POST /api/auth/social/` b `{"provider": "google", "token": "dev-google-token:alice@42.fr"}` (l-dev token kaykhdem ghir f `DEBUG=True`): l-jawab fih `"linked_providers": ["google"]`; `GET /api/auth/me/` kayqol nafs-ha.

**Natija dyal t-jriba dyali** (backend 7a9i9i, **14 mn 14**): alice `[]` → mor l-link `["google"]` (f jawab dyal link, f `me`, w f login mor-ha); l-link mra tanya kayqol "already linked" w ma-kaybddl walou; bob ma-kaychouf walou; `me` b la login 401. **8 kssrat 3la qasd, kolhom tfshlo test** (wa7da kant "mutant" ma-ytsta3mlch: set mqlouba mn l-awal kayb9a f tartib s7i7 b l-hadha; bddltha b tartib ghalat dima). L-comptes li dert f t-jriba tm7aw.

**7aja khass t-3ref (l 2.5)**: l-lista fiha **ghir smiyat**. L-backend ma-kay7fedch l-email dyal compte dyal Google (`SocialAccount` fih ghir `provider` w `provider_user_id`), donc l-card "Linked" **ma-t9drch twri l-email dyal Google** li Figma kaydirou te7t l-ism. F 2.5 kan-qrrou: nwriw l-email dyal l-user (howa howa ila dkhl b Google) wla ma-nwriw walou.

**Kelmat jdad**
- **serializer**: l-class li kat-7wwel l-objet dyal DB l JSON (hna: l-user).
- **`SerializerMethodField`**: champ f l-JSON li l-9ima dyalo katt7seb b fonction (`get_linked_providers`).
- **mutant**: kssra 3la qasd li kankhdmou b-ha bach nchoufo wach l-tests kaytfshlo.

---

## Mini phase 2.6: Profile, l-jiha l-foqiya (look)

**Chno 9olti**: *"The Google sign-in feature is not yet enabled in the backend. so skip it and go 2.6"*. Donc **2.5 (Link Google) tfat** 7ta y-khdem Google f l-backend, w dert **2.6**.

**Chno bghina**: l-tab **Profile** (Figma `1:1569`) daba kaybqa fiha l-jiha l-foqiya: l-header, l-carte dyal l-user (tswira, smiya, boutonat), l-3onwan "Information Access Layers" w l-carte **Public Information** (bio w genres). Hadchi **look** bark: l-ma3loumat **dyal Figma** (smiya "Maya Lin"...) l-7ed ma-nkhdmou **2.8** (hna ghadi njibou l-ma3loumat l-7a9i9iya).

**Achno tzad**
- `shared/widgets/app_header.dart`: **`AppHeader`** = foug dyal tab (Music Room b nou9ta khadra, smiyt s-safha te7tha, w tswira sghira f lymen). Awal safha kat-st3mlou, w Home / Events / Playlists ghadi y-st3mlouh mor-ha.
- `app_avatar.dart` (tswira mdawra, w ila ma-kaynach tswira kat-ban chakhs sghir), `genre_chip.dart` (l-"chips" dyal l-genres), w noo3 jdid dyal `SecondaryButton`: **`compact`** (40 px, zwaya 8, dil khfif).
- `features/profile/`: `profile_page.dart`, `profile_persona_card.dart` (l-carte), `profile_avatar.dart` (tswira kbira b 7alqa w check khder), `public_information_card.dart`, w `profile_sample.dart` (l-ma3loumat dyal Figma, kay-bqaw hta 2.8).
- **Boutoun dyal l-engrenage (gear)** f foug lymen: kay-fta7 **Settings**. 9bl kan "Settings" text mo2a99at f l-placeholder; daba hadchi howa **l-tari9 l-wa7id** l Settings.
- 6 icons jdad mn Figma (globe, eye sghira, pencil, shield, gear, check sghir) w 2 tswar mithal.
- Tests: **1085** (men 1013): 72 jdad.

**Achno 7ayydna** (l-backend ma-3ndouch ma3loumat 3lihom, `plan.md` 5.10): bouton **Share**, "Brooklyn Node Active", icon dyal cast, `@handle` w "Joined Brooklyn Sound Collective", **Premium Member**, w l-3 arqam (Rooms Hosted, Shared Crates, **Followers**). Ma-khallinach "tqoub": l-boutonat salou te7t smiya, w l-carte 9sar (222 px, f Figma 274).

**Achno tsl7 (mochkil → 7all)**
1. **L-gear kan kbir f telifoun mn Android** (48 px 3wad 40) w kan-dfa3 kol l-safha 8 px l-te7t. Chrome ma-kayban-ch (kan-khdem ghir f web). L-test li khdam b "Android" kchf-ha. L-7all: `tapTargetSize: shrinkWrap`.
2. Boutonat "Edit Profile" w "Privacy Controls" f-lowl kano **pale** w "Privacy Cont…" mqtou3 (padding 16 kbir 3la nsf carte 155 px). Daba padding 8 w kaybanou nichan.
3. L-header kan-st3mel tswira wa7da, w Figma 3ndha tswira okhra (l-wjh a9rb): jebt tswira tanya.
4. Mn 96 kssra 3la qasd, **4 ma-tfshlouch f l-lowl**: lon dyal l-murabba3 dyal l-globe, lon cyan dyal l-3onwan s-sghir, tswira dyal l-carte (t9dr t-tbddl b s-sghira bla ma ytfshl chi test), w 3rd dyal l-3onwan. Zedt test l kol wa7da w daba kolhom tfshlo.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b alice, w kli9 3la tab **Profile**.
2. Qarn m3a Figma `1:1569` (foug bark): header, gear, carte b tswira, "Information Access Layers", **Public Information** b bio w 4 chips.
3. Dghet l-gear → **Settings** kaytl3. Back → Profile.
4. Dghet **Edit Profile**: ma-kayt-dir walou (hta 2.9).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, 390 px, m9arn m3a Figma): **14 sandou9 kolhom f blasthom b < 0.2 px** (header, check, smiya, l-3onwan, l-carte w ktabtha, l-chips). L-fra9 dyal s-sora: header 2.1, gear 1.5, foug dyal l-carte 1.6 (mn 255); l-ktaba l-ktar (bio) 7.5 7it l-ktaba dyal Flutter f browser tqila chwiya (b7al 2.1); l-boutonat 10.8 7it homa **3rad bzaf** (nsf-nsf, b-ma ykounou f Figma 7ssb l-ktaba).

**Kelmat jdad**
- **placeholder / sample data**: ma3loumat mzywra (dyal Figma) li kat-t3awd mor-ha b l-7a9i9iya.
- **hug (shrinkWrap)**: l-element kaybqa b 7jm dyal l-contenu bark.
- **tap target**: l-mnta9a li kat-tssta9bal l-sbe3; Material kay-7ettha 48 px 3la telifoun.

---

## Mini phase 2.7: Profile, Friends-Only w Private Vault (look)

**Chno bghina**: ntmmo l-page dyal **Profile** b l-carte tanya (**Friends-Only Circle**) w t-talta (**Private Vault**), 7ssb Figma `1:1569`. L-3 cartat homa l-3 tbaqat dyal l-subject: **Public** (kolchi), **Friends only** (ghir s-sa7ab l-m9bloin), **Private** (ghir nta). Hadchi **look** bark (l-ktaba dyal Figma/mithal), 7ta 2.8.

**Achno tzad**
- `profile_layer_card.dart`: **l-hayakel l-mchtarak** dyal l-3 cartat: l-carte (lon `surfaceChip`, zwaya 12, dil), s-satr l-foqani (icon f murabba3, titre, satr sghir, **pill**) w l-ajza2 te7tou (8 px binathom). Fih `LayerPill` (l-pill) w `ProfileTextBox` (l-sandou9 l-kha9i li fih l-ktaba). **Public Information** twelt 3la had l-hayakel.
- `friends_only_card.dart` w `private_vault_card.dart` (l-carte l-khdra w l-carte l-cyan).
- 4 icons jdad mn Figma (users, lock sghira, vault, mail sghira) w **2 alwan khodr jdad** f `AppColors` (`surfaceSuccessDeep` #284F2A w `textSuccessSoft` #94C091): f Figma homa 9iyam 3adiya, machi variables.
- L-ma3loumat dyal Figma (mithal) hta 2.8.
- Tests: **1117** (men 1085): 32 jdad.

**Achno 7ayydna** (l-backend ma-3ndouch ma3loumat 3lihom): l-**salles dyal listening l-akhira** w "Live Synced", **radar** (switch), l-**devices** (Sonos...) w rabit "Manage Delegated Control", w bouton **Verify**.

**Achno bddlna 3la Figma (3lach)**
1. F l-sandou9 l-kha9i dyal **Friends-Only** 7ottina l-**ktaba dyal tbqa** (`friends_only_bio`) b 7al sandou9 dyal l-bio l-3am, 7it l-lista dyal l-salles ma-3ndouch l-backend.
2. F **Private Vault** 7ottina l-**notes** (`private_notes`) f blast l-devices.
3. S-satr s-sghir dyal Private Vault kan "Hardware routes & authenticated credentials" (kay-wa3ed b l-devices): bddlnah "**Private notes & account security**".
4. Bouton **Verify** twel pill khder **Verified**: wa7ed b email ma-mverifiéch ma-ydkhl-ch, donc l-bouton ma-kayban-ch.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl, w kli9 3la **Profile**. Scroll l-te7t.
2. Chouf **Friends-Only Circle** (pill khder "Friends Only") w **Private Vault** (pill cyan "Private · Only you") b l-ktaba w l-email `m***@studio.cc` m3a "Verified".
3. Qarn m3a Figma `1:1569`.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Figma, **24 mn 24**): f kol carte l-titre, s-satr s-sghir, l-pill w l-labels f blasthom (< 1.5 px). L-fra9 dyal s-sora: header dyal Friends 5.9 / 255, Private 10 (7it s-satr s-sghir bddlnah), satr l-email 8.7 (l-ktaba tqila chwiya + pill blast l-bouton). **53 kssra 3la qasd**, wa7da ma-tfshlch f l-lowl (lon l-icon sghira dyal mail) w zedt lha test.

**7aja jdida li l9it (C7)**: `make backend-up` **3awd bna** l-image dyal l-backend (l-cache dyal Docker t7ayyd) w `requirements.txt` ma-3ndouch l-versions (`>=`), donc pip jib **l-jdid** (Django 5.1.15, DRF 3.17.2, redis 8.1.0...). L-45 test dyal l-backend ba9yin khdamin, walakin yawm okhor l-bina' y9dr y-kssr l-backend. Zedtha f `plan.md` (C7): n-thabbtou l-versions 9bl l-demo?

**Kelmat jdad**
- **layer (tbqa)**: wa7da mn l-3 tbaqat dyal l-profile (public, friends only, private).
- **pill**: label sghir mdawr (b icon w ktaba).
- **frame mchtarak**: widget wa7ed kat-st3mlou bzaf dyal cartat (hna `ProfileLayerCard`).

---

## Mini phase 2.8: Profile live (`GET users/me/`)

**Chno bghina**: l-tab **Profile** daba kay-wri l-profile **l-7a9i9i** dyal l-user mn l-backend (mashi "Maya Lin" dyal Figma). Mli kay-t-7ml: **spinner**. Ila l-backend mtfi: **error** m3a **Try again**. Alice twri l-bio w l-genres dyalha l-7a9i9iyin.

**Achno tzad**
- `lib/data/my_profile.dart`: **`MyProfile`** (id, email, smiya, tswira, l-3 ktaba w l-genres). `MyProfile.fromAnswer` **7dr**: ktaba `null` = ktaba khawya, 9ima b no3 ghalat kat-tt-jahal, genres ghir smiyat s7a7, w jawab bla `id` wla `email` machi profile.
- `profile_repository.dart` (`GET users/me/`), `my_profile_controller.dart` (**`myProfileProvider`**: loading / data / error, w `reload()` l "Try again") w `core/format/mask_email.dart` (`alice@42.fr` → `a***@42.fr`).
- L-page: l-**gear** kay-b9a f l-7alat l-3 (7it ila l-address dyal l-server ghalat, kay-t-s77 f Settings).
- L-profile kay-t-7ml mra wa7da w kay-b9a f l-memoire (ila bddlti tab ma-kay3awdch). Kay-t-7ml mn jdid ila **tbddl chkoun dakhel** (log out + log in b wa7ed akhor: profile dyal l-lowl **ma-kayban-ch** l t-tani) wla ila tbddl **address dyal l-server**. Token jdid (nfs l-user) ma-kay3awdch.
- Tswira: `NetworkImage(avatar_url)`; ila ma-kaynch wla ma-t7mlch → chakhs sghir (`errorBuilder`).
- Msa7t l-ma3loumat l-mzywra (`ProfileSample` w tswirtin).
- Tests: **1170** (men 1117): 53 jdad. L-`FakeAuthBackend` daba kay-jawb `GET users/me/`.

**Achno tsl7 (mochkil → 7all)**
1. **Riverpod 3 kay-3awd bidou** (10 mrrat, b wa9t kay-zid: 200ms, 400ms...) ila fshl provider. Hna ma-bghinach: ila l-backend mtfi, l-user kaychouf spinner nsf d-d9i9a! 7ayydt dakchi b `retry: (retryCount, error) => null` (9a3ida jdida 15 f `plan.md` 4.4). L-test li kay-chouf "wa7da" kchf-ha (kan-3a9 5 calls).
2. 3 tests dyal token kano kay-st3mlou `users/me/` ka path 3adi: bddlt-hom l `things/` 7it daba l-fake kay-jawb l-profile.
3. Wa7da mn 46 kssra ma-tfshlch (lon cyan dyal l-spinner) → zedt test.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b `alice@42.fr`, w kli9 3la **Profile**: "Alice Wonder", l-bio dyalha, l-genres (Electronic, Synthwave, French Touch), l-email `a***@42.fr`.
2. Tfi l-backend (`docker stop musicroom_backend`), w 3awd t-7ml l-page (F5): **error** + "Try again". Dghet **Try again** (mazal mtfi): error mra okhra.
3. Chghl l-backend (`docker start musicroom_backend`), w dghet **Try again**: l-profile jat.
4. Log out, w dkhl b `bob@42.fr`: l-profile dyalo bohdo.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **30 mn 30**): alice, error b l-backend mtfi (b l-jomla dyal l-app: "Can't reach the server..."), Try again b l-backend mtfi → error, Try again b l-backend m3awd → profile, bob → profile dyalo w walou dyal alice. L-audit log: `GET /api/users/me/ 200`.

**Kelmat jdad**
- **`AsyncNotifier` w `AsyncValue`**: l-9ima li kay-7mlha provider mn l-backend: `loading` / `data` / `error`.
- **retry automatique (Riverpod 3)**: provider li fshl kayt-3awd bidou; hna mtfi.
- **masked email**: email b walou f l-west (`a***@42.fr`).

---

## Mini phase 2.9: Edit profile (l-look)

**Chno bghina**: page jdida **Edit profile** (`/profile/edit`) li kat-t-fta7 mn l-bouton **Edit Profile** wla **Privacy Controls** dyal tab Profile. Kat-wri: tswira, **Avatar link**, **Display name**, **Email** (m9fol b cadenas: ma-kayt-bdl-ch), l-3 cards dyal l-privacy (**Public information**, **Friends-only circle**, **Private vault**) w l-genres (chips m3a "x", l-bouton **+ Add genre** w **Suggestions**). Hada **l-look bark**: l-boutonat **Save** (foq) w **Save changes** (te7t) kay-bano mfa3lin walakin **ma-kay-dirou walou** (7ta 2.10).

**Achno tzad**
- `edit_profile_page.dart` (l-page: kat-qra `myProfileProvider`, ya3ni l-profile li t-7ml f tab Profile, donc ma-kat-sift-ch call jdid l-backend; ila l-page t-fta7t b l-address (F5) w l-profile ma-kaynch, kat-7mlo hiya: spinner wla error m3a Try again), `edit_profile_form.dart` (l-form), `edit_layer_card.dart` (l-carte b l-icon w l-pill w l-titre) w `genre_editor.dart` (l-genres).
- Shared widgets jdad: **`TopBarTextAction`** (kelma "Save" b cyan f l-top bar), **`DashedButton`** (bouton b khat mqt3: `+ Add genre`), w **`AppTextField`** daba kay-3rf **text area** (men 3 l 6 stoura, kay-kber m3a l-ktaba) w **`isLocked`** (cadenas: kay-wri l-text walakin ma-kayt-bdl-ch).
- 7 icons jdad f `assets/icons/`.
- Counter `103 / 300`: l-7add (300) **dyal t-telifoun**, l-backend ma-3ndouch 7add.
- **Suggestions**: 6 genres tabtin (House, Jazz, Lo-Fi, Synthwave, Hip-Hop, Techno); li 3ndk deja ma-kay-bano-ch (kbira wla sghira ma-kay-hemmch).
- Tests: **1290** (men 1170): 120 jdad.

**Achno tsl7 (mochkil → 7all)**
1. Genre b smiya twila bzaf kan-khrrej l-pill mn l-7dud (**overflow**): daba l-ktaba kat-sali b `…`.
2. L-khat l-mqt3 dyal `+ Add genre` kan-3ndo **dash wa7ed 3la 9ddin** f l-blasa fin kay-tlaqa tarafin dyal l-khat: daba l-dashes kay-dkhlo b 3adad s7i7 (84 dash dyal 4 px).
3. `+ Add genre` kan-ban **bahet (40%)** 7it ma-3ndouch action: daba l-form kat3tih action khawya (`() {}`) bach y-ban b7al Figma; f 2.10 kat-tji l-7a9i9iya.
4. Test li kay-bda l-app joj mrrat f test wa7ed kay-bqa f l-address l-lowla: dert test l kol bouton.
5. **16 kssra ma-tfshlch (mn 191)**: 3 mnhom **ma-kay-bddlo walou** (7aydt had s-stoura mn l-code: `readOnly` li l-text field kay-dirha b rasso, `opaque` li l-chip l-mdawr 3ndo deja, w l-"home line" li `SafeArea` kat-zidha deja), w 13 zdt lihom test. 3awdt 32 kssra (had 13 + jirankom): **kolhom tfshlo**.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b `alice@42.fr` w kli9 3la **Profile**, mor-ha 3la **Edit Profile** (wla **Privacy Controls**, nfs l-page).
2. Chouf: l-top bar b **Save** 3la limin, l-email m9fol ("You cannot change your email."), l-3 cards, l-genres (Electronic, Synthwave, French Touch) w **Suggestions** (bla Synthwave 7it 3ndha).
3. Kteb f **Public bio**: l-counter kay-t-bddl (`N / 300`). Kteb f l-email: ma-kay-t-bddl walou.
4. Dghet **Save** w **Save changes**: walou ma-kay-wqa3 (l-mazal 2.10). Dghet 3la s-sahm: kat-rje3 l Profile.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **73 mn 73**): 3titi l-compte dyal alice l-ma3loumat dyal Figma (b `PATCH`) w rje3tha l-7alha f l-lekher; l-boutonat f amakinhom dyal Figma, w t-tswira kamla (bla l-photo) kat-khtalf 3la Figma b **2.3 mn 255** (7aja ma-kat-tchoufhach); l-khat l-mqt3 3ndo nfs l-period (8), l-lon w l-ghlada dyal Figma; l-app ma-sift-ch ta `PATCH`.

**Kelmat jdad**
- **text area**: champ b bzaf d-stoura (Public bio) mashi stor wa7ed.
- **locked field (`isLocked`)**: champ kay-wri l-9ima walakin ma-kayt-bdl-ch (l-email).
- **dashed (khat mqt3)**: khat mkoun mn "dash" w "fra8" (4 px w 4 px).
- **SafeArea**: widget li kay-khlli l-contenu b3id 3la l-notch w 3la l-khat dyal l-home dyal telifoun.
- **mutant li ma-kay-bddl walou**: kssra f l-code li l-app kat-bqa kat-khdem b7al-ha; f hadchi l-code kan-7aydo s-stoura.
- **stub (`() {}`)**: action khawya, bach l-bouton y-ban mfa3al 7ta l-khdma t-ji.

---

## Mini phase 2.10: Edit profile live (`PATCH users/me/`)

**Chno bghina**: l-bouton **Save** (foq) w **Save changes** (te7t) daba kay-**siftou** l-ma3loumat l-jdida l-backend, w l-Profile kay-wri-hom. L-email ma-kayt-bdl-ch.

**Achno tzad**
- Mli kat-dghet **Save**: 1) kay-tchecki l-2 chamoup li 3ndhom qa3ida (**Display name**: mektoub w 150 7arf bzaf; **Avatar link**: khawi mzyan, wla `http://` / `https://`): champ ghalat kay-wri l-message dyalo w l-curseur kay-dkhl fih; 2) kay-sift **ghir li tbddl** (`PATCH users/me/`): l-ktaba bla fra8at f l-lowl w f l-lekher, tswira mms7a = `null`, w l-email **abadan**; 3) l-backend kay-jawb b l-profile kamel w l-app kay-7fdo, donc l-Profile kay-wri l-jdid **bla GET jdid**, w kay-ban **"Profile saved."** w kay-fta7 tab Profile.
- Ila ma-tbddl walou: ma-kayt-sift walou w kay-rje3 l Profile.
- Ila l-backend refuza champ (**400**): l-message dyalo kayban te7t l-champ. Chi mochkil akhor (ma-kayn internet, server khrab): **banner** fouq l-bouton l-kbir.
- Mli kat-sift: l-bouton l-kbir fih **spinner**, **Save** (foq) w l-chamoup bahtin, w s-sahm w l-genres w `+ Add genre` kay-stannaw.
- **Genres b s7i7**: tap 3la genre = kayt-7yd; tap 3la suggestion = kayt-zad f l-lekher; `+ Add genre` kay-fta7 sheet sghira (`AddGenreSheet`): champ "Genre name", w l-bouton bahet 7ta tkoun l-smiya mzyana (mektouba, 30 7arf bzaf, w ma-3ndkch-ha deja).
- Tests: **1383** (men 1290): 93 jdad.

**Achno tsl7 (mochkil → 7all)**
1. **Bug 7a9i9i (9dim men 2.8), l9aah test**: ila chi wa7ed 3mel log out w wa7ed akhor dkhl, jawab mt2khkhr (mn "Try again" wla Save dyal l-lowl) kan y9dr y-7ett l-profile dyal l-lowl 3and t-tani, 7it `ref.mounted` kay-b9a `true` mli l-provider kay-t-bna mn jdid. Daba l-controller kay-7seb mrrat l-`build` w kol call kay-7ayd jawabo ila l-3adad tbddl (9a3ida jdida 16 f `plan.md` 4.4). Hadchi sla7 `reload()` dyal 2.8 tani.
2. `displayNameError` daba kay-refuza aktar mn 150 7arf (Register kay-st3mlha tani).
3. 6 kssrat mn 111 ma-tfshlo (joj tap f nfs l-wa9t, l-curseur li kay-mchi l-champ ghalat, l-banner w l-messages dyal l-backend li kay-b9aw f t-jriba t-tanya, noua3 l-banner, w l-banner li kay-b9a mli kat-7yd genre): kol wa7da zdt lha test, w 3awdt 22 kssra (had 6 + jirankom): **kolhom tfshlo**.
4. **Chrome 7a9i9i**: mra wa7da (mn 3 mrrat) l-script fshl 7it l-ktaba f champ l-smiya ma-tkhdmatch f dak l-wa9t (Chrome headless: l-curseur kan 9dd t-tfta7 mn l-app); 3awdto w daz **45 mn 45**. Ma-l9it ta mochkil f l-app.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome). Dkhl b `alice@42.fr`, Profile, mor-ha Edit Profile.
2. Bddl **Public bio** w dghet **Save changes**: l-Profile kayban fih l-bio jdida w "Profile saved.". (Rjje3 l-bio l-lowla mn Edit Profile.)
3. Msa7 **Display name** w dghet Save: "Write your name." w walou ma-tsifta. Kteb `nope` f **Avatar link**: message dyal l-web address.
4. Kteb `https://example` f **Avatar link** w Save: l-backend kay-refuza ("Enter a valid URL.") te7t l-champ.
5. 7yd genre, zid suggestion, w zid wa7ed jdid b `+ Add genre` (mataln Trip Hop): Save: l-genres kaybano f Profile.
6. Tfi l-backend (`docker stop musicroom_backend`) w dghet Save: banner "Can't reach the server..." fouq l-bouton. Chghl-o (`docker start musicroom_backend`) w dghet Save mn jdid: kaykhdem.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **45 mn 45**): alice kat-bddl l-bio w l-Profile kay-wri-ha f nfs l-wa9t (`PATCH users/me/ 200` wa7da w **bla** `GET` tani; walou akhor ma-tbddl); smiya khawya w link ghalat kay-wriw l-message w ma-kay-tsifto walou; l-backend 7a9i9i kay-refuza `https://example` w l-message te7t l-champ; l-genres (7yd, suggestion, `Trip Hop`) tsjlo b t-tartib; l-email ma-kayt-kteb-ch; l-backend mtfi → banner, w mor ma-3awdto Save kaykhdem; s-sahm ma-kay-sift walou. Alice rj3at l-7alha f l-lekher (tchecka).

**Kelmat jdad**
- **`PATCH`**: tbdil ghir dyal chamoup li 3titi (machi l-profile kamel b `PUT`).
- **banner vs message te7t l-champ**: ila l-mochkil dyal champ → te7t l-champ; ila machi (internet, server) → banner.
- **build counter**: 3adad kay-zid mli provider kayt-bna mn jdid; call 9dim kay-3ref bli jawabo ma-3ndo-ch blasa.
- **`ref.mounted`**: kay-9ol wach provider mazal kayn; ma-kay-9olch wach tbna mn jdid.

---

## Mini phase 2.11: Friends (l-look)

**Chno bghina**: page jdida **Friends** (`/profile/friends`) kat-ban b7al Figma: l-**tabs** (Friends 12 / Requests 2 / Sent / Find people), **search box**, l-lista dyal s-sa7ab (kol wa7ed f row), w ila ma-kayn hta sa7eb: **empty state** ("No friends yet" m3a bouton "Find people"). Daba kat-wri 5 smiyat dyal Figma (sample); f 2.12 kay-jiw s-sa7ab l-7a9i9iyin.

**Achno tzad**
- Widgets jdad (shared): **`AppTabBar`** (tabs b khat 2px te7t l-mftoh), **`EmptyState`** (dayra kbira m3a icon, titre, jomla w bouton), **`PersonRow`** (row dyal chakhs: tswira 44, smiya, sahm), w **`AppTextField`** daba kay-9bel **icon qbl l-ktaba** (l-loupe dyal search).
- `FriendsPage` w `FriendsView`, `Person` (id, smiya, tswira), 2 icons jdad (`search`, `users_40`).
- **Tari9 l-page**: Figma ma-fihch tari9 l-Friends. Zedt **row "Friends"** f a5er l-carte "Friends-Only Circle" dyal Profile (blast l-switch li ma-kan-ch 3ndna). **Mn 3ndi**: ila bghiti blasa okhra, 9olha liya.
- Tabs l-okhra (Requests, Sent, Find people) w bouton "Find people" w l-rows **ma-kay-dirou walou** daba (l-pages dyalhom f 2.13 → 2.16).
- F build li machi release: `/profile/friends?empty=true` kat-wri l-empty state.
- Tests: **1451** (men 1383): 68 jdad.

**Achno tsl7 (mochkil → 7all)**
1. Figma l-empty frame katdir "Friends 12" ghalat: l-app katkteb "Friends 0" (l-tabs l-okhra kay-tzzhzo 3 pixels).
2. 6 kssrat mn 92 ma-tfshlo; 5 zdt lihom test; wa7da (`container` f `PersonRow`) **ma-kat-bddl walou** → 7aydt-ha.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run`. Dkhl b alice, Profile, nzzl l-te7t l-Friends-Only Circle: row **Friends**. Dghet 3lih: page Friends.
2. 9arn m3a Figma: tabs, search, 5 rows. Dghet s-sahm: kat-rje3 l Profile. (`/profile/friends?empty=true` l-empty state.)

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **54 mn 54**): tabs, search w rows f amakinhom dyal Figma b pixel; l-page kamla bla l-avatars kat-khtalf b **0.77 mn 255**; l-empty state tab9 (l-titre b pixel o3la, 3adi: 4.6).

**Kelmat jdad**
- **empty state**: dakchi li kat-wri l-page mli ma-kayn walou (b icon w bouton).
- **tabs**: kelmat sghar f ster, wa7da mftou7a.

---

## Mini phase 2.12: Friends live (`GET users/friendships/`)

**Chno bghina**: page Friends daba kat-wri **s-sa7ab l-7a9i9iyin**: alice katchouf **Bob Dylan**, w bob katchouf **Alice Wonder**. Mli kat-7ml: spinner; ila l-backend mtfi: error m3a **Try again**; ila ma-kayn hta sa7eb: l-empty state. L-**search** daba kay-filtrer b smiya.

**Achno tzad**
- `Friendship` (`fromAnswer`: kay-3ref men jiha dyal l-row hiya "l-chakhs t-tani" b l-id dyali), `FriendsRepository` (`GET users/friendships/`), `friendsProvider` (kay-akhod ghir li **ACCEPTED**, mrttbin b smiya).
- L-backend kay-jawb b **lista 3adiya** (bla pages) b kol l-7alat (PENDING, ACCEPTED, REJECTED). L-id dyali kay-jib-o mn l-profile (`users/me/`).
- Tab kayqol **Friends N** (3adad s-sa7ab); **Requests** bla 3adad 7ta 2.13.
- Search: kteb 7arf wla joj: kay-bqaw ghir li smiyathom fihom dak l-kalam (kbir/sghir ma-kay-hemmch). Ila ma-l9a hta wa7ed: "No friends match your search."
- Msa7t `friends_sample.dart` w `?empty=true`.
- Tests: **1505** (men 1451): 54 jdad.

**Achno tsl7 (mochkil → 7all)**
1. **Bug li ghir Chrome 7a9i9i l9ah**: mli l-backend mtfi, l-page kanet kat-9ol "Something went wrong" b blast "Can't reach the server". Riverpod 3 kay-lef l-ghalat dyal provider (l-profile) f `ProviderException` mli provider akhor (friends) kay-stenna-h. Daba kan-fta7-ha w kan-3tiw l-ghalat l-asli (9a3ida jdida 17 f `plan.md` 4.4), w zdt test.
2. 52 kssra: 48 tfshlo mn l-lowl (jouj mnhom bayno "ma-tfshlch" 7it script dyali ghlat b kelma "loading" f smiyt test), 3 zdt lihom test, w wa7da **ma-kat-bddl walou** (7aydtha).
3. Docker kan mtfi f l-wst (container kolhom ma-kaynch): `make backend-up` w kml.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run`. Dkhl b alice, Profile, row **Friends**: katchouf "Bob Dylan". Dkhl b bob: katchouf "Alice Wonder".
2. Kteb "dyl" f search: kay-bqa Bob. Kteb "zzz": "No friends match your search.".
3. Tfi l-backend (`docker stop musicroom_backend`), 3awd l-page: error "Can't reach the server..." + Try again. Chghl-o w dghet Try again: l-friends rj3o.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **22 mn 22**): alice → Bob, bob → Alice, search, error m3a Try again, w ila l-sadaqa tbdlat l-REJECTED: empty state b "Friends 0" (rje3tha ACCEPTED f l-lekher).

**Kelmat jdad**
- **`ProviderException`**: ghlaf li Riverpod kay-dir 3la l-ghalat mli provider kay-tsnna provider akhor fshl.
- **`selectAsync`**: kay-stenna ghir 9ima wa7da mn provider (hna l-id).

---

## Mini phase 2.13: Friends, tabs Requests w Sent

**Chno bghina**: l-tabs dyal page Friends kaykhdmo. **Requests**: kat-chouf chkoun tlb mnk s-sdaqa ("2 people want to be your friend.") m3a **Accept** w **Reject**. **Sent**: kat-chouf li sifti w ma-jawbouch (nfs l-look bla boutonat). Mli kat-dghet Accept: chakhs kay-wlli sa7eb f **Friends** f nfs l-wa9t.

**Achno tzad**
- **Call wa7ed ki-kfi**: `GET users/friendships/` fih kolchi (friends, requests li jaw-ni, li sifti), b `created_at`. Donc 3 listat kay-t-9ado mn nfs l-lista (`FriendsData`) bla `received/` w `sent/`.
- `Accept` / `Reject` = `POST users/friendships/{id}/accept/` / `reject/`. L-app kat-bddl l-status b rassha (jawab dyal reject ma-fih ghir message).
- Widgets jdad: **`SmallPillButton`** (boutonat sghar mdawrin: primary, chip, outline), **`RequestCard`**, **`FriendsTabs`**, `RequestsView`, `SentView`, w `timeAgo` ("2h ago").
- Tab Requests ma-3ndo 3adad ila ma-kayn hta talab. Sent kay-wri ghir li mazal ma-jawbouch (li t-refuza ma-kaytwrach: s-sifter ma-kayt-3lmch).
- Ila l-backend refuza (mataln 403) wla ma-kayn internet: **snack bar** m3a l-jomla, w l-carte kat-b9a.
- Tests: **1581** (men 1505): 76 jdad.

**Achno tsl7 (mochkil → 7all)**
1. Rule "late answer" (16): Accept dyal l-user l-lowl ma-ymchich l-user t-tani (test kan-t-kdb 7it l-row ma-kanch kayban l-t-tani; srft test).
2. `Colors.transparent` ممنوع برا l-theme (test dyal l-qa3ida): daba kan-st3mlo cyan b opacity 0.
3. 86 kssra: 81 tfshlo mn l-lowl, 2 zdt lihom test, 3 ma-kay-bddlo walou.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run`. Dkhl b alice → Profile → Friends. F `docker exec musicroom_backend python manage.py shell` sna3 chi talab (wla 7ta Swagger): Requests kat-chouf-hom. Dghet Accept: kay-ban f Friends.
2. Reject: kay-tm7a. Sent: l-talab li sifti.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **28 mn 28**): b 2 users jdad (Elena Rostova w Marcus, mn 2 sa3at) kat-ban l-page b l-pixel (0.9 mn 255 mn Figma bla avatars); Accept → ACCEPTED f DB; Reject → REJECTED; Sent kat-wri "Dave Check, Sent 3d ago". L-users dyal t-tjriba tm7aw.

**Kelmat jdad**
- **pill**: chakl mdawr (b7al capsule).
- **one call, three lists**: nfs l-data kat-t-9assam f 3 listat.

---

## Mini phase 2.14: [BACKEND] Friend request tampering (G2)

**Chno kan l-mochkil**: li sift talab sdaqa kan y9dr **y9bl-o b rassou**: `PATCH users/friendships/{id}/` b `{"status": "ACCEPTED"}` → 200, w sdaqa tssl7 bla ma-y9bel l-akhor. Jarrabtha 3la l-backend 7a9i9i (qbl l-7all): jawab 200 w status wlla `ACCEPTED`. (`PUT` kan kayddir nfs l-chi.) Hada ghalat khtir: kan y9dr ychouf `friends_only_bio` dyal chi wa7ed bla idn.

**Achno tbddl**
- `backend/apps/users/views.py`: `http_method_names = ['get', 'post', 'delete', 'head', 'options']` f `FriendshipViewSet`. Daba `PUT` w `PATCH` kayjawbo **405** l kolchi. L-7ala kat-tbddl ghir b `accept` / `reject` (ghir li jat-lih l-talab ymchi lihom; li sift → 403).
- 3 tests jdad f `apps/users/test_users.py` (daba **48** f backend, men 45): sender b `PATCH`/`PUT` → 405 w l-status kayb9a PENDING; receiver b `PATCH` → 405 (kay-9bl b `accept`); chakhs gharib → 404; w `POST` li fih `status: ACCEPTED` kay-khdem b PENDING.
- L-app ma-kanet kat-st3ml `PATCH` 3la friendships: ma-tbddl walou f Flutter.

**Kifach tchecki**
1. `make backend-up` w `make backend-test`: 48 tests k-yduzo. L-test jdid **kayfshl** ila 7ayydti s-stor dyal `http_method_names` (jarrabt: `200 != 405`).
2. B Swagger wla curl: sna3 talab, w jarreb `PATCH` b l-sender: **405**.

**Natija dyal t-jriba dyali** (backend 7a9i9i): qbl: PATCH → 200 w ACCEPTED; b3d: PATCH w PUT → 405 w status PENDING; `accept` dyal sender mazal 403. L-user dyal t-tjriba tm7a.

**Kelmat jdad**
- **405 Method Not Allowed**: l-method (PATCH/PUT) ma-3ndha l-7a9 f had l-URL.
- **`http_method_names`**: lista dyal l-methods li l-view kat-9bel.

---

## Mini phase 2.15: Find people (look w live)

**Chno bghina**: tab **Find people** f page Friends. 3andk search box (b l-magnifier, w x sghir mli kayn chi 7arf). Kat-ktb smiya wla email, w kat-tl3 cartes dyal nas: tswira, smiya, bio qsira, awl 2 genres, w mn l-limn bouton wla pill: **Add friend**, **Request sent**, **Friends** (w **Accept** ila howa li sifet-lk talab).

**Achno tzad**
- `GET users/search/?q=...` (`PeopleRepository.search`). L-backend kay-qelleb 3la smiya **w l-email**, kay3ti 20 b l-aktar, w ma-kay-3tikch nta.
- L-search kat-bda mli kat-wqqef 400 ms mn l-ktaba (wla dghet l-bouton search dyal l-clavier). Ila l-box khawya ma-kat-sifet walou. Jawab dyal search 9dima li wsl mor search jdida **kayt-m7a** (b 3addad, b7al rule 16).
- L-bouton f kol carte kay-ji mn l-friendships li l-page 3ndha (`FriendsData.relationTo`), bla call zayd: ma-kayn walou → **Add friend**; nta sifti (mazal wla t-refuza) → **Request sent**; howa sifet-lk → **Accept**; sdaqa → **Friends** (khdar).
- **Add friend** = `POST users/friendships/ {receiver}`. L-jawab howa row jdida: kat-d5ol f l-data nfs l-wa9t, donc l-carte kat-9ol **Request sent**, w tab **Sent** fih dak chakhs, bla `GET` jdid.
- Jdid f code: `UserProfile` (model dyal chi user akhor), `FriendsController.sendRequest`, `Relation` (none, friends, requested, asked), `PersonCard`, `FindPeopleView`.
- `AppTextField(clearable: true)`: x sghir li kay-mseh l-box (7ta box dyal tab Friends 3ndha).
- Figma ma-fihch: l-box khawya, l-wait, "ma-l9ina 7ta wa7ed", l-error. L-app dar jomal sghar, spinner, w banner m3a **Try again**.
- Tests: **1691** (men 1581): 110 jdad.

**Achno tsl7 / l9ina**
1. 103 kssra: 99 tfshlo mn l-lowl, 3 ma-tfshlosh: name 3la 2 stoura (zdt test), w 2 tests dyal "jawab mt2khkhar" kano kay-chofo l-ecran qbel ma-y3awd yrsm (sl7thom: kay-tsenno redraw). W wa7da ma-kat-bddl walou f l-ecran (3addad li l-ecran ma-kay9rach) → 7aydtha mn l-code.
2. **G21 (jdid f backend)**: ila sifti talab 2 mrat l nfs l-chakhs, l-backend kay-dir **500** (page HTML, `IntegrityError`). W l-ittijah l-akhor ma-t-checkach: Bob sifet talab l Alice w homa sdaqa deja → **201** (l-row dyal t-tjriba tm7at). L-app ma-kat-siftha-ch (carte dyal chi wa7ed 3ndo row ma-fiha-ch Add friend). N-sle7ouha? (chof "L-7ajat").

**Kifach tchecki**
1. `make backend-up` w `make mobile-run`. Dkhl b alice → Profile → Friends → **Find people**. Ktb `bob`: kat-tban carte dyal Bob b **Friends** (sdi9ha).
2. B user jdid: Register → Verify → Log in → Friends → Find people → `bob` → **Add friend** → **Request sent**. Dkhl b bob: Friends → **Requests 1**: kat-chouf talab dyalo.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Figma `17:49097`, **44 mn 44**): b 4 users dyal tjriba b7al 4 dyal Figma (Julian K., Sara Chen, Devon Vance, Elena Rostova) l-cartes f `y` 202, 334, 460, 586, 3rd 350 w tol 120/114/114/120, l-bouton Add friend 85×32, w l-page (bla avatars, tabs w ktaba dyal l-box) t-khtalf b **1.49 mn 255** 3la Figma. User jdid (Nina Newbie) ktb `bob` w dghet Add friend: l-carte 9alt **Request sent**; f DB `Nina Newbie -> Bob Dylan PENDING`; call wa7ed `POST` jawb 201; bob chaf **Requests 1**. Backend mtfi: banner m3a **Try again**, w Try again jab Julian. L-users dyal t-tjriba tm7aw; sdaqa alice↔bob b9at `ACCEPTED`.

**Kelmat jdad**
- **debounce**: tssna chwiya (400 ms) mor akhir 7arf qbel ma-t-bda l-search.
- **stale answer (jawab 9dim)**: jawab dyal search 9dima li wsl mor search jdida; kan-m7iwh.
- **IntegrityError (500)**: DB kat-refuza row mkarra; l-backend ma-9bdhach, jawb 500.
- **equivalent mutant**: kssra li l-user ma-kay-chouf-ha; kan-7aydou l-code li kan-jarbo.

---

## Mini phase 2.16: Profile dyal chi wa7ed akhor (look w live)

**Chno bghina**: page jdida `/profile/<id>` li katban mli kat-dghet 3la chi wa7ed (sdi9 f **Friends**, talab f **Requests** wla **Sent**, wla carte f **Find people**). Kat-chouf: tswira, smiya, **Public information** (bio w genres) li kolchi y9dr ychoufha, w **Friends-only circle**. Ila **ma-nti-ch sdi9** dyalo: kat-chouf **lock** w "Become friends to see this." Ila **nta sdi9**: kat9ra l-ktaba dyal sdi9an.

**Achno tzad**
- `GET users/{id}/` (`PeopleRepository.fetchProfile`, w `otherProfileProvider`): **l-backend howa li kay-9rrer**. L-gharib kay-akhod ghir l-public; **sdi9 (ACCEPTED)** kay-akhod ktaba dyal `friends_only_bio` zyada. L-private notes w l-email **ma-kayjiw 3mrhom**. Donc l-app ma-katdir-ch hesab: **ila kayn `friends_only_bio` → sdi9**, ila ma-kaynch → lock.
- L-bouton ta7t smiya kay-ji mn l-friendships li kayn (b7al 2.15): ma-kayn walou → **Add friend** (kbir, m3a icon); sifti → pill **Request sent**; howa sifet-lk → **Accept** (kbir); sdi9 → pill khdar **Friends**. Mli kat-dghet **Accept** l-profile **kay-t9ra mn jdid** bach tban l-ktaba.
- L-page kat-t9ra **kol mra kat-t7ell** (7it kat-tbddl mli kat-wlliw sdi9an).
- Mli kat-dghet 3la carte (f Friends, Requests, Sent wla Find people) kandiro `context.push`: l-arrow kat-rj3ek l nfs l-tab. L-bouton dyal l-carte (Add friend / Accept) kay-b9a b tap dyalo.
- Ila fte7ti l-page b l-adresse (link), l-arrow katmchi l **Friends**. Ila l-id howa **dyalk**: kat-mchi l tab **Profile**.
- Widgets jdad: `OtherProfilePage`, `OtherProfileView`, `AccessLayerCard`, `PersonAction`; `RequestCard` w `PersonCard` 3ndhom `onTap`.
- Icon jdida `lock_keyhole_24.svg`.
- Tests: **1785** (men 1691): 94 jdad.

**Achno tsl7 / l9ina**
1. 87 kssra: 82 tfshlo mn l-lowl. L-5 li b9aw: 2 zdt lihom test (l-arrow mn page ma-hich Friends; lon dyal carte dyal chakhs), wa7da kant ghalta f l-kssra nit-ha (ma-ktmpilach), w 2 ma-kay-bddlo walou f l-ecran (wrapper zayd 3la bouton li deja 3rid, w parametre li howa deja default) → 7aydthom mn l-code.
2. Tests 9dam (interceptor w refresh) tfshlo 7it kano kay-st3mlo l-adresse `users/0/` w `users/slow/` ka "ay appel": daba `users/<id>/` howa vrai endpoint f l-fake. Beddelthom l `things/...` (ma-tbddl walou f l-app).
3. **L-adresse f l-browser ma-katbddlch** mli kat-dghet (push): go_router kay-khlli l-adresse dyal l-page li mn te7t (w howa nsa7 b ma-ybddelhach). Donc ila 3awdti t-charger f l-page dyal chi wa7ed, kat-tl3 3la **Friends**. L-page katt7ell b l-adresse `/profile/<id>` 3adi.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run`. Dkhl b alice → Profile → Friends → dghet 3la **Bob Dylan**: kat-chouf "Playing bass at weekend jams" (hiya friends-only dyal Bob) w pill **Friends**.
2. Dkhl b user jdid (Register) → Friends → Find people → `bob` → dghet 3la carte: kat-chouf **ghir** l-public w **lock**; dghet **Add friend** → **Request sent**; l-lock mazal.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Figma `17:49214` w `17:49266`, **65 mn 65**): b user `Julian K.` (b l-ktaba dyal Figma) w `Nina Newbie`: Nina (gharib) tchouf l-page b **1.9 mn 255** farq 3la Figma (bla l-ring dyal tswira); l-API ma-3tathach `friends_only_bio` w la `private_notes`; dghet Add friend → `Nina Newbie -> Julian K. PENDING`. Julian chaf **Requests 1**, dagh 3la carte dyal Nina (page dyalha: Accept w lock), rj3 l nfs l-tab, dagh **Accept** → ban l-ktaba dyalha w pill Friends, f DB `ACCEPTED`. Nina daba (sdi9a) chafat Julian b **1.8 mn 255**: "Playing bass at weekend jams.", bla lock, w l-private notes dyalo ma-ban ta fin. L-id dyalha hiya katmchi l Profile; id ma-kaynch w id ghalat kat-9ol "Not found." m3a Try again; l-backend mtfi → banner w Try again kay-rja3 l-page; w user ma-dakhelch kay-wsl l Welcome. L-users dyal t-tjriba tm7aw.

**Kelmat jdad**
- **stranger / friend**: gharib (ma-3ndouch sdaqa m3ak) / sdi9 (ACCEPTED).
- **`push` vs `go`**: `push` kay-zid page foq l-9dima (l-arrow kat-rj3 lha); `go` kay-bdl l-page.
- **`autoDispose`**: provider kay-tm7a mli l-page kat-tsed, w kay-t9ra mn jdid mli kat-7ell.
- **ring**: l-mdawr li 7ewl tswira.
- **lock card**: l-carte li kat-ban b lock l-gharib.

---

## Mini phase 2.17: Phase 2 check (fta7 sarim)

**Chno bghina**: nrja3 nchekki **Phase 2 kamla** b nafs tari9a dyal 1.21: Chrome 7a9i9i + backend 7a9i9i + kol tests. W l-9a3ida dyal Phase: **ktaba dyal sdi9an ma-katban hta y9bel l-akhor**.

**L-9a3ida (script jdid, 40 check, 3 users dyal tjriba)**: Ana w Ben 3ndhom ktaba dyal sdi9an w private notes; Cleo wa7ed talet.
- Qbel ay talab: l-API ma-kay-3ti 7ta wa7ed ktaba dyal sdi9an (w la private notes, w la email).
- Ana kat-sift talab l Ben mn l-app (Find people → carte → lock → **Add friend** → **Request sent**): f DB `PENDING`, **l-lock mazal**.
- Ana t-jereb t-9bel b rassha: `PATCH` 405, `PUT` 405, `accept` 403; Cleo `accept` 404. L-talab b9a `PENDING`.
- Ben kay-chouf l-page dyal Ana qbel ma-yjawb: lock, bla ktaba. Mor **Accept** (Ana) w **Reject** (Cleo): DB `ACCEPTED` w `REJECTED`.
- Daba **Ana kat9ra ktaba dyal Ben w Ben kat9ra dyal Ana** (pill Friends, bla lock); Cleo (t-refuza) mazal ma-kat9ra walou; private notes w email ma-kayjiw 3mrhom.

**Scripts qdam**, 3awdt-hom 3la l-build lakhir: 2.2 **24/24**, 2.3 **25/25**, 2.4 **14/14**, 2.8 **30/30**, 2.10 **45/45**, 2.12 **22/22**, 2.13 **28/28**, 2.15 **44/44**, 2.16 **65/65**. Scripts dyal 2.6, 2.7, 2.9 (look dyal Profile w Edit m3a Figma) kano mktoubin l **Maya Lin** (data dyal Figma) li 7ellha 2.8 b data 7a9i9iya, donc chi checks ma-ymchiwch: smiya, ktaba, genres, **Save** "ma-kaydir walou" (daba kaydir). 3tit Alice data dyal Figma b l-API w 3awdt 2.6 w 2.7 (w rjj3t-ha): l-layout nja7 (36/39 w 21/24); li ma-nja7ch: **tswira** dyal Figma (l-app kat-dir icon), **email**, w bio wa7da. 2.9: l-page kamla bla tswira **2.3 mn 255**.

**Numbers**: **1785** tests dyal l-app + **48** dyal backend, `analyze` w `format` nqiyin, ma-kayn ta secret f git, ma-kayn `print` wla `TODO` f `lib/`. Alice w Bob rj3o kif kano (9arant-hom b copie dyal qbel), sdaqathom `ACCEPTED`.

**Ma-jerrebtch**: t-telifoun (emulator) l Phase 2; Google 7a9i9i; 2.5.

**Natija**: **ma-l9ina ta bug jdid f l-app.** L-mochkil dyal G21 (talab mkarrar = 500) w G20 w G19 mazal f l-backend, ka-ntssnaw jawabk.

**Kelmat jdad**
- **regression check**: n3awdo scripts qdam 3la l-code jdid bach nchoufo wach chi 7aja tkssrat.

---

## Mini phase 3.1: Track search sheet (l-look)

**Chno bghina**: l-"sheet" li kat-tl3 mn te7t bach tzid ghnya l-event wla l-playlist: **Add a track**. Fiha: "Adding to: ..." (l-event li ghadi t-zid fih), search box, w mor-ha **4 7alat** (b7al Figma): **start** (l-box khawya: "RECENT" m3a chips w jomla "Try an artist or a song name."), **results** (kol ghnya f carte: cover, smiya, artist · album, l-modda, bouton **play** w **Add** wla **Added**), **no results** ("No songs found for “zzzxq”."), w **already queued** (banner sfer "This track is already in the queue" m3a "Go to the queue").

**Achno tzad**
- Widgets jdad: `TrackSearchSheet` (l-frame), `TrackSearchView` (li fih), `TrackRow` (l-carte dyal ghnya), `AddingToPill`, `TrackArtwork` (cover b 48 px; ila ma-kaynch cover: nota dyal musiqa), `durationText` (369 → `6:09`) w model `Track`.
- `AppBottomSheet` zdna lih joj khyarat: `contentPadding` (12 foq b3d 24) w `showAppBottomSheet(topGap: 100)` (l-sheet kay-wqef 100 px men foq, b7al Figma).
- **L-view kat-rsem ghir li 3titha**: l-9ima dyal l-box, l-7ala (start / results / none), l-ghnaniyat, `addedIds`... L-page li 3ndha l-view hiya li kat-bddel. F 3.2 ghadi n-khdmo l-search l-7a9i9i.
- Hit mazal ma-kayn 7ta page katft7o (l-Live Room f Phase 4/5), zdna f page `/dev` (style guide) **bouton "Track search sheet"** li kay-fta7o b 7 ghnyat dyal Figma: ktb `daft` → l-ghnyat, ay 7aja okhra → "No songs found", w dghet **Add** 3la **Get Lucky** → kayban l-banner.
- Accessibilité: kol carte = **7ta wa7da** l-qari3 dyal l-chacha ("Get Lucky, Daft Punk · ..., 6:09", w ", Added" ila kaynt f l-queue); **play** w **Add** kol wa7ed b rassou.
- Tests: **1881** (men 1785): 96 jdad.

**Achno tsl7 / l9ina**
1. 123 kssra: 115 tfshlo mn l-lowl. L-8 li b9aw: 2 ma-kay-bddlo walou (hash dyal `Track` b l-id bark, w l-link dyal banner li AppBanner ka-y-tlb handler) → 7aydthom mn l-code; 5 zdt lihom test (lon w chakl dyal bouton play, centrage dyal l-jomla, `topGap`, w l-play ma-ykounch bahit); w wa7da kant 7a9i9iya: **l-bouton w l-carte kay-t-zaglo f wa7ed** l l-qari3 (chof rule 18 f `plan.md` 4.4).
2. Mor ma-9arant Figma: l-jomla "Try an artist or a song name." f Figma **f l-wast**, w kant 3ndi 3la l-isar.
3. Rows kant tkbbar 3la kol l-chacha (Column bla `mainAxisSize.min`): l-test dyal Figma (90 / 108 / 112) kchafha.

**Kifach tchecki**
1. `make mobile-run`, ftah `http://localhost:5000/dev`, nzel l-lekhr w dghet "Track search sheet".
2. Ktb `daft punk`: 7 ghnyat; **One More Time** kat-9ol Added; dghet 3la chip "Daft Punk" f l-start; dghet 3la x; dghet Add 3la Get Lucky: banner; "Go to the queue" kay-mse7ha.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + 4 frames dyal Figma, **76 mn 76**, b la backend): l-7 rows f `y` 326, 446, 548, 668, 792, 904, 1016 b l-toul 108/90/108/112/100/100/108 (nfs Figma), w l-sheet kamla (bla covers) kat-khtalf b **9all mn 3.5 mn 255** f kol 7ala.

**Kelmat jdad**
- **bottom sheet / topGap**: l-sheet kat-wqef 100 px men foq.
- **debounce**: tssna chwiya mor akhir 7arf (400 ms) — f 3.2.
- **screen reader node**: kol "stop" dyal l-qari3 dyal l-chacha; bouton khassou ykoun b rassou (`container: true`).

---

## Mini phase 3.2: Track search live (`GET music/search/`)

**Chno bghina**: l-sheet "Add a track" kat-qelleb 7a9i9i. Kat-ktb f l-box → mor **400 ms** mn akhir 7arf kat-sift `GET music/search/?q=...&limit=20` → l-backend kay-ssl Deezer w kay-3ti l-ghnyat b cover w lien dyal preview (30 s).

**Achno tzad**
- `MusicRepository.search` + `Track.fromAnswer` (kay-9ra ga3 l-7a9ol: id, title, artist, album, cover, modda, preview; l-7a9l li ma-kaynch kay-wlli "Untitled" / "Unknown artist" / null).
- `TrackSearchHost`: howa li kay-3ref: l-box, l-400 ms, l-search, l-jawab. **Jawab 9dim** dyal search l-9dima **kayt-m7a** (b 3addad, b7al rule 16): ila ktabti `da` w mor-ha `tame`, ma-kay-ban-ch jawab dyal `da`.
- 7alat: **spinner** cyan ("Searching") mli kayn call; **banner** m3a **Try again** ila tkssr (Try again kay-3awd l-text li tkssr, machi li f l-box); **"No songs found for “...”"** ila ma-l9ina walou.
- **Recent searches**: search li l9at ghnyat kay-t-7ffed f t-telifoun (`SharedPreferences`, 5 b l-aktar, jdid lowel, nfs l-kelma mra wa7da). Ila 3awdti ftah l-app, mazalin. Machi l-user: l-log out ma-kay-mse7hom-ch.
- **Add**: l-page li fta7at l-sheet hiya li kat-9ol achno kat-dir (`onAdd`) w kat-rje3 `added` wla `alreadyQueued` (b7al l-banner dyal Figma). L-bouton kay-wlli bahit mli kayn call, w ila tkssr kayban **snack bar**.
- `showTrackSearchSheet(context, targetName:, addedIds:, onAdd:, onGoToQueue:)`: hiya li ghadi t-st3mlha Phase 4 w 5. Daba l-bouton dyal `/dev` kay-fta7ha (Add kay-tkhayyal bark).
- Tests: **1968** (men 1881): 87 jdad.

**Achno tsl7 / l9ina**
1. 101 kssra: 89 tfshlo mn l-lowl. L-12: wa7da ma-kat-compilich, wa7da ma-kat-bddl walou (7aydt mn l-code), wa7da equivalent (khallitha 3la qasd), w **9 zdt lihom test** (smiya dyal l-7ffed, Try again, joj taps 3la Add, Add 3la ghnya Added, banner ghir l `alreadyQueued`, 100 px foq, w l-ghnyat li l-page 9alt lihom kaynin).
2. **L-check dyal plan ma-ymchich b `zzzxq`**: Deezer kay-9lleb b tasamo7 → kay-3ti ghnyat ("Sampai akhir zzzx"). Jarrabt `qzxwvjkqzxwvj1234567890`: ma-kayn walou.
3. **G22 (jdid f backend)**: ila Deezer tfa wla kharej, l-backend kay-jawb `200` b lista khawya → l-app katgol "No songs found" w Deezer tfa. W `limit=3.5` wla `abc` = **500**. W l-links dyal preview kay-mchiw mor ~3 sa3at (khass 3.3 y3awd y-qelleb). N-sle7ouh? (chof "L-7ajat").

**Kifach tchecki**
1. `make backend-up`, `make mobile-run`, dkhl b alice, ftah `/dev`, nzel l-lekhr w dghet "Track search sheet".
2. Ktb `daft punk`: 20 ghnya b cover. Dghet **Add** → "Added". Dghet x → kayban chip "daft punk" (RECENT). 3awd t-charger l-page w ftah l-sheet: l-chip mazal.
3. Ktb `qzxwvjkqzxwvj1234567890` → "No songs found". Tfi l-backend (`make backend-down`) w ktb: banner "Can't reach the server" m3a Try again.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i + Deezer 7a9i9i, **26 mn 26**): 9 7oruf bin kol wa7ed w wa7ed 120 ms = **search wa7da** (`GET /api/music/search/ 200`); 20 ghnya b cover 7a9i9i (mashi l-nota); Add → Added; chip `daft punk` t-7ffed w b9a mor reload; tap 3la chip kay-qelleb f l-7in; backend mtfi → banner + Try again kay-rje3 ghnyat `tame impala`.

**Kelmat jdad**
- **debounce (400 ms)**: tssna 400 ms mor akhir 7arf qbel ma-t-bda l-search.
- **stale answer**: jawab 9dim kayt-m7a b 3addad.
- **recent searches**: akhir searches, mhfoudin f t-telifoun.
- **AddOutcome**: `added` wla `alreadyQueued`.

---

## Mini phase 3.3: Play one preview (`just_audio`)

**Chno bghina**: l-bouton **play** f kol ghnya kay-khdem: kay-sm3ek **30 tanya** (preview dyal Deezer). **Ghnya wa7da f l-wa9t**: ila dghet 3la ghnya okhra, l-lowla kat-wqef. Dghet 3la l-ghnya li kat-khdem: kat-pausi. Dghet mra tanya: kat-kml mn 7ayt wqfti.

**Achno tzad**
- Package jdid `just_audio` f `pubspec.yaml` (kay-khdem f Android, iOS w web).
- `AudioEngine` (`lib/core/audio/`): wra9a sghira li kat-khbbi `just_audio`, bach f t-tests nst3mlo `FakeAudioEngine` (bla sout, bla internet).
- `PlayerController` (`lib/data/player_controller.dart`): **player wa7ed l-app kamla**. Kay-7ffed: ina ghnya, l-7ala (`idle`, `loading`, `playing`, `paused`), l-position, l-modda (30 s), w `problem`. Kay-wqef mli kat-sir b log out. Mli kat-sed l-sheet l-ghnya **katkml** (ghadi t-bqa f l-mini player dyal 3.4).
- L-bouton f `TrackRow`: **muthallath** (play) → **joj khtout** (pause, icon jdida `pause_16.svg`) mli kat-khdem → **spinner sghir** cyan mli kat-t-jib. Ghnya bla preview: bouton bahit (40%).
- Ila l-preview ma-t-khdemch: **banner 7mer** foq l-sheet "This preview cannot be played right now." (machi snack bar: chof l-mochkil 2).
- Tests: **2046** (men 1968): 78 jdad.

**Achno tsl7 / l9ina** (b Chrome 7a9i9i; l-tests m3a fake engine ma-chafouhomch)
1. **Awl play**: l-web kay-9ol `AbortError` ("l-media t-7yyed mn l-document") w s-sout **kaykml**. L-app kant kat-nsa l-ghnya w s-sout kaykhdem! 7alla: ndir log w nkml (w ila kan ghalat 7a9i9i, kan-wqef l-engine).
2. **Ghnya tanya kat-khdem l-ghnya lowla** (!): `just_audio` f l-web kay-7ffed l-source f cache b id dyal playlist (ma-kaytbddelch), donc `setUrl` tani kay-3awd nfs source. L-page kat-9ol "Get Lucky" w l-browser kay-sm3 "Instant Crush". *7all*: `stop()` qbel kol `setUrl`. L-3alama: f network log kan **mp3 wa7ed** bark.
3. **Snack bar ma-kaybanch f l-sheet**: kaytrsem 3la page li t7t l-sheet (mdlma). L-widget test kan-chouf l-widget w y-nja7. Daba kol mochkil dyal l-sheet (Add wla preview) kayban f **banner foq l-sheet**.
4. 91 kssra: 90 tfshlo mn l-lowl, wa7da (play ytkssr mtkhr 3la ghnya btlat) zdt lha test. 2 ma-compilaw, 1 ma-kat-bddl walou.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), dkhl b alice, `/dev` → "Track search sheet" → ktb `daft punk`.
2. Dghet 3la **play** dyal ghnya lowla: kat-sm3 (7ta Chrome kay-wri icon d s-sout) w l-bouton kay-wlli "joj khtout". Dghet 3la ghnya tanya: lowla kat-wqef. Dghet 3la ghnya li kat-khdem: pause. Dghet play: kat-kml mn blasa. Sed l-sheet (s-sahm): s-sout kaykml.
3. **Ma-jerrebtch f t-telifoun**: l-sheet ma-kayn-ch f l-app dyal release (l-bouton ghir f `/dev`). Bniit l-`apk --release` (64.6 MB): nja7 m3a l-plugin.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Deezer 7a9i9i, **21 mn 21**): script kayt-3ref kol `<audio>` li kayt-khdem: s-sout 7a9i9i mn `cdnt-preview.dzcdn.net`, `currentTime` kay-kber (1 → 15 s); ghnya wa7da b "Pause"; f ghnya tanya **sout wa7ed**, ghnya okhra, mn 0 (2 requests mp3 f network); pause → walou ma-kaykhdem; play → mn blasa dyalo; mor sed l-sheet kaykml; l-adresse dyal Deezer mblokya → banner 7mer w walou ma-kaykhdem.

**Kelmat jdad**
- **engine**: l-9itaa li kat-khdem s-sout (`just_audio`), mkhbya wra `AudioEngine`.
- **preview**: 30 tanya mn l-ghnya, mn Deezer.
- **AbortError**: l-browser kay-9ol "kant tbda w tqtta3at": s-sout mazal kaykhdem.
- **fake (FakeAudioEngine)**: engine mzywr f t-tests.

---

## Mini phase 3.4: Mini player bar (foq t-tabs)

**Chno bghina**: mli ghnya kat-khdem (preview dyal 30 tanya), kayban **card sghir foq l-tabs** (Home, Events, Playlists, Profile): l-cover, smiya dyal l-ghnya w l-fnnan, **khat rqiq** kaybin 9ddach t-sm3at, w **bouton mdawwar** (play / pause). Kayban f **kol tab**, w mli tbdl tab **s-sout kaykml**.

**Achno tzad**
- `MiniPlayer` (`lib/shared/widgets/mini_player.dart`): l-card nafso, kayrsem ghir (350 x 64, loun l-card, zwaya 12, 8 mn dakhl, 16 bin l-7wayj, joj dyal l-dell). Kay-akhod l-arqam mn Figma `1:1058`.
- `MiniPlayerBar` (`lib/features/player/mini_player_bar.dart`): kay-9ra **nfs l-player** (`playerControllerProvider`) li kay-khdem l-search sheet. Mli kayn track: kayban (kay-kber mn 0 f 200 ms b `AnimatedSize`); mli ma-kaynch (walou, mochkil, stop, log out): ma-kayban-ch.
- `AppBottomBar(miniPlayer:)`: kay-7ot l-card **foq l-tabs, dakhl nfs l-blur**. L-bar kat-wlli **136** (b ghnya) wla **68** (bla ghnya). L-pages ma-t-tbdlch: kat-akhod l-blasa mn `MediaQuery.paddingOf(context).bottom`.
- L-bouton kay-dir `toggle(track)` dyal nfs l-player: pause, play mn blasa, wla (mli kayt-jib) kay-cancel. L-khat kayt-7sab b `PlayerState.progress` (position / modda, mn 0 l 1).
- `AppShadows.miniPlayer` w `AppShadows.playButtonGlow`, joj icons jdad (`pause_14.svg` mn Figma, `play_14.svg` mrsoum b7alha), w section jdida "Mini player" f `/dev` (4 shkal).
- **L-bouton "Vote" (l-ibhaam) ma-rsamnahch**: l-vote kay-7taj event, w preview ma-3ndha-ch. L-text kay-akhod l-blasa.
- Dghet 3la l-card nafso: **ma-kay-dir walou** (f 3.6 ghadi t-7ll Now Playing).
- Tests: **2095** (men 2046): 49 jdad.

**Achno tsl7 / l9ina** (b Chrome 7a9i9i; l-tests m3a fake engine ma-chafouhch)
1. **Mli t-sali l-preview, l-bouton ma-kayddir walou** (!). L-engine dyal l-web kay-7ll y-9ol "completed" (l-nihaya l-9dima) l-moddat chwiya mor `seek(0)` w `play()`, w l-player kan-7sbha nihaya jdida w kay-wqef s-sout f l-7in. *7all*: `_replaying` (mli kandir resume mor nihaya, kan-ignori "completed" l-9dim hta l-engine y-9ol chi 7aja okhra), w nihaya 7a9i9iya tanya kat-t7sb. Zedt l-`FakeAudioEngine` option `staysCompletedUntilReady` bach l-test y-chouf had l-mochkil.
2. 75 kssra: 72 tfshlo mn l-lowl; wa7da ma-kat-bddl walou (`container: true` f l-card) wla t-7yydat mn code; wa7da kant test ktsr (l-cover kay-t9ra b7al sora) w zdt lha test; wa7da ma-t-compilat. Mor l-7all zdt 4 kssra, w 2 ma-kat-bddlou walou (reset dyal l-flag) t-7yydo.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), dkhl b alice. F **Home** ma-kayn-ch l-card.
2. Mchi l `/dev` → "Track search sheet" → ktb `daft punk` → dghet **play** 3la ghnya → sed l-sheet w dghet s-sahm "Back to the app" (**ma-t-3awd-ch l-page b F5**: l-player kay-mshi).
3. Foq l-tabs kayban l-card: s-sout kay-khdem, l-khat cyan kay-kber. Mchi l Events, Playlists, Profile: l-card **mazal tamm**, nfs l-ghnya, nfs s-sout.
4. Dghet 3la l-bouton mdawwar: kay-pausi w l-khat kay-wqef; dghet mra tanya: kaykml mn blasa.
5. **Ma-jerrebtch f t-telifoun**: l-ghnya kat-bda ghir mn `/dev` (ma-kaynch f l-app dyal release).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Deezer 7a9i9i, **35 mn 35**): l-card f x 20, 4 t7t foq l-bar (136), 350 x 64, l-bouton 44 x 44; l-alwan mn l-screenshot (#292A2D, #5FA8B3, #343538); l-khat kay-tab3 `<audio>` (21 px f 3 s mn 30, 44 px f 6 s); nfs `<audio>` f l-4 tabs; pause → walou ma-kaykhdem w l-khat kay-wqef; play → mn blasa; f Settings ma-kayn-ch bar w s-sout kaykhdem; Log out kay-wqef s-sout w mor login jdid ma-kayn-ch card. Sora b Figma: `scratchpad/p304/side-by-side.png`.

**Kelmat jdad**
- **mini player**: l-card sghir li kaybyn l-ghnya li kat-khdem, foq l-tabs.
- **progress**: nssba mn 0 l 1 dyal li t-sm3 mn l-preview.
- **AnimatedSize**: widget li kay-kber wla kay-sghr b t-tadrij mli kay-tbddl l-7ajm dyal l-wlid dyalo.

---

## Mini phase 3.5: Now Playing (l-look)

**Chno bghina**: l-page kbira dyal "Now Playing" (Figma `1:1906`): l-header, l-cover l-kbir, smiya dyal l-ghnya, l-khat dyal l-wa9t, l-boutonat dyal l-player, w l-baqi. **Kolchi li ma-3ndhach l-API ma-kayt-rsemch**: pill dyal skip votes (*2/5*), l-tags *Lossless* w *Proximity Rig*, l-chip *Vinyl Groove* foq l-cover, kelma *SYNCHRONIZED*, w l-output device (Sonos, AirPlay).

**Achno tzad**
- `NowPlayingView` (`lib/features/player/now_playing_view.dart`): l-page nafsha, **kat-rsem ghir**; l-page li ghadi t-3emmr-ha (f 3.6) hiya li t3ti-ha l-arqam w ach kay-dir kol bouton.
- **Kol joz' kay-banch ghir ila t3ta**: ma-kayn-ch `room`? ma-kayn-ch l-bar dyal l-room. Bouton bla `onXxx`? ma-kayban-ch w l-baqi kay-tla3. Hakda f 3.6 (preview wa7da) ghadi n3tiw ghir: l-ghnya, l-khat, l-bouton l-kbir w *Share*; w f Phase 4 w 5 ghadi nzidou l-baqi (room, queue, heart ka-vote, Save to Crate).
- L-ajza2: l-header (`AppTopBar` m3a option jdida `titleStyle`; kat-blur w l-page kat-douz t7to), `RoomContextBar` (l-9ota l-khdra, smiya dyal room, *Live Sync • 8 listeners*, jouj w jhat dyal l-wjouh), l-cover (frame 310, zwaya 16, dell 3amiq), smiya + l-fnnan + l-9alb, `PlaybackTimeline` (l-khat + l-mi9bad dyal 12 + joj dyal l-wa9t; **ghir kay-ban**, t-7rik l-mi9bad f 3.6), `PlaybackControls` (shuffle 40, previous 44, l-bouton l-kbir 64, next 44, repeat 40), *Save to Crate* w *Share Session*, `UpNextCard` (l-ghnya li jaya m3a l-votes), *Suggest a Track for Room*.
- Jdid f theme: 5 dell (`coverCard`, `largePlayGlow`, `scrubberGlow`, `playerHeader`, `faceRing`), 2 text styles (`body16`, `body10`), w `durationShare(part, whole)` (mn 0 l 1) li kay-st3mlo `PlayerState.progress` w l-khat. 12 icon jdad mn Figma.
- F `/dev`, section "Sheets": bouton **Now Playing page** kay-7ll l-page b l-arqam dyal Figma (1:42 mn 3:35, "Sunset Flight", ...). Bouton play kay-bddl play/pause; l-baqi ma-kay-dir walou.
- Tests: **2180** (men 2095): 85 jdad.

**Achno tsl7 / l9ina**
1. L-API ma-3ndhach tags w skip votes... donc l-page **26 pixel afwa9 mn Figma mn l-khat l-ta7t** (7it l-tags tmsa7at). Had l-far9 mktoub f plan 4.6.
2. 260 kssra: 247 tfshlo mn l-lowl. L-baqi (13): wa7da ma-compilat; **3 kano ma-kay-bddlo walou** (l-flag `container: true` 3la boutonat li ma-fihomch parent b label, w option `expand`) w t-7yydo mn l-code; **9 kano test na9s** w zdt lihom tests (l-room bla wjouh, l-far9 9bel l-pill, loun l-9alb, l-home line, l-blur dyal l-header, artist twil, l-far9 bin l-smiya w l-9alb, wjouh w 9alb f l-demo). Mor-ha: 256 kssra, **kolhom tfshlo**.
3. Qa3ida 18 (container: true) tshra7at: kat-7taj-ha ghir l-bouton li **dakhl** card 3ndha label.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), dkhl b alice, mchi l `/dev` w tell3 l t7t l section **Sheets**, dghet **Now Playing page**.
2. Qarn m3a Figma `1:1906`: l-header, l-room bar, l-cover, smiya w l-9alb, l-khat, l-5 boutonat, Save/Share, "Up next in queue", Suggest. Ma-kayn-ch: 2/5, Lossless, Proximity, Vinyl Groove, SYNCHRONIZED, Sonos.
3. Dghet 3la l-bouton l-kbir: kay-bddl pause/play. Dghet 3la s-sahm l-lt7t (foq lyssar): kay-sed l-page w kayrja3 l-style guide.
4. **Ma-jerrebtch f t-telifoun** (l-page kayn ghir f `/dev`, w `/dev` ma-kayn-ch f l-app dyal release).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **56 mn 56**): l-amakin mn l-semantics (room bar f (20, 64), smiya f 460, l-bouton l-kbir f (163, 592), Suggest f (20, 840)); **15 noqta** f nfs l-loun dyal Figma (f 6 mn 255); l-far9 d l-7wayj (9 bandat) bin 0.4 w 12 mn 255 (l-ktaba hiya l-akthar, l-boutonat 0.4); window dyal 600: l-page kat-douz t7t l-header w l-header kay-bqa f l-foq; ma-kayn-ch ta wa7ed mn l-kalimat li ma-fihomch l-API.

**Kelmat jdad**
- **look**: l-chakl 9bel ma-n-rbtouh m3a l-data 7a9i9iya.
- **scrubber**: l-khat l-mi9bad li katjbed bih l-wa9t dyal l-ghnya.
- **ring**: l-7alqa sghira (2 px) bin l-wjouh li kay-t-7amlo.

---

## Mini phase 3.6: Now Playing (live)

**Chno bghina**: dghet 3la **l-card dyal l-mini player** (f ayi tab) → kat-t7ll l-page l-kbira `/player` b **nfs l-ghnya w nfs l-wa9t**. F l-page: l-bouton l-kbir (play/pause), **l-khat** (dghet 3lih wla jerrou bach t-tqddem wla t-rj3), w **Share Session**.

**Achno tzad**
- `NowPlayingPage` (`lib/features/player/now_playing_page.dart`) + route `/player` (kat-tla3 mn t7t b slide). Kat-9ra `playerControllerProvider`: nfs player dyal l-mini player w dyal l-search.
- `MiniPlayer(onTap:)`: l-card kamla bouton (l-bouton mdawwar mazal 3ndo tap dyalo). `MiniPlayerBar` kay-7ll `AppRoutes.player` b `context.push`.
- **Seek** (`PlaybackTimeline(onSeek:)`): tap 3la l-khat → kay-mchi l-dak l-blasa; jerr → l-mi9bad w l-wa9t lowl kay-tab3o s-sba3, w **mra wa7da** mli kat-7ayyed s-sba3. L-blasa li kat-tjawb: 3rd l-khat w 24 tol. L-9ari2 d s-chacha kay-chouf **slider** (+5 s / -5 s).
- `PlayerController.seek`: kat-bayyen l-blasa jdida **f l-7in**, kat-khdem w l-ghnya mpausiya (kat-bqa mpausiya), w mor n-nihaya (kat-nsa n-nihaya 7al `resume`).
- **Share**: package jdid `share_plus` (13.3.1) 7ala `shareTextProvider`. L-text: `Listening to “Get Lucky” by Daft Punk on Music Room.` Ila ma-t7llch l-share sheet: snack bar "The share sheet could not be opened.".
- Bla ghnya (mthal reload 3la `/player`): "Nothing is playing" (m3a l-jomla dyal l-mochkil ila kayn).
- L-parts li kay7tajo room/playlist (room bar, queue, heart, Save, Suggest, shuffle...) ma-kaybanouch (ma-tse7noch) hta Phase 4 w 5.
- Tests: **2237** (men 2180). Kssra: **67**, kolhom tfshlo f n-nihaya.

**Achno tsl7 / l9ina**
1. **L-modda kant katban 0:29** (Deezer preview = 29.99 s). Daba l-modda katt-9arreb (0:30) w l-wa9t li douz kayt9ta3 (29.5 s = 0:29).
2. 3 kssra ma-tfshlouch mn l-lowl (test na9s): l-jerr b barcha d l-harakat, s-sahm li ma-kayrjja3ch, w l-text dyal s-share. Zdt tests.
3. L-test dyal drag: ila 7rrkti s-sba3 b 7arka wa7da kbira, Flutter kay-3iyyet ghir l-`start` (machi `update`): daba l-test kay-7rrk 3 mrat.
4. **Reboot dyal l-laptop** (ma-dernahch ana) mssa7 `/tmp` (l-scripts dyal Chrome w mutation): rj3thom mn l-transcript dyal l-session.
5. Mra wa7da l-script dyal Chrome tweqqef f n-nos (`window.__media` khawi); l-mra lli mor-ha **37 mn 37**. Ma-9dertch n3awd l-mochkil.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), dkhl b alice → `/dev` → "Track search sheet" → ktb `daft punk` → play.
2. Sed l-sheet, dghet s-sahm "Back to the app" (**ma-t3awdch F5**). Dghet 3la l-card → t-7ll l-page. Chof: nfs l-ghnya, nfs l-wa9t.
3. Dghet 3la l-khat f 75%: l-ghnya kat-mchi l 0:22. Jerr mn 50% l 20%: kat-rj3 l 0:06. Pause, w jerr: kat-bqa mpausiya. Sir l n-nihaya, w dghet play: kat-bda mn l-blasa li khtariti.
4. Dghet **Share Session**: f Chrome 3la Linux kayt-7ll mail (7it l-browser ma-3ndouch share sheet); f t-telifoun kayt-7ll share sheet dyal n-nidam.
5. Dghet s-sahm: kat-rj3 l tab li kunti fih w l-card mazal tamma.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + Deezer 7a9i9i, **37 mn 37**; `<audio>` 7a9i9i): nfs l-`<audio>` (wa7ed), l-khat kay-tab3 s-sout, tap 75% → 23 s, drag 50%→20% → 6.7 s, mor n-nihaya: seek → 15 s w play kat-bda mn 17 s (machi mn 0), Share kay-3ti text wa7ed, s-sahm kay-rj3 l Home/Events/Playlists, `/player` bla ghnya → "Nothing is playing". **L-apk release** (m3a l-plugin jdid): bnaa (65.3 MB); ma-jerrebtouch f l-emulator.

**Kelmat jdad**
- **seek**: t-9eddem wla t-rja3 f l-ghnya.
- **slider**: l-khat li kayt-7rrk (l-9ari2 dyal s-chacha kay-3rfo b had l-ism).
- **share sheet**: l-9aima dyal n-nidam li kat-wrik l-apps li kat9der tbe3t lihom text.

---

## Mini phase 3.7: Phase 3 check

**Chno dernah**: 3awdt **Phase 3 kamla** b Chrome 7a9i9i + backend 7a9i9i + Deezer 7a9i9i, b `<audio>` 7a9i9i. L-9a3ida dyal l-phase: **"Search Daft Punk w play preview mn ayi page."** Script jdid (`check307`, **31 mn 31**) kay-dir kolchi f flow wa7ed:

1. alice kat-7ll l-track search w kat-ktb `daft punk`: **20 ghnya**, kol wa7da b play, w "Previews are 30 seconds long.", w cover 7a9i9i.
2. Play 3la l-ghnya lowla: **`<audio>` wa7ed** mn `dzcdn.net`, l-wa9t kay-kber. Play 3la tanya: **mazal sout wa7ed**, mp3 okhra (l-path ktbddl), mn l-lowl.
3. Mn Home, Events, Playlists, Profile: l-card kayna, nfs l-ghnya w nfs s-sout. F Settings (7ar9 t-tabs): ma-kaynch l-card, s-sout kaykml.
4. Mn Profile: dghet 3la l-card → Now Playing: nfs l-ghnya, l-khat kay-tab3, dghet f l-nos → 15.8 s, pause, play mn blasa, **Share** kay-3ti text, s-sahm kay-rja3 l Profile m3a l-card.
5. Log out → s-sout kay-wqef; **bob** kay-dkhl f nfs l-browser: **ma-kayn card w ma-kay-sm3 walou**.

**Scripts l-9dam, b3d-ma 3awdt-hom 3la l-build l-akhir**: 3.2 **26/26**, 3.3 **21/21**, 3.4 **35/35**, 3.5 **56/56** (b Figma), 3.6 **37/37**. Script dyal 3.1 ma-kaymkench y-3awd (l-sheet daba live w sowar Figma tmssa7o); l-tests dyal l-look mazal kaykhdmo. Zdt l-script dyal 3.2 w 3.5 chwiya (3.2: jouj skhoutat tbddlo b l-yd; 3.5: l-khat slider mn 3.6).

**Arqam**: **2237 tests** f l-app w **48 tests** f l-backend, `flutter analyze` w `dart format` nqiyyin; l-apk release (m3a `just_audio` w `share_plus`) **65.3 MB**; ma-kayn-ch `.env` wla secret f git; alice w bob rjjo3 l data dyalhom (seed), l-friendship `ACCEPTED`.

**Ma-jerrebtch**: f t-telifoun (emulator): ma-sma3tch s-sout w ma-chftch share sheet 3la Android/iOS. Preview li tbqa mpausiya akther mn 3 sa3at (l-adresse kat-sali).

**Nta2ij**: **Phase 3 salat**; l-check ma-l9a ta bug jdid f l-app. L-mochkil l-7a9i9iya l-ali l9ahom Chrome (f 3.3, 3.4, 3.6) tsl7at f l-merhala dyalha.

**Mochkil mn berra**: l-laptop 3awd tbda (reboot) f 3.6 w `/tmp` tmssa7: rj3t l-scripts mn l-transcript dyal l-session.

**L-9adiya li jaya**: Phase 4 (Events). L-merhala **4.1** hiya backend (WebSocket login, gap G3).

---

## Mini phase 4.1: [BACKEND] WebSocket login w visibility (G3)

**Chno bghina**: l-WebSockets (`/ws/events/<id>/` w `/ws/playlists/<id>/`) kanu **maftou7in l-kolchi**: ayi wa7ed 3ndo l-id y9der y-sm3 7ta l-events l-private. Daba kol socket kay-7taj **token** f l-adresse: `ws://localhost:8000/ws/events/<id>/?token=<access>`.

**Achno tbddel (f `backend/`)**
- `core/ws_auth.py` → `JwtQueryAuthMiddleware`: kay-9ra `?token=` mn l-adresse w kay-9ellb 3la l-user b nfs t-tchkik dyal REST (signature, l-wa9t, **access** machi refresh, w l-user active). Hiya li t-7allat blasst `AuthMiddlewareStack` f `core/asgi.py`.
- L-consumers (event w playlist) **kay-rfdo qbel `accept()`**: bla token wla token ghalat → code **4401**; event/playlist ma-kaynch, id machi UUID, wla private w nta ma-t9drch tchoufo → code **4404** (nfs l-jawab f l-7altin, kif REST).
- Qa3ida wa7da l-visibility: `events_visible_to(user)` w `playlists_visible_to(user)`; kay-st3mlhom **REST (l-list) w socket**. (Bla ma-nkherbo l-voting: `user_can_see_event` kay-st3mlha `validate_voting_eligibility`.)
- **Tests**: **79** f l-backend (men 48): 31 jdad (client dyal Channels): bla token, token ghalat/mafsi5/refresh/mzwwar b mfta7 akhor, user mashi active wla mamsou7, event public/private (host, mdawwa3 bl-invite, ghrib), id machi UUID, ping/pong, w suggestion kat-wsl l-messsage l-event wa7ed bark.

**L-bug l-7a9i9i li l9ito f Chrome 7a9i9i (gap jdid G23)**
Mli khdemt socket 7a9i9i f Chrome w **b3d-ma wa7ed kan-sm3**, kol **suggest w vote** kan-dir **500** (!). L-sabab: `added_by` f l-queue kan UUID (object), w Redis (msgpack) ma-kay-9drch y-sift UUID. Mli ma-kayn ta wa7ed kay-sm3 kan-khdem, donc l-tests ma-chafoush. **7allitha**: `get_serialized_queue` w `get_serialized_playlist_tracks` daba kay-douzo mn JSON (text w arqam ghir). Zdt test li kay-khdem 3la Redis l-7a9i9i (suggest w vote w socket sam3), w kay-tfshl bla l-7all.

**Kssra (deliberate breaks)**: **26** f l-backend, kolhom tfshlo f n-nihaya (wa7da kant mkhtlfa walou: `or not tokens[0]` 7ydtha mn l-code).

**Kifach tchecki**
1. `make backend-up`, `make backend-test` (**79 OK**).
2. Mn Chrome: f consola dyal `http://localhost:8000/admin/login/` jrrb `new WebSocket("ws://localhost:8000/ws/events/<id>/")` bla token → kay-fashal; m3a `?token=<access>` mn login → kay-7ll.
3. **Ma-t3wlch 3la `about:blank`**: Chrome kay-7ber l-websocket mn `about:blank` l-localhost; mn page dyal `localhost` kay-khdem (l-app f 5003 → ws 8000 kayt-jrrb f 4.x).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + backend 7a9i9i, **19 mn 19**): bla token wla token ghalat wla refresh → ma-kay-7llch; bob kay-7ll event public w kay-3ti `pong`; bob mrfoud 3la event private 7ta y-dir lih alice invite; id machi UUID mrfoud; playlist b nfs l-qa3ida; w bob (li kan-sm3) **kay-tl9a QUEUE_UPDATED** mn suggestion dyal alice.

**Kelmat jdad**
- **middleware**: wra9a li kat-douz 3liha kol connexion qbel l-consumer (hna: kat-9ra l-token).
- **close code**: raqm li kay-3ti sabab l-fermeture dyal socket (4401 / 4404).

---

## Mini phase 4.2: [BACKEND] Suggest-track check (G5)

**Chno bghina**: 9bel, ayi wa7ed login y9der y-9tr7 ghnya l-event **private** (7ta ila ma-kaychoufo ch). Daba kat-7ttl nfs l-qa3ida dyal l-vote: ila ma-t9drch tchouf l-event → **403** b nfs l-jomla: `This event is private and you are not invited.`

**Achno tbddel**
- `SuggestTrackView` (`backend/apps/events/views.py`): f l-bidaya kat-st3ml `user_can_see_event(event, user)` (nfs l-fonction li kat-st3mlha `validate_voting_eligibility`); ila la → 403 w **walou ma-kaytktb** w **walou ma-kaytb3t** l-listeners.
- Li y9der y-9tr7: host, l-mdawwa3 (invite), w ayi wa7ed f event public. L-licence dyal invite hiya ghir l-votes (event public b licence kay-9bl l-suggestions: test kay-9ol hadchi).
- **Tests**: **89** f l-backend (men 79): 10 jdad. **Kssra**: 8 jdad, kolhom tfshlo (**34** f l-kol).
- Jrrabtha 3la backend 7a9i9i (**12 mn 12**): bob (ma-mdawwa3ch) → 403 w l-queue khawya; b3d-ma alice dawwa3to → 201; l-vote kay-3ti nfs l-jomla; event public b nfs l-7ala l-9dima; l-ghnya mra tanya → 400; bla login → 401; event ma-kaynch → 404.

**Kifach tchecki**: `make backend-test` (89 OK); f Swagger (`/api/docs/`) b token dyal bob: `POST /api/events/<id private dyal alice>/tracks/` → 403.

---

## Mini phase 4.3: Location helper (`geolocator`)

**Chno bghina**: 7aja wa7da li kol ma-ghadi n-7tajo l-position (l-qa3ida dyal "Location and time" f room, "Nearby"...) ghadi t-st3mlha. Dir 3la chi ma-t-7tajch l-position f l-bidaya dyal l-app: **kat-sowl l-user 7ta ykoun l-7ajat 7a9i9i**.

**Achno tzad**
- `distanceInMeters(...)` (`lib/core/location/distance.dart`): l-mosafa b l-metr, **nfs l-formule (haversine) w nfs n-nisf l-9otr (6371000 m) dyal l-backend**, bach t-telifoun y9der y-9ol "nta b3id" 9bel ma-ygoulha s-serveur. `GeoPoint(latitude, longitude)` b `distanceTo`. L-tests kay-9arno 8 mosafat b l-arqam li 3tahom l-backend (Paris→London 343556.06 m, Eiffel→Louvre 3162.5 m, pole→pole, 3bra l-antimeridian...): nfs r-raqm l-9ota mn miliyoun d l-metr.
- `distanceText(m)`: `85 m`, `999 m`, `1.2 km`, `12 km`.
- `LocationService.currentPosition()` (`location_service.dart`): kat-3ti `GeoPoint` wla kat-rmi `LocationException` b jomla l-user: l-location mtfiya, rfd (9ader y-3awd), rfd l-abad (khass setting dyal telifoun/browser), wla ma-t9rach l-position. `GeolocatorLocationService`: kat-chof wach l-location khdama, **kat-sowl l-user ghir ila l-permission `denied`** (machi ila mwafiq wla mblokyi), kat-9ra b a3la d9a w 15 tanya max, w kol khata2 mn l-plugin kat-wlli wa7da mn l-4 problemes.
- `locationServiceProvider` (f t-tests: fake).
- **Platforms**: Android `ACCESS_COARSE_LOCATION` w `ACCESS_FINE_LOCATION` (bla background); iOS `NSLocationWhenInUseUsageDescription` b jomla; test f `test/android/manifest_test.dart` kay-7afed 3lihom.
- F `/dev`: section **Location** b bouton **My position**: kay-wri latitude, longitude w l-mosafa l Eiffel Tower.
- Tests: **2288** (men 2237): 51 jdad. Kssra: **56**, kolhom tfshlo (jouj ma-kano ka-ybddlo walou: `hashCode` dyal point w `onPressed: null` w l-bouton kay-ignori taps; w test wa7ed na9s: l-modda 15 tanya dyal l-provider).

**Kifach tchecki**
1. `make mobile-run` (Chrome) → `/dev` → t7t "Location" → **My position** → Chrome kay-sowlk (Allow) → kayban latitude/longitude w `Eiffel Tower: ... km`.
2. Block l-location f Chrome (l-9ofl 9dam l-adresse) w 3awd dghet: l-banner "Location is blocked...". **Ma-jerrebtch f t-telifoun**.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **10 mn 10**; l-permission w l-position b DevTools): bla sowal mli kat-7ll l-page; Paris → `Latitude 48.85660, longitude 2.35220` w `Eiffel Tower: 4.2 km`; **5 blayes (Paris, l-borj nafso, zanqa b3ida b 100 m, Marseille, New York) kay-3tiw nfs t-text dyal l-mosafa li kay7sbha l-backend** (`0 m`, `100 m`, `662 km`, `5833 km`); mli kayn rfd: banner b jomla w bla position; mli t-3awd t-jarreb w kayn mwafiq: l-banner kay-mchi w l-position kat-ji. **L-apk release** (m3a l-plugin w l-permissions) bnaa: 65.4 MB, w `aapt2` kay-wri l-jouj permissions.

**Kelmat jdad**
- **haversine**: l-formule li kat-7seb l-mosafa 3la l-kora l-ardiya.
- **permission**: l-ijaza li kat-3tiha l-system l-app (hna: l-position).

---

## Mini phase 4.4: Events, l-look dyal foq (title, radar, search, chips)

**Chno bghina**: l-page dyal tab **Events** tban b l-foq kif f Figma (`1:502`): l-header, l-3enwan, bouton l-radar, sandoq l-bahth w l-chips. **L-cards (Live Near You...) ghadi ydkhlo f 4.5.**

**Achno tzad**
- `EventsPage` (`events_page.dart`): `AppHeader` b smiya **Events** w tswira dyalek (`MyAvatar`), w t7tha l-page kat-scrolli (24 pixel f l-ekhir, w blasa l bottom bar).
- `EventsIntro`: l-3enwan **Discover Events** (Plus Jakarta 22), jomla sghira tht-ha 3la 2 s-tour (l-kelma `queues` wa7dha f tani s-tr kif f Figma), w **bouton l-radar** (40 x 40, zrq 7ader, radar cyan). L-bouton ma-kayt3ml walou db: **Nearby** ghadi y-st3mlo f 4.6.
- `EventFilterBar`: s-satr dyal **5 chips** (Live now, Nearby, Starting soon, Public, Invite-only): 36 3la l-3ali, kol chip 32, 6 binathom, kat-bda 20 mn l-isar w **kat-scrolli 3la l-janb**. Chip mcha3l (on) cyan b kelma k7la; li ma-mcha3linch b loun l-card. **Live now** mcha3l mn l-bidaya (kif f Figma), w t9der tcha3l bzaf d chips m3a b3d. **Daba l-chips kat-bdel ghir l-loun** — l-lista li kat-filtrer kat-ji f 4.6.
- sandoq l-bahth howa nfs `AppTextField` dyal l-app (loupe, w x mli kayn text); daba kay-9bel text w safi.
- `MyAvatar`: tswira sghira dyal l-user (32), katqra mn `myProfileProvider`: **Profile w Events** kay-wriw nfs tswira.
- **Ma-rsmnahach** (4.6 ghadi y-9arrer): icon dyal cast w n-no9ta l-khdra 3la tswira (ma-3ndhom walo f l-backend); f Figma chip smito *Nearby (IoT)*, hna *Nearby*; chips d style (*Vinyl Session*, *Lo-Fi*) la7ed l-event ma-3ndo style f l-API; l-loupe f Figma 15 w f l-app 18.
- Tests: **2326** (men 2288): 38 jdad. Kssra: **76**, kolhom tfshlo (wa7da kant b7al b7al: l-3ard dyal radar 20 ma-kay-bddl walou 7it l-3ali howa li kay-7ded).

**Kifach tchecki**
1. `make mobile-run` (Chrome) → login b alice → tab **Events**.
2. Qarn b Figma `1:502` (l-foq): l-3enwan, l-jomla 3la 2 s-tour, bouton l-radar, l-bahth, l-chips. Dghet 3la chip: kat-wlli cyan; 3awd: kat-rj3. Scrolli l-chips b l-fa2ra l janb: kat-tl3 **Invite-only** kamla.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **30 mn 30**, 3la janb l-tswira dyal Figma): l-blayes dyal l-header, l-3enwan, l-jomla (36 3la l-3ali = s-tran), bouton l-radar, l-bahth w l-chips (b l-pixel); l-lwan (chip mcha3l, chip ma-mcha3lch, l-bahth, l-page) b nfs l-arqam dyal Figma; dghet 3la chip, kitaba w x, w scroll l janb ta l-chip l-akhira kamla. Farq sghir: l-jomla 280 3rd 3wad 268 (7it l-7oroof dyal l-telifoun kbar chwiya, w kan khassha tqta3 mn ba3d `shared`).

**Kelmat jdad**
- **chip**: zorr sghir b chakl 7ab (pill) kay-khtar bih l-user filter.
- **scroll sideways**: scroll l janb (machi foq w t7t).

---

## Mini phase 4.5: Events, l-look dyal l-cards (Live Near You, Your Invitations, Popular Tonight)

**Chno bghina**: t7t l-chips, tab **Events** kay-wri 3 sections kif f Figma (`1:502`), **b data mzywra (fake)**: l-data l7a9i9iya katji f 4.6. Kol card katkhbbi chi 7aja ila l-backend ma-3ndoch ldaba (RSVP, Lossless, 3dad l-mostamin3in...).

**Achno tzad**
- `EventsSectionHeader`: s-satr li foq kol section (24 3la l-3ali): l-3enwan b Plus Jakarta 18, klma sghira 3la l-limn (*Radar active*, *1 pending*, *See all*), w icon khdra 9bel l-3enwan f *Live Near You*.
- `LiveNearYouCard` (350 x 380): tswira 176 b dégradé l t7t, badge *Live now · 120 m away*, smiya dyal l-event, l-host b tswira sghira, l-ghnia li kat-tdor b 3 d l-3wad sghar, w zorrin **Join Room** w **Preview track**.
- `InvitationCard` (350 x 145.5): tswira dyal l-wa7ed li 3raq-k b envelope sghira cyan, *Julian invited you*, smiya dyal l-event b cyan, l-wa9t b sa3a sghira, w **Accept** / **Decline**.
- `PopularEventCard` (350 x 146): tswira 64, pill **Public** (khdar ghamo9) wla **Invite-only** (rmadi b qfl), *Starts in 40m*, smiya, l-host, w satr t7t: l-ghnia li jayya (*Up next*) wla l-theme.
- `EventButton`: zorr wa7ed mdawwar (corners 12) li b-hado m3mlin *Join Room*, *Accept* w *Decline*. W style jdid f `AppText`: `body11Medium` (Inter Medium 11) l pills.
- **Ma-rsmnahomch** 7it l-API ma-3ndhach: *Lossless*, 3dad l-mostamin3in (*34*), l-host t-tani (*& Marcus*), *Playing on Proximity Rig 02*, *Private Lounge*, **RSVP** w l-3dad dyalo w l-wjouh, *Verified Members*, *04:29*, *Curated queue*, *Request Invite*. B-hada l-cards 9sar mn Figma (380 3la 382, w 146 3la 198 w 218).
- Daba l-zrar w l-cards **ma-kaydirou walou** (l-looks ghir): f 4.6 kayt-wslo b l-backend.
- Tests: **2428** (men 2326): 102 jdad. Kssra: **332** (programme sghir kay-bddl 7aja wa7da f kol marra: raqm, loun, dil, klma, true/false...), kolhom tfshlo 3ada **28** li ma-kay-bddlo walou f l-chacha (b7al l-3ard dyal icon ila l-3ali howa li kay-7ded).

**Kifach tchecki**
1. `make mobile-run` (Chrome) → login b alice → tab **Events** → scrolli l t7t.
2. Qarn b Figma `1:502`: 3 sections b nfs t-tartib, nfs l-alwan w l-masafat (ghir l-7ajat li tkhbbat).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **49 mn 49**, l-chacha twila 390 x 1700 bach tban kolha): kol text w zorr f blastu (Figma n9ass l-7ajat li tkhbbat), l-alwan b7al b7al, w l-bandat li ma-tmssuhach l-7ajat li tkhbbat (l-headers, invitation card, foq dyal 1st popular card) farqhom 4 l 6 mn 255.

**Kelmat jdad**
- **fake data**: ma3lomat mzywra bach nchofo l-look 9bel ma-nwslo l-backend.
- **pill**: label sghir mdawwar mn jnab (*Public*, *Invite-only*).
- **badge**: 3alama sghira f rkn dyal tswira.

---

## Mini phase 4.6: Events live (l-events mn l-backend)

**Chno bghina**: tab **Events** ma-b9atch b data mzywra: kat-qra l-events l7a9i9iyin mn l-backend (`GET events/` w `GET events/invitations/`), l-chips w s-sandoq dyal l-bahth kay-filtriw **f t-telifoun**.

**Achno tzad**
- `EventRoom` (`lib/data/event_room.dart`): event kif kayjib l-backend (smiya, l-host, l-licenses, l-blasa, l-wa9t, 3dad l-ghani f l-queue) b `isLive`, `startsSoon`, `hasEnded`. `EventsRepository` + `eventsProvider`: l-jouj dyal l-calls kay-tchargaw m3a b3d, w ila wa7d tfshl kayban banner wa7ed b **Try again**. Kay-3awd yt-charga mli kay-tbddl l-user wla l-server.
- L-page: spinner mli kat-tcharga, banner mli kat-tfshl (foq dyal l-page kay-b9a), w 3 sections mn `buildSections`.
- **Rules** (kolhom f t-telifoun): l-bahth kay-qlb f smiya, wasf w smiyt l-host. L-chips 3 groupes: *Live now* / *Starting soon* (wa7ed wla t-tani), *Nearby* (l-venue 2 km men l-position), *Public* / *Invite-only* (wa7ed wla t-tani). F l-groupe l-chips kay-zidou, binat l-groupat kay-n9so. Event li salat ma-kayban 9ettan. Event li t-3rdat 3lih kayban **merra wa7da**, f *Your Invitations*. *Popular Tonight*: l-baqi, l-queue l-twila lawla. *Live Near You*: a9rab event live, **ghir mli Nearby mchaal** w l-position m3rofa.
- **Nearby** (l-chip w zorr l-radar b nfs l-3amal): kay-sowl 3la l-position **ghir mli t-dghet 3lih**. Ila kayn mochkil (rfd, blokyi, l-location mtfiya) kayban banner b jomla w **Try again**, w l-chip kayb9a mtfi. Mli tteffih l-position katnsa.
- **Decline**: kay-khbbi l-invitation f t-telifoun ghir (l-backend ma-3ndoch decline, G12), w ma-kay-sift walou.
- L-cards daba: bla tswira (mrb3 ghamo9 b note), bla tswira dyal l-host, *Live Near You* bla satr dyal l-ghnia, w *Popular Tonight* kat-qol `Queue: 3 tracks`. Bla *See all*.
- Tests: **2573** (men 2428): 145 jdad. Kssra: **476** (programme + b l-yed), kolhom tfshlo 3ada **32** li ma-kay-bddlo walou f l-chacha.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome) → login b alice → tab **Events**: kayban *42 School Rooftop Party* (Popular Tonight, *Public*, *Live now*, *Queue: 3 tracks*).
2. Dghet 3la chips w kteb f l-bahth. Dghet 3la **Nearby** → Chrome kay-sowlk (Allow) → *Live Near You* b `Live now · ... m away`.
3. Event privé: b Swagger dir event b `is_public: false` b alice. Login b bob: ma-kaybanch. Dir `POST events/{id}/invite/` l bob: kayban f *Your Invitations*.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i m3a l-backend 7a9i9i, **40 mn 40**): *42 School Rooftop Party* kayban; l-chips w l-bahth kay-filtriw (b events li dert b l-API m3a wa9t); Nearby ma-kay-sowlch f l-bidaya, mn ba3d kay-wri *Live Near You* b `111 m`; rfd l-position kay-3ti banner w *Try again* kay-khdem; **event privé kayban ghir l-host w l-mdawwe3: bob ma-kayshoufouch, mli alice kat-3rdo kayban f *Your Invitations*, Decline kay-khbbih f t-telifoun w l-backend kay-b9a 3ndo l-invitation**; mli l-backend mtfi kayban banner w **Try again** kay-jib l-events mli kay-rj3. L-events li dert hiyya mamsou7a.

**Kelmat jdad**
- **filter**: tsfiya dyal l-lista (hna f t-telifoun).
- **invitation**: dawa li kat-ji mn wa7ed bach tdkhl l event privé.

---

## Mini phase 4.7: Create Room 1, l-hawiya dyal l-room (title w description)

**Chno bghina**: page jdida `/events/create` (Create Room, l-merhala 1 mn 2): foq dyalha kif f Figma (`1:1098`): l-header, satr "STEP 1 OF 2", w l-bloc **Room Identity** (smiya dyal l-session w l-wasf). **L-looks ghir**: ma-kat-sift walou w ma-katchecki walou (hadchi f 4.10).

**Achno tzad**
- Route `/events/create` (bla bottom bar, kat-tla3 mn t7t b7al Now Playing). Ma-kayn hta zorr kay-7ellha db: kat-t7ell b l-adresse; zorr *Create Room* dyal Home ghadi y-dfe3ha mn ba3d.
- `FrostedTopBar`: l-header dyal Now Playing **tnqel l blasa mocht-raka** (`shared/widgets`) bach jouj dyal s-safahat y-st3mlo nfs l-wa7ed: 64 3la l-3ali, loun l-page b 85 f l-mya foq blur, sahm l t7t li kay-sedd, `MUSIC ROOM` w smiyt s-safha, w zorr l-profile.
- `CreateRoomStepBar`: `STEP 1 OF 2` + "Room Details & Voting Rules" + barra sghira (nss mmlouya).
- `RoomIdentitySection`: l-3enwan *Room Identity* b waveform cyan, l-7aql *Session Title* b qalam sghir, w l-mintiqa *Atmosphere & Queue Etiquette* (sa3a 2 s-tour, tkbar hta 6).
- `AppTextField` 3and jouj khyarat jdad (mtfyyin b default, f s-safahat l-khra ma-tbddl walou): `dense` (look dyal had l-form) w `trailingIconAsset` (l-qalam).
- **Ma-rsmnahach**: *Visual Persona & Sleeve* (s-swar w *Upload Custom*) 7it l-event ma-3ndo tswira f l-backend. L-title 200 7arf (7ad dyal l-backend).
- Tests: **2632** (men 2573): 59 jdad. Kssra: **130**, kolhom tfshlo 3ada **13** li ma-kay-bddlo walou f l-chacha.

**Kifach tchecki**
1. `make mobile-run` (Chrome), login b alice, w kteb `localhost:5000/events/create` f l-adresse (l-port howa dyalek).
2. Qarn b Figma `1:1098` (l-foq): l-header, STEP, Room Identity, l-3enwan w l-wasf. Kteb f l-jouj. Dghet 3la sahm (l-foq) → kat-rj3 l tab **Events**.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **28 mn 28**, b nfs l-kteba dyal Figma): kol text w zorr f blastu, l-alwan b7al b7al (l-header, l-step, l-3enwan, l-7aql, l-mintiqa: farq 4 l 12 mn 255), l-jouj kay-9blo l-kteba w l-wasf kay-tkber l 2 s-tour, sahm kay-rj3 l Events w zorr l-profile kay-7ell Profile.

**Kelmat jdad**
- **frosted**: header m3a blur: mn lor kaydouz l-page w tban mchwcha.
- **dense**: kthafa: dkhl chwiya mn l-7ajat (l-label, l-padding).

---

## Mini phase 4.8: Create Room 1, l-wa9t w l-blasa (Time & Spatial Anchor)

**Chno bghina**: t7t *Room Identity*, bloc jdid **Time & Spatial Anchor** kif f Figma (`1:1098`, l-west): l-wa9t dyal l-bidaya w s-sed (zouj dyal l-bouyat) w l-blasa. **L-looks ghir** (ma-kayt-bddl walou b l-yed, w ma-kayt-checka walou: hadchi f 4.10).

**Achno tzad**
- `TimeAndPlaceSection`: l-3enwan (b icon dyal sa3a), zouj dyal `RoomTimeTile` (169 x 68, binathom 12): **Starts** w **Closes**: smiya sghira, s-sa3a kbira (Plus Jakarta 18), w pill sghira dyal nhar (*Tonight*, *Tomorrow*, *Oct 27*; f Closes: *+1 Day*), w t7thom `RoomPlaceCard`: bouton sghir (tile) b pin, smiya w satr.
- Nfs l-3enwan dyal *Room Identity* daba kay-st3mel `RoomSectionHeading` (wa7ed l jouj).
- 3 dawal jdad f `event_time_text.dart`: `timeOfDayText` (*9:00 PM*), `dayWordText` (*Tonight* mn 6 d l-3chiya, *Today*, *Tomorrow*, wla t-tarikh) w `closeDayText` (*+1 Day*; walou ila ghlaq nfs nhar).
- S-safha kat-bda l-event f **s-sa3a l-jaya** w kat-ghlaqo **b3d 5 sa3at** (b7al Figma 8 PM → 1 AM). Ma-kayn hta blasa: l-card rmadiya w kat-qol *No place yet*.
- **Ma-rsmnahach**: l-hardware (*Sonos Arc...*) w *Active Radar* (l-backend ma-3ndoch), w smiyt l-blasa (*Brooklyn Loft Studio*). **Slider dyal l-radius ma-hnach**: f Figma howa jwa l-card dyal *Location + Time Restricted* mn l-qawanin d t-tasswit, donc f 4.9.
- Tests: **2683** (men 2632): 51 jdad. Kssra: **179**, kolhom tfshlo 3ada **10** li ma-kay-bddlo walou f l-chacha.

**Kifach tchecki**
1. `make mobile-run` (Chrome), login b alice, w kteb `/events/create` f l-adresse.
2. Qarn b Figma `1:1098`: l-bloc *Time & Spatial Anchor* (l-s-sa3a ghadi tkoun mkhtalfa 7it hiya sa3a dyalek, w s-swar ma-kaynch).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **17 mn 17**): l-3enwan w l-bouyat w l-card f blayes dyal Figma (mn 7ssab 192 pixel 7it ma-rsmnach s-swar), l-bouyat kat-qol jomla wa7da l screen reader (*Starts, 4:00 AM, Today*), w l-alwan b7al b7al (l-bouyat, l-pill, l-card).

**Kelmat jdad**
- **pill**: bouton sghir mdawwar (hna: kalima dyal nhar).
- **tile**: mrb3 sghir (hna: bouya dyal sa3a wla dyal blasa).

---

## Mini phase 4.9: Create Room 1, qawanin t-tasswit (Democratic Voting Rules)

**Chno bghina**: l-bloc l-akhir mn l-form dyal Figma (`1:1098`, l-t7t): **Democratic Voting Rules**: l-switch **Public / Private**, 3 qawanin, w mli t-khtar *Location + Time* kay-tban sndoq dyal l-radius w l-wa9t. **L-looks ghir** (ma-kat-sift walou: hadchi f 4.10), walakin l-switch, l-qawanin w l-barra **kay-khdmo**.

**Achno tzad**
- `RoomAccessSwitch`: sndoq ghamo9 b zouj dyal zorrin (*Public (Nearby)* w *Private (Invite)*), li mchaal kay-tl3 w icon dyalo cyan.
- `RoomRuleCard` (3 mrat): radio, smiya (*Everyone in Room*, *Invited Circle Only*, *Location + Time Restricted*), klma sghira (*Open*, *Curated*) w satr. L-qa3ida li mkhtara loun l-card, w *Location + Time* ki-tban mnha `RoomRadiusBox`.
- `RoomRadiusBox`: **Voting radius** b l-3dad dyal l-metr (10 l 110, b 10), **barra** t-qdar t-dghet 3liha wla t-jerrha, **Active Window** (sa3at dyal l-event) w molahaza.
- `VotingRule`: kol qa3ida 3ndha l-licenses dyalha: *Everyone* (jouj tfaw), *Invited only* (`requires_invite_license`), *Location + Time* (`requires_geo_time_license`).
- S-safha kat-bda b *Public* w *Everyone in Room* w radius 50 (b7al Figma). L-3dad 3la 40 f l-mya dyal l-barra = 50 m.
- **Ma-rsmnahach**: *IoT Active* w l-barq, jomla dyal *Hardware...* (l-backend ma-3ndoch IoT; l-satr kay-qol dakchi li kay-dir l-backend) w *Proximity Rig* (smiya *Voting radius*). Zorrin dyal l-switch 3ndhom nfs l-3ard (nss nss) 7it Figma khlla fraghat 3la l-limn.
- Tests: **2771** (men 2683): 88 jdad. Kssra: **218**, kolhom tfshlo 3ada **34** li ma-kay-bddlo walou f l-chacha.

**Kifach tchecki**
1. `make mobile-run` (Chrome), login b alice, `/events/create`, w scrolli l t7t.
2. Dghet 3la *Private (Invite)* → kay-tl3. Dghet 3la **Location + Time Restricted** → kayban sndoq l-radius. Dghet wla jerr l-barra → l-3dad kay-tbddl mn 10 l 110. Dghet 3la *Everyone in Room* → sndoq kay-mchi, w mli trje3 l *Location*, l-3dad dyalek mazal.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **32 mn 32**, s-safha twila 1300): kol text w zorr w barra f blastha (Figma - 192 pixel 7it ma-rsmnach s-swar), l-alwan b7al b7al (l-switch, radio abyad w cyan, l-cards, l-barra khdra), tap/drag 3la l-barra kay-3ti 10 l 110 m, w l-switch w l-qawanin kay-tjawbo.

**Kelmat jdad**
- **radio**: dayra sghira li kat-khtar wa7ed mn 3dd (b7al kolchi f wa7ed l-qa3ida).
- **slider**: barra li t-jerrha bach tbddl 3dad.

---

## Mini phase 4.10: Create Room 1, qawanin d l-form (l-qiyam kat-bqa, t-tahqoq, l-wa9t w l-blasa)

**Chno bghina**: l-form dyal **Create Room** ykhdem b s-sah. L-qiyam li ktebti **kat-bqa** (7ta ila sddity s-safha), l-wa9t **kay-t-tbddl**, **Use my position** kay-jib l-blasa, w ila ktebti chi 7aja ghalta kay-tban jomla w z-zorr ma-kay-mchich l l-review.

**Achno tzad**
- `CreateRoomDraft` + `createRoomDraftProvider`: l-"mosawwada" li fiha kolchi (title, description, start, close, public/private, l-qa3ida, l-radius w l-position). Kat-bqa 7ta ila khrejti mn s-safha wla mchiti l l-review w rj3ti b **Edit**. Kat-bda mn jdid ghir ila tbddl l-user li dakhel.
- **L-wa9t**: dghet 3la **Starts** wla **Closes** → kay-tl3 l-calendar w morah l-sa3a (`pickRoomTime`). Ila bddlti Starts, Closes kay-mchi m3ah (kay-bqa nfs t-toul).
- **L-blasa**: l-card kat-qol *No place yet* w fiha zorr sghir **Use my position** (mn ba3d kay-wlli **Update**). Dghta wa7da kat-sowwal t-telifon, kat-bayn spinner, w mn ba3d *My position* m3a l-arqam. **Ma-kat-sowwalch** mli t-7ll s-safha. Ila rfdti, jomla dyal l-mochkil kat-bayn f l-card b loun l-error.
- **T-tahqoq**: (1) l-title darori (*Give your room a name.*), (2) l-close khassha tkon morah l-start (*It must close after it starts.*), (3) l-qa3ida *Location + Time Restricted* kat-7ta7 position (*Add your position to use this rule.*). Jomlat l-title w l-blasa kat-bayn ghir morah ma-tdghat 3la z-zorr; jomlat l-wa9t kat-bayn mli tbddl l-wa9t. Ila kayn mochkil, z-zorr ma-kay-mchich, w s-safha kat-nzl l awwal mochkil.
- `CreateRoomFooter` (Figma `1:1325`): satr (40) fih icon, jomla li kat-lakhkhas l-room (*Public Room · Everyone votes*, *Public Room · 50 m geofence*) w nqta (khdra ila l-form mzyan, rmadiya ila la), w t7tha zorr kbir (48) b glow. Kat-bqa f s-safha (ma-hiyach tabita) b7al Figma.
- **Fraq m3a Figma**: z-zorr kay-qol **Review Room** (Figma: *Create Room & Open Queue*) 7it l-room kat-t-sayb mn ba3d l-review; w ma-rsmnach *Sonos Arc master* (l-backend ma-3ndoch hardware).
- S-safha dyal **Review** (`/events/create/review`) daba ghir placeholder b zorr **Edit**: f 4.11 kat-rsm.
- Tests: **2896** (men 2771): 125 jdad. Kssra: **169**, kolhom tfshlo 3ada **10** li ma-kay-bddlo walou f l-chacha. L-programme l9a 8 tghrat 7a9i9iya (mthl: l-qima l-mohmala, fraghat 6 w 8, l-wa9t li toulo sifr) w kol wa7da 3titha test; w satr wa7d ma-kan kay-khdem 3la walou (nssinah).

**Kifach tchecki**
1. `make backend-up` w mn ba3d `make mobile-run` (Chrome), login b alice, `/events/create`.
2. Dghet 3la **Review Room** w l-title khawi → kat-bayn *Give your room a name.* t7t l-box. Kteb chi smiya → t-mchi l-jomla.
3. Dghet 3la **Starts** → calendar → OK → sa3a → OK. Bddl **Closes** l wa9t 9bel l-start → kat-bayn *It must close after it starts.*
4. Khtar **Location + Time Restricted** w dghet **Review Room** → *Add your position to use this rule.* Dghet **Use my position** → kat-tl3 l-blasa (f Chrome khass t-semah l-location).
5. Mli t-koun l-form mzyan: **Review Room** kay-7ll s-safha dyal Review, w **Edit** kay-rje3k w kolchi mazal.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i b l-backend l-7a9i9i, **41 of 41 mn 41 of 41**): footer f blastu w b nfs l-alwan dyal Figma, l-jomal kat-bayn b loun l-error w kat-mchi mli tsl7, l-calendar w s-sa3a kay-khdmo (7ta l-wa9t li kt-ktbo), *Use my position* kay-khdem (b rfd: *Location is blocked...*, w b qbol: *48.8966, 2.3184*), w **Review Room** w **Edit** kay-khdmo w l-title w l-blasa w l-qa3ida kay-bqaw.

**Kelmat jdad**
- **draft** (mosawwada): l-qiyam li ktebti 9bel ma-tsayb l-room.
- **geofence**: sewar 7awl blasa (radius b l-metr).

---

## Mini phase 4.11: Create Room 2, s-safha dyal l-review (look)

**Chno bghina**: mli t-dghet 3la **Review Room** f l-form, t-tl3 s-safha dyal **l-review** (Figma `1:286`): kat-chof kolchi li ktebti qbel ma-t-launchi l-room. **L-looks ghir**: **Launch** ma-kayderch walou (f 4.12 kay-sift l-room l l-backend). **Edit** kay-rjjak l l-form w kolchi mazal.

**Achno tzad**
- `ReviewStepHeader`: *STEP 2 OF 2*, *Review & Broadcast*, barra kamla, 3enwan *Review Room Architecture* w jomla wa7da.
- `ReviewHeroCard`: l-cover (176) 7it ma-3ndnach tswira kayban sndoq ghamo9 b nota w fade, pill *Public Room* (wla *Private Room*), w pill *50 m Perimeter* (ghir mli l-qa3ida hiya *Location + Time*), s-satr s-sghir b l-nhar (*SUNDAY SESSION*), l-3enwan, sndoq sghir b waveform, satr dyal l-host (wjh dayr b awa2il l-7rouf w check khdar) *Hosted by Smiytek (You)*, w l-description binn l-ma3qofat b italic.
- `ReviewGovernanceCard`: *Voting & Democratic Governance*, pill khdar (*Open* / *Curated* / *Geofence*), jouj dyal s-sanadiq (*Voting Rule* w *Visibility*), w sndoq ghamo9 kay-qol achno kat-dir l-qa3ida.
- `ReviewWindowCard`: *Broadcast Window*, *5 Hours Live* w *Broadcast Period* b7al `Tonight · 9:00 PM — 2:00 AM +1 Day`.
- `ReviewActionBar`: l-bar li t7t (blur + 95 f l-mya mn loun s-safha): jomla w zorrin **Edit** w **Launch Room & Open Queue**.
- Jdid: `AppText.title16`, 3 dyal l-dwa2 (shadows), 6 dyal l-icons, w `weekdayText` + `durationText`.
- **Ma-rsmnahomch** 7it l-backend ma-3ndoch: *Sound Node Hardware Anchor*, *12 Nearby Audiophiles*, *Promotion Mark*, crossfade, *Crate Library*, *Master Host*, w tswira dyal l-cover.
- Ila l-draft fih mochkil (mthl ila fta7ti l-address b yddk), s-safha kat-rje3k l l-form.
- Tests: **3049** (men 2896): 153 jdad. Kssra: **468**; 358 tfshlo 3ada, w men l-baqi 49 kano 3youb 7a9i9iya f t-tests (dwa2, fraghat, style dyal text, jomla kamla...): kol wa7da 3titha test; l-baqiyin ma-kay-bddlo walou f l-chacha.

**Kifach tchecki**
1. `make backend-up` w `make mobile-run` (Chrome), login b alice, `/events/create`.
2. Kteb smiya w description, khtar **Location + Time Restricted**, dghet **Use my position** (semah l-location), w dghet **Review Room**.
3. Chouf s-safha: l-3enwan, l-pills, l-bitaqat. Dghet **Edit** → kolchi mazal f l-form. Dghet **Review Room** mn jdid, w mn ba3d s-sahm li foq-lli-isar → kat-rje3 l Events.
4. Fta7 `/events/create/review` b yddk (reload) → kat-rje3k l l-form (l-draft khawi).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i b l-backend l-7a9i9i, **32 of 32 mn 32 of 32**): l-klam w l-pills w t-tlata dyal l-bitaqat kaygolo li fl-form, l-bar li foq w ssatr dyal l-header w saff z-zorrin b7al Figma (l-far9 7addo 6 l 12 mn 255 7it l-klam f Chrome tqil), **Edit** kay-rjje3 kolchi, s-sahm kay-khrej l Events, w l-address b yddk kay-rje3 l l-form.

**Kelmat jdad**
- **review**: l-mora9aba l-akhira 9bel ma-t-launchi.
- **perimeter**: s-sewar (radius) 7awl l-blasa.

---

## Mini phase 4.12: Create Room, live (Launch kat-sift l-room l l-backend)

**Chno bghina**: mli t-dghet **Launch Room & Open Queue** f s-safha dyal l-review, l-room **kat-t-sayb 7a9i9a** f l-backend (`POST events/`). Ila l-backend gal la, kat-bayn jomlto f l-bar li t7t w kolchi mazal.

**Achno tzad**
- `NewEvent` (`lib/data/new_event.dart`): l-body dyal `POST events/` b smiyat dyal l-backend (`title`, `description`, `is_public`, `requires_invite_license`, `requires_geo_time_license`, `geo_latitude`, `geo_longitude`, `geo_radius_meters`, `time_window_start`, `time_window_end` b UTC).
- `CreateRoomDraft.toNewEvent()`: kat-dir `NewEvent` mn l-form (l-nsous mqtou3a, l-qa3ida kat-3ti l-licenses, l-blasa kat-tsift ila kayna, l-radius ghir l *Location + Time*).
- `EventsRepository.createEvent`: kat-sift `POST events/` w kat-rj3 l-event jdid (b l-id dyalo). Ila 400, kat-7it `ApiException` b jomlt l-backend.
- `RoomLauncher`: kat-khdem **berra mn s-safha** 7it ila khrejti mn s-safha w l-room f tariq, l-room t-tsayb w l-form t-tmse7. Mli kat-nja7: l-form kat-tmse7 w l-lists dyal Events kat-t-3awd t-t7ml.
- S-safha: mli l-room f tariq, z-zorrin **ka-ystnaw** (ila dghti mrtayn ghir wa7da kat-tsift) w s-sahm dyal Launch kay-wlli spinner sghir. Mli kat-nja7 kat-mchi l **Events** (s-safha dyal l-live room mazal ma-kaynach: 4.13).
- Ila l-backend gal la: jomlto kat-7ell blast s-satr li foq z-zorrin, b loun l-error (b7al *Ensure this field has no more than 200 characters.* wla *Can't reach the server...*), s-safha kat-bqa, w **Launch** w **Edit** kay-3awdo khdmo.
- **Mohim**: tab Events kat-bda b chip **Live now** mchaala, w l-room kat-bda f s-sa3a ljaya, mchi daba. Donc **l-room jdida ma-katban f l-lista 7ta kat-bda**, illa ila dghti 3la **Starting soon** (kat-bda f sa3a wla a9al) wla tfi **Live now**.
- Tests: **3098** (men 3049): 49 jdad. Kssra: **40** (37 tfshlo 3ada, 2 kano 3youb 7a9i9iya: t-tests dima kay-3tiw l-licenses b yddhom, daba kayn test b l-qiyam l-asliya; w wa7da hiya 3ard dyal icon).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), login b alice, `/events/create`.
2. Kteb smiya, dghet **Use my position** (semah l-location), dghet **Review Room** w mn ba3d **Launch Room & Open Queue** → kat-mchi l Events.
3. Dghet 3la chip **Starting soon** → l-room jdida katban f *Popular Tonight*.
4. T2akkad f l-backend: Swagger `http://localhost:8000/api/docs/` wla `GET /api/events/` (b token) → l-room kayna b koul l-qiyam.
5. Jerreb `docker stop musicroom_backend`, dghet **Launch** → kat-bayn *Can't reach the server...*. `docker start musicroom_backend` w dghet **Launch** mn jdid → kat-nja7.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i b l-backend l-7a9i9i, **22 of 22 mn 22 of 22**): 3 rooms tsaybo (public m3a position, private m3a *Location + Time* w 80 m, w wa7da mli l-backend mtfi), kol wa7da t9rat b l-API, w mn ba3d tms7o: ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **launch**: tsift l-room l l-backend.
- **POST**: talab li kay-sift ma3lomat l l-backend bach t-t3mel chi 7aja jdida.

---

## Mini phase 4.13: Live room, l-look (s-safha dyal l-room mn jwwa)

**Chno bghina**: s-safha dyal **l-room l-7aya** (Figma `1:1355`): l-3enwan, l-ghnia li 3ndha aktar tswit, zorr **Suggest a track** w l-lista **Up Next** m3a zorrin dyal t-tswit. **L-looks ghir**: daba kat-ban **ma3lomat sample** (dyal Figma), w l-zorrin ma-kaydirou walou. F 4.14 kat-t-7ml l-room l-7a9i9iya.

**Achno tzad**
- Address jdid: `/events/:eventId` (`AppRoutes.eventRoomFor(id)`). L-address dyal `/events/create` w `/events/create/review` kat-bqa hiya li kat-rbah.
- `LiveRoomTopBar`: sahm l-wra2, *Live Room Session* w tswira dyal l-user. S-safha kat-t-mchi **t7t** l-bar.
- `LiveRoomHeader`: chip *LIVE ROOM*, l-3enwan, *Hosted by Maya Lin • Public Room* w *Voting active*.
- `LiveRoomNowCard`: l-ghnia li fiha aktar tswit: tswira dyal 176, **qors** (disc) kay-tl3 chwiya mn wra tswira, jouj dyal glows m-blurrin, smiya w fannan, barra dyal progress b "handle" w jouj dyal l-awqat, w zorr l-qalb w zorr play.
- `LiveRoomSuggestButton`: zorr cyan *Suggest a track* (kamel l-3ard).
- `LiveRoomQueueHeading` w `LiveRoomTrackRow`: *Up Next*, chip *Democratic Queue*, w kol ghnia b rank, tswira, smiya, fannan w zorr t-tswit (cyan l-ghnia li sawwatt 3liha ana).
- **Ma-rsmnahomch** 7it l-backend ma-3ndoch: toast *Julian just voted*, *34 listening*, *ON AIR*, *Suggest Skip 2/5*, *LIVE SYNC*, *+3 votes in last 2m*, *Queued by...* w note dyal crossfade.
- Zorr play kay-bayn **play** (mchi pause) w l-barra khawya (0:00 / 0:30) 7it walou ma-kay-khdem mazal (l-ghnia kat-khdem f 4.19).
- Jdid: 4 icons, 2 dyal l-dwa2 (shadows), 4 swar dyal sample f `assets/images/room_*.jpg`.
- **3 3youb l9ithom f l-ikhtibarat**: l-"handle" kan f west l-barra (mchi f tarf), l-qors kan b3id b 124 (khditt tarf s-sndoq mchi west dyalo), w jomla *Top voted plays next* kant mqtou3a b 3 nqat (`Spacer` w `Flexible` kanou kay-qsmo l-blasa).
- Tests: **3223** (men 3098): 125 jdad. Kssra: **349** (294 tfshlo 3ada; men l-baqi 26 kano 3youb f t-tests w kol wa7da 3titha test; 29 ma-kay-bddlo walou f l-chacha).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), login b alice, w fta7 `http://localhost:5000/events/abc` (b yddk, ma-kayn 7ta zorr kay-7ellha mazal).
2. Qarn b Figma `1:1355`: l-3enwan, l-card l-kbira, l-qors, zorr l-cyan, w t-tlata dyal l-ghnayat.
3. Dghet 3la sahm l-wra2 → kat-mchi l tab Events (7it fta7ti l-address b yddk).
4. Fta7 `/events/create` → kat-ban l-form dyal Create Room (mchi room).

**Natija dyal t-jriba dyali** (Chrome 7a9i9i, **32 of 32 mn 32 of 32**): s-safha kat-t-7ell b l-address, ma-kayn 7ta bottom bar, l-klam w t-tlata dyal zrrin t-tswit kaynin, w l-bar l-foq, l-header, tswira, l-qors, l-glow, l-3enwan, zorr l-qalb w play, zorr Suggest a track, w tswira w zorr t-tswit dyal t-tlata rows b7al Figma (l-far9 2 l 14 mn 255), s-sahm kay-mchi l Events, w `/events/create` mazal howa l-form.

**Kelmat jdad**
- **disc**: l-qors l-aswad dyal vinyl li kay-tl3 mn wra tswira.
- **handle**: n-nuqta sghira li f tarf l-barra.
- **sample**: ma3lomat mzywra (dyal Figma) bach nchofo l-look.

---

## Mini phase 4.14: Live room, l-queue (kat-t-7ml l-room l-7a9i9iya)

**Chno bghina**: s-safha dyal l-room (`/events/<id>`) **kat-7ml l-room w l-queue mn l-backend** (`GET events/{id}/` w `GET events/{id}/queue/`), b l-ghnayat m-rattba (aktar tswit lowl), w tswit dyali 3la kol wa7da. Mazal z-zrrar dyal t-tswit ma-kaydirou walou (4.15).

**Achno tzad**
- `QueueTrack`: ghnia wa7da mn l-queue (id dyal s-satr, smiya, fannan, tswira, `score`, w `myVote`: 1, -1 wla 0).
- `fetchEvent` w `fetchQueue` f `EventsRepository`, w `liveRoomProvider(id)`: l-event w l-queue kay-t-7mlo **m3a b3d**; ila wa7da fshlat, l-room kolha fshlat; *Try again* kay-3awd. Mli kat-sed s-safha, l-room kat-t-mse7 mn l-memoire, bach tswit dyalek tkoun jdida kol mra.
- `LiveRoomData.fromRoom`: chip *LIVE ROOM* / *UPCOMING* / *ENDED* 7sab l-wa9t; jomla *Voting active* / *Starts in 40m* / *Voting closed*; l-ghnia li fiha aktar tswit hiya l-card l-kbira; l-queue kolha f l-lista, w *NEXT* 3la lowla.
- S-safha: spinner cyan mli kat-t-7ml; banner d l-error m3a *Try again* mli kat-fshl (ila kan 404, kat-qol *This room does not exist, or it is private and you are not invited.*); l-room mli kat-t-7ml; w ila ma-kaynch ghnia: *No songs yet*.
- **Fta7 l-room**: **Launch** daba kay-7ell l-room jdida; f tab Events: dghta 3la card dyal *Popular Tonight*, **Join Room**, wla **Accept** f invitation kat-7ell l-room (*Decline* mazal ghir kay-khbbi). S-sahm dyal l-room kay-rje3 l Events.
- Tbddl: l-sample dyal 4.13 w tswirato tkhrjou mn l-app (t-tests 3ndhom nsskhtom).
- **2 3youb l9ithom**: `my_vote` b `1.0` kan kay-crashi l-parser, w l-card dyal Events kant 9ari2 screen reader kay-qraha "group" mchi "button".
- Tests: **3288** (men 3223): 65 jdad. Kssra: **92** (72 tfshlo 3ada; men l-baqi 12 kano 3youb f t-tests w kol wa7da 3titha test; 8 ma-kay-bddlo walou f l-chacha).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), login b alice, tab **Events** → dghet 3la **42 School Rooftop Party** → kat-7ell l-room: 3 ghnayat (Harder, Better, Faster, Stronger = 15, One More Time = 12, Around the World = 7).
2. Mn Swagger (`/api/docs/`) sawwet tswit b alice 3la l-ghnia t-tania (`POST events/{id}/tracks/{trackId}/vote/` b `{"value": 1}`), w 3awd fta7 l-room → kat-ban 13 w zorr cyan. Rje3 t-tswit (nfs talab mra tanya).
3. Sawwet room jdida mn Create Room w dghet **Launch** → kat-7ell l-room jdida (b *No songs yet*). Dghet 3la s-sahm → Events.
4. `docker stop musicroom_backend` w 3awd fta7 l-room → *Can't reach the server...*; `docker start musicroom_backend` w dghet **Try again** → kat-7ml.
5. Sawwet room **private** b alice w fta7ha b bob (login f window akhra) → *This room does not exist, or it is private...*; invite bob w dghet **Accept** f Events dyalo → kat-7ell.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i b l-backend l-7a9i9i, **30 of 30 mn 30 of 30**): l-room dyal seed kat-ban b 3 ghnayat m-rattba 15/12/7; mli sawwatt 3la t-tania b l-API kat-ban 13 w zorr cyan (w rje3t t-tswit); Launch kay-7ell l-room jdida; l-backend mtfi kat-ban jomlto w *Try again* kay-khdem mli kay-rj3; room private = 404 l bob, w mn ba3d l-invitation **Accept** kay-7elha; kol room sawwatha t-msset7, w ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **queue**: lista dyal l-ghnayat dyal l-room, m-rattba b t-tswit.
- **autoDispose**: l-provider kay-t-mse7 mli ma-b9a 7ta wa7d kay-tfarraj fih.

---

## Mini phase 4.15: Live room, t-tswit (kat-sawwet 3la ghnia)

**Chno bghina**: dghta 3la zorr d l-thumb dyal ghnia **kat-sawwet** 3liha; dghta tanya **kat-rje3 t-tswit**. Ila l-room 3ndha rule *Location and time*, l-app kat-sift **blasti** m3a t-tswit. Ila l-backend gal la, kat-ban **l-jomla dyalo** f toast taht l-bar.

**Achno tzad**
- `VoteResult` (id dyal s-satr, score jdid, `myVote`) w `EventsRepository.vote(...)`: `POST events/{id}/tracks/{rowId}/vote/` b `{value, latitude?, longitude?}`.
- `LiveRoomController.vote(rowId)`: t-tswit **kat-bddl s-score f nafs l-wa9t** (optimistic), mn ba3d jawab d l-backend kayt-7at blastha; ila l-backend gal la, l-ghnia kat-rje3 kif kant. Ila l-room 3ndha l-location license, **l-blasa kat-t-9ra f wa9t t-tswit**; ila l-location t-refdat, kat-ban jomlat l-moshkil w **ma-kat-sift 7ta talab**. Tswit tanya 3la nfs l-ghnia 7ta ykmml l-awla = ma-kat-dir walou.
- **Tartib l-queue**: kay-tbddl f l-7in (`rankQueue`): aktar tswit lowl, w ila nfs s-score, li t-zadat lowla (kif l-backend, b `added_at`). `QueueTrack` t-zad fiha `addedAt`.
- Ila jawab d t-tswit wsl mn ba3d **Try again** wla mn ba3d ma-t-sedt s-safha, kay-t-rmma (`_loads`).
- `LiveRoomToast`: pill b loun d l-card, nokta 7amra w n-nass; kat-t-7ell **8 taht l-bar**, kat-mchi mn rasha mn ba3d **5 tawani** wla b dghta 3liha; jomla jdida kat-7ell blast l-9dima.
- L-jomlat jaya mn l-backend: *You are outside the event perimeter (665525m away, max allowed 50m).*, *Voting is only permitted between 17:41 and 19:41.*, *Can't reach the server...*, w ila l-location t-refdat: *Location is blocked for this app...*.
- L-9alb (heart), zorr play w *Suggest a track* mazal ma-kay-dirou walou (4.17, 4.19).
- **2 3youb l9ithom t-tests**: ghnayat b nfs s-score khassha t-trttb b `added_at` (7ta l-lista kant kat-tn9z); jawab d t-tswit li wsl mn ba3d reload kan kay-t-t9ll3 3la l-lista jdida.
- Tests: **3359** (men 3288): 71 jdad. Kssra: **70** (62 tfshlo 3ada; men l-baqi 6 kano 3youb f t-tests w kol wa7da 3titha test; 2 ma-kay-bddlo walou).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome), login b alice, tab **Events** → **42 School Rooftop Party**.
2. Dghet 3la zorr l-thumb dyal **One More Time** (12) → kat-wlli **13** w l-zorr cyan. Dghet tanya → **12** w l-zorr rmadi.
3. Sawwet room jdida (**Create Room**), zid fiha ghnayatin mn Swagger (`POST events/{id}/tracks/`); sawwet 3la t-tania → katt-tlle3 lfoq l-lowla, w l-card l-kbira kat-ban biha.
4. Sawwet room b rule **Location and time** b blasa b3ida mnk, w sawwet 3la ghnia → kat-ban toast: *You are outside the event perimeter ...*, w l-ghnia kat-b9a 0; kat-mchi mn rasha mn ba3d 5 tawani. Mn b3d mni t-mn3 l-location f l-browser: kat-ban *Location is blocked ...*.
5. Room sala (**ENDED**): kat-ban *Voting is only permitted between ...*.
6. `docker stop musicroom_backend` w sawwet 3la ghnia → *Can't reach the server...* w l-ghnia kat-rje3; `docker start musicroom_backend`.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i b l-backend l-7a9i9i, **24 mn 24**): 13 w zorr cyan, w l-backend 3ndo t-tswit; tswit tanya = 12 w zorr rmadi; ghnia b tswit wa7da kat-tl3 lfoq t-tania; l-room l-b3ida mn l-blasa kat-reffed t-tswit b jomlat l-backend; l-location l-m7ssoura = jomla dyalha w ma-kayn 7ta talab; f l-blasa t-tswit kat-khdem; room sala = jomla d l-wa9t; l-backend mtfi = jomla w l-ghnia kat-rje3. Kol room sawwatha t-msset7, t-tswit t-rje3, w ma-b9ach ghir l-event dyal l-seed. (L-mra l-lowla kan 23 mn 24: l-probe dyali khda l-loun w l-mouse mazal foq l-zorr, w l-hover bddlo; daba l-probe kat-b3ed l-mouse l-lowla, w l-app kant s7i7a.)

**Kelmat jdad**
- **optimistic update**: l-app kat-bddl l-chacha **f nafs l-wa9t** w mn ba3d kat-chouf jawab d l-backend; ila gal la, kat-rje3.
- **toast**: jomla sghira w m3a kat-mchi mn rasha.

---

## Mini phase 4.16: Live room, real time (l-room kat-t-bddl b wa7da)

**Chno bghina**: ila wa7d akhor sawwet wla zad ghnia, l-room dyalek **kat-t-bddl b wa7da** (bla ma-t-dghet 7ta chi 7aja): l-ghnayat kat-t-rattb mn jdid w s-score kay-t-bddl. Hadchi kaydir b **WebSocket**: connexion kat-b9a m7lola, w s-server howa li kay-sift (ma-3ndna 7ta bzaf n-s9sew). Ila t-9te3at l-connexion, kat-ban pill **Reconnecting…** w l-app kat-3awd t-connecti.

**Achno tzad**
- Package jdid `web_socket_channel` (kaykhdem f browser w f telefon). `roomSocketAddress`: `ws://host:8000/ws/events/<id>/?token=<access>` (`http` kay-wlli `ws`, `https` kay-wlli `wss`). L-token f l-3enwan 7it browser ma-kaymkenlo ydir header 3la socket.
- `RoomSocket` (chkel d l-connexion) + `ChannelRoomSocket` (l-7a9i9i) + `waitProvider` (l-ntidar, w l-test kay-3ti wa7d dyalo).
- **`LiveRoomLink`** (`liveRoomLinkProvider(id)`): kat-7ell l-socket mli **l-room kat-t-7ml**, w kat-sedd mli kat-sed s-safha, mli user kay-sali, wla mli l-room kat-t-7yed (404). Kol message `QUEUE_UPDATED` kayt-7at f l-room (`applyQueue`). Kol 20 tawani kat-sift `ping`; ila s-server sakt 50 tawani kat-7seb l-connexion mayta w kat-sedha; ila ma-t-7llat f 10 tawani kat-sedha.
- **Ila t-9te3at**: l-status wlla `reconnecting`, w kat-tsnna **1, 2, 4, 8, 16 w mn ba3d 30 tawani**. **9bl kol mo7awla jdida** kat-9ra l-queue mn jdid b `catchUp()` (`GET events/{id}/queue/` bla spinner): l-socket ma-kay-golch ach fatu, w had t-talab kay-jib-lik l-ghnayat li tbddlo; w kay-jded l-login ila kan 9dim.
- **Tswit dyali kat-b9a**: l-socket kay-sift nfs l-queue l-kolchi (`my_vote` = 0), donc `applyQueue` kat-akhod tswit dyalek mn l-queue li f l-chacha. Ghnia li tswit 3liha daba (tswit f t-tari9) kat-b9a kif hiya 7ta ytji jawabha.
- **Pill `Reconnecting…`** (Figma `17:53682`): 166 x 36, mdawra, loun d l-warning (15 f l-mia) **foq loun d s-safha** (bach t-b9a m9rouwa foq l-room), loader 16 kat-dour merra f t-tanya (ma-kat-dourch ila telefon tlb bla animation), w l-klam Inter Medium 12. Kat-ban **8 taht l-bar**, w ila kan toast (t-tswit mrfoud) kat-ban **foqo** b 8.
- Tests: **3449** (men 3359): 90 jdad. Kssra: **79** (66 tfshlo 3ada; men l-baqi 4 kano 3youb f t-tests w kol wa7da 3titha test; 9 ma-kay-bddlo walou).
- 3youb f l-app: **walo** had l-merra. L-check lowl kan 30 mn 32 b sbab l-probe dyali (browser kay-7et l-pill f node wa7da m3a s-safha kolha), daba kay-9ra l-box w l-loun mn s-soura.

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome). Dkhol b **alice** f window w b **bob** f window akhor (wla window incognito).
2. Sawwet room (Create Room) b alice, zid fiha joj ghnayat (Swagger: `POST events/{id}/tracks/`), w fta7ha f joj windows (`/events/<id>`).
3. Dghet 3la zorr t-tswit f window dyal bob → **f window dyal alice** t-tbddel l-lista b wa7da (bla refresh). 3awd b alice → window dyal bob kat-t-bddl w tswit dyal kol wa7d kat-b9a cyan.
4. Zid ghnia mn Swagger b bob → kat-ban f joj windows b wa7da.
5. `docker stop musicroom_backend` → kat-ban pill **Reconnecting…** taht l-bar f joj windows; l-ghnayat kat-b9a.
6. (Ikhtiyari) w l-backend mtfi, bddl s-score f l-database: `docker exec musicroom_postgres psql -U musicroom_user -d musicroom_db -c "UPDATE events_eventtrack SET score = 30 WHERE title = 'Beta song';"`.
7. `docker start musicroom_backend` → mn ba3d chwiya (1 7ta 30 tawani) l-pill kat-t-mchi, w s-score l-jdid (30) kay-ban (l-queue t-9rat mn jdid). Tswit jdida mn l-API kat-t-bddl l-lista b wa7da mn jdid.

**Natija dyal t-jriba dyali** (2 windows Chrome 7a9i9in b l-backend l-7a9i9i, **32 mn 32**): tswit f window kat-bddl l-window t-tanya b wa7da; kol window kat-7afed 3la tswit dyal user dyalha (cyan); tswit mrjou3a w ghnia jdida kat-wsl b wa7da; l-backend mtfi: l-pill kat-ban f joj windows f blastha w b hjmha (166 x 36 taht l-bar b 8) w b lounha; **bddlt s-score f l-database w l-backend mtfi**, w mli rj3 l-backend l-pill mchat, s-safha ban fiha s-score l-jdid, w tswit user baqa cyan; tswit mn ba3d l-reconnection kat-bddl s-safha mn jdid; room ma-kaynach = jomla w bla pill; kol room sawwatha t-msset7, w ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **WebSocket**: connexion li kat-b9a m7lola; s-server y9dar yb3t-lek kalam mnin bgha.
- **backoff**: kol merra kat-tsnna aktar (1, 2, 4, 8, 16, 30 tawani) bach ma-t3ayyetch 3la s-server bzaf.
- **catch-up**: mli kat-rj3 l-connexion, kat-9ra l-queue mn jdid bach t-jib lli fatek.

---

## Mini phase 4.17: Live room, suggest a track (zid ghnia l-room)

**Chno bghina**: zorr **Suggest a track** kay-7ell l-search sheet (li dernaha f Phase 3) b l-room kif **l-mostahdaf**: *Adding to: smiyt l-room*. L-ghnia li kat-khtar kat-t-zad l-room (kat-ban f l-lista dyalk, w **f window dyal l-akhrin b wa7da**, 7it 4.16). Ila ghnia déja f l-queue, kat-ban banner s-sfer **This track is already in the queue**.

**Achno tzad**
- `EventsRepository.suggestTrack`: `POST events/{id}/tracks/` b `track_id`, `title`, `artist`, `duration_sec`, w `album_art_url` / `preview_audio_url` **ghir ila kanou** (l-backend ma-kay-9blch `null`).
- `LiveRoomController.suggest(track)`: kat-rj3 `added` wla `alreadyQueued` (l-backend kay-jawb 400 b jomla *Track is already in the queue...*; ma-kay-sift ta code, donc l-klimat *already in the queue* hiya t-tari9a l-wa7ida bach n-3erfo). Ay moshkil akhor kay-t-t-rma w l-sheet kat-golo f banner 7mer. L-ghnia l-jdida kat-t-zad f lkher d l-lista (b 0 tswit) w **ma-kat-tkrrrech** (l-socket y9dar yjib nfs s-satr 9bl jawab d l-POST); jawab li wsl mn ba3d ma-t-sedt s-safha wla mn ba3d *Try again* kay-t-rma.
- L-page: `_suggest` kat-3ti l-sheet smiyt l-room, ids d l-ghnayat li f l-queue (kat-ban *Added* bla zorr *Add*), `onAdd`, w `onGoToQueue` (rabit *Go to the queue* kay-sedd l-sheet). Z-zorr ma-kayn ghir mli l-room t-7mlat.
- **3eyb f l-BACKEND (G24)**: f Chrome 7a9i9i, **kol ghnia 7a9i9ia** kant kat-3ti *The server has a problem*: l-backend kan kay-jawb **500** (`value too long for type character varying(200)`): l-preview dyal Deezer 266 7arf w l-column kant 200. **Sla77to f l-backend**: `max_length=1000` l joj d l-3nawin (+ migration), w `SuggestTrackSerializer` fih l-7doud d l-columns (daba l-klam t-twil = 400 bjomla, mchi 500). 6 tests f l-backend (5 kay-fshlo bla l-fix b nfs l-khta). `make backend-test` daba **95** tests. **Mazal ma-m-ssouch** `PlaylistTrack` (nfs l-moshkil): Phase 5 ghadi y-7taj nfs t-tbdil.
- 3eyb tani l9ito t-test: `suggest` kan kay-9ra l-state 9bl ma-ychouf `ref.mounted`, donc jawab li wsl mn ba3d ma-t-sedt s-safha kan kay-3ti khta.
- Tests: **3471** (men 3449): 22 jdad. Kssra: **18** (13 tfshlo b test, w 5 kano compile error f s-satr li bddlna).

**Kifach tchecki**
1. `make backend-up` (mn ba3d `git pull` ila kan migration jdid: `docker compose restart backend` kay-dir `migrate`), `make mobile-run` (Chrome). Dkhol b **alice** f window w b **bob** f window akhor.
2. Sawwet room b alice, fta7ha f joj windows (`/events/<id>`).
3. F window dyal alice dghet **Suggest a track** → kat-7ell sheet *Add a track* b *Adding to: smiyt l-room*. Kteb *daft punk* → kat-ban l-ghnayat. Dghet **Add** 3la lowla → kat-wlli *Added*. Sedd l-sheet (dghta foq) → l-ghnia f l-lista; **f window dyal bob kat-ban b wa7da**.
4. F window dyal bob 7ell l-sheet w kteb *daft punk* → l-ghnia li zadha alice kat-ban *Added* (bla zorr Add). W l-sheet m7loula, zid ghnia akhra b alice mn Swagger (`POST events/{id}/tracks/`), mn ba3d dghet **Add** 3la nfs l-ghnia f window dyal bob → banner s-sfer **This track is already in the queue** + rabit **Go to the queue** (kay-sedd l-sheet).
5. `docker stop musicroom_backend` w dghet **Add** → *Can't reach the server...* f banner l-7mer d l-sheet.

**Natija dyal t-jriba dyali** (2 windows Chrome 7a9i9in + l-backend w l-search l-7a9i9in, **28 mn 28**): s-sheet kat-7ell b smiyt l-room; ghnia f alice kat-wlli *Added*, l-backend 3ndo wa7da b 0 tswit, w **window dyal bob kat-ban fiha b wa7da**; ghnia li zadha wa7d akhor f wa9t li sheet m7loula kat-3ti l-banner s-sfer m3a rabit li kay-sedd l-sheet; l-backend mtfi = *Can't reach the server...* f banner 7mer w z-zorr kay-rj3. Kol room sawwatha t-msset7, w ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **migration**: fichier li kay-bddl l-chkel d l-database (hna: l-column wlla tchd 1000 7arf).
- **optimistic vs t-tsnna**: hna l-ghnia ma-kat-t-zadch 9bl jawab d l-backend (3ndha id mn l-backend), 3la 3aks t-tswit.

---

## Mini phase 4.18: Invite friends (nsiftou invitation l-room)

**Chno bghina**: l-host dyal room **private** (wla room fiha l-license *only invited users can vote*) kay-chouf zorr jdid **Invite** 3la jnb **Suggest a track**. Kay-7ell sheet **Invite friends**: l-lista dyal s-sa7ab dyalo m3a **dayra dyal check** (kat-wlli cyan b check mli tkhtar), search box, w zorr **Send invites (n)** f t-t7t. Mli kat-sift, kat-t-sedd l-sheet w kat-ban f l-room jomla **Invited 2 friends.** Sa7bek li t-invita **kay-9der y-7ell l-room private** (9bl kan kay-chouf *This room does not exist, or it is private...*).

**Achno tzad**
- `EventsRepository.invite(eventId, userId)`: `POST events/{id}/invite/` b `{user_id}`.
- **Zorr Invite**: Figma ma-3ndha ta blasa l-invite, walakin 3ndha zorr tani (*View 34 room participants*, 129.67 x 48, loun chip) f nafs l-blasa; sta3mlna nfs l-blasa w nfs l-hjm (Suggest a track kat-wlli 212.33). L-wjouh w l-3dad ma-kaynch (l-backend ma-3ndoch lista d n-nas li f l-room), donc dernna icon dyal chakhs b plus w klma *Invite*. **Chkoun kay-chouf-o**: ghir l-host (`creatorId` = id dyali) dyal room private wla b l-license *only invited users can vote*; l-ghrib w l-host dyal room 7orra l-kol ma-kay-chouf-oush (l-backend kay-rjje3 403 l ay wa7d machi host).
- **Sheet**: `InviteFriendsHost` (l-lista mn `friendsProvider`, nfs lista dyal tab Friends), `InviteFriendRow` (350 x 72, tswira 44, smiya, dayra 24: khawya = ring soft, mkhtar = disc cyan b check 14; l-check jdid `check_14.svg`; l-screen reader kay-9raha check box). Mli kay-7mlo s-sa7ab: spinner; ila fshlo: banner b *Try again*; ila ma-3ndek ta sa7b: *No friends yet*; ila l-search ma-l9a 7ta wa7d: *No friends found*. L-search kay-khbbi s-sfouf ghir, w li tkhtar 9bl kay-b9a mkhtar w m7soub.
- **Z-zorr f t-t7t** (*Sticky invite action*): `AppBottomSheet` t-zad fih `footer` li **ma-kay-scrollich** (b `footerPadding`). L-sheets lokhra ma-tbddlatch.
- **Send invites**: kay-sift talab l kol sa7b, wa7d mn ba3d wa7d, b tartib t-tkhtar; z-zorr fih spinner. Ila kolchi mcha mzyan: l-sheet kat-t-sedd w l-page kat-ban fiha jomla b nokta **cyan** (`LiveRoomToast` t-zad fih `isError`: n-nokta l-7mra hiya l-default l l-moshkil). Ila l-backend gal la (b7al *Only the event host can send invites.* wla s-server mtfi): jomla f banner 7mer foq, l-ikhtiyarat kat-b9a, w n-fs z-zorr kay-sift mn jdid. L-backend kay-dir `get_or_create`, donc invitation li t-sifett kat-b9a wa7da (7ta ila 3awdna).
- **7ad**: l-backend ma-3ndo ta call li kay-gol chkoun t-invita dja, donc sa7b li t-invita 9bl ma-kay-t-3lm-ch f l-sheet.
- Tests: **3554** (men 3471): 83 jdad. Kssra: **124** (96 tfshlo 3ada, 4 mnhom compile error; men l-baqi 17 kano 3youb f t-tests w kol wa7da 3titha test; 11 ma-kay-bddlo walou f l-chacha).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome). Dkhol b **alice** f window w b **bob** f window akhor (alice w bob sa7ab f l-seed).
2. B alice: Create Room, khtar **Private**, Launch. Mli kat-7ell l-room: zorr **Invite** kayn 3la jnb **Suggest a track**.
3. B bob: 7ell `/events/<id>` dyal had l-room → *This room does not exist, or it is private and you are not invited.*
4. B alice: dghet **Invite** → sheet **Invite friends** → dghet 3la **Bob Dylan** (dayra kat-wlli cyan b check) → **Send invites (1)**. L-sheet kat-t-sedd w kat-ban **Invited 1 friend.** (kat-mchi mn rasha mn ba3d 5 tawani).
5. B bob: 3awd 7ell nfs l-3enwan (refresh) → daba kat-t-7ell. Bob ma-3ndoch zorr Invite (huwa ghrib).
6. `docker stop musicroom_backend`, f l-sheet khtar Bob w dghet **Send invites** → *Can't reach the server...* f banner 7mer, Bob kay-b9a mkhtar. `docker start musicroom_backend`.

**Natija dyal t-jriba dyali** (2 windows Chrome 7a9i9in b l-backend l-7a9i9i, **26 mn 26**): bob (ma-t-invitach) kay-chouf *This room does not exist, or it is private...*; alice kat-chouf **Invite** f room private b hjm dyal Figma (212 + 8 + 130 3rd, 48 3la) w ma-kat-chouf-ouch f room 7orra; l-sheet kat-9ra **Bob Dylan** b dayra khawya, tap kat-dir-ha disc cyan (l-pixel howa cyan dyal Figma), **Send invites (1)** kat-sedd l-sheet w kat-ban **Invited 1 friend.**; l-room f lista w f invitations dyal bob w **bob kay-7ellha daba**; l-backend kay-rjje3 403 ila bob 7awel y-invity; l-backend mtfi = *Can't reach the server...* w bob kay-b9a mkhtar. Wdart l-sheet dyali m3a dyal Figma jnb jnb: nfs l-bar, l-jomla, search, s-sfouf w z-zorr. Kol room sawwatha t-msset7 (m3aha l-invitation), w ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **footer (sticky)**: part dyal sheet li kay-b9a f t-t7t w ma-kay-scrollich m3a l-lista.
- **idempotent**: tdir nfs t-talab mra mra w n-natija nfs-ha (l-backend ma-kay-zid-ch invitation tanya).

---

## Mini phase 4.19: L-ghnia l-fougania kat-khdem f l-room (Play the top track)

**Chno bghina**: decision D1(b): **kol telefon kay-khddem l-preview dyal 30 tanya dyal l-ghnia li f l-lowl dyal l-queue, bohdo** (mchi m-synchronisi m3a l-akhrin). Mli kat-7ell room, l-ghnia l-fougania **kat-bda** w kat-ban f **mini player** t-t7t. Zorr d play f l-card l-kbira kay-khddem w kay-oqf.

**Achno tzad**
- `LiveRoomPlayback` (`liveRoomPlaybackProvider(id)`): **mli l-room kat-t-7ml l-lowla**, l-ghnia l-fougania kat-bda (ila 3ndha preview). *Try again*, wla ghnia lowla li kat-ji l-room khawya mn ba3d, **ma-kat-bdach** moussika (l-user ma-talabha). **Kat-tb3 l-fougania**: ila ghnia okhra dkhlat l-lowl **w l-ghnia l-9dima kat-khddem (wla kat-t-7ml)**, l-jdida kat-7et blastha f l-player. Preview li l-user **w9fha**, wla li sala, wla li l-player t-9te3 (stop), wla ghnia mn t-search li kat-khddem: **kat-b9a b7alha**. Ila l-ghnia l-jdida ma-3ndhach preview, l-9dima kat-kml. Mli kat-khrj mn l-room, l-preview **ma-kat-wq3-ch** (l-player dyal l-app kolha; l-mini player dyal tabs kay-ban).
- F l-player: `ensurePlaying(song)` (ila hiya khddama wla kat-t-7ml = walo; mchi b7al `toggle` li kay-w9f) w **bda sakta** (`_quiet`): ila ma-9dratch t-khddem (**browser ma-kay-3tich s-sout ila ma-lmst-ch s-safha**, wla ma-kayn internet) l-player kay-rje3 l walo b **bla `problem`** (l-user ma-talab walo). Dghta 3la zorr (`toggle`) ma-hich sakta. `QueueTrack.toTrack()` kat-3ti l-ghnia l l-player.
- **L-card l-kbira**: zorr play daba kay-khddem: `isPlaying` (pause), `isPreparing` (spinner sghir), w l-khat w l-wa9t kay-tb3o l-preview ila l-player 3ndo l-ghnia l-fougania. **Mini player** (nfs lli f tabs) daba t-t7t f s-safha dyal l-room (20 mn j-jnab, 8 mn l-qa3) mli kayn ghnia; dghta 3la l-carta kat-7ell Now Playing. Ila preview ma-t-khddmat mn ba3d dghta kat-ban jomla taht l-bar. Zorr *Vote* dyal mini player w l-qalb mazal ma-kay-dirou walou.
- **3youb l9ithom**: (1) **break run l9a bug 7a9i9i**: ila l-room kant m7mla 9bl ma-t-bda l-playback, l-listener kan kay-bddl l-player w l-provider mazal kay-t-bni (Riverpod ma-kay-ssmah-ch); daba l-nadra l-lowla kat-t-dar f microtask mn ba3d l-build. (2) **F Chrome 7a9i9i ma-khddem walo** mli 7mlt s-safha b l-3enwan: l-browser ma-kay-3ti s-sout l s-safha li ma-lmsha 7ta wa7d (`hasBeenActive` = false). L-user li kay-7ell l-room b dghta f l-app l-msa s-safha, donc kat-khddem; mn ba3d refresh l-card kat-bqa b *Play* (bla khta) w dghta kat-khddemha. Hadchi 3lach l-bda sakta. (3) l-probe dyali kan kay-9llb 3la `<audio>` f s-safha, w `just_audio` kay-khbbi-h; daba l-check kay-tfkker kol element kay-t-lb mno play.
- Tests: **3605** (men 3554): 51 jdad. Kssra: **45** (39 tfshlo 3ada; l-baqi kano l-bug li fo9 w 4 3youb f t-tests, kol wa7da 3titha test).

**Kifach tchecki**
1. `make backend-up`, `make mobile-run` (Chrome). Dkhol b alice. **Mn l-app** (tab Events → dghet 3la room) 7ell room fiha ghnayat b preview (b7al li sawwatna f 4.17).
2. L-ghnia l-fougania kat-bda (sma3 s-sout): f l-card zorr **pause**, l-khat w l-wa9t kay-t-7rko, w t-t7t **mini player** b smiyt l-ghnia.
3. Dghet zorr dyal l-card → kat-w9f; dghet tani → kat-kml mn nfs l-blasa.
4. B bob (window akhor) sawwet 3la ghnia t-tania hta t-wlli hiya l-lowla → **l-preview kat-t-bddl l-ghnia t-tania** f window dyal alice.
5. W9ef l-preview (pause), mn ba3d l-ghnia l-lowla trje3 l-fo9: **ma-kat-t-bddl-ch** (kat-b9a mw9fa); l-card kat-gol *Play*. Dghta 3la *Play* kat-khddem l-ghnia dyal l-card.
6. Dghet s-sahm (back): l-preview **kat-kml** w l-mini player kay-ban f tabs.
7. 3awd 7ell l-3enwan dyal l-room (refresh): ma-kat-khddem walo (l-browser), bla khta; dghta 3la *Play* kat-khddem.

**Natija dyal t-jriba dyali** (Chrome 7a9i9i + l-backend w previews d Deezer l-7a9i9in, **29 mn 29**): l-room li t-7llat mn dakhl l-app kat-khddem l-ghnia l-fougania (l-wa9t kay-mchi mn 7.2 l 9.8 tanya), l-mini player t-t7t (350 x 64, 20 mn j-jnab, 8 mn l-qa3); zorr d l-card kay-w9f w kay-kml mn nfs l-blasa; ila bob sawwat 3la ghnia t-tania hta wlat l-lowla, **l-preview dyalha kat-akhod blast l-lowla**; preview li w9fha l-user ma-kat-t-bddl-ch; s-sahm kay-khrjk mn l-room w **l-preview kat-kml**; room m7mla b l-3enwan ma-kat-khddem walo bla khta, w dghta 3la *Play* kat-khddemha; kol room sawwatha t-msset7, w ma-b9ach ghir l-event dyal l-seed.

**Kelmat jdad**
- **autoplay policy**: l-browser ma-kay-3ti s-sout l s-safha 7ta wa7d lms-ha (dghta).
- **quiet start**: bda li ila fshl ma-kay-gol walo l l-user.

---

## Mini phase 4.20: Phase 4 check

**Chno dernah**: 3awdt **Phase 4 kamla** b Chrome 7a9i9i (**2 windows**: alice l-host w bob s-sa7ab dyalha, joj profiles) + backend 7a9i9i (m3a Redis, bach t-khddem l-WebSocket) + Deezer 7a9i9i. L-9a3ida dyal l-phase: **"Joj dyal l-7sabat kay-sawtou 3la nfs l-queue w ymchiw-ha b3d f nfs l-wa9t. L-9awa3id dyal private, invite-only w location kay-khddmou."** Script jdid (`check420`, **23 mn 23**) kay-dir:

1. **Queue wa7da, joj 7sabat**: room fiha 3 ghnayat. Alice kat-sawwet 3la Gamma, Bob 3la Beta, Alice kat-rje3 t-tswit dyalha. Mora **kol tswit** l-window joj kay-chouf nfs t-tartib (bla refresh): Gamma, Alpha, Beta → Beta, Gamma, Alpha (nfs s-score: l-9dima lowla) → Beta, Alpha, Gamma. L-backend 3ndo nfs t-tartib.
2. **Room private**: Bob (ma-t-invitach) ma-kay-chouf-ha-ch f lista, w l-3enwan dyalha kay-3ti *This room does not exist, or it is private...*. Alice kat-7ell **Invite friends**, kat-khtar Bob, kat-sift: *Invited 1 friend.* Bob kay-7ellha w **kay-9der y-sawwet**.
3. **Invite-only**: room 7orra b l-license *only invited users can vote*: Bob kay-chouf-ha walakin t-tswit dyalo **m-rfoda** b jomla d l-backend (*Voting on this event requires an invitation license.*), w l-ghnia kat-rje3 l 0. Mli Alice kat-invitih, t-tswit **kat-khdem**.
4. **Location w wa9t**: room b 50 m: mn 665 km t-tswit m-rfoda (*outside the event perimeter*); f l-blasa kat-khdem. Room li sala l-wa9t dyalha: **ENDED** w *Voting closed*, w t-tswit kat-3ti *Voting is only permitted between ...*.

**Scripts l-9dam, b3d-ma 3awdt-hom 3la l-build l-akhir**: 4.11 **32/32**, 4.12 **23/23**, 4.14 **30/30**, 4.15 **24/24**, 4.16 **32/32**, 4.17 **28/28**, 4.18 **26/26**, 4.19 **29/29** (b sout 7a9i9i). **4 scripts tbddlo** w ma-kan ta wa7d bug f l-app: dyal 4.11 w 4.12 (kano kay-tsnaw mn Launch ma-ydir walou / y-7ell tab Events, w daba kay-sift l-room w kay-7ell l-room l-jdida), w dyal 4.17 w 4.18 (kanu kay-9rao blayss l-zorran dyal sheet w hiya mazal kat-t-7rrek; daba kay-tsnaw tanya). Script dyal **4.13** (l-look dyal l-room b ghnayat sample) ma-b9ach y-khddem 7it mn 4.14 l-room kat-t-7ml mn l-backend (l-look t-t9ad b script dyal 4.14 w l-tests). Scripts dyal 4.4 → 4.10 tmssa7o m3a l-temporary folder (chof 4.11); l-tests dyalhom mazalin kay-nja7o.

**Arqam**: **3605 tests** f l-app w **95 tests** f l-backend (6 jdad f had l-phase: G24), `flutter analyze` w `dart format` nqiyyin; l-apk release (m3a `web_socket_channel`) **69.2 MB**; ghir `.env.example` f git (ma-kayn `.env` wla secret), ma-kayn `print` wla `TODO` f `lib/`; alice w bob rjjo3 l data dyalhom (l-event dyal l-seed b queue 15/12/7 bla tswit, sa7bthom `ACCEPTED`, bla invitation), kol room sawwatha l-scripts t-msset7.

**Ma-jerrebtch**: f t-telifoun (emulator): ma-sma3tch s-sout, w ma-jerrebtch GPS wla WebSocket 3la Android/iOS; `wss` (https); l-ping kol 20 tanya w 50 tanya d s-skoot (f l-tests b wa9t m-zyyf, mchi b wa9t 7a9i9i); l-intidar mn 4 l 30 tanya bin l-m7awlat; aktar mn 2 users 3la queue; room fiha m2at d l-ghnayat.

**Nta2ij**: **Phase 4 salat**; l-check ma-l9a ta bug jdid f l-app. **Mochkil mohim l-7ayat l-jaya**: `PlaylistTrack` 3ndo nfs l-7ad dyal G24 (200 7arf l l-cover w l-preview, w l-preview dyal Deezer 266), donc Phase 5 (zid ghnia l playlist) ghadi t-3ti 500 7ta y-t-sl7 b nfs t-tbdil (`max_length=1000` + migration + 7doud f l-serializer): khassha t-dkhl f 5.1 wla 5.3. Nqat okhra (jomla technical d invite-only, l-wjouh d l-room li ma-kaynch f l-backend, s-sout f l-web 7ta lms l-safha) mktoubin f l-ta9rir.

**L-9adiya li jaya**: Phase 5 (Playlists). L-merhala **5.1** hiya backend (`GET playlists/{id}/tracks/`, gap G8).

---

## Mini phase 5.1: [BACKEND] `GET playlists/{id}/tracks/` kat-khdem (G8)

**Chno bghina**: `GET playlists/{id}/tracks/` kan kay-3ti **405**. Daba kay-3ti l-lista dyal l-ghnayat m-rattba b `position`. W bghit n-sl7 **G24 3la playlists**: ila zedti ghnia 7a9i9ia (preview dyal Deezer 266 7arf) l playlist, l-backend kan kay-3ti **500** 7it l-column kant 200.

**3lach 405**: l-lista kant `@action` f `PlaylistViewSet`, walakin f `urls.py` route `<uuid:playlist_id>/tracks/` (li hiya `AddTrackToPlaylistView` w 3ndha ghir `post`) **qbel** l-router, donc l-`GET` kan kay-wsl dima l-view li ma-3ndhach `get`.

**Achno tbddel (f `backend/apps/playlists/`)**
- `AddTrackToPlaylistView` t-zad fiha `get` (l-lista m-rattba b `position`), w `@action tracks` l-m-9tou3a (ma-kan-ch t-wsl 7ta wa7d) t-mssa7t. **Chkoun y9der y9ra**: b nfs l-qa3ida dyal `GET playlists/{id}/`: l-playlist l-public, li sawwatha, wla li nta member fiha. Playlist **private** li ma-kaychoufha ch (wla ma-kaynach) = **404** (7ta wa7d ma-kay-3rf bli kayna); bla login = 401; `PUT`/`PATCH`/`DELETE` mazal 405.
- `PlaylistTrack`: `album_art_url` w `preview_audio_url` wllaw `max_length=1000` (migration `0002`), w `AddTrackSerializer` fih l-7doud d l-columns (`track_id` 100, `title` w `artist` 255, l-3nawin 1000): l-klam t-twil = **400** b jomla, mchi 500.
- Test jdid li kay-9ol ila bddlti model bla migration (`ModelsAndMigrationsAgreeTests`): bla hadchi `max_length` mktoub ghir f `models.py` kay-douz kol l-tests w kay-b9a 500 f l-database l-7a9i9ia.
- **Tests**: **115** f l-backend (men 95): 20 jdad (19 + 1). **15 mn l-19 lowlin kay-fshlo** 3la l-code l-9dim (l-4 lokhrin kay-9olo ach ma-khassch y-tbddel). **Kssra**: 10 jdad f l-code jdid, kolhom tfshlo.
- Jrrabtha 3la backend 7a9i9i (**19 mn 19**): playlist l-seed *Late Night Coding Radio* kat-3ti 3 ghnayat (*Resonance*, *Midnight City*, *Strobe*) l alice w bob; playlist private ma-kat-bano-ch l bob (404) 7ta kat-dir-o viewer; ghnia 7a9i9ia (preview 266 7arf) kat-t-zad b 201 (kant 500); title b 256 7arf = 400; mn ba3d reorder l-lista kat-tbddl.

**Kifach tchecki**: `make backend-test` (115 OK); f Swagger (`/api/docs/`) b token dyal alice: `GET /api/playlists/<id>/tracks/` → 200 m3a l-ghnayat.

---

## Mini phase 5.2: [BACKEND] L-members dyal playlist (G9)

**Chno bghina**: l-members dyal playlist ma-kano ch kay-t-zado ghir. Daba t9der: **t-chouf l-lista** (`GET playlists/{id}/members/`), **t-bddl role** (`PATCH playlists/{id}/members/{user_id}/` b `{role}`), **t-7yed wa7ed** (`DELETE playlists/{id}/members/{user_id}/`). W l-playlist kat-3ti `my_role` (dyali) w `members_count`. Hadchi houwa li ghadi y-khalli "Shared with you", "5 members" w ikhfi z-zorran dyal edit.

**Achno tbddel (f `backend/apps/playlists/`, bla migration)**
- **Lista**: l-owner lowl, mn ba3d l-editors, mn ba3d l-viewers (l-9dam lowl f nfs r-role). Kol wa7d kay-chouf l-playlist y9der y9raha (public wla member); playlist private li ma-kaychoufha ch = 404.
- **Role**: l-creator ghir (`EDITOR` wla `VIEWER`; `OWNER` = 400). L-owner role dyalo **ma-kay-tbddl ch**. Ila ma-howa ch member = 404.
- **7yed**: l-creator y9der y-7yed ay wa7d; **member y9der y-7yed rasso** (kay-khrj: *You left the playlist.*); lokhrin 403. L-owner **ma-kay-t-7yd ch** (400). Jawab 200 b message (b7al 7yd ghnia).
- **Invite**: ila 3awdti t-invity l-owner, kan `update_or_create` kay-ktb `EDITOR` 3la star dyalo (3eyb); daba 400 (*The owner is already in the playlist.*).
- `my_role`: `OWNER` / `EDITOR` / `VIEWER` / **`null`** (playlist public li ghir kat-chofha: mchi viewer) w `members_count` (m3a l-owner). Joj mn dalla wa7da `playlist_roles()`: l-creator **dima OWNER** (7ta ila ma-3ndo ch star, b7al playlist mn l-shell), b7al `validate_playlist_access`. Chi `GET` ma-kaykteb walou.
- **Tests**: **151** f l-backend (men 115): 36 jdad. **29 mn l-33 lowlin kay-fshlo** 3la l-code l-9dim. **Kssra**: 19 jdad, kolhom tfshlo (wa7da fatet lowla: l-serializer bla request, w 3titha test).
- Jrrabtha 3la backend 7a9i9i (**28 mn 28**): playlist l-seed: *Bob Dylan* OWNER, *Alice Wonder* EDITOR; playlist jdida: 1 member, mn ba3d alice t-invity bob (2), bob VIEWER → EDITOR; bob ma-y9der ybddl role dyalo wla y-7yd l-owner (403), 7ta wa7d ma-y9der y-7yd l-owner (400); alice kat-7yd bob, w bob kay-khrj b rasso; mn ba3d ma-khrj, playlist private = 404; f playlist b license: viewer 403, editor 201, mn ba3d ma-t-7yd 403; Swagger fih l-calls w l-fields.

**Kifach tchecki**: `make backend-test` (151 OK); f Swagger (`/api/docs/`) b token dyal bob (owner dyal playlist l-seed): `GET /api/playlists/<id>/members/` → *Bob Dylan* OWNER, *Alice Wonder* EDITOR.

---

## Mini phase 5.3: [BACKEND] `added_by_name` 3la l-ghnayat (G10)

**Chno bghina**: l-ghnayat dyal events w playlists kano kay-goulo chkoun zadhom **ghir b id** (`added_by`). Daba 3ndhom `added_by_name` (smiya dyal l-moustakhdim): l-app t9der tktb *Added by Alice*.

**Achno tbddel (f `backend/apps/events/` w `backend/apps/playlists/`, bla migration)**
- `EventTrackSerializer` w `PlaylistTrackSerializer`: `added_by_name` jnb `added_by`: `display_name` **dyal lyoum** (ila bddl smiytou, l-ghnayat l-9dam kat-tbddl m3ah), wla **`null`** ila l-compte tmssa7 (l-ghnia kat-b9a).
- Kayn f kol jawab fih ghnayat: l-queue, jawab dyal suggestion, l-ghnayat dyal playlist (lista, detail, lista dyal playlists, add, update) w **f messages dyal joj WebSockets** (7it kay-st3mlo nfs serializers).
- **Bla query l kol ghnia**: `select_related('added_by')` f l-queue w f l-lista dyal l-ghnayat w f messages dyal sockets; `Prefetch` dyal l-ghnayat l `list`, `retrieve`, `update` w `partial_update` dyal playlists (mchi l calls dyal members). **L9ito b test 3eyb**: mn ba3d `PATCH playlists/{id}/` l-jawab kan kay-dir **query l kol ghnia** (DRF kay-mssa7 l-prefetch mn ba3d update): daba `perform_update` kat-7ml l-playlist mn jdid m3a l-ghnayat.
- **Tests**: **172** f l-backend (men 151): 21 jdad. **13 mn l-20 lowlin kay-fshlo** 3la l-code l-9dim (lokhrin kay-7miw t-tkalfa: 3 ghnayat wla 30 = nfs l-queries). **Kssra**: 16 jdad, kolhom tfshlo.
- Jrrabtha 3la backend w sockets 7a9i9in (**12 mn 12**): queue dyal l-seed = *Alice Wonder* x3, playlist l-seed = *Bob Dylan*; bob kay-zid ghnia f event: l-jawab, l-queue **w message `QUEUE_UPDATED` mn l-socket l-7a9i9i** fihom *Bob Dylan*; nfs chi l playlist (add, message dyal socket, lista, detail, lista dyal playlists, update); Swagger fih l-field.

**Kifach tchecki**: `make backend-test` (172 OK); f Swagger (`/api/docs/`) b token: `GET /api/events/<id>/queue/` → kol star fih `added_by_name`.

---

## Mini phase 5.4: Library, l-look dyal foq (title, tabs, w card)

**Chno bghina**: tab *Playlists* kant page khawia. Daba katban b look dyal Figma `1:2093` (l-foq): l-header, *Crate Library* m3a l-button *New Playlist*, l-tabs, w l-card dyal l-playlist li t-bddlat lakhra (*Late Night Synthesis*).

**Achno tzad (f `mobile/lib/features/playlists/`)**
- `LibraryIntro` (title + sater tht-ha + `NewPlaylistButton`), `LibraryTabs` (kat-scrolli 3la l-janb, tab m-fet7a = cyan m3a khat dyal 2), `LibrarySectionHeading` (icon + klam kbir), `PlaylistCollage` (80x80: 4 covers f carré, ila ma-kaynch cover kayban l-note), `RecentlyEditedCard` (350x228: collage, title m3a l-cadenas, l-bar, w joj buttons *Edit Tracks* / *Play Crate*) w `playlists_page.dart` jdida.
- 6 icons jdad w 4 swar sghar (`library_collage_1..4`).
- **Data fake** (`library_sample.dart`): 5.6 ghadi t-ldi l-playlists l-7a9i9ia. L-tabs kay-tbddlo l-cyan ghir; l-buttons ma-kay-dirou walou (7ta 5.7, 5.10, 5.14).
- **Ma-rsmnach** li ma-3ndo-ch l-backend: *Live Session*, l-wjouh w *+2 tuning*; *Synced 2m ago* wlla *Edited 2m ago* w *& ACTIVE SYNC* tħyed.
- **Tests**: **3676** (men 3605): 71 jdad. Tbddlo joj tests 9dam dyal route li kano kay-golo "Playlists ma-kat-3ayet 3la walou" (daba kat-3ayet 3la `users/me/` 3la 9bl s-soura).
- **Kssra**: 209 mn kssra; 164 tfshlo mn lowl, 27 kano 3youb f tests w tzado lihom tests (w tfshlo), w 18 ma-kay-tbddlo walou f l-ecran.
- **3youb li l9ina**: tile dyal collage kan 0 f l-3ali wst-ma l-soura kat-tchargea (tests l9at-ha); joj buttons jdad ma-kan-ch lihom `tap` l screen reader (tsla7); l-4 swar lowlin kano ghalta (Chrome l9ahom: l-far9 mn 25.95 wlla 1.25). W **`EventButton` (4.5) 3ndo nfs l-3eyb** (ma-tsla7ch daba: m-ktoub f plan.md).
- Chrome 7a9i9i + backend 7a9i9i (**35 mn 35**): kol 7aja f blastha dyal Figma, l-far9 m3a s-soura 5.08 / 1.25 / 9.72 / 2.35 mn 255, tab kat-tbddl, l-bottom bar kat-khdem, w l-audit log fih ghir `auth/me` w `users/me`.

**Kifach tchecki**: `make mobile-run-phone` (wlla Chrome), tab *Playlists*: ghadi tchouf *Crate Library*, l-tabs (jrr-hom 3la l-janb), w l-card.

---

## Mini phase 5.5: Library, l-look dyal l-cards

**Chno bghina**: tab *Playlists* kamla b look dyal Figma `1:2093`: mn ba3d l-card dyal 5.4, daba kayn **YOUR PLAYLISTS** (joj cards f grid), **SHARED WITH YOU** (card 3rida), w card dyal **Start a collaborative crate** m3a l-button *Create Playlist*.

**Achno tzad (f `mobile/lib/features/playlists/`)**
- `PlaylistGridCard` (171 3rd: cover 155, l-badge *Private/Public*, l-button dyal play, title f 2 stour 3la l-akther; kol card 3la qad l-content dyalha: 239 w 259 b7al Figma), `PlaylistBadge`, `SharedPlaylistCard` (350x135: soura 64, title, 3 noqat, *Curated by Julian K. · 3 collaborators*, l-pill l-khdar, w l-arqam), `CreatePlaylistPrompt` (350x236) w `LibraryViewAll` (*View all (10)*).
- L-button cyan dyal 5.4 wlla **wa7ed shared** (`LibraryCyanButton`): `NewPlaylistButton` w *Create Playlist* b7alo.
- 8 icons jdad w 3 swar sghar. **Data fake** (`library_sample.dart`); 5.6 ghadi t-ldi l-7a9i9ia. Kol button w card tqder tdghat 3liha w ma-kat-dir walou.
- **Ma-rsmnach** (l-backend ma-3ndo-ch): l-likes (*128*) w *Downloaded for offline*.
- **Tests**: **3750** (men 3676): 74 jdad. **Kssra**: 265 mn kssra; 231 tfshlo mn lowl, 8 kano 3youb f tests w tzado lihom tests (w tfshlo), w 26 ma-kay-tbddlo walou f l-ecran.
- **3eyb dyal 5.4 li tsla7**: l-icon dyal *RECENTLY EDITED* kant cyan, w f Figma w f l-file hiya l-azraq l-fate7 `#8FC7D1`. Chrome dyal 5.4 ma-l9ahach 7it kan kay-9arn ghir l-foq (strip); l9ito mnin 9rit alwan l-icons dyal Figma. Daba test kay-7miha.
- Chrome 7a9i9i + backend 7a9i9i (**46 mn 46**): kol 7aja f blastha dyal Figma (b 20 px foq: l-heading dyal 5.4 f star wa7ed), l-far9 m3a s-soura mn 1.4 l 10.4 mn 255, l-alwan b7al b7al, tab kat-khdem, w tlifon dyal 320 kay-rssm joj cards b 136 l-3rd. L-audit log fih ghir `auth/me` w `users/me`.

**Kifach tchecki**: `make mobile-run-phone` (wlla Chrome), tab *Playlists*, jrr l-page l-te7t: ghadi tchouf *YOUR PLAYLISTS*, *SHARED WITH YOU* w *Start a collaborative crate*.

---

## Mini phase 5.6: Library live (`GET playlists/`)

**Chno bghina**: l-Library kat-ban b **playlists 7a9i9iin** (`GET playlists/`) w mchi data fake. Kol playlist fiha ghnayatha (`tracks`), `my_role` w `members_count`.

**Achno tzad**
- **Data**: `Playlist`, `PlaylistTrack`, `PlaylistRole` (`playlist.dart`), `PlaylistsRepository` w `playlistsProvider` (kay-7ml mra w7da, `reload()` l *Try again*, w ila tbdl l-moustakhdim kay-7ml mn jdid).
- **Tri** (`LibraryView`): *mine* = OWNER, *shared* = EDITOR wla VIEWER, l-library = joj, *public* = kol playlist public. Kolchi m-rattb b `updated_at` (l-jdid lowl). **L-card l-kbira** = jdid playlist li t9der t-bddl-ha.
- **L-4 tabs**: *Your Playlists* (l-card l-kbira, YOUR PLAYLISTS (4 lowlin w *View all (N)*), SHARED WITH YOU, w l-card dyal *Start a collaborative crate*); *Shared With You*; *Recently Edited*; *Public Crates*. Ila ma-kayn walou f tab = message m3a icon. L-card l-kbira **ma-kat-3awd ch** f l-grid wla f Shared.
- `library_sample.dart` w 7 swar l-fake **tms7o**.
- **Tests**: **3874** (men 3750): 124 jdad. **Kssra**: 208 mn kssra; 167 tfshlo mn lowl, 30 kano 3youb f tests w tzado lihom tests (w tfshlo), w 11 ma-kay-tbddlo walou f l-ecran.
- **3eyb li l9ito b test**: mnin l-playlists kayt-7mlo, l-sater tht l-title kan khawi w kan **7 px bs 41** (3wd 42), donc l-page kat-tmchi 1 px mnin kat-ji l-klam. Daba l-sater 3ndo 3ali tabit.
- Jrrabtha f **Chrome 7a9i9i + backend 7a9i9i (30 mn 30)**: Bob b l-playlist dyal seed ghir; mn ba3d dert **6 playlists** b l-API (public w private, b swar, wa7da m3a Alice editor): l-grid kay-ban 4 w *View all (6)* kay-ban 6, l-swar kay-ban 7a9i9iin, Alice kat-chouf l-playlists dyalha, **backend f pause** = banner w *Try again* kay-rje3 kolchi. L-playlists li dert tms7o.

**Kifach tchecki**: `make backend-up` w `make mobile-run-phone` (wlla Chrome): login b bob@42.fr, tab *Playlists* = *Late Night Coding Radio* f l-card l-kbira; login b alice@42.fr = nfs l-playlist f *Shared With You*.

---

## Mini phase 5.7: New playlist (sheet, `POST playlists/`)

**Chno bghina**: l-button *New Playlist* (foq) w l-card *Create Playlist* (f lekher) kayfet7o **sheet** *New playlist* (Figma `17:49930`), w l-playlist kat-t-sawb mn l-backend.

**Achno tzad**
- **Sheet**: *Title* (daruri, 200 7arf), *Description (optional)*, joj switches (*Public playlist* = `is_public`, w *Only invited people can edit* = `requires_license`), w l-button *Create playlist* (bahet hta l-title ykoun fih klam).
- **Widgets jdad**: `AppSwitch` w `SwitchRow` (shared), `PlaylistPermissionsCard`, `NewPlaylistSheet`. **Data**: `NewPlaylist` (body), `createPlaylist` f l-repository, `PlaylistsController.created` (l-playlist l-jdida kat-t-zad lowl f l-lista bla mat-3awd tsewl l-backend).
- Mnin kat-t-sawb: l-sheet kat-tsed, l-Library kat-fta7 l-tab lowla w kat-ban l-playlist (hiya l-card l-kbira 7it hiya l-jdida). Ila l-backend rfd l-title = message te7t l-title; ay mochkil akhor (ma-kayn internet...) = banner foq l-button w l-klam kay-b9a. Mnin kay-tsna l-backend: spinner, l-fields w l-switches ma-kaydirou walou, w ma-t9derch tsed l-sheet.
- **Tests**: **3949** (men 3874): 75 jdad. **Kssra**: 84 mn kssra; 74 tfshlo mn lowl, 5 kano 3youb f tests w tzado lihom tests (w tfshlo), w 5 ma-kay-tbddlo walou f l-ecran.
- **3youb li l9ina**: (1) `SwitchRow` kan kay-tkber 7ta l-3ali kollo ila 3titih blasa fiha 3ali (test l9a-ha). (2) **Chrome 7a9i9i bayyen** bli l-sheet li kat-tft7 foq tab kant te7t **l-bottom bar** (l-bar kayban foqha w t9der tdghat 3liha) w f Figma ma-kaynch bar; daba `showAppBottomSheet` kat-fta7 3la l-root navigator, donc **kol l-sheets** kat-ghti l-ecran kamel (7ta *Add genre* f Profile). Test kay-7mi had l-7aja.
- Jrrabtha f **Chrome 7a9i9i + backend 7a9i9i (22 mn 22)**: l-sheet b7al Figma (l-far9 mn 1.0 l 3.3 mn 255), l-playlist kat-t-sawb b l-ma3lomat li ktebt (private, only invited can edit, Bob owner), l-backend f pause = banner w mnin kay-rje3 l-button kay-sawb l-playlist mra w7da. L-playlists li sawbt tms7o.

**Kifach tchecki**: `make backend-up` w `make mobile-run-phone` (wlla Chrome): login b bob@42.fr, tab *Playlists* → *New Playlist*: kteb smiya, dir switch, w dghat *Create playlist*.

---

## Mini phase 5.8: Editor, l-look (`/playlists/<id>`)

**Chno bghina**: l-page dyal l-editor dyal playlist b look dyal Figma `1:2`: l-card dyal foq, l-bar dyal *Real-time sync active*, l-lista dyal l-ghnayat m3a l-**grip**, w joj buttons (*Collaborator Settings*, *Add Track*). Data **fake** (`editor_sample.dart`); 5.9 ghadi t-ldi l-playlist l-7a9i9ia.

**Achno tzad**
- **Route**: `/playlists/<id>` **dakhl tab Playlists** (nested route): l-bottom bar w l-mini player kay-b9aw, w tab *Playlists* kat-rje3 l-Library.
- **Widgets**: `EditorHeaderCard` (cover 96, l-glow cyan f l-rkn, *Public/Private*, title m3a share w settings, *Curated by...*, l-wjouh (7rouf) w *5 Members*), `EditorSyncBanner`, `EditorQueueHeading`, `EditorTrackRow` (grip, cover 48, title + modda, artist, *Added by...*, 3 noqat), `EditorCommandBar`.
- 3 shadows jdad, 6 icons w 5 swar.
- **Ma-rsmnach** (l-backend ma-3ndo-ch): *Sara is editing*, *pending sync*, *Elena moved this up*, *Julian listening now*, l-album, w l-card dyal *Order Conflict Resolved* (5.12). Hta 7aja ma-kat-tdghat 3liha daba.
- **Tests**: **4057** (men 3949): 108 jdad. **Kssra**: 361 mn kssra; 299 tfshlo mn lowl, 29 kano 3youb f tests w tzado lihom tests (w tfshlo), w 33 ma-kay-tbddlo walou f l-ecran.
- **3eyb li l9ina b test**: f telifoun dyal 320 l-wjouh (88) w l-button *5 Members* (98.6) ma-kay-hdhoch f 136 → overflow (w f 360 7ta hiya ma-kat-hdhch). Daba l-wjouh kay-khdmo b l-blasa li kayn: kay-bano b9a9 wjouh w bubble *+N* kbira (3 bubbles: *M*, *S*, *+4*; wa7da: *+6*; walou: walou).
- Jrrabtha f **Chrome 7a9i9i (29 mn 29)**: kol 7aja f blastha dyal Figma, l-far9 m3a s-soura mn 3.0 l 5.0 mn 255, tab *Playlists* kat-rje3 l-Library.

**Kifach tchecki**: `make mobile-run-phone` (wlla Chrome), login, w 7ett f l-adress `/playlists/abc`.

---

## Mini phase 5.9: Editor, 9ra2a 7ia (`GET playlists/{id}/`)

**Chno bghina**: l-editor ma-b9ach kay-wri data fake: kay-jib l-playlist l-7a9i9ia mn l-backend (`GET playlists/{id}/`) w l-members (`GET playlists/{id}/members/`), w l-cards dyal l-Library kay-7elo l-editor.

**Achno tzad**
- **Data**: `fetchPlaylist`, `fetchMembers`, `PlaylistMember` (l-7arf l-lowl mn smiya = l-wjh), `PlaylistTrack.addedAt`, `PlaylistDetailController` (kay-jib joj calls m3a b3d, *Try again* kay3awd).
- **L-klam** (`editor_text.dart`): *2 Members*, *Added by Sara 2m ago* (ghir ila l-ghnya jdida: sa3a), *Added by You* l-ghnayat dyalk, l-modda *4:18*.
- **L-page**: spinner mnin kat-tle3, banner m3a *Try again* mnin kayn mochkil (*Not found.* l-id li ma-kaynch **w l-playlist private dyal wa7d akhor**), l-card dyal foq b l-title, *Public/Private*, *Curated by ... · 3 tracks · 12 min*, 4 wjouh w *+N*, w l-ghnayat b tartib dyal l-backend. Ila ma-kaynch ghnya: card *No songs yet*. L-hint *Press & drag handles to reorder* kay-ban ghir ila l-user y9der y-bddl tartib.
- **L-Library**: dghta 3la card (grid, *Shared With You*) wlla 3la *Edit Tracks* kat-7el l-editor. Zr *play* w joj noqat dyal l-card daba kay-akhdo l-dghta dyalhom (9bl kano kay-khlliw l-dghta tousal l-card).
- **Ma-rsmnach**: l-bar *Real-time sync active* (5.13, 7it khasso l-socket).
- **3eyb li l9ina f Chrome**: `context.push` ma-kay-bddl-ch l-adress dyal l-browser (kay-b9a `/playlists`), w test ma-kay-chofouch. Daba l-cards kay-khdmo b `context.go` (l-Library kat-b9a tahto, w l-back kat-rje3 liha).
- **Tests**: **4142** (85 jdad). **Kssra**: 82; 64 tfshlo mn lowl, 12 kano 3youb f tests w tzado lihom tests, w 6 ma-kay-tbddlo walou f l-ecran. **Chrome 7a9i9i**: 43 mn 43 (Bob w Alice, 404, backend paused + *Try again*, reload dyal l-adress, back dyal l-browser).

**Kifach tchecki**: `make backend-up`, login b `bob@42.fr`, tab Playlists, dghet 3la *Edit Tracks*: kayban *Late Night Coding Radio* b 3 ghnayat (*Resonance*, *Midnight City*, *Strobe*).

---

## Mini phase 5.10: Editor, zid w 7yed ghnayat

**Chno bghina**: f l-editor, *Add Track* kay-7el l-search sheet w l-ghnya kat-tzad f lakhir; l-noqat l-tlata dyal l-ghnya kay-7elo sheet *Remove song* li kat-7yed l-ghnya.

**Achno tzad**
- **Data**: `addTrack` (`POST playlists/{id}/tracks/`) w `removeTrack` (`DELETE playlists/{id}/tracks/{rowId}/`: kayn l-id dyal **s-satr**, ماشي dyal Deezer). L-controller kay-7et l-jawab f l-lista **f nafs l-wa9t** (bla GET jdid), w l-Library kat-akhod l-ghnayat jdad f nafs l-blasa (bla ma-tssawl l-backend).
- **Add Track**: l-search sheet dyal 4.x (*Adding to: <title>*). L-ghnya jdida kat-ban *Added by You just now*, l-card kat-7seb-ha (*4 tracks · 18 min*), w l-ghnayat li kayna kat-ban *Added* f l-sheet.
- **Remove song**: l-sheet fiha l-ghnya w l-fnan, jomla (*It will be taken out of the playlist for everybody in it.*) w l-button l-7mer *Remove from playlist* (nfs dyal *Log out*). Ila kan mochkil: banner 7mer w l-sheet kat-b9a mft7a. **Figma ma-3ndo-ch frame l-had sheet**: tbna mn l-sheet frame w l-button dyal danger.
- **Chkoun y9der y-bddl**: nfs l9a3ida dyal l-backend (owner, editor, wlla playlist bla license). L-7ad l-akhor: **bla Add Track** (*Collaborator Settings* kat-akhod l-satr kamel) w **bla noqat**. L-backend kay-goul 403 lihom.
- **3eyb li l9ina**: Deezer kay-3ti n-natija b tartib mokhtalif f kol search w l-link dyal preview kay-tbddel (kay-t-sign men jdid); l-minimum dyal 280 dyal l-sheet ma-kan kay-khdm 7ta (l-content 320) → daba 0; spinner ma-kay-w9ef-ch → tests kay-st-nnaw wa9t m7dd; f Chrome l-sheet kat-tl3 b animation (check kay-st-nna 1 s).
- **Tests**: **4203** (61 jdad). **Kssra**: 66; 57 tfshlo mn lowl, 5 kano 3youb f tests w tzado, 1 ma-kan kay-khdm walou (l-minimum), w 3 ma-kay-tbddlo walou f l-ecran. **Chrome 7a9i9i**: 38 mn 38 (Bob kayzid w kay7yed, backend paused, Alice viewer bla controls w 403, Alice editor kat-zid).

**Kifach tchecki**: `make backend-up`, login b `bob@42.fr`, Playlists > *Edit Tracks* > *Add Track* > search "daft punk" > *Add*; men b3d l-noqat l-tlata > *Remove from playlist*.

---

## Mini phase 5.11: Editor, drag w drop dyal l-ghnayat

**Chno bghina**: l-grip (l-3ejla dyal l-yssar) dyal kol ghnya kat-khelli-k tjerrha, w l-lista kat-bddel tartib-ha **f nafs l-wa9t**. **L-hrka ma-tt-sjlch daba** (5.12 hiya li kat-sjl-ha): ila 3awdti l-page, kayrj3 l-tartib l-9dim.

**Achno tzad**
- **L-fonction** (`track_move.dart`, Dart 3adi w m-testya): `planMove(tracks, from, to)` kat-3ti **l-ghnya li fo9 w li t7t** l-ghnya li t7rrket (f tartib jdid; `null` f l-ras w f l-lekher). Hadchi howa li kay-bghi l-backend (`prev_position` w `next_position`). `newPosition` = nfs l9a3ida dyal l-backend (l-wst bin joj, 1000 men b3d l-lekhra, nss dyal l-lowla f l-ras). `applyMove` kat-3ti l-lista jdida.
- **L-page** daba `CustomScrollView` w l-ghnayat f **`SliverReorderableList`**: ila 7bsti ghnya 9rib l-7afa dyal l-ecran, **l-page kat-scroll b rasha**. Screen reader kay-3ti *Move up/down/to the start/to the end* l kol satr (Flutter kayzidhom).
- **Ghir l-grip kay-bda l-drag**; l-curseur ytbddl l ydd. L-satr li f ydk kayban fo9 l-page m3a dell dyal l-buttons li kay-t3lqo.
- **Chkoun y9der y-jerr**: nfs l9a3ida dyal *Add Track*. L-viewer dyal playlist b license **ma-3ndo-ch grip** (l-satr kayb9a mn 8 mn l-7afa), ma-3ndo-ch hint, w screen reader ma-kayt3ach b *Move*.
- **3eyb li l9ina**: Flutter 3.47 hayyd `onReorder` w zad `onReorderItem` (kay3ti l-blasa dyal b3d l-hrka mn gher "wa7d zayd"); drag b 300 px bzzaf kan kay-wqf blasa 9bl (7it l-7afa dyal l-ghnya kat-twsl b dba dba l-lekher dyal l-lista = 7alat 7ada dyal Flutter, 1 pixel) → test kay-st3mel 320; l-satr dyal viewer daba **node wa7da** l screen reader.
- **Tests**: **4261** (58 jdad). **Kssra**: 62; 56 tfshlo mn lowl, 1 kan 3eyb f test (dell dyal l-satr li f ydk) w tzad lih test, w 5 ma-kay-tbddlo walou f l-ecran. **Chrome 7a9i9i**: 18 mn 18 (mouse drag: l-isfl, l-fo9, l-ras, 7rka sghira ma-kat-bddl walou; ma-t-sift ta PUT; reload kay-rj3 l-tartib l-9dim; Alice viewer bla grip; l-page kat-scroll f lista dyal 14).

**Kifach tchecki**: `make backend-up`, login b `bob@42.fr`, Playlists > *Edit Tracks* > jerr l-grip dyal ghnya l t7t wlla l fo9: kat-bddl blasatha; 3awd l-page: kayrj3 l-tartib l-9dim (5.12 ghadi t-sjl-o).

---

## Mini phase 5.12: Editor, sjl tartib b l-versions

**Chno bghina**: l-hrka dyal l-drag **kat-t-sjl** f l-backend: `PUT playlists/{id}/reorder/` m3a **l-version li chfna**. L-satr kay-t7rrk f nafs l-wa9t, w ila l-backend 7bs-ha, kayrj3.

**Achno tzad**
- **L-save**: `reorderTrack` kat-sift `track_id`, `prev_position`, `next_position`, `expected_version` w kat-3ti `new_version` w `new_position`. **L-saves kay-tsnaw b3dhom** (kol wa7d khasso l-version dyal li 9bl-o): joj drags sarii3in kay-tsifto b version 1 w 2.
- **409 (chi wa7d akhor sjl 9bl-na)**: l-lista kat-t3awd tt7ml **bla spinner**, **tartib dyal l-akhor kay-rbe7**, w kat-ban l-card **Order Conflict Resolved** (Figma `1:188`) b l-icon, l-3nwan, l-wa9t (*Just now*), l-klam w l-button *Acknowledge*. Figma 3ndo klam akhor (smiyat) w button *View History*: l-backend ma-3ndo-ch dok l-ma3lomat, daba l-klam howa *Someone changed the order at the same time. We loaded the latest order.* w kayn ghir *Acknowledge*.
- **Ay mochkil akhor** (ma-kayn-ch net, 403, timeout): l-ghnayat katrj3o l-tartib dyal l-backend (b `_confirmed`: l-arqam li 3tat l-backend, bla ma-tssawl-o mn jdid), w kat-ban banner 7mer b l-jomla w *Dismiss*. Ghnya zdtiha wlla 7yditha f nafs l-wa9t kat-b9a.
- L-card/banner kay-**scroll-o l-blasthom** ila kano b3id (l-lista twila) b `Scrollable.ensureVisible`.
- **3eyb li l9ina**: soura dyal Figma 360 x 162 w l-card f **(5, 1)** machi (5, 5): l-muqarana lowla kant ghalta b 4 pixels (l-icon mn 11.3 l 0.8 mnin sa77na); l-text band kayb9a farqo 9 mn 255 7it anti-aliasing; `Column` f l-card khasso `mainAxisSize.min`; request li tsift w l-backend m-jmmd mumkin y-tnfdh mn b3d (l-satr kayrj3, w drag jay kay-3ti 409 = l-card).
- **Tests**: **4344** (83 jdad). **Kssra**: 92; 79 tfshlo mn lowl, 13 b9aw: 2 kano 3youb f tests (zdna tests), 5 kano s-tour mayta (7ydna-hom), w 6 ma-kay-tbddlo walou f l-ecran. **Chrome 7a9i9i**: 27 mn 27 (drag kay-t-sjl: l-page w l-backend nfs tartib, version 2, position 3500; joj drags sarii3in; 409 b Alice mn l-API: l-card kat-ban w l-far9 m3a Figma 0.8 / 8.8 / 4.5; Acknowledge; backend paused: l-satr kayrj3 w banner).

**Kifach tchecki**: `make backend-up` (wlla `docker compose up -d`), login b `bob@42.fr`, Edit Tracks, jerr ghnya: 3awd l-page, l-tartib b9a. Bach tchouf l-conflict: fte7 Swagger, `PUT /api/playlists/<id>/reorder/` b token dyal Alice w `expected_version` s7i7, men b3d jerr ghnya f l-app: kat-ban l-card.

---

## Mini phase 5.13: Editor, real time (WebSocket)

**Chno bghina**: l-editor kay-sm3 l-socket dyal l-playlist (`/ws/playlists/<id>/`) w **li kay-dir l-nass l-akhrin kay-banlk b rasso**: drag, ghnya mzyoda wlla m7yda.

**Achno tzad**
- **Backend (sghir)**: `PlaylistConsumer` daba kay-jawb `ping` b `pong` (b7al l-events): l-app kat-sddd connection li ska-t 50 s, w had socket ma-kan-ch kay-hder b rasso.
- **L-link**: l-loop dyal l-live room (connect, ping kol 20 s, sdd mn b3d 50 s dyal skat, tsna 1, 2, 4, 8, 16, 30 s w 9ra l-data mn jdid 9bl kol m7awla) **tnqlat** l class wa7da `SocketLink` (`core/realtime/socket_link.dart`); l-room w l-playlist kay-st3mlo-ha. `PlaylistLink` kat-bda mnin l-playlist kat-t7ml w kat-3ti kol `PLAYLIST_SYNCED` (l-version w **kol** l-ghnayat) l `applySynced`.
- **Achno katdir l-lista b l-message**: kat-bddl l-ghnayat, l-version w l-3dad f nafs l-wa9t (w l-Library); **message dyal version a9dam mn li 3ndna kat-t-jahl**; **mnin kayn move dyalna f s-save, wlla l-lista kat-t7ml mn b3d conflict, wlla l-user 7ass ghnya f ydo, l-lista ma-kat-tbddlch: a7dth message kat-tsna w kat-banlk mnin kat-sali l-khdma**. `catchUp()` kat-9ra l-playlist bla spinner 9bl kol m7awla jdida.
- **L-7ass dyal ghnya**: `dragStarted` w `dragEnded`; drop li kayrj3 l blastou kay-7rrr l-lista, w drop li kay-7rrk l-ghnya kay-7rrrha mnin kay-tssal `move`; drag li ma-b9a-ch 3ndo nihaya (system 9tt3o) kay-sali mn b3d 30 s; **drop li l-lista tbddlat mnin kan l-user 7ass l-ghnya kat-t-jahl** (l-blasa l-9dima kat-chir l ghnya akhra).
- **L-bar**: `EditorSyncBanner(status)` kay-ban f nfs l-blasa f t-tlat 7alat (*Connecting…*, *Real-time sync active* + *Live*, *Reconnecting…*), bla ma-t-qfz s-s-fha. L-bar 8 t7t l-card, 350 x 40; l-heading f y 272 (blasto f Figma); l-buttons f y 622.
- **3eyb li l9ina**: bla pong l-app kant ghadi t-sdd w t-7ll l-socket kol 50 s; **lista li kat-tbddl t7t ghnya m7bousa kat-7rrk ghnya ghalta** f l-drop (Flutter kay-7bs l-blasa dyal l-bdaya) → l-messages kay-tsnaw; f test drag kay-bda ghir mnin l-ssba3 kat-douz l-slop (7ta 36 pixel); l-window t-tania dyal Chrome khasha **profile folder dyalha**; l-kalimat dyal row dyal mover kaynin f `flt-semantics-img` (l-helper dyal checks ma-kay-chofouch) — s-semantics tree s7i7.
- **Tests**: **4430** (86 jdad). **Kssra**: 99; 91 tfshlo w 8 ma-kay-tbddlo walou f l-ecran; 3 kano 3youb f tests (zdna tests) w 5 s-tour zaydin t7yydo. **Chrome 7a9i9i (joj nwafd, Bob w Alice)**: 20 mn 20 (l-bar live f joj; drag dyal wa7d kayban 3nd t-tani; ghnya mzyoda/m7yda; Bob 7ass ghnya w Alice t-bddl: l-lista dyal Bob ma-t-qfzch, drop → 409 + l-card; joj drags f nfs l-wa9t → nfs tartib; backend restart: *Reconnecting…* ba3d *Real-time sync active*).

**Kifach tchecki**: `docker compose up -d`, fte7 joj Chrome (wa7d normal w wa7d incognito) f `/playlists/<id>`: login b `bob@42.fr` w `alice@42.fr`; jerr ghnya f wa7d: tbdl f t-tani b rasha. 7bs `docker restart musicroom_backend`: l-bar kat-qoul *Reconnecting…* w trj3 *Real-time sync active*.

---

## Mini phase 5.14: Settings dyal l-playlist (sheet, l-owner ghir)

**Chno bghina**: l-gear dyal l-header card f l-editor kay-7el sheet **Playlist settings** (Figma `17:49986`) **l-owner ghir**: l-title, l-description w joj switches (*Public playlist*, *Only invited people can edit*), w button **Save changes** (`PATCH playlists/{id}/`).

**Achno tzad**
- **L-sheet** howa sheet *New playlist* dyal 5.7 b l-qiyam dyal l-playlist; l-ma3lomat kat-bda b li kayn db. L-title darouri (l-button pale ila khawi wlla > 200). **Kat-tsift ghir li tbddl**; *Save changes* bla ma-tbddl chi 7aja kat-sdd l-sheet w ma-kat-sift walou. Title li l-backend ka-ydrbo kayban t7t l-title; ay mochkil akhor (ma-kayn-ch net, 403) banner 7mer f l-sheet w kat-b9a mft7a.
- **Data**: `PlaylistChanges` (null = ma-tbddlch; description khawya kat-tmse7), `updatePlaylist` (PATCH), `Playlist.withSettingsOf(fresh)` (kat-akhod title/description/joj 9awa3id/l-wa9t w **kat-khlli l-ghnayat w l-version w n-nas**), `saveSettings` f l-controller (l-editor w l-Library kay-bano b nfs l-wa9t).
- **Ghir l-owner**: `EditorHeaderCard.showSettings` kat-5bi l-gear 3nd l-akhrin.
- **3eyb li l9ina**: **l-backend ma-kay-mn3ch PATCH dyal wa7d ma-howa-ch l-owner (200)**: hadi G1 (5.17); l-app kat-5bi l-gear walakin editor y9der y-bddl b call → l-fake dyal tests kay-goul 403 dyal daba kima ghadi ydir 5.17; mutants dyal l-hints, l-6 d-s-tour, l-32 t7t l-button, w default dyal `showSettings` kano 3youb f tests; `true` li kay-rj3 l-sheet ma-kan kay-st3mlo hta wa7d → t7ydat; f Chrome l-input dyal Flutter ma-3ndo-ch value f l-DOM ila ma-kan-ch focus → l-check kay-qaren l-screenshots.
- **Tests**: **4504** (74 jdad). **Kssra**: 55; 47 tfshlo mn lowl; 5 3youb f tests (zdna tests), 1 result ma-msta3mel (t7yd), 2 ma-kay-tbddlo walou. **Chrome 7a9i9i**: 28 mn 28 (l-sheet = Figma: top bar 4.6, title 3.1, description 7.5, switches 3.3, button 1.1; Bob kay-bddl l-ga3 w kay-sjl: l-editor, l-Library w l-backend; title khawi; backend paused → banner; Alice (editor) ma-3ndha-ch l-gear).

**Kifach tchecki**: login b `bob@42.fr`, Playlists > l-playlist dyalk > l-gear (l-icon dyal l-sliders): bddl l-title, l-description w l-switches > *Save changes*; chouf l-title f l-editor w f l-Library.

---

## Mini phase 5.15: Members page (l-nas dyal l-playlist)

**Chno bghina**: l-button *N Members* wlla *Collaborator Settings* f l-editor kay-7el page jdida **Collaborators** (Figma `17:50042`) fiha l-nas dyal l-playlist w role dyal kol wa7d (Owner / Editor / Viewer); l-owner y9der y-bddl role wlla y-7yed chi wa7d.

**Achno tzad**
- **L-page** (`/playlists/<id>/members`, berra mn l-tabs, bla bottom bar): summary card (l-cover wlla l-note, l-title, pills *Private* / *Only invited can edit*), button *Invite a friend* (mazal ma-kay-dir walou: 5.16), l-label *5 MEMBERS*, w card l-kol wa7d (76 3ali, 12 binathom): tswira, smiya (*(You)* 3nd nta), pill dyal role.
- **Les 3 nqat ghir l-owner**, 3la l-nas lakhrin: kay-7el menu t7t l-row (236 3ard): *Make viewer* (l-editor) wlla *Make editor* (l-viewer) w *Remove from playlist* (7mer). Menu wa7d mft7 f l-wa9t.
- **Data**: l-nas homa nfs li f l-editor, donc ay tbdil kay-ban f l-editor w f l-Library f nfs l-wa9t. `changeMemberRole` (PATCH), `removeMember` (DELETE), `withMembersCount`, `withRole`. Mnin call kaytmchi, l-wa7d ma-3ndo l-3 nqat (ma-kayn call tani). Ay mochkil (ma-kayn-ch net, 403) banner 7mer b *Dismiss* w l-nas kay-b9aw kima kano.
- **Li l9ina**: l-break run lowl: 31 mn 139 ma-tfshlch: 21 kano 3youb f tests (zdna tests), 9 stour mayta (7ydnahom: `stretch`, `container: true` dyal les buttons (Flutter kay-dir l-button node l-wa7dha), `maxLines` 3la klimat tabta, `width` dyal icons mrb3a), w 1 equivalent (`count < 0` ola `<= 0`: joj kay-3tiw 0). Tswira dyal l-cover li ma-t7mlatch daba kat-bayn l-note. Backend: ila viewer 3ayat 3la change role kay-goul 403.
- **Tests**: **4607** (103 jdad). **Kssra**: 130; 129 tfshlo w 1 equivalent. **Chrome 7a9i9i**: 27 mn 27 (Bob owner, Alice viewer, 3 users mo2a9tin tmse7o; l-page = Figma; Make viewer / Make editor / Remove kay-tbddlo l-backend; backend paused → banner).

**Kifach tchecki**: login b `bob@42.fr`, Playlists > l-playlist dyalk > *N Members*: chouf l-nas; 3ayet 3la les 3 nqat dyal chi wa7d > *Make viewer* wlla *Remove from playlist*.

---

## Mini phase 5.16: Invite friends l-playlist (Editor wlla Viewer)

**Chno bghina**: l-button *Invite a friend* f l-Members page (l-owner ghir) kay-7el sheet **Invite friends** (Figma `17:49856`): kat-khtar friends w role (*Editor* wlla *Viewer*), w *Add collaborators (3)* kat-zidhom f l-playlist (`POST playlists/{id}/members/`).

**Achno tzad**
- **Sheet** howa sheet dyal l-room (4.18) + **l-khiyar *Editor* | *Viewer*** foq (widget jdid `AppSegmentedControl`, Figma Tabs `17:51395`), jomla *Editors can add, remove and reorder tracks. Viewers can only listen.*, search, ro9owat dyal friends, w t7t *3 selected* + button *Add collaborators (3)*. L-role wa7d l-kol friends li khtarti f nfs l-merra.
- **Friend li deja f l-playlist ma-kayban-ch f l-list**: nfs l-call kat-bddl role dyalo b-ssmt; w l-role kay-tbddl mn l-Members page (menu dyal 5.15). Ila kamlin friends dakhlin: *Everybody is in*.
- **Data**: `inviteMember` (POST) w `invite(ids, role)` f l-controller: call l-kol wa7d, wa7da mn ba3d wa7da, mn ba3d kat-3awd t9ra n-nas **bla spinner**: l-page, l-editor w l-Library kay-bano f nfs l-wa9t. Ila wa7d l-call tfshl, li 9blo kay-b9aw dakhlin.
- **Sheet**: mochkil (403, ma-kayn-ch net) banner 7mer, l-sheet kat-b9a w l-khtiyarat kat-b9a; waqt l-calls ma-kay-khdm walou w ma-kat-tsedd-ch; l-friends li tzado 9bl l-mochkil kay-tle3o mn l-list. L-page: **ster khder** *Added 3 collaborators.* (b *Dismiss*).
- **3eyb/lmlahadat**: **l-backend kay-zid ay wa7d b-id, friend wlla la** (gap **G25**, l-app kat-3ti ghir friends); l-break run: 5 mn 75 ma-tfshlch: 2 3youb f tests (zdna tests: 744 w 20 t7t l-list) w 3 stour mayta (7ydnahom: `HitTestBehavior.opaque`, l-guard dyal `_send`, `added < 1`); ila b9aw friends 9lal l-sheet katsghar l 744.
- **Tests**: **4698** (91 jdad). **Kssra**: 75 (70 mn ba3d t7yd l-stour); kamlin tfshlo. **Chrome 7a9i9i**: 41 mn 41 (l-sheet = Figma f window 390 x 978; 3 friends viewers, Alice t9der tft7 w ma-t9derch tzid ghnia, Bob kay-dirha editor w t9der; backend paused → banner w ba3d kat-khdm; Alice ma-3ndha-ch l-button).

**Kifach tchecki**: login b `bob@42.fr`, Playlists > l-playlist dyalk > *N Members* > *Invite a friend*: khtar friend w role > *Add collaborators*; chouf l-friend f l-list w *Added 1 collaborator.*

---

## Mini phase 5.17: [BACKEND] Ghir l-creator ki-bddl wlla ki-7yed (G1)

**Chno bghina**: f l-backend, ay wa7d kay-chouf event wlla playlist (public) kan y9der **ybddl-ha wlla y7yd-ha** (`PUT`, `PATCH`, `DELETE`). Daba **ghir l-creator**; l-baqi kay-akhod **403** m3a jomla.

**Achno tbddl** (ghir `backend/`)
- **Permission wa7da**, `OnlyCreatorChanges` f `core/permissions.py`, tzadet f l-viewsets dyal l-events w l-playlists. Kat-khdm **mn ba3d ma-kayt-lqa l-object**, ghir 3la `update`, `partial_update`, `destroy`. L-creator kaymchi; l-baqi 403: *Only the playlist creator can change this playlist.* / *...delete this playlist.* / *Only the event host can change this event.* / *...delete this event.*
- **L-baqi ma-tbddl-ch**: l-9ira2a, l-lists, l-create, `invite`, l-members dyal l-playlist (w l-member y9der y-khrj), l-editor kay-zid w ki-7yed ghnayat. **Li ma-kay-chouf-ch private** kay-b9a 404, w bla login 401.
- **Prouvit f l-backend l-7a9i9i** 9bl l-fix: Alice (editor) **bddlat w 7aydat** playlist dyal Bob (200 w 204), w nfs chi l-event public. **Mouhim**: l-backend kay-khdm b `daphne` bla reload: **ba3d ay tbdil f `backend/` dir `docker restart musicroom_backend`**.
- **L-app** ma-bghat-ch tbdil (l-gear w l-buttons dyal 5.14 / 5.15 / 5.16 dyal l-owner ghir); l-fake kay-goul daba l-jomla l-7a9i9ia.
- **Tests**: **30 jdad f l-backend** (169 f l-events w l-playlists, kamlin OK; w 25 f l-apps lakhrin OK). **Kssra**: 17; 16 tfshlo w 1 equivalent (`AllowAny` blast `BasePermission`). **L-backend l-7i**: 18 mn 18; check 5.14 f Chrome 28 mn 28 w E2 daba kay-goul 403.

**Kifach tchecki**: `docker exec musicroom_backend python manage.py test apps.events.test_events apps.events.test_events_websocket apps.playlists.test_playlists apps.playlists.test_playlists_websocket` (169 OK).

---

## Mini phase 5.18: Phase 5 check

**Chno bghina**: ma-ktbna-ch code jdid f l-app; 3awdna chghlna **kamel Phase 5** b-s7i7: **joj fnadr Chrome 7a9i9iyin** (Bob l-owner w Alice editor) 3la nfs l-playlist, mea l-backend l-7i, w ktbna l-report ta7t jdwal dyal Phase 5 f `plan.md`.

**Qa3ida dyal l-phase**: *joj dyal l-ajhiza kay-jerro f nfs l-playlist f nfs l-wa9t w kay-wslo l nfs t-tartib. L-card dyal l-conflict kat-bayn.* Script jdid (`check518.py`, **31 check**): 5 jawlat dyal joj jarrat f nfs l-lahdha (jawla 2: **nfs l-ghniya** f joj ittijahat); f kol jawla **l-fnadr joj kay-bano b t-tartib dyal l-backend**, l-backend 7afed ghir **wa7da** mn l-jarrtin (l-version zadt b 1), w **fnadra wa7da** (li khsrat) katban fiha l-card *Order Conflict Resolved*, w *Acknowledge* kay-7aydha. Zdna: Bob kay-3tl ghniya mst3mlha (7abs) w Alice kat-save → drop dyal Bob kay-trfd w kat-bayn l-card; w viewer kayshouf t-tartib b rassou walakin ma-3ndo-ch l-3 nqat wlla l-handles, w l-backend kay-rfd l-move dyalo (403).

**Chno 3awdna**: l-scripts l9dam: **9 mn 13 khddamin** (5.7, 5.9, 5.10, 5.11, 5.12, 5.13, 5.14, 5.15, 5.16); **5 mnhom bddlnahom** 7it l-steps ba3d bddlo chi 7aja 3la qasd (l-bar dyal l-live link +48, l-klimat dyal l-row wlliw node wa7d, 5.12 daba katsjl l-drag, 5.13 l-page kat-3rf l-move b rassha); **4 ma-ymknch yt3awdo** (5.4, 5.5, 5.8 kay-9arno l-look m3a sample data, 5.6 kay-bda 3la l-seed bo7dha w daba kayn playlist *name* dyal l-user). **Tests**: **4698** dyal l-app w **194** dyal l-backend (kamlin OK); l-release APK **70.1 MB**; ma-tzad-ch ay package f Phase 5.

**Mouhim**: l-backend kay-khdm b `daphne` bla reload: ba3d ay tbdil f `backend/` dir `docker restart musicroom_backend`.

**L-7ajat li b9aw m7loula**: G25 (l-owner y9der yzid ay wa7d f playlist, friend wla la), l-socket kay-hmel ghir l-ghnayat, l-button *Share playlist* ma-kay-dir walou, w mazal ma-kayn-ch screen l-7ayd playlist.

**Kifach tchecki**: `python3 scripts/check518.py` (fnadr mea Chrome); tests: `flutter test` w `docker exec musicroom_backend python manage.py test apps.events.test_events apps.events.test_events_websocket apps.playlists.test_playlists apps.playlists.test_playlists_websocket`.

---

## Mini phase 6.1: Home, l-look dyal l-foq

**Chno bghina**: l-tab Home ma-b9at-ch khawya: l-foq dyal Figma `1:779`: l-greeting (*Good evening, Maya*), l-chip *Synced*, l-card dyal room live (*Live Beacon*) w 3 buttons (*Join Event*, *Create Room*, *New Playlist*).

**Achno tzad**
- **L-greeting**: noqta khadra w n-nhar dyal t-tilifon (*TUESDAY · 27 OCTOBER*; Figma kat-kteb blasa li ma-kayna-ch f l-backend) w ta7tha *Good morning / afternoon / evening* + smiya l-lowla dyal l-profile. L-chip **Synced** 3la l-imin (w *Offline* wajda l 6.3 w 6.5).
- **L-card dyal room live**: sample words 7ta l **6.3** (ghadi tweli room 7a9i9iya); *Join* kat-7el l-Events.
- **3 buttons**: *Join Event* → l-Events; *Create Room* → page *Create Room* (lowel triq liha f l-app); *New Playlist* → sheet, w l-playlist jdida kat-ban f l-Library w kat-t7el l-editor dyalha.
- **Li l9ina**: les 3 parts kanu kay-kbro l l-height kamla (`MainAxisSize.min` naqes) → tsl7o; Home daba kat-sowl 3la l-profile → tests 9dam dyal login/verify/Google/router wllaw kay-7sbo ghir l-call dyalhom; l-break run: 24 mn 200: 17 3youb f tests (zdna tests) w 7 stour mayta (t7ydo).
- **Tests**: **4762** (64 jdad). **Kssra**: 193, kamlin tfshlo. **Chrome 7a9i9i**: 29 mn 29 (blays w alwan = Figma; l-buttons kay-7lo s-s7a7).

**Kifach tchecki**: login b `bob@42.fr` → Home: chouf *Good evening, Bob*, *Synced*, l-card w 3 buttons; jreb *Create Room* w *New Playlist*.

---

## Mini phase 6.2: Home, l-look dyal l-lists

**Chno bghina**: ta7t les 3 buttons l-baqi dyal Figma `1:779`: l-card *Community Queue In Play* (l-ghniya li lowla f room live w l-votes dyalha), *Curated Active Events* (joj cards dyal rooms) w *Based on Your Taste* (playlists f row kay-scrolli l-jnb). Kolchi sample words 7ta l **6.3**.

**Achno tzad**
- **Widgets jdad**: `HomeSectionHeading` w `HomeLink` (*Live Room*, *Explore all*), `CommunityQueueCard`, `HomeEventCard` (Live wla *in 15m*, PUBLIC wla INVITE-ONLY, l-ghniya li kat-tsme3, *Hosted by*, *Tune In*), `TasteRow` w `TasteCard` (tswira, *18 Tracks*, play).
- **Ma-rssmnach** li ma-kayn-ch f l-backend: wjouh li kay-votiw, *+25 voting*, *Up next*, 3adad li kay-sm3o, *RSVP*.
- **Li l9ina f Chrome**: l-title dyal l-event kan mzyer (tracking -0.45 li ma-kayn-ch f Figma) → tsl7; w **l-row ma-kanch kay-tjer b l-mouse** f l-browser → daba kay-tjer (test jdid). L-break run: 45 mn 321: 36 tests jdad w 9 stour mayta t7ydo.
- **Tests**: **4822** (60 jdad). **Kssra**: 311, kamlin tfshlo. **Chrome 7a9i9i**: 28 mn 28.

**Kifach tchecki**: login → Home → nzel l-te7t: chouf l-queue card, joj events w l-row dyal playlists; jerro b l-mouse.

---

## Mini phase 6.3: Home live

**Chno bghina**: Home kay-wri l-7aja l-7a9i9iya: rooms dyal `GET events/`, l-ghniya li lowla f queue dyal room li fiha ktar ghnayn (`GET events/{id}/queue/`), w playlists public (`GET playlists/`). Ma b9at 7ta sample words.

**Achno tzad**
- **`home_view.dart`**: chkoun l-room dyal *Live Beacon* (li bdat live l-akhira), chkoun l-busiest (ktar ghnayn), 2 rooms f *Curated Active Events* (live 9bel, men ba3d li ghadi tbda 9rib), w playlists public (jdad 9bel, 6 max).
- **`home_queue.dart`**: kay-jib l-queue dyal l-busiest room. Queue khawya wla ma-tjatch → l-card ma-kat-ban-ch.
- **Kol list 3ndha 3 7alat**: spinner mli kat-tjib, jomla 9sira ila kanet khawya, w banner dyal error m3a *Try again*. L-chip: *Synced*, *Syncing* wla *Offline*.
- **Li l9ina**: (1) l-click 3la smiya dyal playlist card ma-kan-dir walo → daba l-card kamla button. (2) F Chrome: button play kan-ban 3la playlists bla preview w ma-kay-dir walo → daba ma-kay-ban-ch. (3) Joj tests dyal login kano kay-jawbo b nafs l-jawab 3la kolchi → tsl7o.
- **Tests**: **4873** (51 jdad). **Kssra**: 135; 13 tests jdad, 1 ster mayt t7ayed, 5 ma-kay-beddlo walo. **Chrome 7a9i9i**: 29 mn 29.

**Kifach tchecki**: login → Home: l-card dyal room live, l-queue card m3a votes, joj rooms, playlists public; click 3la *Join*, *Tune In*, *Live Room*, smiya dyal playlist, w play.

---

## Mini phase 6.4: Profile, crates w rooms hosted

**Chno bghina**: Profile kay-wri numbers 7a9i9iyin w l-playlists dyal l-user (l-te7t dyal Figma `1:1569`).

**Achno tzad**
- **Row dyal 3 numbers** f card *Public Information*: *Rooms Hosted* (rooms li dar l-user), *Shared Crates* (playlists public dyalo), w **Friends** (f Figma *Followers*, walakin l-app ma-fihach followers, fiha friends). Ila list ma-tjatch: tiret (–).
- **Curated Vinyl Crates**: joj playlists li dar l-user (jdad 9bel, 7ta private), *View all (N)* kay-7ell l-Library, w click 3la card kay-7ell l-editor. Spinner, jomla ila makayn walo, w banner m3a *Try again*.
- **Li l9ina**: (1) l-card w l-title kano kay-kbro l l-height kamla → tsl7. (2) Probe: parent fih kalimat kay-dkhel kalimato f button ila ma-kanch `container: true` → rje3nah f taste card dyal Home (kan t7ayed ghalat f 6.3). (3) Taste card dyal Home kan fiha node bla kalimat (tswira kat-tclicka) l screen reader → tsl7.
- **Tests**: **4917** (44 jdad). **Kssra**: 156; 9 tests jdad, 2 stour mayta t7aydo, 1 ma-kay-beddel walo. **Chrome 7a9i9i**: 25 mn 25.

**Kifach tchecki**: login → Profile: chouf l-numbers f *Public Information* w l-crates f l-te7t; click 3la card w 3la *View all*.

---

## Mini phase 6.5: Can't reach the server w l-pill Reconnecting

**Chno bghina**: (1) ila l-backend ma-jawbch f l-bdya, page *Can't reach the server* b *Try again* w *Change server address*. (2) pill wa7da *Reconnecting…* f l-app kamla mli socket kay-t9te3.

**Achno tzad**
- **Page jdida** `/cant-reach-server` (Figma `17:49434`): l-user li 3ndo login m7foud w l-backend ma-jawbch → had l-page blast Home. *Try again* kay-3awd l-check (l-page katb9a, l-button kay-tsenna); ila jawb → kay-mchi l l-page li bgha. *Change server address* kay-7ell Settings, w l-flèche dyal Settings kat-rje3 l l-page.
- **Pill wa7da l l-app** (Figma `17:53682`): `ReconnectingLayer` fo9 kolchi; kat-ban mli ay socket (live room, editor) kay-t9te3, w kat-mchi mli kay-rje3 wla l-page kat-tsedd.
- **Li l9ina**: (1) l-flèche dyal Settings kant dima kat-mchi l Profile → l-page kant kat-nsa fin bgha l-user → tsl7. (2) `pumpApp` kan kay-3ti server ma-kay-jawb-ch → daba kay-jawb l-check dyal l-bdya. (3) Chrome kay-rsem l-title b `<h2>`.
- **Tests**: **4957** (40 jdad). **Kssra**: 104; 9 tests jdad, 2 stour mayta t7aydo, 3 ma-kay-beddlo walo. **Chrome 7a9i9i** (l-backend t7bes w tchegha): 28 mn 28.

**Kifach tchecki**: login → `docker stop musicroom_backend` → reload → page *Can't reach the server* → `docker start musicroom_backend` → *Try again* → Home. Live room: stop l-backend → pill *Reconnecting…*.

---

## Mini phase 6.6: Pass dyal loading, empty w error

**Chno bghina**: kol page fiha list khass-ha 3 7alat: kat-tsenna (spinner), khawya (jomla 9sira), w error (banner m3a *Try again*) — rule 9.

**Achno derna**
- **Douzna 3la kol page** (Home, Events, Live room, Library, Editor, Members, Profile, Edit profile, Friends, Find people, profile dyal chi wa7ed akhor, sheet dyal search, sheet dyal invite) f tests w f **Chrome 7a9i9i** m3a l-backend: user mo2a9at ma-3ndo walo, network b9ell (1.5 s) bach nchoufo l-spinner, w API mbloqué bach nchoufo l-error.
- **Kolchi kan mezyan**: 7ta 7ala ma-kant na9sa, ma-tbeddel 7ta code. L-list kamla f `plan.md`.
- **Rule 10 (data mzwra)**: l-card dyal Welcome *Brooklyn Sound Node · 12 active* w l-button *Link* dyal Google — b9aw kima homa (9rar dyalk: 1.17 w 2.5).
- **Chrome 7a9i9i**: 44 mn 44. **Tests**: 4957 (ma-zedna walo).

**Kifach tchecki**: dir user jdid → Profile (0, 0, 0, *No crates yet*), Friends (*No friends yet*), Library → *Shared With You* (*Nothing shared yet*).

---

## Mini phase 6.7: [BACKEND] logs dyali bou7di (G4)

**Chno bghina**: `GET logs/` kan kay-3ti logs dyal **ga3** l-users (m3a IP dyalhom) l ay wa7ed m-connecté. Daba kay-3ti ghir logs dyalek.

**Achno tbeddel**
- `backend/apps/audit_logs/views.py`: `get_queryset` kay-filtri b `user=request.user`, jdad 9bel, 100 max. Logs bla login ma-kay-ban-ou l 7ta wa7ed. L-admin kay-chouf kolchi f `/admin`.
- **Tests**: 7 jdad f `test_audit_logs.py`. Backend: 32 + 169 OK. **Kssra b yeddi**: 6; 5 tchdo, w `order_by` kan ster mayt (l-model kay-rteb deja) → t7ayed.
- **Backend 7a9i9i**: Alice kat-chouf 100 log dyalha bou7dha, Bob dyalo, w bla login 401.

**Kifach tchecki**: `make backend-up`, login b Alice f Swagger (`/api/docs/`), `GET /api/logs/`: ga3 l-rows fihom `user` dyal Alice.

---

## Mini phase 6.8: [BACKEND] Settings sûrs (G7, C6)

**Chno bghina**: ma-ykoun 7ta secret f git, w l-backend ykoun safe b default.

**Achno tbeddel**
- **DEBUG** b default `False` (`.env` dyalek fih `True`, donc 3ndek kolchi kima kan).
- **SECRET_KEY**: ma-b9a 7ta texte b default; bla bih l-backend ma-kay-tla3ch. M3a `DEBUG=False` khasso ykoun twil (32+) w machi dyal l-exemple.
- **Google**: token 7a9i9i khasso ykoun dyal l-client ID dyalna (`aud`), m-signé men Google, w l-email verified. Dev token ghir f DEBUG.
- **Facebook** (t7ayed f D2): token 7a9i9i kay-trefusa.
- **Password dyal database** khrej men `docker-compose.yml` w `settings.py` → daba f `.env` (`DB_NAME`, `DB_USER`, `DB_PASSWORD`). Zedt had 3 stour f `.env` dyalek b nafs l-password li 3ndek, bach ma-ytbeddel walo.
- **Tests**: 33 jdad. Backend: 65 + 169 OK, `make backend-test` 244 OK. **Kssra b yeddi**: 19, kamlin tchdo.

**Kifach tchecki**: `make backend-up` (khdam), w `DB_PASSWORD= docker compose config` → kay-goul lik *Write DB_PASSWORD in .env*.

---

## Mini phase 6.9: Load test w report

**Chno bghina**: n9isso ch7al mn wa7ed y9der ykhdem b l-app f nafs l-wa9t (subject V.7), w nktbo l-machine.

**Achno tzad**
- `backend/benchmarks/REPORT.md`: l-machine (i5-13500H, 16 threads, 15 GB RAM, laptop), kifach t9as, l-natija, w 3lach.
- `python manage.py loadtest_data` (users, room, playlist, tokens) w `--clean` (kay-ms7 ghir data dyal test).
- `load_test_k6.js` jdid (vote + editor), `run_load_test.sh` (kolchi b commande wa7da), `summarize.py` (tableau).
- **Natija**: daba **10 users mchghoulin bzaf** f nafs l-wa9t (≈ 100–200 nas 3adiyin). L-mochkil: process wa7ed kay-khdem kolchi, w Postgres kay-salo lih connections (100). Experiment b 8 workers (uvicorn): **50 users** (≈ 500–1000 nas).
- **9rar D5 dyalk**: nbeddlo server (uvicorn workers) w nzido pool dyal connections?
- **Tests**: 3 backend jdad. Kssra b yeddi: 5, kamlin tchdo. Ma-b9at 7ta data dyal test.

**Kifach tchecki**: `make backend-up`, w `backend/benchmarks/run_load_test.sh 10 50`.

---

## Mini phase 6.10: CI (GitHub Actions)

**Chno bghina**: kol push y-testi l-backend w l-app b-rasso f GitHub (subject V.8).

**Achno tzad**
- `.github/workflows/ci.yml`: job dyal **backend** (Postgres + Redis, `manage.py check`, tests) w job dyal **mobile** (`dart format`, `flutter analyze`, `flutter test`).
- **Ma-kayn 7ta secret f l-file**: Postgres f CI kay-dkhel bla password (trust), w `SECRET_KEY` kay-tsawb jdid f kol run.
- **Tchecka 9bel push**: `actionlint` ma-l9a walo; job dyal backend dertha kima GitHub f container n9i (bla `.env`): **247 tests OK**. Job dyal mobile: format, analyze, tests kamlin OK f l-pc.
- **Mazal**: l-check l-khder f GitHub → khass push (ghir mli tgouli).

**Kifach tchecki**: mor push, GitHub → *Actions* → *CI*: joj jobs khodrin.

---

## Mini phase 6.11: README w notes dyal defense

**Chno bghina**: chi wa7ed men l-équipe y9der ykhdem kolchi men clone jdid b README bou7do, w notes bach ndéfendiw l-projet.

**Achno tzad**
- **`README.md`**: chno hiya l-app, kifach tkhdemha (`make env`, `make backend-up`, `make backend-seed`, `make mobile-run`), l-adresses, l-comptes dyal demo, tests, CI, load test.
- **`DEFENSE.md`**: l-ikhtiyarat w 3lach, l-9rarat D1–D5, chno mazal ma-tdar, **kifach st3mlna AI** (men git: 107 mn 109 commits b Claude Code), w demo f 10 d9i9.
- **`make env`**: kay-sawb `.env` b SECRET_KEY w DB_PASSWORD jdad (ma-kay-mess-ch `.env` ila kayn).
- **Tchecka**: clone jdid f dossier akhor, b README bou7do: kolchi khdem (247 backend tests, 4957 tests dyal l-app). Tsl7 sater wa7ed: `/api/` bou7dha kat-3ti 404 → daba kat-ched Swagger.
- **3la l-équipe**: kmlo l-stour li fihom *(team)* f `DEFENSE.md` (chkoun dar backend l-awel w Figma, w chno raje3tou w 9arrartou).

**Kifach tchecki**: 9ra `README.md` w `DEFENSE.md`.

---

## Mini phase 6.12: L-check l-akhir m3a subject

**Chno bghina**: ndouzo 3la kol sater mandatory f subject w nchoufo wach tdar.

**Achno derna**
- **Section 9 dyal `plan.md`** wllat checklist dyal subject b nafso: kol sater, fin tdar, w kifach tchecka.
- **`check612.py`** 3la l-backend 7a9i9i: **31 mn 31** (compte, email, reset, Google, privacy, rooms private, licenses dyal invite w place/time, 14 votes f nafs l-wa9t → 14, playlist private w license, 2 moves f nafs l-wa9t → 200 w 409, Swagger, logs, brute force).
- **Ma-tcha-kch** (3la 9bel 9rarat dyalek):
  1. **Link Google f l-app** (2.5, skippito b 9rarek) — subject kay-tlbo.
  2. **Google b compte 7a9i9i**: khass `GOOGLE_CLIENT_ID` dyalek.
  3. **Check l-khder dyal CI**: khass push.
  4. **C8 (jdid)**: password l-9dim dyal database kayn f history li tpusha, w mazal howa li kat-khdem b-ih 3ndek, w Postgres/Redis m7loulin l réseau → beddel password (w ila bghiti, 7ell ports ghir l had l-pc).

**Kifach tchecki**: 9ra section 9 f `plan.md`.

---

## Mini phase 7.1: [BACKEND] Devices w delegation — l-plan

**Chno bghina**: service 3 dyal subject (Music Control Delegation): kol device 3ndo license dyalo, w l-user y9der y3ti l-control dyal music l s7abo.

**L-plan (section 5.11 f `plan.md`)**
- **Device** = l-app f telephone wla browser fin dakhel l-user. L-app kat-sawb id random w kat-sajjel rasha mor kol login.
- **License** = *(device, sa7bek, scope)*: `PLAYBACK` (play/pause), `SONGS` (tbda ghniya), `FULL` (bjouj). Ghir s7ab accepted. L-backend kay-checki l-license w s-sa7ba f kol commande.
- **Backend**: app jdida `apps/devices` (`Device`, `DeviceDelegation`), 8 REST calls, w WebSocket wa7ed `/ws/devices/{id}/` (l-device b rasso m3a `&player=1` kay-tsenna l-commandes).
- **App**: page `/profile/devices` (Figma `1:2360`) m3a *Delegate Control* w *Revoke*, w partie *Shared with me* bach t-controli devices dyal s7abek.
- **Phase 7 wllat 7 mini phases**: 7.2 backend, 7.3 look, 7.4 live, 7.5 remote control, 7.6 plan dyal bonuses, 7.7 check.

**Kifach tchecki**: 9ra section 5.11 f `plan.md` w goul lia ila bghiti tbeddel chi 7aja.

---

## Mini phase 7.2: [BACKEND] Devices w delegation — l-backend

**Chno tzad**: app jdida `backend/apps/devices` (l-plan dyal 5.11):
- **Tables**: `Device` (l-device dyal l-user: smiya, platform, version, chno kaysm3, wach online) w `DeviceDelegation` (device + sa7bek + scope `PLAYBACK` / `SONGS` / `FULL`).
- **REST** f `/api/devices/` (kolchi f Swagger): list w l-registration (max 20 device l kol user), device wa7ed, remove, **give** (ghir l s7ab accepted), **revoke**, *shared with me*, w **command** (`play`, `pause`, `play_track`): 403 ila scope ma kaysm7ch, 409 ila device machi connected, max 60 f d9i9a.
- **WebSocket** `/ws/devices/{id}/`: l-device b rasso (`&player=1`, ghir mol device) kaychd l-commandes w kaysift chno kaysm3; s7ab kaychofo `STATE` live; revoke kaysed socket dyal sa7bek (`REVOKED`).
- **Ila tsalat sa7ba** (delete wla reject), l-delegations binathom kaytms7o.
- L-ghniya dyal `play_track` khass tkon mn Deezer (https): bach 7ta sa7b ma ydir telephone dyalk y7mel chi lien akhor.

**Kifach tchecki**: `make backend-test` (kaydouz 319 test). F Swagger (http://localhost:8000/api/docs/) chof *Devices*.

---

## Mini phase 7.3: Devices page — l-look

**Chno tzad**: page jdida **`/profile/devices`** (Figma `1:2360`), kat7ell mn *Manage Delegated Control* f l-card *Private Vault* dyal Profile.
- Fiha: titre *Delegated Music Control*, *Active Sound Systems* m3a l-3adad w *Rescan*, w 3 cards dyal devices (3 looks: device li 3ndo sa7b kaycontroli, device dyalk bou7dek m3a *Delegate Control*, w device f *Standby* m3a bouton dyal remove), w note dyal sécurité f lekher.
- Daba l-devices houma dyal Figma (sample). F 7.4 ghadi ywliw l-7a9i9iyin mn l-backend.
- L-bar dyal l-fou9 (flèche + titre + tswira) wllat partagée m3a Live Room (`BackTopBar`).
- Ma rsemnach chi 7wayj ma 3ndna data 3lihom (Wi-Fi, Bluetooth, 24-bit/96kHz): l-pill katgoul *Online* wla *Standby*.

**Kifach tchecki**: dkhel l Profile → *Private Vault* → *Manage Delegated Control*. Chof l-page w 9arenha m3a Figma.

---

## Mini phase 7.4: Devices page — live

**Chno tzad**: l-page `/profile/devices` wllat kat-affichi **devices 7a9i9iyin** mn l-backend.
- **Had l-device**: l-app kat-sawb id random (32 7erf) w kat-khabbih f telephone; mor login kat-sajjel rasha (`POST devices/`) b smiyt l-model, l-platform w l-version.
- L-cards katbeddel l-look 3la 7sab data: *Standby* ila ma connectach, *shared* ila 3ndo sa7b, *host* ila ghir nta.
- **Delegate Control** kay7el sheet: tkhtar chno y9der ydir sa7bek (*Play & pause*, *Songs*, *Full*) w tkhtar sa7bek, w *Give control*.
- **Revoke** kayrjje3 l-control, w l-bouton rond kaymsse7 device f standby (machi had l-device).
- Loading (spinner), erreur (banner + *Try again*), w ila ma kayn ta device: note sghira.
- F 7.4 mazal kolchi f *Standby*: l-socket dyal l-player ghadi yji f 7.5.

**Kifach tchecki**: Profile → *Manage Delegated Control*. Chof had l-device ("This device"). Dir *Delegate Control* l Bob b *Songs*, mn ba3d *Revoke*.

---

## Mini phase 7.5: Remote control — sa7bek kay-controli l-music dyalek

**Chno tzad**: service 3 dyal subject khdam mn l-bdya l l-lekher.
- **Had l-device kaysm3 l-commandes**: mli tkon dakhel, l-app kat7el socket dyal l-player (`&player=1`). Ila sa7bek dar *play*, *pause* wla khtar ghniya, l-player dyal l-app kaydirha, w kaysift chno kaysm3 (playing/paused) l l-backend.
- **Shared with me** f l-page dyal devices: l-devices li 3tawk s7abek, live (ila tbeddel chi 7aja kayban daghya), m3a l-boutons dyal scope dyalek: *Play* / *Pause*, w *Choose a song* (l-recherche dyal Phase 3: *Add* kaysm3 l-ghniya f device dyal sa7bek).
- Ila sa7bek 7bes l-control (*Revoke*), l-card katmchi daghya.

**Kifach tchecki**: jouj navigateurs (wa7ed f private mode). Alice t3ti Bob *Full* f device dyalha. Bob y7el *Shared with me* → *Choose a song* → *Add*: l-ghniya katsm3 f navigateur dyal Alice. Bob *Pause* → katw9ef.

---

## Mini phase 7.6: Bonuses — l-plan

**Chno tzad**: plan dyal l-bonus (section **9.1** f `plan.md`). Ma tbna ta 7aja: nta li tkhtar.
- **Mohim bzaf**: l-bonus ma kayt7ssbch ghir ila l-mandatory kaml **perfect**. Mazal **2.5** (Google f l-app): khass tdar 9bel ay bonus.
- **VI.3 Free / Premium** (l-lowel): user ybeddel bin jouj offres; chi features ghir l Premium (b7al Playlist Editor m3a s7ab). Figma fih déjà *Premium Member*. ~4 mini phases.
- **VI.1 Web f kol écran** (tani): l-app déjà khdama f Chrome; khassna layout l écrans kbar. ~3 mini phases.
- **VI.2 iBeacon** (talet): bla hardware, ndirou *geofence*: ila 9rrbti l event public, l-app tgoul lik. ~3 mini phases.
- **VI.4 Offline** (lekher): kbir w s3ib (sync, conflits). ~6+ mini phases.

**Kifach tchecki**: 9ra section 9.1 w goul lia chno bghiti.

---

## Mini phase 7.7: Phase 7 — l-check l-lekher

**Chno tdar**: 3awedt kol l-checks l-7a9i9iyin dyal Phase 7 3la l-build l-lekher:
- `check702` (API + sockets): kolchi PASS.
- `check704` (page devices live): kolchi PASS.
- `check705` (jouj navigateurs: Bob kaysm3 w kaywa9ef music f navigateur dyal Alice): kolchi PASS.
- **Jdid**: `check707` l l-ligne V.2.2 dyal subject: device wa7ed dyal Alice t3ta l **jouj s7ab** b jouj licenses (Bob: play/pause; sa7b akhor: songs). Kol wa7ed kay9der ydir ghir li f license dyalo; device akhor ma 3ndhom 3lih ta 7a9; revoke kaysed daghya.

**L9ina w sl7na**: l-page dyal devices kant kat9ra l-liste 9bel ma y7el socket dyal had l-device, w kant katgoul *Not connected yet* 7ta tdir *Rescan*. Daba ila t7el socket, l-page kat9ra l-liste mn jdid.

**Phase 7 salat.** Mazal **2.5** (Google), mn ba3d l-bonus li tkhtar (section 9.1).

---

## Check dyal ga3 l-phases (mor Phase 7)

**Chno tlbti**: *"check all big phases one by one is everything is clear and work"*. Checkit kol phase mn 0 l 7, wa7da b wa7da, b 3 toro9:
- **L-docs**: kol mini phase 3ndha l-box dyalha, n-note f `plan.md`, section b Darija w commit. Kolchi wade7, ghir **2.5** (Google) li mazal katsnna client ID dyalek.
- **L-tests**: 5131 test dyal l-app (2 jdad) w 319 dyal backend, kolhom PASS; `dart format` w `flutter analyze` n9iyin.
- **L-checks l-7a9i9iyin** f Chrome m3a backend l-7a9i9i: Phase 0 → 52/52, Phase 1 → 19/19, Phase 2 → 40/40, Phase 3 → 30/30, Phase 4 → 32/32, Phase 5 → 30/30, Phase 6 → 32/32, 44/44 w 28/29, Phase 7 → 23/23, 21/21, 24/24, 7/7.

**L9ina w sl7na f l-app**: l-**banners** (49 blasa: *Wrong email or password.*, *Too many tries*, kol *Try again*...) ma kanouch kaytgalou l **screen reader** mli kayban (f web, b la9al). L-message kan f node ta7t l-banner, w Flutter kaygoul *live region* ghir b **label dyalha hiya** (f web ma kay9ra walou akhor). Daba l-message howa l-label dyal l-banner; l-icon w l-text li ta7tou mkhbbyin 3la screen reader (bach ytgal mra wa7da); l-lien b9a bouton bo7dou. 2 tests jdad, w test l-9dim wella kaychecki l-label dyal l-banner rasso.

**L-checks l-9dam** (f scratch, machi f repo) tbddlou fin phases mn ba3d bddlou chi 7aja b niya (login 9bel tabs, Home tbna, viewer ma 3ndouch 3 nu9at, pill wa7da f l-app kamla...). Ma tbddel ta 7aja f l-app 3la 9bel-hom.

**N9a**: kol check kat7ayed chno sawbat (users, devices, rooms, playlists, logs, emails). Data dyalek ba9ya kima kant (room w playlist dyal seed, playlist *name* dyal Alice, jouj votes dyalha, s7oubiya Alice–Bob).

**Mazal khass 9rar dyalek**: **2.5** (Google client ID), **1 px dyal titres** (title dyal *Can't reach the server* 1–2 px lfo9 3la Figma; page ma tbddlatch mn 6.5), D4, C8, D5.

**Kifach tchecki b rassek**: dir **TalkBack** (Android) wla screen reader f Chrome, dkhel password ghalat f Log in: daba kaytgal lik *Wrong email or password.* mli kayban l-banner.

---

## Backend: l-docs dyal API (Swagger)

**Chno tlbti**: *"now check back-end if everything work and ready to push as completed project"*.

**Chno l9it**: kolchi khddam (323 test PASS), walakin **l-docs dyal API** (Swagger f `http://localhost:8000/api/docs/`) kanu na9sin: **14 call** ma kaygoulouch chno kayjawbo (b7al Log in: ma kanch kaybyyen `tokens` w `user`), w Register kan kaygoul jawab ghalat. W `make backend-test` kan kaytba3 **12 "Error"** dyal l-générateur dyal docs (walakin tests kanu PASS): evaluator y9der ytkhle3.

**Chno tsl7**: kol call daba kaygoul chno kayjawb (b7al `{"message": ...}`, `{"error": ...}`, `{"tokens": ..., "user": ...}`). Ma tbddel ta jawab: ghir l-docs. 4 tests jdad (bach l-docs ytsawbo bla error, kol call fih jawab, w jawab dyal Log in w Register howa li f docs).

**Kifach tchecki**: `make backend-up`, 7el `http://localhost:8000/api/docs/`, 7el **POST /api/auth/login/**: daba katchouf *Responses* fihom `tokens` w `user`. W `make backend-test` ma b9ach kaytba3 "Error".

---

## Backend G21: demande dyal s7oubiya mra wa7da

**Chno kan**: ila sifti demande l nfs chakhs **jouj mrat**, backend kan kaytih (**500**). W ila hwa sift lik w nta sift lih, kan kayweli 3ndkom **jouj lignes** (s7ab w f nfs l-we9t "waiting").

**Chno tsl7**: 9bel ma ytsjel demande, backend kaychof wach kayna chi demande binatkom (f ay jiha):
- Ila ntouma déjà s7ab → **400** *You are already friends.*
- Ila kayna demande → **400** *A friend request already exists.*
- Ghir ila **nta** li rfdti demande dyalo 9bel, t9der tsift lih daba (bddelti ra2yek). Li trfd ma y9derch y3awed ysift.

L-app ma kanetch katsift jouj mrat, ya3ni hadchi kaykhess ghir Swagger wla client akhor.

**Kifach tchecki**: f Swagger (`/api/docs/`), log in b Alice, **POST /api/users/friendships/** l Bob (déjà s7ab) → 400 *You are already friends.* (machi 500).

---

## Backend G18: email b l7oruf sghar

**Chno kan**: backend kan kayfre9 bin `Alice@42.fr` w `alice@42.fr`: Register b `Alice@42.fr` kan kaysawb **compte tani**, `alice@42.FR` kan kaytih (**500**), w Log in kan khasso nfs l7oruf.

**Chno tsl7**:
- Kol email jdid kaytsjel b **l7oruf sghar**.
- Register b email li kayfre9 ghir f l7oruf kbar → *user with this email already exists.*
- Log in, Forgot password, Resend w Google kayl9aw l-compte **kifma kanu l7oruf**.

L-app déjà kat sift email b l7oruf sghar, ya3ni hadchi kaykhess Swagger w clients akhrin.

**Kifach tchecki**: f l-app, Log in b `ALICE@42.FR` w `<SEED_USER_PASSWORD>` → kaydkhol (9bel kan *Wrong email or password*).

---

## Backend G17: Register mli serveur dyal email ta7

**Chno kan**: ila kan serveur dyal email (Mailhog) **ta7**, Register kan kayjawb **500** walakin l-compte kan kaytsjel. Mn ba3d, l-mra jaya kan kaygoul lik *email déjà kayn*. Forgot password w Resend kanu kayjawbo 500 tahoma.

**Chno tsl7**:
- Register kaysawb l-compte w kaysift email **f nfs l-we9t** (transaction): ila email ma tsiftch, **ma kaytsjel walou** w kayjawb **503** *The email could not be sent. Try again in a moment.*
- Forgot password w Resend kayjawbo nfs 503 (machi 500), w Resend kaykhlli l-lien l-9dim.
- Serveur dyal email 3ndo **10 secondes** bach yjawb (9bel ma kanch 3ndo limite).

**Kifach tchecki**: `docker stop musicroom_mailhog`, dir Register f l-app → l-app katgoul *The server has a problem. Try again in a moment.* (l-app 3ndha jomla dyalha l kol mochkil dyal serveur; f Swagger katchouf jomla dyal backend: *The email could not be sent...*). `docker start musicroom_mailhog`, 3awed b nfs email → kaykhdem (l-compte ma tsjelch l-mra lowla).

---

## Backend G22: recherche dyal music mli Deezer ta7

**Chno kan**: ila **Deezer** ma jawbch (ta7 wla bta2), backend kan kayjawb **200 b liste khawya**, w l-app kat goul *No songs found* walakin l-mochkil f Deezer. W `limit=abc` wla `limit=3.5` kan kaytih (**500**); `limit=0` wla `-1` kan kay3ti chi 3adad 3chwa2i.

**Chno tsl7**:
- Ila Deezer ta7, bta2 (5 secondes), jawb b erreur, wla jawb b 200 fih `error` (b7al quota) → backend kayjawb **503** *The music service is not available.* L-app katbyyen erreur m3a *Try again* (machi *No songs found*).
- `limit` khasso ykoun **3adad kamel mn 1 l 50**, sinon **400** b jomla.
- Kteb f plan: lien dyal preview kay3ich ~**3 swaya3**.

**Kifach tchecki**: f Swagger, **GET /api/music/search/** b `q=daft punk` w `limit=abc` → 400 b jomla (9bel kan 500).

---

## Backend G25: ghir s7ab f playlist w event

**Chno kan**: mol playlist kan y9der yzid **ay wa7ed** (7ta li machi sa7bo) b l-API, bla ma ywafe9: kayban lih f Library dyalo. Nfs l7aja l event (invite).

**Chno tsl7**:
- Zid member f playlist: ila machi sa7bek → **400** *You can only add your friends.*
- Invite l event: ila machi sa7bek → **400** *You can only invite your friends.*
- Demande li mazal katsnna wla trfdat **machi s7oubiya**. S7oubiya kat7seb kifma kan li sift l-lowel.

L-app déjà kat3red ghir s7abek f sheet dyal invite, ya3ni hadchi kaykhess Swagger w clients akhrin.

**Kifach tchecki**: f Swagger, b Alice, **POST /api/playlists/{id}/members/** b `user_id` dyal chi wa7ed machi sa7bha → 400.

---

## Backend G19: password jdid kaysed ga3 l-logins

**Chno kan**: ila bddelti password (wla dertih b code dyal email), **ga3 l-logins l-9dam kanu kaybqaw khddamin**: ila chi wa7ed s9ret lik login, wla telefon dyalek tsre9, kan kayb9a dakhel. W `change-password` ma kan 3ndha ta limite dyal l-mo7awalat.

**Chno tsl7**:
- Mli kat bddel password (wla reset b code), backend kaysed **ga3 l-logins** dyalek (refresh tokens).
- Telefon li bddel password kaykhod **login jdid** f jawab, w l-app kat sjlo (b7al refresh): ma kaykhrjch.
- `change-password`: **5 mo7awalat f d9i9a**, mn ba3d **429**.
- Mola7da: access token l-9dim kayb9a khddam 7ta ysali (60 d9i9a max), hadi 9a3ida dyal JWT.

**Kifach tchecki**: dkhol b nfs compte f Chrome w f telefon. Bddel password f wa7ed → l-akhor kaykhrej (mn ba3d ma ysali access token dyalo). Li bddelti fih kayb9a dakhel.

---

## Backend G20: limites dyal profil

**Chno kan**: `PATCH users/me/` kan kay9bel ay 7aja: genres b ay chkel (texte, 3dad, objet, 100 genre), tswira b `ftp://`, w bios b 10,000 7arf. W profil public kaybano l kolchi.

**Chno tsl7**:
- **Genres**: liste dyal **20** max, kol smiya **30** 7arf max (machi khawya).
- **Tswira**: ghir `http://` wla `https://`.
- **Public bio**: **300** 7arf (b7al compteur dyal design). **Friends-only bio** w **private notes**: **1000** kol wa7ed.
- **F l-app**: sheet *Add genre* katgoul *You can have 20 genres at most.*, w suggestions kaytkhbaw mli kaykounou 3ndek 20.

**Kifach tchecki**: f l-app, Edit profile: zid genres 7ta 20 → suggestions kaymchiw, w *+ Add genre* kaygoul limite.

---

## Backend C7: versions tabtin

**Chno kan**: `backend/requirements.txt` kan fih `>=` (ay version jdida). Ila tsawbat image mn jdid (b7al f defense), kanet katkhod **akher versions**, w chi version jdida y9der ykhser backend.

**Chno tsl7**: daba kol package 3ndo **version tabta** (`==`): 13 li kaykhdem bihom backend, w 34 li kay7tajouhom. Hadou homa versions dyal image li daz fiha kolchi.

**Kifach tchecki**: bnit image mn jdid **bla cache** (kolchi ttelecharja mn jdid): l-versions homa nfshom, w 362 test PASS. Ila bghiti tbeddel version: bddel ster dyalha, `make backend-up`, `make backend-test`.

---

## Backend C2: player.html t7ayed

**Chno kan**: `backend/player.html` kan page dyal test mn l-version lowla dyal backend (dyal l-équipe dyalek). Ta 7aja ma kat st3mlha, w fiha password dyal demo dyal Alice. Kanet kat t3red f `http://localhost:8000/player/`.

**Chno tsl7** (9rar dyalek: n7aydouha): t7aydat l-page, w t7ayed l-adresse `/player/` w l-code li kay3redha. Test kaychouf belli `/player/` daba 404.

**Mola7da**: l-7ajat li tkrrou daba (C2, C7, G17 → G22) wellaw *mkrrrin* f tableau dyal 9rarat l-te7t; w zedt C6 (tsl7 f 6.8) w D3 (Phase 7 tbnat), 7it kanu mazal mktoubin b7al ila ma tkrrouch.

---

## Backend: l-khulasa dyal check

**Chno tlbti**: tchecki backend wach kolchi khddam w wajed l **push** b7al projet kamel.

**L-jawab: iyeh, khddam.**
- **362 test** dyal backend PASS (43 jdad), `manage.py check` n9i, ma kayn ta migration na9sa, ma kayn ta secret f git.
- **Tsl7o** (b OK dyalek, commit l kol wa7ed): docs dyal API (Swagger), G21, G18, G17, G22, G25, G19, G20, C7, C2.
- **Tchecka**: 5139 test dyal l-app; ga3 l-checks f Chrome; image tbnat **bla cache** w daz fiha kolchi; w **clone jdid** dyal repo (`git clone`, `make env`, `make backend-up`, `make backend-seed`, b7al README) khdem: Swagger, admin, login, rooms, playlists, Deezer, register b email f Mailhog, w 362 test.

**Mazal 9rar dyalek**: 2.5 (client ID dyal Google), 1 px dyal titres, D4, D5, C3, C8. W **push**: 9olha liya mli tbghi.

---

## Makefile: `up` w `down` global (backend + phone)

**Chno tlbti**: l-commands dyal backend ykono b7al dyal front-end (`mobile-...`), w l-qawa3id l-3amma (`up`, `down`, `re`...) ykono **global**: `up` ykhdem l-backend **w** l-app f Android emulator.

**Chno tbddl** (f [`Makefile`](Makefile)): tlat dyal l-groupes.

| Groupe | Commands | Chno kaydir |
|---|---|---|
| **Global** | `make up` (wla ghir `make`), `make down`, `make clean`, `make fclean`, `make re`, `make env` | kaykhdem 3la **l-projet kamel** |
| **Backend** | `make backend-up`, `backend-down`, `backend-clean`, `backend-fclean`, `backend-re`, `backend-migrate`, `backend-seed`, `backend-createsuperuser`, `backend-shell`, `backend-test`, `backend-logs` | ghir l-backend (Docker) |
| **Front-end** | `make mobile-run`, `mobile-run-phone`, `mobile-emulator`, `mobile-deps`, `mobile-test`, `mobile-analyze` + **jdad**: `mobile-down`, `mobile-clean` | ghir l-app (Flutter) |

- **`make up`** = `backend-up` (Docker) → kayfta7 l-phone (emulator) w kaystnna hta yji Android → kaylanci l-app fih (`mobile-run-phone`). L-app kat-khdem **f had terminal**: `r` = reload, `q` = wqqaf l-app. L-backend kay-bqa khddam mor `q`.
- **`make down`** = `mobile-down` (kay-sedd l-phone b `adb emu kill` w kay-wqqf Gradle daemon ila kan khddam) → mor-ha `backend-down`. Ila l-phone mtfi kay9ol ghir "The phone is not running." w ma kay-fshl-ch, donc tqdr t-dirha mrtayn.
- **`make clean`** = `mobile-down` + `backend-clean` (l-database katmsa7). **`make fclean`** = `clean` + `backend-fclean` (`docker system prune -af`, ba9i khtir: kay-7ayd Docker dyal **l-ordinateur kamel**, gap C3) + `mobile-clean` (`flutter clean`). **`make re`** = `fclean` mor-ha `up`: **t9il** (Docker w l-app kay-tbniw mn jdid).
- **Smiyat qdam tbddlo**: `make up` kan ghir backend; daba l-backend wa7do = `make backend-up`. B7al hakka: `down` → `backend-down`, `seed` → `backend-seed`, `test` → `backend-test`, `logs` → `backend-logs`, `migrate`, `createsuperuser`, `shell` kollhom b `backend-`. **Bdelt ga3 l-docs** (README, `plan.md` 2.3, had l-fichier, DEFENSE, CI comments) bach ma ybqa ta wa7ed `make up` qdim.
- Ila ma-kaynch Flutter wla emulator: `make up` kay-lanci l-backend 9bel, mor-ha kay9ol chno khassek (`Flutter was not found...`). Ghir l-backend: `make backend-up`.

**Kifach tchecki** (nta, f terminal dyalk, ana ma-khdmt-ch `make up` bach ma n-lanci-ch `flutter run`):
1. `make -n up` kay-tbi3 l-commands bla ma ykhdmhom: Docker, mor-ha l-phone, mor-ha `flutter run -d emulator-5554`.
2. `make up`: Docker kay-tbni (l-lowel chwiya d l-wa9t), l-phone kayban, l-app kat-tlanca fih. Dkhl, w dir chi 7aja.
3. F terminal akhor: `make down` → "Closing the phone emulator-5554 ..." → l-window dyal l-phone kat-tsedd, l-app f l-terminal lowel kat-wqf b "Lost connection to device", w l-backend kay-tfi (`docker ps` khawi).
4. `make backend-up` + `make backend-seed` + `make backend-test` khddamin b7al qbel.

**Chno ana tchecki**: `make -n` l `up`, `down`, `clean`, `fclean`, `re`, `backend-re` (l-ordre s7i7); `make down` 7a9i9i mli kolchi mtfi (exit 0, 0 container); w tbbt **7a9i9i** 3la `mobile-down`: fta7t l-phone (`make mobile-emulator`, 9 secondes) w `make mobile-down` sedd-ou f 11 secondes (`adb devices` khawi, 0 process dyal emulator). L-phone w l-backend mtfyin daba.

**Mola7da**: `make re` daba **ghali**: kay-dir `docker system prune -af` w `flutter clean` w mor-ha kay-bni Docker w l-app mn jdid. Jerrbou ghir ila bghiti nadafa kamla.

---

## Backend G27: l-app kat-tsnna l-link dyal email

**Chno tlbti**: page *Verify email* ma-bghitiha-ch fiha input dyal code. Bghiti: mli nclicki 3la l-link f l-email w l-backend yjawb 200, **l-app tdkhl wa7dha l Home**. Ma-kayn-ch mochkil wach WebSocket wla chi 7aja okhra.

**L-mochkil lli kan**: l-email kan fih link w code. L-link (`GET verify-email/?token=`) kan-ykhdm w kay3ti **JSON fih l-tokens (l-login)** l-ay wa7ed fta7 l-link (7ta chi programme li kay-fta7 ga3 l-liens dyal email), w l-app ma-kat3ref walou: kat-bqa f page dyalha.

**Kifach 7ellitha** (l-backend f had l-commit, l-app f li mor-o):
- **`wait_token`**: Register kay3ti l-app **secret** (43 7arf random, f table jdida `VerificationWait`, kayb9a 24 sa3a). Log in kay3tih 7ta howa, walakin **ghir mli l-password s7i7** (f l-403 *email not verified*). Hada machi token dyal l-email (hadak f l-link): had secret **ma-kayban-ch f l-email**, ghir l-app 3ndha.
- **L-link** (`GET verify-email/?token=`): kay-verifi l-email w kay-ban page HTML (*Email verified*, wla *This link does not work* mli tkhdem merra, wla mli kbrat), **bla ay login**.
- **`POST verification-status/ {wait_token}`**: l-app kat-soul kol 3 tawani. Jawab: `{verified: false}` ma-zal; mli yt-fta7 l-link → `{verified: true, tokens, user}` **merra wa7da** (mor-ha secret kay-tmsa7, w tani merra = 400).
- L-email daba fih **ghir l-link** (7aydt s-ster `Token: ...`).
- `POST verify-email/ {token}` b9a kif kan (l Swagger w curl); l-app ma-b9atch tstkhdmo.
- Limit: 120 talab f d9i9a l kol IP. Table jdida f admin: *Verification waits* (bla secret).
- Migration jdida: `0002_verificationwait.py` (kat-t-applica wa7dha mli kaylanci l-backend).

**3lach polling (D6)**: l-app kat-soul kol 3 tawani (w mli trje3 l-front: f dik l-lo7da). **Ma-bghitch WebSocket**: ghadi n-zid socket jdid b l-qwa3id dyal login dyalo w reconnect; polling kaykhdm 7ta m3a internet dai3, w ila ft jawab ma-kayn walou. WebSocket kay-jawb f nafs l-lo7da, walakin 7ssn mn ba3d ila bghiti.

**Kifach tchecki** (f l-browser, bla app):
1. `make backend-up` (wla `docker restart musicroom_backend`).
2. F Swagger (`http://localhost:8000/api/docs/`): `POST auth/register/` b email jdid → f l-jawab kayn `wait_token`.
3. `POST auth/verification-status/` b hadak `wait_token` → `{"verified": false}`.
4. Fta7 Mailhog (`http://localhost:8025`), fta7 l-link dyal l-email f tab jdid: page *Email verified*.
5. 3awd `verification-status/` → `{"verified": true, "tokens": ..., "user": ...}`. 3awd mra okhra → 400. 3awd fta7 l-link → page *This link does not work*.

**Chno ana tchecki**: `make backend-test` (**379 OK**, 17 jdad); **12 kasr b yddi** (b7al: l-login kay-tl3 9bel l-link, secret ma-kaytmsa7ch, secret dyal chi wa7ed akhor kaykhdem, l-link kay3ti login l-browser, l-email fih Token, ma-kayn-ch limit...) kolhom t-chdo; w check 7a9i9i 3la l-backend li kaykhdem b email 7a9i9i f Mailhog (Register → status → l-link → status → 400). Data li dert tmsa7at.

---

---

## App D6: page Verify email kat-tsnna l-link

**Chno tlbti**: page *Verify email* bla input dyal token: ghir "Check your inbox". Mli nclicki 3la l-link f l-email w l-backend yjawb 200, l-app **tdkhl wa7dha l Home** w dik page tdouz.

**Kifach khddamt** (l-app f had l-commit, l-backend f li 9bel-o: G27):
- **Page jdida**: bla input, bla *Paste*, bla bouton *Verify email*. Katban: *Check your inbox.*, *We sent a verification link to X. Open the link in the email: this page goes on by itself.*, w s-ster *Waiting for you to open the link…* b spinner sghir. Mazal kaynin *Resend email* (30 tanya) w *Use a different email*.
- **`PendingVerification`** (`lib/data/pending_verification.dart`): l-email + l-secret (`wait_token`) dyal had t-telifoun. Register (w Log in mli l-403) kay7to **f l-memoire ghir**: ma-kayt-sjjelch f t-telifoun w ma-kayban-ch f l-adresse dyal page.
- L-page kat-soul l-backend (`POST auth/verification-status/`) kol **3 tawani**, w **f nafs l-lo7da mli trje3 l-app l l-front** (mli tkoun mchiti l email app wla l browser). Ma-katsolch mli l-app f l-background, w ma-katsolch jouj so2alat f nafs l-wa9t. Mor 2 d9ayeq kat-soul kol 10 tawani.
- Mli l-link yt-fta7: l-backend kay3ti l-login (**merra wa7da**) → l-app kat-sjjlo, kat-nsa l-secret w kat-fta7 Home.
- **Mochkilat**: ma-kayn-ch internet wla server 7ar9 → banner khmar w kayt-msa7 mli yn-ja7 so2al jay; 429 → walo (kat-3awd tsoul); **secret mat** (400: stkhdm, wla ma-m3roufch, wla kbr mn 24 sa3a) → banner kha7el *This page cannot go on by itself any more. Open the link in the email, then log in.* + bouton **Log in** + ma-3ad kat-soul; page **bla secret** (reload f browser, wla backend qdim) → *Open the link in the email, then log in.* + bouton **Log in**.
- **Log in**: l-403 *email not verified* daba kayjib `wait_token` (ghir mli l-password s7i7) w *Verify now* kay3tih l-page → hiya t-tsnna 7ta hiya.
- 7aydt `verifyEmail(code)` mn `AuthRepository` (ma-3ad kayn li kay-stkhdmha) w zdt `auth/verification-status/` f l-appels public dyal `AuthInterceptor`.
- **Figma ma-bdeltoch**: frame `17:48746` mazal fih input. Hada 9rar dyalk (D6).

**Kifach tchecki** (nta):
1. `make up` (kay-lanci backend w l-emulator w l-app).  Ila l-backend kan khddam 9bel had l-commits: `make down` w `make up` (bach yt-applica l-migration jdida).
2. F l-app: *Create account* b email jdid → page *Check your inbox.* m3a spinner, **bla input**.
3. F browser dyal l-ordinateur fta7 Mailhog (`http://localhost:8025`), fta7 l-email w klik 3la l-link: kayban *Email verified*. (F browser dyal l-emulator ma-kaykhdemch: tma `localhost` howa l-emulator nafso.)
4. L-app (f l-emulator) **kat-dkhl wa7dha l Home** f 3 tawani.
5. Jrrb zayda: mli page katsna, dir l-app f l-background (Home button), fta7 l-link, w rj3 l l-app: kat-dkhl f nafs l-lo7da.
6. Jrrb Log in b compte ma-mverifich → banner *Verify now* → page katsna → l-link → Home.

**Chno ana tchecki**: **5162 test** (23 jdad: 14 l-look, 30 live, 6 `PendingVerification`, w l-bqiya f repository, `ApiException`, interceptor, Register w Log in); **25 kasr b yddi** kolhom tfshlo test; w **check 7a9i9i f Chrome** (profil jdid, backend 7a9i9i, email 7a9i9i f Mailhog): **22 mn 22** (Register → l-page katsna w kat-soul kol 3.1 tanya → l-link → Home mor 1.7 tanya; Log in ma-mverifich → Verify now → l-link → Home; page m3awda bla secret → bouton Log in). Data li dert tmsa7at.

**Mazal khassek t-tchecki**: l-emulator (ana ma-lancitch `flutter run` bach ma-n-7bssch l-emulator dyalk).

---

## Makefile: `make up` kay-3awd ila l-emulator t-crashat

**Chno tlbti**: dert `make up` w tlaa3 lik: `adb: failed to install ... app-debug.apk:` (mor `:` **walou**), `Error launching application on sdk gphone64 x86 64`, `make: *** [mobile-run] Error 1`.

**Chno lqit**:
- Mochkil **machi f l-app w machi f Makefile**: l-emulator **nafso mat**. Chft-ha b `coredumpctl list`: `qemu-system-x86_64` t-crashat **joj mrrat** (15:48 w 16:01), signal 11. 3lach adb ma-9al ta sbab: l-telifoun tfa f west l-install.
- Hadi **nafs l-crash dyal 22 Oct** (chof 2.5). L-4 crashat dyal mode `host` (joj f 22 Oct w joj lyoum) kolhom b **nafs l-stack**: `strlen` ← `TextureResize::TextureResize` ← `ColorBufferGl::create` (l-telifoun kay-sna3 buffer l-écran jdid). Qrit l-code open-source dyal l-emulator: had l-constructor kay-soul l-driver graphique 3la **la liste dyal extensions** (`glGetString(GL_EXTENSIONS)`) w **ma-kaychekich ila l-jawab khawi**. Ila l-driver ma-jawbch, l-emulator kay-mout. Kaytra **3chwa2i**.
- Jerrebt **nafs l-APK w nafs l-état dyal telifoun**: boot f 10 tawani, install f **1 sanya**, 40 tanya bla crash. F run dyalk l-install khda **23.5 sanya**: l-ordinateur kan **bti2 bzzaf**. Kan **na9es f l-memoire**: l-telifoun wa7do 3.9 GB, Chrome 2.8 GB, w swap 5 GB plein (w Gradle kayzid 2 l 3 GB).
- Li ma-kaykhdemch: software graphics kat-crashi b signal 4 3la had l-CPU (chof 2.5), w `Vulkan = off` ghalban ma-ghadi ydir walou 7it l-crash f code dyal OpenGL.

**Kifach 9ddt** (l-9alb f fichier jdid `mobile/tool/phone.sh`, w Makefile kaynadih):
- Ila l-app ma-khdmtch **w l-telifoun ma-b9ach** → kay-9ol *The phone is gone: it crashed* → kaystnna l-telifoun l-9dim yt-sedd (l-système kay-kteb dump dyal 1 GB, ~20 tanya) → kay-lanci l-telifoun **mn zero** (`flutter emulators --launch musicroom_pixel --cold`: bla l-état l-msjjel) → kay-3awd l-app. **3 mrrat f ga3** (`make up PHONE_TRIES=5` bach tbddel).
- Ila l-telifoun mat **w howa kay-bda**: kay-3awd b nafs tari9a.
- Ila khddam khayb mn dak chi (khta2 f code, build ma-nja7ch, w l-telifoun **mazal khddam**): **ma-kay-3awdch**, kay-bin l-khta2 b7al ma howa (7it 3awd ghadi y-3awd nafs l-khta2).
- Ila nta **sdditi l-telifoun b yeddk** wla dkhlti `q`: Flutter kay-khrj b 0 (*Lost connection to device*) → ma-kay-3awdch (ma-ghadich yrj3 y-fta7 l-telifoun li sdditi).
- `make up PHONE_COLD=1` (wla `make mobile-emulator PHONE_COLD=1`): kay-bda mn zero mn l-lowel.
- Mor 3 mrrat kolhom crash: kay-9ol bli hada bug dyal l-emulator w khassk t-sedd Chrome w l-programat l-kbar, w t-3awd `make up`.

**Kifach tchecki** (nta): `make up`. Ila l-telifoun t-crashat ghadi tchouf *The phone is gone: it crashed* w *Trying again (2 of 3). This time the phone starts from zero.* w kaykml. Ila bghiti tjrrb b yeddk: mli l-app kat-tlanca, f terminal akhor `kill -9 $(pgrep -f "[q]emu-system")` w chouf kifach kay-3awd.

**Chno ana tchecki**: **52 test** l-script b `adb`, `flutter`, `make`, `pgrep` w `sleep` m9lbin (19 hala: crash f run, crash f boot, 3 crashat mtwaliyin, build error, telifoun ma-kaynch, l-9dim mazal kay-sed, l-9dim ma-kay-sedch, `PHONE_COLD`, `PHONE_TRIES=1`, telifoun msdod b l-yedd, adb mazal kay-chufo *offline*...); **10 kasr b yddi** f l-script kolhom tfshlo test; w **tjriba 7a9i9iya** 3la l-telifoun: `kill -9` f l-run lowel → l-script chaf → bda telifoun mn zero (~15 tanya) → l-run tani install w tlanca l-app (32 tanya f l-koul). `flutter run` ana ma-lancitou.

**Mazal khassek t-tchecki**: `make up` b nafsk. L-bug dyal l-emulator ma-t7ayedch (hadi makhdma dyal Google): ghir `make up` daba kay-9dr ykmmel.

---

## App D6b: page *Email verified* f l-app (nafs l-page dyal l-browser)

**Chno tlbti**: chfti f l-browser l-page *Email verified* (dayra b check) w gelti **"same page in mobile"**: bghiti nfs l-page f l-app.

**Kifach khddamt** (f `verify_email_page.dart`, bla page jdida):
- Mli l-link yt-fta7 w l-backend y3ti l-login, **page Verify email katweli "good news"**: nafs d-dayra (kant fiha l-mail, daba **check cyan**), l-titre *Email **verified*** (kelma *verified* italic w cyan, b7al *inbox.* mn 9bl), w s-ster *Taking you to Music Room…*. Kaytmsa7 kolchi mn l-page li kat-tsna: l-fleche dyal retour, spinner, *Resend email*, *Use a different email*.
- Mor **1.8 tanya** (`verifiedPause`) l-app kat-dkhl l **Home**.
- **3lach l-login kaytsjjl mor l-pause machi 9bl**: sign in kay-khrrj l-user mn l-page f nafs l-lo7da (l-guard dyal router kay-sift user msjjl mn `/verify-email` l Home). Donc l-login kayb9a f l-memoire dyal had 2 tawani; ila tsedd l-app f dak l-wa9t, l-email mverifi w l-user ghir kay-dkhl b login.
- **Bouton retour dyal telifoun** ma-kaydir walou f had 2 tawani (`PopScope`), 7it kay-sedd l-app 9bl ma yt-sjjl l-login. L-fleche tmsa7t.
- Ila l-user khrj mn l-page b tari9a okhra, l-timer kaymchi m3a l-page w ma-kayt-sjjl walou.
- **Figma ma-fih ta frame** l had l-page: dert dyal-i (l-badge dyal page 9bl, w l-titre b7al *Password updated*).

**Kifach tchecki** (nta, f terminal dyalk):
1. `make up`, *Create account* b email jdid, fta7 l-link mn Mailhog (`http://localhost:8025`) f browser dyal l-ordinateur.
2. F l-emulator: l-mail kaywlli **check**, kayban *Email verified* w *Taking you to Music Room…*, w mor ~2 tawani **Home**.
3. Jrrb dir Back (dyal telifoun) f dak l-wa9t: ma-kaydir walou.

**Chno ana tchecki**: **5170 test** (8 jdad: nass w li t-7ayed, check f blasto, kelma italic cyan, live region l screen reader, Home mor ~2 tawani machi 9bl, ma-kaysoul walou mor good news, bouton retour, w user li kay-khrj); 2 test l-9dam tbddlo (daba kay-tsnaw good news 9bl Home); **16 kasr b yddi** kolhom tfshlo test; w **check 7a9i9i f Chrome 26 mn 26**: good news tban **1.6 tanya** mor l-link w b9at **1.8 tanya** b l-klam s7i7 w bla fleche, w Home t-7al **3.4 tanya** mor l-link. Chft l-screenshot: nafs d-dayra, check cyan.

**Mazal khassek t-tchecki**: l-emulator (ana ma-lancitch `flutter run`). W ila bghiti **Figma** y-tbddel (frame `17:48746`), 9ol liya.

---

## Backend 8.1: photo dyal profile (upload)

**Chno tlbti**: gelti **"maymknch liya nbdl profile image"**. Fe l-page *Edit profile* kan ghir *Avatar link* (khassk t-lsse9 link dyal sora), w hadchi ma-kaykfich. Daba l-backend kay9bel **photo** mn telifoun wla mn l-ordinateur (l-app jaya f 8.2 w 8.3).

**Kifach khddamt** (backend bla l-app):
- Jdid: `PUT users/me/avatar/` (formulaire fih l-fichier f l-champ `avatar`) w `DELETE users/me/avatar/` (kay7ayed s-sora). Zdt champ `avatar` l l-user (migration `0003_user_avatar`).
- L-backend **ma-kaykhelli-ch l-fichier kif jah**: kaychouf wach hiya sora (JPEG, PNG, WebP wla GIF; 5 MB w 5000×5000 pixel bzaf), kaddiha kif kay9ol l-EXIF (telifoun kaykteb "dour had s-sora"), kay9ta3 **carré mn l-west**, kay9ellel-ha l **512 pixel**, w kay7ayed l-EXIF (blasa fin t-sawret w model dyal telifoun). Kayskhdem **Pillow** (tzad l `requirements.txt` b version tabta: `Pillow==12.3.0`).
- L-ism dyal l-fichier **random**, w **kol photo jdida kat-akhod ism jdid**: telifoun kay7bs s-sora b l-address dyalha, donc ila b9at nfs l-address ma-kaybdl walou. L-fichiers f **volume Docker** (`media_data`): kay-b9aw mli l-backend yt-3awd yt-builda, w `make clean` kaymsa7hom m3a database. L-address: `/media/avatars/...` (l-backend kaysifthom l 3am kamel).
- **L-address kamla f kol jawab**: `avatar_url` daba howa `http://<l-host li khddam b-ha l-app>/media/avatars/...` (`localhost` f Chrome, `10.0.2.2` f l-emulator, IP dyal l-ordinateur f telifoun 7a9i9i). Hakka photo li t-siftat mn Chrome katban f l-emulator. Hadchi khassou **request** f kol serializer li t-dar b-yedd (~30 blasa t-bddlo), w kayn test li kay-3iyyet 3la kol jawab fih chi wa7ed w kaychouf l-address kamla.
- Zdt `creator_avatar` f l-event w l-playlist (sora dyal l-host / l-curator), bach l-app tban f l-cards.
- Ila l-user kteb link (`PATCH users/me/` b `avatar_url`), l-link kay-7el m7el s-sora; w ila client sift l-address dyal s-sora kif jat, ma-kaybdl walou.
- Limit: **20 upload f s-sa3a**.

**Chno tl9it w sl7t**: (1) `/media/` kant kat9ra l-dossier mra wa7da mli kayb9a server (test ma-kaychoufch l-dossier dyalo) → daba kat9ra `MEDIA_ROOT` f kol talab. (2) `PATCH` b l-address dyal s-sora kant kat-t-refusa f validation 7it host b-la point (`testserver`) machi "URL s7i7" → daba kan9arn l-address 9bl validation.

**Kifach tchecki** (nta): `make backend-up` (l-lowel ghadi ydoum, Pillow jdid), mn mor hadchi `http://localhost:8000/api/docs/` → *Users* → `PUT /api/users/me/avatar/` (b token dyal login), 3ti sora, w fta7 l-`avatar_url` li rje3 f Chrome.

**Chno ana tchecki**: **44 test jdad** (421 backend kamlin): upload, carré w 512, EXIF (kat-t7ayed w kat-tdor), PNG b trans, GIF/WebP, sora jdida kat-msa7 l-9dima, delete, fichier machi sora, > 5 MB, bzaf pixel, ma-kayn-ch login, 20 f s-sa3a, host dyal caller, kol jawab (profile, search, friends, login, devices, playlists, events); **27 break b yedd**: 25 t-sdo mn lowel w 2 la (l-EXIF kayb9a nfs l-7ajm 7it carré, w login b Google) → zdt lihom test, daba 27/27. Jrrbt 3la backend 7ay (user mo2a99at, tmsa7): upload 200, l-fichier f l-volume, `GET /media/...` b `Origin` kay3ti CORS + cache d sna, w host `10.0.2.2` kay3ti l-address s7i7a. Swagger b la warnings.

**Mazal**: s-sora ma-katban-ch f l-app 7ta 8.3. **Ma-ntsach**: database dyalk khawya (dert `make clean` f 17:54): sjjl account jdid wla `make backend-seed`.

---

---

## App 8.2: l-photo, l-data (bla page jdida)

**Chno tlbti**: l-app khassha t9dr **tkhtar sora** mn l-galerie wla l-camera w tsifetha l-backend (li dert f 8.1). Hadi **l-data ghir** (bla page): l-page jaya f 8.3.

**Kifach khddamt** (f `mobile/`):
- Package jdid: **`image_picker`** (rasmi dyal Flutter: Android, iOS w web; f Chrome kayft7 l-file chooser). F l-tests zdt `image_picker_platform_interface` bach ndir galerie mzyyfa.
- `lib/core/photos/photo_picker.dart`: `PhotoSource` (`gallery` wla `camera`), `PickedPhoto` (l-bytes w ism l-fichier, f l-memoire: f Chrome ma-kayn-ch fichier), `PhotoPicker` (l-interface li t-khdem biha l-page w t-zyyf f test) w `DevicePhotoPicker` (l-7a9i9i). Kayt-lb sora **1024 pixel b 85%** 3la l-akthar (telifoun kay3ti sora dyal 4000 pixel w 3 MB: ay9al kaytsift, w l-backend dyalo kaydir carré dyal 512). Ila l-user gal *la* l-camera (`PlatformException`), kat-tl3 jomla: *The camera could not be opened.*
- `ProfileRepository.uploadAvatar(photo)` (`PUT users/me/avatar/`, formulaire b l-champ `avatar`; ila telifoun ma-3tach ism l-fichier, kan-3tiw `photo.jpg`) w `removeAvatar()` (`DELETE`). L-jawab dyalhom howa l-profile kamel. Fichier machi sora → `invalid` w jomla dyal l-backend f `fieldErrors['avatar']`.
- `MyProfileController.setPhoto(photo)` w `removePhoto()`: kay-7ssbo l-profile li rje3 mn l-backend, donc s-sora f header w f tab Profile kat-tbddel f nafs l-wa9t (bla `GET` tani). `save` w had joj dyal methods katsta3mlo method wa7da private (`_keep`), donc l-9a3ida *"user li khrj mli l-call mazal msh, ma-ya5odch jawab 9dim"* mktouba mra wa7da.

**Chno tl9it w sl7t**: mli l-access token (3mro 60 d9i9a) kayweli 9dim, l-interceptor kay3awd l-call bi token jdid, walakin **l-formulaire (l-photo) kayt9ra ghir mra wa7da**: l-call l-ola kat-khddm-ha, donc mli kan-3awdo l-call kayl3 l-error *The FormData has already been finalized* w l-photo ma-katt-sift-ch. Daba l-interceptor kaysift **copie** (`FormData.clone()`); fih test (formulaire + 401).

**Kifach tchecki**: mazal (bla page). Tests: `flutter test test/core/photos test/data/profile_repository_test.dart test/data/my_profile_controller_test.dart test/core/api/auth_interceptor_test.dart`.

**Chno ana tchecki**: tests jdad: picker 6, repository 7, controller 6, interceptor 1; l-fake backend dyal tests t3llem `PUT`/`DELETE users/me/avatar/` (kaychouf ghir **ism** l-fichier: `.jpg`, `.png`, `.webp`, `.gif`; l-7a9i9i kaychouf l-west). **17 break b yedd**, kolhom t-sdo (wa7ed menhom, *galerie msdouda machi null*, kaykhli l-code ma-ytcompilich: hadchi howa checking dyal type system).

---

## App 8.3: Edit profile, tbddel s-sora

**Chno tlbti**: **"maymknch liya nbdl profile image"**: f page *Edit profile* ma-kayn-ch 7ta tari9a t-khtar biha sora (kan ghir *Avatar link*).

**Kifach khddamt** (f `mobile/lib/features/profile/`):
- S-sora dyalk daba fiha **camera sghira cyan** f l-yemin l-lteht. **L-field *Avatar link* t7ayed**, w blastu **field *Profile photo*** (nfs l-7ajm, 72, donc kolchi li lteht mnno ma-t7errek-ch 3la Figma): kay9ol *Add a photo* / *Change photo* / *New photo selected* / *Photo will be removed*.
- Klik 3la s-sora wla 3la l-field → kat-tl3 **sheet *Profile photo***: *Choose from gallery* (f browser: *Choose a photo*, 7it browser ma-3ndou camera), *Take a photo* (ghir f telifoun) w *Remove photo* (7mra, w ghir ila kayna sora).
- S-sora li khtariti **kat-banet f d-dayra f nafs l-wa9t**, walakin **ma-kat-tsift walou 7ta tpressi *Save***, b7al l-fields lokhra. *Save* kay-sift **s-sora lowla** (`PUT users/me/avatar/`, wla `DELETE` ila bghiti t7eyedha) w mor-ha l-ktiba li tbddlat (`PATCH`). Ila tbddlat ghir s-sora: ma-kayn-ch `PATCH`. Ila ma-tbddlat walou: ma-kayn-ch walou.
- Ila l-backend refusa s-sora (machi sora wla kbira): l-jomla dyalo katban f l-banner, l-ktiba ma-katt-sift-ch, w **s-sora kat-b9a mkhtara** (kat-khtar wa7da okhra wla t3awd). Ila s-sora t-sifetat w l-ktiba t-refusat: s-sora ma-kat-t-sift-ch mra tanya. Ila l-galerie wla l-camera ma-t-fte7ch (wla browser ma-9derch y9ra l-fichier): jomla f nafs l-banner.
- Mli kay-save: s-sora (m3a l-camera), l-field w l-sheet pale (40%) w ma-kaydiro walou.
- Figma ma-fih ta camera wla sheet: dert-hom b nafs l-look dyal l-fields w l-sheets dyal l-app. 3 icônes jdad (`camera_20`, `image_20`, `trash_20`) rssmthom b7al Lucide (Figma ma-3ndhach).
- 7yedt `avatarLinkError` mn l-app (l-backend mazal kay9bel `avatar_url`, w s-sora katghleb 3lih).

**Chno tl9it w sl7t**: (1) **l-boutonat jdad ma-kan-ch screen reader y9dr ydghT 3lihom** (kan fihom `button` bla `tap`): test dyal semantics tl3 lih; daba `Semantics(button, label, onTap)` w s-sora kamla f `ExcludeSemantics`. (2) Mli kay-save, l-camera kant kat-ghib: daba katb9a, pale. (3) Browser kayrmi exceptions 3adiyin (machi `PlatformException`) 3la fichier li ma-kayt-9rach b7al sora: l-picker daba kayjma3 kolchi f jomla wa7da (3ndo test).

**Kifach tchecki** (nta): `make up`, dkhl *Profile → Edit profile*, klik 3la s-sora: khtar sora (f l-emulator kay-fte7 l-galerie; sift sora l l-emulator b drag w drop 3la l-window dyalo), kat-banet f d-dayra, **Save**, w kat-tl3 f header dyal kol tab. F Chrome kayft7 l-file chooser dyal l-ordinateur.

**Chno ana tchecki**: **5227 test** (36 zyada 3la 8.2; 13 9dam t-7ayedo wla t-bddlo 7it kanou 3la *Avatar link*); **43 break b yedd**: 36 t-sdo mn lowel, w 7 la: **4 kano test gaps** (t7yd s-sora mra tanya mor ma l-ktiba t-refusat, *Remove photo* kay-tl3 mra tanya, l-banner li kay-b9a mor *Remove photo*, l-icône 7mra dyal *Remove photo*) zdt lihom test w daba t-sdo, wa7ed ma-kaybddel walou (sttran t-bddlo), wa7ed kan guard bla fayda (`_isSaving`) w t-7ayed, w wa7ed ma-kan-ch 3ndo l-test f dik l-run (l-form test kay-sdo); **f Chrome 7a9i9i m3a l-backend 7a9i9i (26 check)**: l-camera w l-field kaynin w *Avatar link* la; sheet dyal browser fih ghir *Choose a photo*; sora zr9a kat-banet f d-dayra f nafs l-wa9t w **walou ma-t-sifet**; *Save* kay-sift **`PUT users/me/avatar/` wa7d (200) w bla `PATCH`**, l-backend kay-7ebs 512×512, w **l-header kayban s-sora li t-9rat mn l-backend** (CORS s7i7) w mor reload 7ta hiya; sora jdida (PNG 7mra) katbddel l-9dima (l-fichier l-9dim t-msa7); *Remove photo*: `DELETE` wa7d, l-fichier t-msa7; fichier text smito `notes.txt` l-backend refusah w l-jomla f l-banner; sora w ism jdid f *Save* wa7d: `PUT` w mor-ha `PATCH`; l-fleche d-dehab bla Save: walou ma-t-sifet. L-user w l-fichiers dyal l-check t-msa7ou.

**Mazal khassek t-tchecki**: l-emulator (ana ma-lancitch `flutter run`).

---

## App 8.4: s-sora dyal header kat-fte7 l-profile

**Chno tlbti**: **"mli nclicki 3la profile image f header ydini nichan profile page dyali wla dyal dak user mol image"**.

**Kifach khddamt**:
- **S-sora sghira f header** (f Home, Events, Playlists, Profile, f live room w f page dyal devices): klik 3liha kat-fte7 **tab Profile dyalek** (`MyAvatar`: `context.go(AppRoutes.profile)`). Khddama 7ta l-profile mazal kay-t-7mml wla ma-t-7mmlch (tab Profile kayban fih *Try again*). L-screen reader kay-sm3ha *My profile* (button); f browser l-fer2a kat-wlli yed.
- **Widget wa7ed l kol chi 7ed akhor**: `ProfileLink(userId:, child:)` (f `lib/shared/widgets/profile_link.dart`): l-child dyalo kayweli link. Klik 3liha kat-st3ml `openProfile`: ila l-id **dyalek nta** kat-fte7 **tab Profile**; ila l-id **dyal 7ed akhor** kat-fte7 **page `/profile/<id>`** (b `push`, donc l-fleche dyal dik l-page katrje3 l l-page li ft7at-ha) w hna **kayban *Add friend*** (ila ma-ntoma-ch friends). Bla id: ghir l-child.
- `linkNameStyle(base)`: l-look dyal smiya li hiya link: **cyan** (b7al l-links lokhra dyal l-app) w tqila chwiya. 8.5 w 8.6 kay-st3mloha.
- Hadchi howa **l-asas** f hadi: f 8.5 w 8.6 kan-7ettou `ProfileLink` 3la kol smiya w sora dyal 7ed.

**Chno tl9it w sl7t**: (1) `Semantics(container: true)` kan-dir l-klam dyal l-child f node wa7da w l-button f wa7da okhra: l-button b tap bla klam; `MergeSemantics` kay-dir node wa7da (test dyal semantics tl3 lih). (2) Ila kayna sora, l-node kan-weli *image* l l-screen reader: daba s-sora f `ExcludeSemantics` (test b photo). (3) `router.routeInformationProvider.value` ma-kay-werrich-ch page li t-dar 3liha `push` (l-address dyal l-browser ma-kaybddel-ch): l-tests daba kay9raw `routerDelegate.currentConfiguration.last.matchedLocation`.

**Kifach tchecki** (nta): `make up`, dkhl l-app, klik 3la s-sora sghira f header dyal ay tab: kat-fte7 profile dyalek. (Ila bghiti n-chofou 7ed akhor: 8.5 w 8.6.)

**Chno ana tchecki**: **5244 test** (17 jdad: `MyAvatar` 6, `ProfileLink` 11); **16 break b yedd**: 14 t-sdo mn lowel, w 2 ma-bddlo walou (s-ster `onTap` dyal `Semantics`: `GestureDetector` li taht-ha kayddi tap l l-node, donc t-7ayedo mn l-code); l-check f Chrome 7a9i9i m3a 2 users f 8.7.

---

## App 8.5: host w curator (smiya w sora kat-fte7 l-profile)

**Chno tlbti**: **"finma tkon mktoba chi smiya dyal chi user like (created by amousaid) dik smiya tkon link l profile dyalo w nsift liha friend invite"**.

**Kifach khddamt**: **l-smiya** dyal l-host wla l-curator daba **cyan** (b7al l-links) w **s-sora** dyal l-host hiya **s-sora l-7a9i9iya** (l-backend kayssift `creator_avatar` mn 8.1). Klik 3la smiya wla 3la s-sora kat-fte7 dak l-7ed:
- **Home**: l-beacon *Hosted by …* w kol card dyal room (s-sora sghira + *Hosted by …*).
- **Events**: *Live Near You* (*… hosting*), *Your Invitations* (s-sora b l-enveloppe w *… invited you*), *Popular Tonight* (smiya taht l-titre).
- **Live room**: *Hosted by* w smiya f l-header.
- **Library**: *Curated by …* f playlist li t-cherkat m3ak; **editor dyal playlist**: s-ster *Curated by … · 28 tracks* taht l-titre.
- Ila l-host **nta**: kat-fte7 tab Profile. Ila **7ed akhor**: page dyalo (`/profile/<id>`), w **hna kayban *Add friend*** (hada howa *friend invite* li tlbti) wla *Friends* ila ntoma friends.
- Kolchi khddam b **joj widgets sghar**: `NameLine` (kelmat + smiya + kelmat, f s-ster wa7ed w katsali b `…` ila twal; **bla id hiya nfs `Text` l-9dima**, donc page li ma-3ndhach l-id ma-katbddel walou) w `PersonAvatar` (s-sora li hiya `ProfileLink` ila kan l-id). L-cards li kan fihom `String` b s-ster (`BeaconCard.subtitle`) 3tawhom `hostName` w `hostId`; b9iyat l-cards ghir zdna `hostId`/`inviterId`/`curatorId` (optionnel).
- **Chno tbddel f Figma**: smiya **cyan** blasa l-byed/soft: hiya l-3alama bli link (nta tlbtiha); l-7ajm w l-blasa ma-tbddlo-ch. `linkNameStyle` daba kay-khelli t-tqal dyal s-ster ila kan Medium wla ta9il (f l-awal kant smiya dyal *Hanna Host invited you* khfifa mn b9i s-ster: chftha f screenshot).
- **Ma-dertch**: *Curated by …* taht card dyal taste f Home (l-card hiya button, w s-ster fiha artists).

**Kifach tchecki** (nta): `make up`, sjjl 2 users (wla zid friends), a7d-hom y-dir room w y-3ti s-sora; mn l-user tani: Home → klik 3la *Hosted by …* wla 3la s-sora dyal l-host.

**Chno ana tchecki**: **5278 test** (34 jdad); **37 break b yedd**: 32 t-sdo mn lowel w 5 la, kolhom **test gaps** (id khawi = bla id; card *Live Near You* li host kay-dkhl ghir mli l-position m3roufa; smiya cyan f card dyal Library) zdt lihom test w daba t-sdo; l-check f Chrome 7a9i9i m3a 3 users f 8.7 (37/37).

---

## App 8.6: members, *Added by*, devices

**Chno tlbti**: nfs l-9ssa: **kol blasa** kayn fiha smiya dyal 7ed khassha t-kon link.

**Kifach khddamt**: nfs `NameLine` w `PersonAvatar` (8.5) 3la:
- **Members dyal playlist**: s-sora (44) w smiya; s-ster dyalek (*… (You)*) kat-fte7 tab Profile.
- **Song**: *Added by …* taht titre f l-editor: smiya cyan w s-ster kamel link; **l-song dyalek kat-gol *Added by You* w machi link**. Zdt `addedByParts` (f `editor_text.dart`) li katbddl s-ster *Added by Sara 2m ago* l 9tae3 (smiya + li mor-ha), w `addedByText` ban mn-ha: ma-kay-khtalfo-ch.
- **Friends li kay-t7kmo f device dyalek** (s-sora 32 w smiya 9bl *(Delegated)*) w **malek dyal device li sahb-ek chrk-lek** (*Hanna Host · Playing …* f *Shared with me*): `DeviceCard.owner` (hna `line` ghir li mor smiya).
- Ma-dertch: friends / requests / *Find people* kan-fte7o l-profile mn 2.16, w l-listat fin kat-khtar 7ed (*Invite friends*, *Delegate Control*) kat-b9a tap kay-khtar.

**Chno tl9it w sl7t**: l-helper `styleOf` dyal l-tests kan-9ra `Text.style` w hiya `null` f `Text.rich`: daba kay9ra style dyal s-ster mn root dyal rich text.

**Kifach tchecki** (nta): f playlist dyal sa7bek: l-members → klik 3la s-sora wla smiya; f editor klik 3la *Added by …*; f *Devices* klik 3la smiya dyal friend wla dyal malek.

**Chno ana tchecki**: **5289 test** (11 jdad); **22 break b yedd**: 20 t-sdo mn lowel w 2 la, joj **test gaps** (l-wa9t *2m ago* f s-ster dyal song w smiya cyan f row dyal delegate) zdt lihom test w daba t-sdo; l-check f Chrome 7a9i9i m3a 3 users f 8.7 (37/37).

---

## 8.7: Phase 8 check (s-sora w l-links)

**Chno tlbti**: 3 7ajat: (1) tbddl s-sora dyal profile, (2) kol smiya dyal 7ed link l profile dyalo (w t9dr tsift *friend invite*), (3) s-sora dyal header kat-fte7 l-profile. Hadchi kamel tdar f **7 mini phases** (8.1 → 8.7), commit l kol wa7da, **ma-tpushaw walou**.

**Chno kayn daba**:
- F *Profile → Edit profile*: kat-khtar sora (galerie, camera f telifoun, file chooser f Chrome) wla t7yedha; l-backend kay-chouf bli hiya sora, kaydirha carré 512, w kaysifthha b address kamla li kat-nasb l-host dyal li ysowwl (`localhost`, `10.0.2.2`, IP).
- Smiya w sora dyal l-host, l-curator, member, li zad song, friend li kay-t7kmo f device w malek dyal device = **links** (smiya **cyan**). Klik: ila nta → tab Profile; ila 7ed akhor → page dyalo; hna **kayban *Add friend*** (stranger) wla *Friends*.
- S-sora sghira f header kat-fte7 tab Profile dyalek.

**Chno tchecka (3la l-code lkhrani)**: **423 test backend** (44 jdad), `makemigrations --check` w `manage.py check` nqiyin, Swagger b la warnings; **5289 test app** (119 zyada 3la 9bl Phase 8), `dart format` w `flutter analyze` nqiyin; **f Chrome 7a9i9i m3a l-backend 7a9i9i** (profil Chrome jdid kol mra; kolchi li dar l-check t-msa7): `check803` (s-sora) **26/26** w `check807` (l-links) **37/37**: 3 users (Ben kay-chouf room dyal Hanna, sa7btou li 3ndha sora, w room dyal Cara, wa7da ghrib); f Home, Events, live room, Library, editor, members w devices kol smiya w sora kat-fte7 dak l-7ed; page dyal Cara fiha *Add friend* w klik katsift talab (PENDING f database) w page kat-gol *Request sent*; page dyal Hanna kat-gol *Friends*; s-sora 7mra dyal Hanna kat-t9ra mn l-backend f card, f member row w f page dyalha (CORS s7i7); s-sora dyal header kat-fte7 profile dyal Ben mn Home, mn live room w mn page dyal devices; **release app dyal Android kat-t-built m3a l-plugin jdid** (`flutter build apk --release`: 71.1 MB, w classes dyal `image_picker_android` kaynin f `dex`: R8 ma-7ayedhomch); **162 break b yedd** (8.1: 27, 8.2: 17, 8.3: 43, 8.4: 16, 8.5: 37, 8.6: 22): 145 t-sdo mn lowel; 17 la: 13 **test gaps** (kol wa7ed zdt lih test w t-sda), 3 stor zayd t-7ayedo mn l-code, w wa7ed ma-kaybddel walou.

**Chno tl9it**: (1) playlist li t-dar b yedd f l-shell (bla row dyal l-owner f members) l-app kat-7ayed row li ma-3ndhach `id`, donc ma-kayban-ch l-owner f page dyal Members; playlist li t-dar f l-app wla b l-API dima fiha row (ma-bddlt-ch). (2) Awel `make backend-up` mor Pillow dam **19 d9i9a** (l-cache dyal Docker khawi mn mor `make clean`, w l-internet bti2).

**Ma-tchecktch**: l-emulator (ana ma-lancitch `flutter run`: l-galerie, l-camera w l-install dyal l-plugin ma-jrrbthomch; l-emulator ma-3ndouch sora f l-galerie: jjer sora 3la l-window dyalo wla st3ml l-camera), iOS (ma-3ndich iPhone), l-checks l-9dom dyal l-phases li kay7tajo demo data (database khawya mn mor `make clean` dyalk 17:54, w ana ma-ndir `make backend-seed` ila ma-tlbtich), w **ma-pushit walou**.

**Khassk t-9rrer**: **l-field *Avatar link* t-7ayed** mn Edit profile (Figma mazal kay-rssmou: 9ol liya ila bghiti link tani 7da s-sora), **smiya dyal l-hosts w l-curators cyan** (Figma kay-rssmha byda wla soft), w l-9dom: 2.5, 1 px dyal l-titres, D4, D5, C3, C8.

**Kifach tjrrb** (nta): `make up` (l-lowel ghadi ydoum 7it Pillow), sjjl 2 users, a7d-hom 3ti-h sora (Profile → Edit profile), dir room, w mn user tani chof Home: klik 3la smiya dyal l-host.

---

## Backend 8.8: s-sora aman kter (mor security review)

**Chno tlbti**: dert `/security-review` w gelti **"fix every problem in security you get"**.

**Chno l9a l-review**: **ta thghra** li tban m2kda (ma-kayn walou f l-niveau dyal "vulnerability"). Walakin tl3o 5 dyal l-blayes d3ifa, w sl7thom:
1. **S-sora kant t9dr tkoun ay link.** `PATCH users/me/` kan kay9bel `avatar_url` (ay `http(s)`), w telifoun dyal kol wa7ed chaf dak l-user (search, friends, members, cards) kan kay-7mmel dak l-link: mol l-link kay3ref IP dyalhom w imta chafo, w l-link y9dr ykoun 7ta f r-réseau dyal darhom (`http://192.168.1.1/...`, page dyal router). Daba **`avatar_url` read-only** (b7al `email`: 200 w ma-kaybdl walou). S-sora ghir upload (8.1) wla s-sora dyal Google f awel sign-in. L-app ma-kanetch kat-siftou mn 8.3.
2. **`/media/` kan kaysift ay fichier f d-dossier**: daba ghir smiyat li kaydir l-upload (`avatars/` + 32 7rf hex + `.jpg` wla `.png`); ay 7aja okhra = 404.
3. **`Content-Length` machi ra9m** kan kay-crashi l-upload (500): daba 400 b jomla.
4. **S-sora dyal account li tmsa7 kant kat-b9a** f d-dossier (w li 3ndo l-address y9dr y-chofha): daba kat-tmsa7 m3a l-user (`signals.py`, mor ma t-sjjel l-msi7a; ila t-rj3at, s-sora kat-b9a).
5. **L-admin dyal Django kan y9dr y-uploadi sora** bla checks: daba l-field read-only f l-admin.

**Chno ana tchecki**: **430 test backend** (7 jdad, 5 9dam t-bddlo), Swagger kay-gol `readOnly` l `avatar_url`; **8 break b yedd**, kolhom t-sdo; 3la backend 7ay b user mo2a99at: link `http://192.168.1.1/reboot` kay-3ti `avatar_url = null`, upload khddam, `/media/notes.txt` w `/media/avatars/page.html` = 404, w mor ma tmsa7 l-user, l-fichier msha w l-address 404. L-app: tests dyal profile w data (1396) daznou.

**Ghalta dyali**: f n-ndafa dyal check, msa7t log rows b l-address dyalhom bo7dha (`/api/users/me…`, `/api/auth/login/`), machi ghir dyal l-user mo2a99at: **6 log rows dyalek** (dyal lyoum: 5 calls dyal l-app l `users/me/` w 1 log in) tmsa7o m3a 3 dyal l-check. Accounts dyalek w b9iyat chi ma-tmsso-ch. Mn daba, l-checks kay-msa7o ghir rows li darou (b ra9m dyalhom).

---

## Infra C8: database, Redis w Mailhog ghir f had l-pc, w password jdid

**Chno tlbti**: **"fix every problem in security you get"**. C8 kan mktoub f plan.md mn 6.12 b7al "9rar dyalek".

**L-mochkil (jrrbto 9bel ma nsl7o)**: mn l-address dyal l-pc f r-réseau (`10.11.43.172`, réseau fih 65,000 address):
- **database** kat-t-7el b l-password li kayn f git history, w kat-werri 2 accounts dyalek;
- **Redis** kay-jaweb bla password (fih l-messages live dyal l-app);
- **Mailhog** kay-werri l-emails (links dyal verify w reset password): ay wa7ed f nafs r-réseau y9dr y-dkhl l-account dyal ay wa7ed.

**Chno dert**:
1. **Password jdid l database** b `ALTER USER` (data dyalek b9at), random 43 7rf, mktoub ghir f `DB_PASSWORD` dyal `.env` (ma-tban-ch, w `.env` machi f git).
2. **`docker-compose.yml`**: Postgres (5433), Redis (6379) w Mailhog (1025, 8025) **ghir l had l-pc** (`127.0.0.1:`). L-backend (8000) b9a m7loul l r-réseau, 7it telifoun 7a9i9i 3la nafs l-Wi-Fi kay7tajou.
3. **Docs**: README (chkoun y9dr y-wsel l ach), plan.md (C8 = fixed, w table dyal services), w **DEFENSE.md**: zedt 2 lines f *Security* (s-sora w r-réseau), w 7ydt mn *What is not done* C8 w *No avatar upload* (had l-akhira ghalta mn 8.1: upload déjà kayn).

**Chno ana tchecki**: mn r-réseau: database, Redis w Mailhog = *Connection refused*, l-backend kay-jaweb; f had l-pc: l-backend kay9ra database b password jdid (2 users), Redis kay-jaweb, Mailhog kayt-fte7 f `http://localhost:8025`; mn r-réseau dyal Docker l-password l-9dim **refused** w jdid accepted; **430 test backend** daznou. L-password l-9dim mazal f git history, walakin daba ma-kay-7ell walou: ma-khassna-ch nbddlo l-history.

**Kifach tchecki** (nta): `make up` b7al dima. Ila 3ndek chi tool (b7al DBeaver) kay-tconnecta l `localhost:5433`, l-password daba howa li f `.env`.

---

## Git: kifach dernah l-commits

- Mor 0.5 gelti: *"do commit for every mini part"* → bdit n-dir **commit wa7ed l kol mini phase**.
- Fl-lowel dert branch **`flutter-app`** (bach ma nmsouch `main`). Mor 0.7 gelti: *"all commits i want them in main branch so mergi w m7i new branch"* → dert **merge** l `main` (**fast-forward**: l-commits bqaw b smiyathom, bla merge commit) w **7aydt** l-branch `flutter-app`. Daba **kol l-commits f `main`**.
- `main` **mazal ma tssiftch** l GitHub (**push**): l-remote `origin` howa `elmahdidiab/Sala-De-Musica`. Ila bghiti ndiro push, 9olha liya.
- Lista dyal commits:

| Commit | Chno |
|---|---|
| `3ef9d57` | Add plan.md |
| `26d9f0e` | 0.1 Git and env hygiene |
| `cccdeca` | 0.3 + 0.5 Flutter project, colors, theme, style guide |
| `5218632` | 0.4 Makefile targets |
| `8ab4b06` | 0.6 Fonts and text styles |
| `efe5f2f` | 0.7 Router and 4 tabs |
| `25d3372` | 0.8 Server address setting |
| `d237168` | Add mini-phases-darija.md (had l-fichier) |
| `b3ea0d8` | Docs: after a new package, stop flutter run and start it again |
| `75976d3` | 0.9 API client and the 3 headers |
| `0e40c5d` | 0.10 Android emulator |
| `ded6673` | 0.11 Phase 0 check |
| `a1d4013` | Phase 0 done (commit khawi, bla fichiers: 3alama bach Phase 0 sala) |
| `0bd4876` | 1.1 Error messages |
| `1aec590` | 1.2 Buttons |
| `af017d4` | 1.3 Text field |
| `ac85e7e` | 1.4 Top bar and banner |
| `84bfb3b` | 1.5 Register look |
| `342f782` | 1.6 Register checks |
| `aff4249` | 1.7 Register live |
| `df4b97e` | 1.8 Verify email look |
| `328258a` | 1.9 Saved login |
| `c36cd7b` | 1.10 Verify live |
| `4322af9` | 1.11 Log in look |
| `306f407` | 1.12 Log in live |
| `32dafb3` | 1.13 Token and refresh |
| `7e99ca3` | 1.14 Splash and route guard |
| `206ec71` | 1.15 Forgot password |
| `20e0fb9` | 1.16 Reset password |
| `ab0bc53` | 1.17 Welcome look |
| `61fa6d3` | 1.18 Social login with the dev token |
| `0a56b1a` | 1.19 Too many tries (backend limit and app message) |
| `16274d1` | 1.20 Real Google sign-in (phone window and Chrome button) |
| `36d9dfb` | make mobile-emulator says what happens; new make mobile-run-phone |
| `589e8e5` | 1.21 Phase 1 check |
| `5de4c40` | Remove the Facebook button (decision D2: Google only) |
| `2aa694e` | 2.1 Settings: the other cards (look) |
| `0e32248` | 2.2 Settings: device info and log out |
| `5e2abb1` | 2.3 Settings: change password (sheet) |
| `e31c558` | 2.4 [BACKEND] linked_providers in auth/me |
| `ec03232` | 2.6 Profile: top part (look) |
| `7bcc89f` | 2.7 Profile: friends-only and private cards (look) |
| `b3b29a0` | 2.8 Profile: live |
| `cf0942b` | 2.9 Profile: edit page (look) |
| `54dbfc0` | 2.10 Profile: edit page (live) |
| `c854366` | 2.11 Friends: page (look) |
| `a218136` | 2.12 Friends: live list |
| `e8d49a1` | 2.13 Friends: requests and sent |
| `5f1e302` | 2.14 [BACKEND] Friend requests: no PUT or PATCH |
| `050711d` | 2.15 Friends: find people |
| `1ff8adf` | 2.16 Profile of another user |
| `c0dbb7e` | 2.17 Phase 2 check |
| `e6072e0` | 3.1 Track search sheet (look) |
| `6fce488` | 3.2 Track search (live) |
| `be186fe` | 3.3 Play one preview |
| `bd44c33` | 3.4 Mini player bar |
| `431c4d5` | 3.5 Now Playing (look) |
| `e0d891a` | 3.6 Now Playing (live) |
| `b772af9` | 3.7 Phase 3 check |
| `f726247` | 4.1 [BACKEND] WebSocket login (G3) |
| `3e762ff` | 4.2 [BACKEND] Suggest-track check (G5) |
| `72627cb` | 4.3 Location helper |
| `190fb4f` | 4.4 Events look (top) |
| `d374591` | 4.5 Events look (cards) |
| `15cff62` | 4.6 Events live |
| `0d48593` | 4.7 Create Room 1 identity |
| `81b2dd5` | 4.8 Create Room 1 time and place |
| `fbc47a1` | 4.9 Create Room 1 voting rules |
| `12d5875` | 4.10 Create Room 1 form rules |
| `c280647` | 4.11 Create Room 2 review look |
| `98229d7` | 4.12 Create Room live |
| `e523b6d` | 4.13 Live room look |
| `86711b4` | 4.14 Live room queue |
| `445c8da` | 4.15 Live room vote |
| `e06c2b6` | 4.16 Live room real time |
| `fbc78ea` | 4.17 Live room suggest |
| `789016b` | 4.18 Invite friends |
| `ca000af` | 4.19 Live room plays |
| `3ccce0c` | 4.20 Phase 4 check |
| `1ae05c6` | 5.1 Playlist tracks list |
| `f258b9b` | 5.2 Playlist members |
| `92258fb` | 5.3 Tracks added_by_name |
| `4a116ad` | 5.4 Library look top |
| `4039e8a` | 5.5 Library look cards |
| `ad8d4ca` | 5.6 Library live |
| `f1b8cf6` | 5.7 New playlist sheet |
| `6709751` | 5.8 Editor look |
| `089adbf` | 5.9 Editor live read |
| `5cfd8e6` | 5.10 Editor add and remove |
| `0087ff5` | 5.11 Editor drag to reorder |
| `7c21e16` | 5.12 Editor save the order |
| `e9b5491` | 5.13 Editor real time |
| `50eb112` | 5.14 Playlist settings |
| `8e2d559` | 5.15 Members page |
| `782dae8` | 5.16 Invite friends (playlist) |
| `96f424b` | 5.17 [BACKEND] Only the creator edits (G1) |
| `eb8d20a` | 5.18 Phase 5 check |
| `93fed10` | 6.1 Home look top |
| `6321371` | 6.2 Home look lists |
| `14df360` | 6.3 Home live |
| `48db31d` | 6.4 Profile crates and rooms hosted |
| `e38f771` | 6.5 Cant reach the server and the Reconnecting pill |
| `5388aaf` | 6.6 States pass |
| `5edeed0` | 6.7 BACKEND Logs show only my rows |
| `fe1f3da` | 6.8 BACKEND Safe defaults |
| `f301c09` | 6.9 Load test and report |
| `82d6fd7` | 6.10 CI |
| `138b674` | 6.11 README and defense notes |
| `856f921` | 6.12 Final check with the subject |
| `bd639ee` | 7.1 Devices and delegation design |
| `578cffe` | 7.2 BACKEND Devices and delegation |
| `1124fe7` | 7.3 Devices page look |
| `4a93a94` | 7.4 Devices page live |
| `07fd256` | 7.5 Remote control |
| `ff1b28b` | 7.6 Bonuses plan |
| `b22089b` | 7.7 Phase 7 check |
| `47f2a31` | Check of all phases |
| `9e902ad` | BACKEND API docs: every answer |
| `27c20cd` | BACKEND G21 One friend request between two people |
| `f63b10f` | BACKEND G18 Emails whatever the capitals |
| `ed0c243` | BACKEND G17 Register when the mail server is off |
| `0cb7d16` | BACKEND G22 Music search says when Deezer is down |
| `89c8c6c` | BACKEND G25 Only friends in a playlist or an event |
| `e4aebea` | BACKEND G19 A new password ends every login |
| `041dc40` | BACKEND G20 Limits of a profile |
| `89a7d5c` | BACKEND C7 Exact versions of the packages |
| `20ef809` | BACKEND C2 Remove the old web player |
| `d2db3ff` | Backend check report |
| `e102f6e` | MAKE Global up and down for the backend and the phone |
| `ca25f8b` | BACKEND G27 The app waits for the link of the email |
| `c5884f0` | APP D6 The Verify email page waits for the link |
| `6540396` | MAKE The phone starts again after a crash |
| `d8e5808` | APP D6 The app shows Email verified before Home |
| `d199a8a` | BACKEND 8.1 The profile photo: upload, storage and the address in every answer |
| `6eaf9f4` | APP 8.2 The profile photo, the data: picker, upload and remove |
| `63aae4e` | APP 8.3 Edit profile: change the photo |
| `2f72466` | APP 8.4 The picture in the header opens a profile |
| `897c25a` | APP 8.5 Hosts and curators are links to their profile |
| `79ee232` | APP 8.6 Members, songs and devices are links to their profile |
| `876ec2e` | 8.7 Phase 8 check |
| `472d8b0` | BACKEND 8.8 The photo, safer after the security review |
| (had l-commit) | INFRA C8 The database, Redis and Mailhog only on this computer |

---

## Check dyal subject, group 1 (2026-11-18)

Drna check kamel dyal l-project m3a `en.subject.pdf` (version 6) w m3a correction sheet. L-mandatory khasso ykoun **perfect**,
sinon l-bonus ma-kayt7sebch. Group 1 howa li t-sla7 f l-code w f l-docs:

- **Link Google (V.1, mandatory).** L-bouton *Link* f Settings kan `() {}`, ya3ni ma-kaydir walou. **Daba**
  `LinkedAccountsController` kay9ra `GET auth/me/` (ghir ila l-user dakhel) bach y3ref wach Google mrbout, w kayrbet Google b nfs
  `POST auth/social/` dyal login, walakin **m3a** token dyal l-user: l-backend kay3ref bli hada link machi login. F telifoun katt7ell
  window dyal Google; f web, l-card kat-wri l-bouton li Google kayrsmo (*Continue with Google*), 7it f web ghir hadak li y9der
  ybda sign-in. Mli kayrbet, l-card katgoul *Linked* w t7tha l-email **dyal Google account** (l-backend wla kay7fdo f
  `SocialAccount.email`). Ila Google account mrbout b compte akhor: refus w message.
- **Playlist kat-tsme3 w hiya kat-tbddel (correction sheet).** Qbel, l-player kan kaykhod copy dyal l-lista mli tdghat play. **Daba**
  l-player kay3ref men ina playlist jat l-queue (`queuePlaylistId`) w kaytb3ha (`followQueue`): song li khddama ma-katt9ta3ch, song
  li t7errkat kat-b9a f blasstha f queue, song li t7ydat kat-kmml 7ta l-lakher dyalha w mn b3d katji li khdat blasstha. W l-socket
  dyal playlist kayb9a m7loul ma dam l-music dyalha khddama, 7ta ila sdditi l-editor.
- **Logs dyal kol action (V.6).** L-backend kan kaysjjel ghir l-calls dyal API. Walakin player kaykhdem f telifoun bo7do: play, pause,
  next ma-kan-dirou 7ta call. **Daba** l-app katsifthom l `POST /api/logs/ {action, detail}` (`ActionLog`), w l-middleware kaykteb
  row b 3 headers b7al ay call. Ma-kantsjjlouch b niya: nihayat song (l-user ma-dar walou), command dyal sa7eb (call dyalo
  mtsjjel), w l-clock dyal room. F tests, l-log "quiet" (`test/flutter_test_config.dart`) bach ta test ma ysift request.
- **WebSockets documentés (V.4).** Swagger kaywri ghir HTTP; daba l-text li f l-fo9 dyal `/api/docs/` kaychr7 4 sockets b ga3 l-messages
  w close codes. Test kayfail ila socket jdid ma-tktebch.
- **Smiyat dyal API b qa3ida wa7da.** `accept_invite/` wlat `accept-invite/` (b `-` b7al l-b9iya), w kol id 3ndo smiya dyalo
  (`{event_id}`, `{playlist_id}`...). Test kay-checki ga3 l-addresses.
- **`make fclean` / `make re`** kanou kaydiro `docker system prune -af` (kaymse7 ga3 Docker dyal l-pc!). Daba ghir dyal had l-project.
- **`make up`** f pc ma-fihch phone smito `musicroom_pixel` kayst3ml awel phone Android li kayn, w ila ma-kayn 7ta wa7ed kaygoul kifach
  tdir wa7ed (wla `make web`).
- **Jadwal dyal l-akhtar (V.6)** f `DEFENSE.md`: kol khatar, chno kay7mina daba, w chno kayzid server 7a9i9i.

L-check: 600 test dyal backend f container (PostgreSQL), tests dyal l-app dyal kol joz' tbddel (process wa7d), format w analyze.

**Ba9i (machi f group 1):** load test b 3 services (khasso run t9il 3la Mac), Android client dyal Google (SHA-1) ila demo f telifoun,
w docs li ghir team y9der yktebhom: chkoun dar chno (roles), tests m3a users, w section dyal AI.

## L-7ajat li mazal khassha 9rar dyalk

| # | Sou2al | Fin kayn |
|---|---|---|
| C2 | ~~`backend/player.html` mazal f git: n7aydouh awla nkhalliwh?~~ **Tkrrer (28/10): t7ayed** (w `/player/` m3ah) | `plan.md` part 7 |
| C3 | `make fclean` w `make re` kay-7aydo **kol data dyal Docker**: n-sle7ouhom? | `plan.md` part 7 |
| C6 | ~~Password dyal DB f `docker-compose.yml` w `SECRET_KEY` l-default f `settings.py`: n-7aydouhom (Phase 6.8)?~~ **Tsl7 f 6.8** | `plan.md` part 7 |
| — | Les erreurs w les warnings f theme teal **kaybanu b7al info** (couleurs gar9in). N-zido `status/error` f Figma? | `plan.md` 4.3 |
| — | L-11 frames l-asliya f Figma **bla text style**. N-7awlohom l styles? | `plan.md` 4.6 |
| — | Pills l-khdr (Live / Public): **couleur dyalhom tabta** (hard-coded), machi variable | `plan.md` 4.6 |
| D1 | Audio f live room: kol telefon kay-khdem preview dyal 30s men Deezer? | `plan.md` |
| D2 | ~~Google lowel w Facebook tani?~~ **Tkrrer (22/10): Google bohdou**, l-app ma-3ndhach Facebook | `plan.md` |
| D3 | ~~Delegation (service 3): n-khelliwha mor?~~ **Tkrrer (28/10): la, tbnat f Phase 7** | `plan.md` |
| — | **Push** l GitHub: imta? | — |
| — | Backend: ila header tal (> 50 / 100 / 50 7arf) l-log kayduz **bla ma ybayyen**. N-sle7ou l-backend (step [BACKEND])? | `plan.md` 2.6 |
| — | Figma ma fihch pill dyal "Can't reach the server". N-zidouha f Figma? | `plan.md` 4.6 |
| 0.10 | L-install kan kbir (~17 GB f l-home, machi ~3 GB): wach n7aydou chi 7aja (mataln `snapshots` ~2.5 GB)? | `plan.md` 2.5 |
| D4 | App dyal **release**: wach n-mn3o `http://` (ghir `https://`)? Daba kat-9bl joj. (Kan-qtarah: iyeh; walakin hadchi kay-7bss l-app dyal release 3la backend local b `http://`, donc ma-bddeltch walou bla jawabk. Register w Log in joj kay-siftou password.) | `plan.md` (Phase 0 check report) |
| — | iOS: ma zdnach l-exception dyal App Transport Security (khassna Mac bach n-jerrbouha) | `plan.md` 2.5 |
| — | App release msign b l-clé dyal debug, w page "Not found" mazal default dyal go_router: Phase 6 | `plan.md` 3.5 |
| — | 8 fichiers dyal `.claude/skills/figma` mchaw l Trash: n-rj3ouhom? | — |
| 1.5 | L-**titles** (Plus Jakarta Sans) kaybano **b 1 pixel o3la** men Figma (l-font dyal l-app 3ndha metrics okhra). N-sle7ouha (font dyal Google wla n-nzzlou l-Title styles) wla n-khlliwha? | `plan.md` 4.6 |
| G17 | ~~**[BACKEND]** `POST auth/register/` kay-sna3 l-compte w mor-ha kay-sift l-email: ila Mailhog mtfi → **500** w l-compte **deja kayn** (mor-ha "already exists"). N-sle7ouh (qbd ghalat l-mail wla `transaction.atomic()`)?~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G17*) | `plan.md` 7 (G17) |
| G18 | ~~**[BACKEND]** L-email ma-kaytqarnch b l-7orouf l-kbar/s-sghar: `ALICE@42.fr` kayt-sna3 ka compte jdid, `alice@42.FR` kay-dir 500, w l-login 7arf b 7arf. N-sle7ouh (kolchi b 7orouf sghar + unique 3la `Lower(email)`)? L-app daba kat-sift dima 7orouf sghar.~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G18*) | `plan.md` 7 (G18) |
| G19 | ~~**[BACKEND]** Mli kat-bddl l-password (Change password wla Reset), l-backend **ma-kay-7bs 7ta login okhr**: dak t-telifoun li tsraq mazal dakhel (jarrabt f 2.3: `refresh` b token 9dim kay3ti 200). Ma-kayn 7ta 7add l-calls 3la `change-password`. N-sle7ouh (blacklist l kol l-tokens + throttle)?~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G19*) | `plan.md` 7 (G19) |
| G20 | ~~**[BACKEND]** `PATCH users/me/` ma-kaychecki-ch bzaf: `music_preferences` kay-9bel string, ar9am, objet wla 100 genre; `avatar_url` kay-9bel `ftp://`; l-3 ktaba kay-9blo 10 000 7arf. L-app kat-7mi rassha (kat-nddaf, kat-sift ghir s7i7, w kat-wqqef l-public bio f 300). N-sle7ou l-backend?~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G20*) | `plan.md` G20 |
| G21 | ~~**[BACKEND]** `POST users/friendships/` 2 mrat l nfs l-chakhs = **500** (`IntegrityError`), w l-ittijah l-akhor ma-t-checkach (Bob sifet talab l Alice w homa sdaqa → **201**). N-sle7ou (n-qelbo 3la row bin joj f ay ittijah, 400 m3a jomla, w test)? L-app daba ma-kat-siftha-ch.~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G21*) | `plan.md` 7 (G21) |
| G22 | ~~**[BACKEND]** `GET music/search/`: ila Deezer tfa/kharej kay-jawb `200` b lista khawya (l-app katgol "No songs found"); `limit=3.5` wla `abc` = **500**; w l-links dyal preview kay-mchiw mor ~3 sa3at. N-sle7ou (502 m3a jomla, `limit` 1 → 50, w 400)?~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend G22*) | `plan.md` 7 (G22) |
| 2.10 | Mli kat-dghet s-sahm w 3ndk tbdilat ma-tsifthach, **kayt-m7aw bla so2al** (Figma ma-fihch "Discard changes?"). N-zido so2al? | `plan.md` 4.6 |
| 2.5 | **Link Google** tfat: l-backend ma-3ndouch Google sign-in mfa3el. Mli y-khdem, n-rj3ou l 2.5 (l-bouton "Link" f Settings w l-carte "Linked"). | `plan.md` 2.5 |
| C7 | ~~**[BACKEND]** `requirements.txt` ma-3ndouch versions m7ddda (`>=`): mli l-image tbni mn jdid, kay-jib **a7dath** versions (wqe3 f 23/10/2026). N-thabbtou l-versions (`pip freeze`) 9bl l-demo?~~ **Tkrrer (28/10): tsl7 b OK dyalek** (chof section *Backend C7*) | `plan.md` 7 (C7) |
| 1.20 | **Google Cloud**: khassk tssawb project w **client ID (web)** w t-jerreb l-bouton dyal Google f Chrome b compte dyalek (l-khatawat f `plan.md` 5.1). Mor-ha n9dro n-zidou **Android** (SHA-1) w **n-sle7ou G7** (l-backend ychouf wach l-token dyal l-app dyalna). Mor l-jarraba, dghet **Settings > Log out** w l-bouton dyal Google mra okhra: Google khassou ys2lk ina compte (sign-out dyal 2.2: ma-jarrebnahch). | `plan.md` 5.1 |
| 1.21 | L-**emulator kay-t-crashi** mn wa9t l-wa9t (signal 11 f l-code dyal l-GPU). Ila kaytkarrar 3ndk, 9ol liya w njerrbou `Vulkan = off` (`plan.md` 2.5). Mn daba **`make mobile-run-phone`** howa l-amr bach t-chouf l-app f t-telifoun. | `plan.md` 2.5 |

---

## Glossaire (9amous sghir)

| Kelma | Ma3na b Darija |
|---|---|
| **widget** | 7aja f l-écran (text, bouton, page...). L-app kolha widgets f ba3d. |
| **build** | l-fonction dyal widget li kat-9ol "kifach kan-ban". Flutter kay-nadiha. |
| **const** | 9ima li ma ghadi tbddel abadan (Flutter kay-st3mlha b sra3a). |
| **getter** | 7aja kat-tt7sab men jdid kol mra (b7al fonction bla `()`). |
| **State** | l-7ala (data) li kat-tbddel w kat-khlli l-écran y3awd yt-rsm. |
| **Provider (Riverpod)** | sanduq dyal 9ima; l-widgets kay-chofouha w kay3awdo rsm ila tbddlat. |
| **async / await** | "stenna" chi 7aja bti2a bla ma t-jmd l-app. |
| **route / router** | l-adresse (`/events`) w chkon l-page lli katdkhol lih. |
| **asset** | fichier dyal l-app li machi code (font, icon, tswira). |
| **pubspec.yaml** | l-fichier li kay9ol l-Flutter: smiyat l-app, les packages, les assets. |
| **package** | code jahz men nass okhrin (go_router, flutter_svg...). |
| **test / testWidgets** | code li kay-tchecki bli l-code l-akhor khddam sa7i7. |
| **flutter analyze** | kay9ra l-code w kay-qoul wach kayn ghalat awla qawa3id ma mtbou3ach. |
| **hot reload (`r`)** | kay-tbddel l-code f Chrome f tawani bla ma y-khssr l-état. |
| **hot restart (`R`)** | kay3awd kaylanci l-app men l-awal (walakin ma kay-tsjjelch plugins jdad: khass twqqaf `flutter run` w t3awd tlanci). |
| **commit** | "nqta" f l-historique dyal git: tswira dyal l-code f dak l-wa9t m3a smiya. |
| **branch** | khit mouwazi dyal l-commits. |
| **rollback** | rje3 l l-7ala l-9dima (l-code li kteb tmsa7). |
| **merge / fast-forward** | tjm3 branch m3a branch; fast-forward = main kayrfa3 ghir l l-commits l-jdad. |
| **push** | tssift l-commits l GitHub. |
| **`.env`** | fichier fih l-secrets w settings dyal l-machine. Ma kayt-commitach. |
| **API** | l-bab li kat-kellem bih l-app l-backend (requests HTTP). |
| **localStorage** | blasa f Chrome fin kay7fd l-site data sghira, **l kol adresse+port**. |
| **SVG** | tswira vectoriel (icons) li ma kaykhsr-ch jawda mli kat-kbr. |
| **Figma variable** | smiya l-couleur (`surface/card`) li kay-3awn bach design w code ykounu nfs chi. |
| **header** | stor sghar li kayms7bo m3a request HTTP (`X-App-Version: 0.1.0`). |
| **Dio** | package dyal Flutter li kay-dir HTTP calls. |
| **CORS** | qa3ida dyal browser: l-site ma ykellemch server akhor ila ma 9bel-ch had l-server. |
| **AuditLog** | table f backend fin kayt-sjjl kol action (platform, device, version...). |
| **fake** | 7aja mzeyyfa f test (chbaka, settings...) bach ma nst3mlouch l-vrai. |
| **emulator / AVD** | telefon Android virtuel li kaykhdem f window f kompyuter; AVD = fichier l-i3dadat dyalo. |
| **Android SDK / adb** | l-adawat dyal Android; `adb` = commande bach tkellem telefon (install, screenshot, logs). |
| **`10.0.2.2`** | l-adresse dyal kompyuter men dakhel l-emulator. |
| **cleartext** | traffic `http://` bla chiffrement; Android kay-mna3o b default (`usesCleartextTraffic`). |
| **manifest** | `AndroidManifest.xml`: fichier li kay9ol l-Android chno hiya l-app (permissions, page l-lowla...). |
| **debug / release** | build dyal development (hot reload) / build li kayt-nchr. |
| **Gradle / JDK** | l-outil li kay-build l-app dyal Android / Java li kay-khdem bih. |
| **GPU mode (`host`)** | kifach l-emulator kay-rsem l-écran: b l-carte graphique dyal kompyuter (`host`) wla b software. |
| **R8 / minify** | outil f build release li kay-sghr w kay-bddl smiyat l-code Java/Kotlin; kay9der y-khrb plugins. |
| **JNI** | tari9a bach Dart ynadi code Java/Kotlin b smiyto l-aslia. |
| **release vs debug** | build li kayt-nchr vs build dyal development; khass tjerreb joj. |
| **accessibility tree** | chajara dyal l-écran (text w boutons m3a blasathom) li Flutter kay-sna3; l-test kay9ra menha. |
| **sigma / blur** | l-3ard dyal l-flou dyal shadow: Figma = blur ÷ 2; Flutter = `0.57735 × blurRadius + 0.5`. |
| **OOM killer** | Linux kay-qtl process mli l-RAM kaysaly. |
| **coverage** | ch7al men stor dyal l-code kat-tlanca l-tests. |
| **exception / `try` / `catch`** | ghalat li kat-tra f l-code w kat-twqqaf l-khdma 7ta chi wa7ed ya-chd-ha b `catch`. |
| **enum** | liste dyal khiyarat mohaddada (mataln no3 dyal l-mochkil). |
| **status code** | raqm dyal jawab l-server (200, 400, 401, 403, 404, 500...). |
| **body** | l-text li kayjib l-server f l-jawab (JSON wla HTML). |
| **WidgetState / WidgetStatesController** | l-7alat dyal bouton (pressed, hovered, focused, disabled) w l-9ayyed li kay-7fedhom. |
| **FilledButton** | l-bouton Material mamlou2 li Flutter kay-3tik; n7na kan-bddlo l-look. |
| **spinner** | dayira li kat-dour mli kay-kayn chi 7aja kat-t7ml (`CircularProgressIndicator`). |
| **Opacity** | kat-khlli widget chfaf b raqm (0.4 = 40%). |
| **TextField / controller / FocusNode** | l-champ fin kayktb l-user / li kay7fed l-text / li kay9ol wach fih l-cursor. |
| **hint / helper / error** | text rmadi f l-champ khawi / text sghir te7t / ghalat te7t. |
| **obscureText** | kay-khbbi l-text b ••••. |
| **Semantics** | ma3lomat l-screen reader (smiya, "bouton"...). |
| **IconButton / Tooltip** | bouton sghir b icon / kelma sghira kat-ban 3la l-widget (w smiya l-screen reader). |
| **ellipsis (`…`)** | l-text twil bzaf kay-sali b `…` (`TextOverflow.ellipsis`). |
| **`mainAxisSize.min`** | `Column`/`Row` kayakhud ghir l-7ajm li y7taj. |
| **liveRegion** | l-screen reader kay9ra l-widget mli kayban wla kay-tbddel (b7al banner). |
| **`Text.rich` / `TextSpan`** | text fih qita3 b styles mkhtalfin (mataln "room" italic w cyan). |
| **`SingleChildScrollView`** | kaykhlli l-page tscrolli ila kanet kbira 3la l-écran. |
| **ascent / descent** | l-3ali li kat-akhud l-font fo9 w te7t l-7arf (men fichier dyal l-font); kay-7ddo fin kay9of l-7arf f satr. |
| **validation / rule** | 9a3ida kat-chof l-text w kat-qoul "mzyan" (`null`) wla "ghalat" (jomla). |
| **StatefulWidget / State** | widget kay7fed 7ala (data) li kat-tbddel (hna: l-text dyal l-champat w "khrj men l-champ"). |
| **`FocusNode` listener** | kay-n9ol l-code mli l-cursor kaydkhl wla kaykhrj men champ. |
| **`onPressed: null`** | l-bouton **mtfi** (b l-look dyalna: 40%). |
| **transaction** | groupe dyal 3amaliyat f DB li kay-nj7o kollhom wla kay-rj3o kollhom. |
| **repository** | class fiha l-calls l-backend dyal chi mawdou3 (`AuthRepository`), bach l-pages ma ykellmouch Dio. |
| **`Completer`** | "3ahd" f test: l-fake backend kay-stenna hta n9ol lih "jawb daba". |
| **query parameter** | l-9ima f l-adresse mor `?` (`/verify-email?email=...`). |
| **`go` vs `push`** | `go` kay-bddel l-page; `push` kayzid page foq l-9dima. |
| **`ConsumerStatefulWidget`** | `StatefulWidget` li y9der y9ra providers b `ref`. |
| **IntegrityError** | l-DB kat-9ol "had l-9ima deja kayna" (unique). |
| **kssr 3la qasd (mutation)** | nbddlo l-code b ghalat 3la qasd w nchoufo wach l-tests kaytfshlo. |
| **`autofocus`** | l-cursor f l-champ mli kat-fta7 l-page. |
| **clipboard** | l-blasa dyal l-systeme fin kayt-7fed l-text li copiti (copier/coller). |
| **`assert`** | chart f code li kat-fshl l-app (f debug) ila ma t-7a99a9ch. |
| **secure storage** | blasa f telifoun fin kayt-7fdo l-asrar mchffra (Keystore / Keychain). |
| **token** | 9ima sirriya li kat-3ti l-7a9 (access: kol call, 60 min; refresh: 7 iyam). |
| **notifier / `AsyncNotifier`** | objet kay7fed 9ima w kay-bddelha; async = ma-jahzach f tawa. |
| **`AsyncLoading` / `AsyncData`** | l-7alat dyal 9ima async (kat-t7ml / jahza). |
| **`ProviderContainer`** | s-sandouq li fih l-providers (Riverpod); `UncontrolledProviderScope` kay-3tih l l-app. |
| **timeout** | l-wa9t l-a9sa li kan-stennaw. |
| **plugin** | package fih code dyal Android/iOS (khass `q` w `make mobile-run` mor ma tzad). |
| **logcat** | l-log dyal Android (`adb logcat`). |
| **`Timer.periodic`** | timer li kay-khdem kol mouda (hna kol tanya) w kay-nqs l-3dad. |
| **`mounted`** | wach l-page mazal 7aya (9bel ma nst3mlo `ref` / `context` mor `await`). |
| **`localStorage`** | blasa f l-browser li kay7fed data sghira dyal l-site. |
| **`aria-disabled`** | 3alama f l-accessibility tree: l-bouton mtfi. |
| **`TapGestureRecognizer`** | kay-sm3 tap 3la juz2 men text (l-link). |
| **profile build** | build `--profile` (b7al release walakin `kReleaseMode` = false) bach nchoufo f Chrome l-7ajat dyal debug. |
| **`kReleaseMode`** | `true` f release: kan-st3mlouha bach nkhbbiw l-7ajat dyal debug. |
| **`emailNotVerified`** | no3 mochkil: l-password s7i7 walakin l-email ma-t-verifach. |
| **`FormInput`** | sandouq sghir li fih controller + focus + 9a3ida dyal champ. |
| **interceptor** | mosa3ed li kay-chouf kol call dyal Dio (9bel / mor / mli kat-fshl). |
| **rotation (refresh token)** | l-backend kay-7bs l-refresh token mn awel isti3mal w kay3ti jdid. |
| **single-flight** | bzaf dyal calls kay-stennaw refresh wa7ed bla ma ydiro bzaf. |
| **splash** | l-page dyal l-bdaya (logo) li kat-bqa hta l-app t3ref wach l-user dakhel. |
| **route guard** | 9a3ida li katqol wach l-user y9der yfta7 had l-page wla la, w fin ymchi. |
| **redirect** | f go_router: fonction kat-bddel l-adresse 9bel ma tban l-page. |
| **placeholder** | page mo2a99ata li kat-bqa hta ntbddlouha b l-page l-7a9i9iya. |
| **user enumeration** | hajoum: l-mouhajim kayjarreb emails bach y3ref chkon 3ndou compte. L-7all: dima nfs jawab. |
| **`PageIntroduction`** | widget mchtarak: titre (b kelma italic cyan) + jomla te7tou (optional). |
| **clipboard** | l-blasa dyal telifoun li kaykhzzen fiha dak li copiti (3la 7ssab "Paste"). |
| **code mra wa7da (single-use)** | l-backend kaymsa7 l-code mor ma-ystkhdm, donc ma-kaykhdemch tani. |
| **dev token** | token mzywr li l-backend kay9blo ghir mli `DEBUG=True`, bach nbniw bla Google Cloud. |
| **snack bar** | message sghir kayban f te7t l-ecran w kaytm7a b rassou. |
| **rate limit (throttling)** | 7add 3la 3dad l-calls f modda mo7adda (hna: 5 logins f d-d9i9a). Fo9ou, l-backend kayrdd 429. |
| **429** | code dyal HTTP "Too Many Requests": bzaf dyal tries, tsna chwiya. |
| **cache** | dakira sri3a (hna Redis) fiha l-counters dyal l-7add. |
| **proxy** | server wast bin l-user w l-backend (Caddy wla Nginx f production). |
| **ID token** | token (JWT) li Google kay3ti l-app mli l-user kaykhtar compte; l-backend kay-t2akkad mnnou m3a Google. |
| **AVD** | smiyt t-telifoun virtuel (`musicroom_pixel`). |
| **core dump** | fichier kbir kaykhdmou Linux mli chi programme kay-crashi (`coredumpctl list`). |
| **client ID** | smiya dyal l-app dyalna 3and Google (kat-t3mel f Google Cloud, kat-tsala b `.apps.googleusercontent.com`). Machi secret. |
| **OAuth consent screen** | l-page f Google Cloud fin kat-3ti smiyt l-app w chkoun y9dr yst3mlha (Test users). |
| **plugin (google_sign_in)** | package fih code dyal Android/iOS/web (machi ghir Dart), 3la hadchi khassk tdir `q` w t3awd `make mobile-run`. |
| **hero card** | l-carte kbira dyal tswira f foug l-page. |
| **voile (scrim)** | tbaqa dyal lon 3la tswira bach l-ktaba tban mzyan. |
| **blend mode (overlay)** | tari9a bach 2 alwan yt7ddo; overlay kat-khelli l-tswira dakna. |
| **zjaj (frosted glass / blur)** | khalfia mdababa mn wra l-pill. |
| **black list (blacklist)** | lista dyal tokens li l-backend ma-ba9ich y9blhom: mor **Log out** l-refresh token kayt7ett fiha, w ma-ymkn l-7ad ysna3 bih access token jdid. |
| **retry automatique (Riverpod 3)** | provider li fshl kayt-3awd bidou (10 mrrat, b wa9t kay-zid). Hna mtfi, bach l-user ychouf l-mochkil f l7ina. |
| **masked email** | email b wast mkhbba (`a***@42.fr`). |
| **layer (tbqa)** | wa7da mn l-3 tbaqat dyal l-profile (public, friends only, private). |
| **pill (l-pill)** | label sghir mdawr (b icon w ktaba), b7al "Friends Only". |
| **placeholder / sample data** | ma3loumat mzywra (dyal Figma) li kat-t3awd mor-ha b l-7a9i9iya (hna: smiya "Maya Lin" f Profile hta 2.8). |
| **hug (`shrinkWrap`)** | l-element kaybqa b 7jm dyal l-contenu bark. |
| **tap target** | l-mnta9a li kat-tssta9bal l-sbe3; Material kay-7ettha 48 px 3la telifoun. |
| **serializer** | class li kat-7wwel objet dyal DB l JSON (hna l-user f `auth/me/`). |
| **`SerializerMethodField`** | champ f l-JSON li l-9ima dyalo katt7seb b fonction (`get_linked_providers`). |
| **mutant** | kssra 3la qasd f l-code li kan-jarbo bach nchoufo wach l-tests kaytfshlo. |
| **bottom sheet** | l-ecran li kaytl3 mn te7t w kayt-7ett foug l-page (b7al Change password). |
| **dimmed (overlay/dimmed)** | l-page li mn wra l-sheet kat-bqa mdlma (60% mn lon dyal l-page). |
| **`PopScope`** | kay-9ol l-Flutter wach had l-page / sheet y9dr ytsed b sahm wla back dyal telifoun. |
| **min height / hug** | l-sheet kaybqa b tool dyal l-contenu walakin ma-ykounch a9all mn 644 px. |
| **best effort** | n-jerrbo, w ila ma-tsala7ch ma-n-wa9fo-ch l-khidma (b7al sign-out dyal Google f Log out). |
| **text area** | champ b bzaf d-stoura (Public bio), kaykber m3a l-ktaba (3 → 6 stoura). |
| **locked field (`isLocked`)** | champ kay-wri l-9ima walakin ma-kayt-bdl-ch (l-email f Edit profile). |
| **dashed line** | khat mkoun mn dashes w fra8at (4 px w 4 px). |
| **`SafeArea`** | kay-khlli l-contenu b3id 3la l-notch w 3la l-khat dyal l-home dyal telifoun. |
| **mutant li ma-kay-bddl walou** | kssra f l-code li l-app kat-bqa kat-khdem b7al-ha: hadi 3alama bli s-stoura zayda w kan-7aydouha. |
| **stub (`() {}`)** | action khawya, bach l-bouton y-ban mfa3al 7ta l-khdma t-ji. |
| **`PATCH`** | request li kay-bddl ghir l-chamoup li 3titi (mashi l-profile kamel). |
| **build counter** | 3adad kay-zid mli provider kayt-bna mn jdid: call 9dim kay-3ref bli jawabo ma-3ndo-ch blasa. |
| **`ref.mounted`** | kay-9ol wach provider mazal kayn; ma-kay-9olch wach tbna mn jdid (hadchi howa l-bug li l9ina). |
| **debounce** | tssna chwiya (400 ms) mor akhir 7arf qbel ma-t-bda l-search. |
| **`NowPlayingPage`** | l-page `/player`: kat-9ra l-player w kat-3ti l-`NowPlayingView` l-arqam w ach kay-dir kol bouton. |
| **`NowPlayingView`** | l-page kbira dyal l-player: kat-rsem ghir, w l-page li t-3emmr-ha t3ti-ha l-arqam. Joz' bla callback ma-kayban-ch. |
| **`MiniPlayerBar`** | l-widget li kayrsem l-card sghir foq l-tabs mli kayn track f l-player. |
| **`PlayStatus`** | l-7ala dyal player: `idle` (walou), `loading`, `playing`, `paused`. |
| **`AddOutcome`** | jawab dyal "zid ghnya": `added` (tzadat) wla `alreadyQueued` (kant deja). |
| **stale answer** | jawab dyal call 9dim li wsl mor call jdid; kan-m7iwh bach ma-yt-ghllt-ch l-ecran. |
| **`Relation`** | kifach nta m3a chakhs: ma-kayn walou, sdaqa, sifti-lo, wla howa sifet-lk. |
| **`clearable`** | l-box 3ndha x sghir li kay-mseh l-ktaba. |
| **`topGap`** | kayn f `showAppBottomSheet`: l-sheet ma-kay-tl3ch 3la men l-chacha - 100 px. |
| **`push` / `pop`** | `push` kay-zid page foq l-9dima, `pop` (l-arrow) kay-rja3 l-9dima b nfs l-7ala dyalha. |
| **`autoDispose`** | provider kay-tm7a mli ma-b9a hta wa7ed kay-chouf-o (l-page tsddat), w kay-t9ra mn jdid mli kat-t7ell. |
| **`IntegrityError`** | DB kat-refuza row li kat-khalef 9ay3ida (b7al unique); mli l-backend ma-kay-9bdhach, kay-jib 500. |
