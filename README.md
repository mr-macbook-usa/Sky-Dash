# Sky Dash

An endless auto-runner platformer in a single HTML file. Run forever, it only gets harder.

## Play

Open `index.html` in any modern browser — no build step or server needed.

## Handheld version (Anbernic RG35XX Pro / PortMaster)

An offline copy of the game for handhelds lives in [`handheld/`](handheld/). It has the full game, all 117 skins, the shop, trophies and the Daily Challenge, with saves on the device. Download [`handheld/SkyDash.zip`](handheld/SkyDash.zip) and follow the steps in [`handheld/README.md`](handheld/README.md).

## Controls

- **Space / ↑ / W / tap** — jump (hold for a higher jump)
- **Jump again in mid-air** — double-jump
- **P / Esc** — pause
- **M** — mute
- **← / →** — switch between the skins you own (menu and game-over screens)

## Features

- Procedurally generated platforms that get faster and harder with distance
- Moving platforms, crumbling platforms, spikes and spinning saws
- Monsters: red horned walkers patrol platforms and purple bats hover at jump height. Dodge them, or land on top to stomp them for +25 points
- Glowing power-ups float above platforms. Hop to grab them. Rarer ones are rarer for a reason:

  | Rarity | Power-up | Drop chance | What it does |
  |---|---|---|---|
  | Common | 🧲 Coin Magnet | 16.5% | pulls nearby coins to you for 9 s |
  | Common | 🪙 Double Coins | 14.5% | every coin counts twice for 12 s |
  | Common | ⬆️ Super Jump | 12.6% | jumps go much higher for 10 s |
  | Rare | 🛡️ Shield | 17.5% | blocks one hit, or bounces you back out of a pit |
  | Rare | ⏱️ Slow-Mo | 11.6% | slows time for about 9 s |
  | Rare | 🔽 Shrink | 9.7% | tiny you, tiny hitbox, for 9 s |
  | Epic | ⭐ Super Star | 6.8% | 6 s of invincibility, smashing monsters you touch |
  | Epic | 💰 Gold Rush | 4.9% | a shower of 40 coins ahead of you |
  | **ULTRA RARE** | 🚀 **Jetpack** | **3%** (10% wearing Sky Emperor) | flies you automatically up to the next layer of the atmosphere: invincible, coins fly to you. You drop back in with a shield |

  The jetpack drops about 1 time in 33 power-ups (1 in 10 with the Sky Emperor skin).
