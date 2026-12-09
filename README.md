# Sky Dash

An endless auto-runner platformer in a single HTML file. Run forever, it only gets harder.

## Play

Open `index.html` in any modern browser — no build step or server needed.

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

  | Rarity | Power-up | What it does |
  |---|---|---|
  | Common (55%) | 🧲 Coin Magnet | pulls nearby coins to you for 9 s |
  | Rare (30%) | 🛡️ Shield | blocks one hit, or bounces you back out of a pit (up to 15 s) |
  | Epic (12%) | ⭐ Super Star | 6 s of invincibility, smashing monsters you touch |
  | **ULTRA RARE (3%)** | 🚀 **Jetpack** | flies you automatically up to the next layer of the atmosphere: invincible, coins fly to you. You drop back in with a shield for a safe landing |

  The jetpack is about 1 in every 250 platforms, so most runs won't see one.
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