- Little spiky balls sit on platforms (and roll back and forth later on)
- Coins (worth 15 points each) and a saved best score
- New level every 1,000 ft, climbing through the real layers of the atmosphere (sped up). The HUD shows your real-world altitude:

  | Run distance | Layer | Real altitude | What you'll see |
  |---|---|---|---|
  | 0 ft | Troposphere | ground level | puffy clouds, birds, mountains |
  | 1,000 ft | High clouds | 6,500 ft | wispy ice-crystal cirrus |
  | 2,000 ft | Cruising altitude | 20,000 ft | airliners and contrails, a sea of clouds below |
  | 3,000 ft | Stratosphere | 45,000 ft | weather balloons, the Earth's curve, first stars |
  | 4,000 ft | Mesosphere | 160,000 ft | meteors burning up |
  | 5,000 ft | Thermosphere | 280,000 ft | auroras |
  | 6,000 ft | Space | 328,084 ft (100 km, the Kármán line) | black sky, steady stars |
  | 7,000 ft | Low Earth orbit | ~400 km | the space station passing over |
  | 8,000 ft+ | Deep space | | the Moon |

  The sky darkens smoothly as you climb, and gravity eases off gradually from cruising altitude (100%) to space (55%), so jumps get floatier. (Real gravity only drops about 3% by 100 km. Astronauts float because they're in orbit, not because gravity is gone. The game exaggerates it for fun.)
- **Skin shop.** Every coin you collect goes into a coin bank that's saved between runs. Spend it on skins in the shop. Skins you don't own yet show their real colours, faded:

  | Skin | Price |
  |------|-------|
  | Mochi | 40 |
  | Cactus | 80 |
  | Penguin | 120 |
  | Frog | 160 |
  | Tiger | 220 |
  | Panda | 300 |
  | Astro | 400 |
  | Magma | 500 |
  | Galaxy | 650 |
  | Prism (animated rainbow) | 900 |

- **100 collection skins**, priced from 🪙 10,000 to 🪙 1,000,000 in steps of 10,000, in ten collections of ten:

  | Collection | Price range | Skins |
  |---|---|---|
  | Fruit Stand | 10K–100K | Cherry, Lemon, Lime, Grape, Peach, Blueberry, Mango, Plum, Kiwi, Melon |
  | Kitty Club | 110K–200K | Tabby, Snowball, Midnight, Ginger, Smokey, Calico, Lilac, Minty, Cocoa, Biscuit |
  | Bunny Hop | 210K–300K | Cotton, Clover, Honey, Dusk, Rosy, Bluebell, Mocha, Frosty, Shadow Bun, Sunbeam |
  | Cool Crew | 310K–400K | Surfer, Skater, DJ, Rockstar, Breezy, Boss, Chill, Hype, Vibe, Shades |
  | Planet Parade | 410K–500K | Mercury, Venus, Mars, Jupiter, Saturn, Uranus, Neptune, Pluto, Luna, Sol |
  | Elementals | 510K–600K | Ember, Frostbite, Toxic, Voltage, Abyss, Venom, Inferno, Tide, Quake, Plasma |
  | Metal Works | 610K–700K | Copper, Bronze, Iron, Steel, Silver, Cobalt, Titanium, Chrome, Gold, Platinum |
  | Gem Vault | 710K–800K | Amethyst, Topaz, Garnet, Peridot, Aquamarine, Sapphire, Emerald, Ruby, Opal, Diamond |
  | Mythic Beasts | 810K–900K | Imp, Angel, Gremlin, Griffin, Pegasus, Kraken, Yeti, Minotaur, Pixie, Djinn |
  | Legends | 910K–1M | Phoenix, Dragon, Unicorn, Titan, Nebula, Aurora, Eclipse, Celestial, Infinity, **Sky Emperor** |

  **Sky Emperor** (🪙 1,000,000) has a perk: while you wear it, 10% of power-up drops are jetpacks instead of 3%.

- Distance skins, earned by the furthest distance you've ever reached:

  | Character | Unlocks at |
  |-----------|-----------|
  | Sunny     | start     |
  | Berry     | 1,000 ft  |
  | Sprout    | 2,000 ft  |
  | Shadow    | 3,000 ft  |
  | Bolt      | 5,000 ft  |
  | Comet     | 7,500 ft  |
  | Royal     | 10,000 ft |

## Accounts & saving

When you play Sky Dash as a claude.ai artifact while signed in, your claude.ai account **is** your game account: coins, owned skins, best distance, distance unlocks and your chosen skin are saved to a private per-player save that only you can read, so they follow you to any device. The menu shows **☁️ Signed in · progress saved to your account**.

Playing signed out, or from this repository's `index.html` directly, you're a **guest**: progress is kept in your browser's local storage on that device only. When a guest later opens the game signed in, their device progress is merged into the account (skins and records are kept from both sides; the newer save decides the coin balance).

**Switching accounts:** the game uses your claude.ai sign-in, so to play as someone else, sign out of claude.ai (or use a private window or another browser profile) and sign in with the other account. Each account keeps its own save. On a shared device, a different account never inherits the previous account's progress; it starts fresh, and the first account's progress returns when it signs back in.

## Leaderboard

Press **🏆 Leaderboard** on the main menu to see the top 50 best distances of everyone playing the claude.ai version. Your entry is highlighted. If you're outside the top 50, your own row is shown underneath. Your best is posted automatically whenever you beat it, along with your claude.ai name and picture. Use **Hide me from the leaderboard** to take your entry off; your best is still saved to your account. Only player ids and distances are stored; names are looked up live. Each player can only change their own entry, and the game's owner can remove entries.

## Competitive features

- **📅 Daily Challenge**: one course a day (by UTC date), built from the same random seed for every player, so everyone gets identical platforms, hazards, coins and power-ups. Skin perks are switched off there to keep it fair. Play it as often as you like; your best try counts.
- **7 leaderboards** (tabs on the 🏆 Leaderboards screen): All-time best score, Today's Daily Challenge, This week (resets every Monday, UTC), Most coins in one run, Most monsters stomped in one run, Most skins collected, Most trophies.
- **Rank tiers** from your best score: 🟤 Bronze → ⚪ Silver (1,000) → 🟡 Gold (2,500) → 💠 Platinum (5,000) → 💎 Diamond (8,000) → 🔮 Master (12,000) → 🌟 Legend (20,000). Shown on the menu and next to every name on the boards.
- **Rivals**: during a run the HUD shows the next player above you ("🎯 Next: Ben · 4,200, 312 to go"), and an **OVERTAKE!** banner pops up each time you pass someone.
- **Game-over results**: your all-time and daily rank (with ▲ places climbed), rank-ups, players overtaken and new trophies.
- **🏅 Trophies & stats**: 25 trophies (distance, coins, stomps, jetpack, shop, ranks, Podium, Champion, Daily Champion…) plus lifetime stats: runs, total distance, coins, stomps, jetpack rides, players overtaken.

Records and trophies are saved to your account and merged across devices. The leaderboards show your claude.ai name. You can hide yourself from every board at once.

## Players, handles & PINs

Several people can share one device (and one claude.ai account) with their own progress:

- The **👤 name / Switch player / Sign out** button at the top of the menu opens **Who's playing?**
- **+ New player**: choose a **handle** (2–16 letters, numbers, spaces, `_ . -`) and an optional **PIN** (4–12 characters). Each player has their own coins, skins, records, trophies and leaderboard entry, and their handle is what the leaderboards show.
- **🔑 Log in with handle & PIN** signs in to an existing player by typing their handle and PIN (or just tap the player in the list). Players sync across every device signed in to the same claude.ai account, so you can log in to yours anywhere.
- **🚪 Sign out** returns to the player list; nobody can play until a player is picked. Players with a PIN must enter it to sign in (5 wrong tries locks it for 30 seconds).
- **✏️ Edit** changes your handle, sets/changes/removes your PIN, or deletes the player and all their progress.
- Your existing progress becomes **Player 1**. Give it a handle in Edit; until then the boards show your claude.ai name.

The PIN is a light lock for people sharing a device, not bank-grade security: the game runs entirely in the browser with no server of its own. PINs are stored only as salted hashes in the account's private save, never as typed. Don't reuse a real password as your PIN. Players live inside the claude.ai account that created them; to reach a different claude.ai account's players, switch claude.ai accounts as described above.

## Real accounts on the web version (Firebase)

Outside claude.ai (for example on GitHub Pages) the game can use real accounts: players **create an account** or **log in** with a handle and password from any device, and **sign out** from the account screen. Passwords are checked by Firebase Authentication. The game never sees or stores them. Saves and leaderboards live in Cloud Firestore. Without a Firebase project the web version still works, saving on the device only.

Setup (one time):

1. Create a project at console.firebase.google.com (Google Analytics not needed).
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable.** Handles are turned into sign-in names like `kai@sky-dash.example`; no real email is used, so there is no "forgot password" email.
3. **Build → Firestore Database → Create database** (production mode), then paste the contents of [`firestore.rules`](firestore.rules) into the **Rules** tab and **Publish**.
4. **Project settings → Your apps → Web (`</>`)**: register an app and copy its `firebaseConfig` values into `FIREBASE_CONFIG` near the top of the script in `index.html`. These values are meant to be public; the rules protect the data.
5. Host it: GitHub repo **Settings → Pages → Deploy from a branch**, pick the branch and `/ (root)`. The game appears at `https://<user>.github.io/Sky-Dash/`.
