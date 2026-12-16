-- Game data, kept identical to the web version (index.html).
local D = {}

D.H = 540
D.GRAV, D.JUMP, D.DJUMP, D.MAXFALL, D.CUT = 2600, -880, -780, 1150, -380
D.LEVEL_FT = 1000

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function lerp(a, b, t) return a + (b - a) * t end
D.clamp, D.lerp = clamp, lerp
function D.meters(x) return math.max(0, math.floor(x / 40)) end
function D.diffAt(x) return clamp(D.meters(x) / 4000, 0, 1) end
function D.speedAt(x) local m = D.meters(x); return 300 + 260 * (1 - math.exp(-m / 1500)) + m * 0.01 end
function D.feet(x) return math.max(0, math.floor(x / 12)) end

-- the real atmosphere, sped up: each 1,000 ft of running climbs one layer
D.LAYERS = {
  {ft = 0,    name = 'Troposphere',       sub = 'Where all the weather happens',                 body = '#3d5a80', top = '#7bd389'},
  {ft = 1000, name = 'High clouds',       sub = 'Wispy cirrus clouds made of ice crystals',      body = '#4a6c8f', top = '#f2fbff'},
  {ft = 2000, name = 'Cruising altitude', sub = 'Passenger jets fly up here, around 35,000 ft',  body = '#3f5675', top = '#e6f0ff'},
  {ft = 3000, name = 'Stratosphere',      sub = 'The ozone layer · weather balloons drift here', body = '#2f3c5a', top = '#9fc4ff'},
  {ft = 4000, name = 'Mesosphere',        sub = 'Meteors burn up here as shooting stars',        body = '#2a2d45', top = '#c7b8ff'},
  {ft = 5000, name = 'Thermosphere',      sub = 'Auroras glow · the air is almost gone',         body = '#232a3d', top = '#7dffb0'},
  {ft = 6000, name = 'Space',             sub = 'You crossed the Kármán line, 100 km up!',       body = '#3b3f55', top = '#b9c0d9', space = true},
  {ft = 7000, name = 'Low Earth orbit',   sub = 'The space station circles about 400 km up',     body = '#454a60', top = '#d0d6e8', space = true},
  {ft = 8000, name = 'Deep space',        sub = 'Next stop: the Moon',                           body = '#3a3a46', top = '#d9d9e3', space = true},
}
function D.layerAt(ft) local l = D.LAYERS[1]; for _, L in ipairs(D.LAYERS) do if ft >= L.ft then l = L end end; return l end

local ALT = {{0, 0}, {1000, 6500}, {2000, 20000}, {3000, 45000}, {4000, 160000}, {5000, 280000}, {6000, 328084}, {7000, 1312000}}
function D.realAlt(ft)
  for i = 2, #ALT do
    if ft <= ALT[i][1] then
      local a0, b0, a1, b1 = ALT[i - 1][1], ALT[i - 1][2], ALT[i][1], ALT[i][2]
      return b0 + (b1 - b0) * (ft - a0) / (a1 - a0)
    end
  end
  local a0, b0, a1, b1 = ALT[#ALT - 1][1], ALT[#ALT - 1][2], ALT[#ALT][1], ALT[#ALT][2]
  return b1 + (ft - a1) * (b1 - b0) / (a1 - a0)
end
-- 1234567 -> "1,234,567"
function D.commas(n)
  n = math.floor(n + 0.5)
  local s = tostring(math.abs(n))
  local out = s:reverse():gsub('(%d%d%d)', '%1,'):reverse()
  if out:sub(1, 1) == ',' then out = out:sub(2) end
  return (n < 0 and '-' or '') .. out
end
function D.fmtAlt(a) return a >= 1e6 and string.format('%.2fM ft', a / 1e6) or D.commas(a) .. ' ft' end
function D.fmtC(n)
  if n >= 1e6 then return (n / 1e6) .. 'M' end
  if n >= 1e4 then return (n / 1e3) .. 'K' end
  return D.commas(n)
end
-- gravity eases off smoothly from cruising altitude up to space
function D.spaceAt(x) local t = clamp((D.feet(x) - 2000) / 4000, 0, 1); return t * t * (3 - 2 * t) end
function D.gravMul(s) return lerp(1, 0.55, s) end
function D.jumpMul(s) return lerp(1, 0.85, s) end

D.SKY = {{0, '#4fb7f5', '#c8efff'}, {1000, '#3f9fe6', '#bfe6fb'}, {2000, '#2a7fcf', '#a6d6f3'}, {3000, '#123f8a', '#5fa2dc'}, {4000, '#061a45', '#2d63a3'}, {5000, '#020a22', '#173763'}, {6000, '#000005', '#060c1e'}}

-- characters (unlock by furthest distance ever reached)
D.CHARS = {
  {name = 'Sunny',  ft = 0,     body = '#ffcc33', acc = 'band',    color = '#ff8a00', trail = '255,204,51'},
  {name = 'Berry',  ft = 1000,  body = '#ff7eb6', acc = 'bow',     color = '#e0457b', trail = '255,126,182'},
  {name = 'Sprout', ft = 2000,  body = '#7bd389', acc = 'leaf',    color = '#3f9e5a', trail = '123,211,137'},
  {name = 'Shadow', ft = 3000,  body = '#3a3f5c', acc = 'ninja',   color = '#e63946', trail = '130,140,190'},
  {name = 'Bolt',   ft = 5000,  body = '#b8c2d6', acc = 'antenna', color = '#4fd1c5', trail = '79,209,197', r = 5},
  {name = 'Comet',  ft = 7500,  body = '#6ec6ff', acc = 'star',    color = '#fff27a', trail = '150,220,255'},
  {name = 'Royal',  ft = 10000, body = '#9b6bff', acc = 'crown',   color = '#ffd23f', trail = '155,107,255'},
  -- shop skins, bought with banked coins
  {name = 'Mochi',   price = 40,  body = '#fff6f2', acc = 'cheeks',  color = '#ff9fb8', trail = '255,210,225'},
  {name = 'Cactus',  price = 80,  body = '#5fbf6b', acc = 'spines',  color = '#ff7eb6', trail = '95,191,107'},
  {name = 'Penguin', price = 120, body = '#2b3147', acc = 'penguin', color = '#ffa62b', trail = '200,210,230'},
  {name = 'Frog',    price = 160, body = '#8bd450', acc = 'frog',    color = '#3f8a2a', trail = '139,212,80', ey = -19},
  {name = 'Tiger',   price = 220, body = '#ff9f1c', acc = 'stripes', color = '#1d2340', trail = '255,159,28'},
  {name = 'Panda',   price = 300, body = '#f7f7f7', acc = 'panda',   color = '#1d2340', trail = '225,225,225'},
  {name = 'Astro',   price = 400, body = '#eef1f7', acc = 'helmet',  color = '#1d2b4f', trail = '200,220,255'},
  {name = 'Magma',   price = 500, body = '#2b1a1a', acc = 'lava',    color = '#ff7a1a', trail = '255,122,26'},
  {name = 'Galaxy',  price = 650, body = '#2a1650', acc = 'galaxy',  color = '#ff8fe0', trail = '170,120,255'},
  {name = 'Prism',   price = 900, body = '#ff5e5e', acc = 'rainbow', color = '#ffffff', trail = '255,255,255'},
}
-- 100 collection skins, priced 10,000 -> 1,000,000 coins in steps of 10,000
D.COLLECTIONS = {
  {name = 'Fruit Stand', acc = 'leaf', color = '#3f9e5a', items = {
    {'Cherry', '#e63946'}, {'Lemon', '#ffe14d'}, {'Lime', '#9be15d'}, {'Grape', '#8e5bd9'}, {'Peach', '#ffb38a'},
    {'Blueberry', '#4a6fe3'}, {'Mango', '#ffb000'}, {'Plum', '#7a2e6b'}, {'Kiwi', '#8bbf3f'}, {'Melon', '#ff7b7b'}}},
  {name = 'Kitty Club', acc = 'ears', color = '#ff9fb8', items = {
    {'Tabby', '#f2a65a'}, {'Snowball', '#f4f4f4'}, {'Midnight', '#2b2d42'}, {'Ginger', '#ff8c42'}, {'Smokey', '#8d99ae'},
    {'Calico', '#f6d6a8', {acc = {'ears', 'spots'}, color = '#ff8c42'}}, {'Lilac', '#c8a2c8'}, {'Minty', '#98e2c6'}, {'Cocoa', '#7b4b2a'}, {'Biscuit', '#e8c07d'}}},
  {name = 'Bunny Hop', acc = 'bunny', color = '#ffb3c7', items = {
    {'Cotton', '#ffffff'}, {'Clover', '#a8e6a1'}, {'Honey', '#f6c453'}, {'Dusk', '#6c5b9e'}, {'Rosy', '#ff8fab'},
    {'Bluebell', '#8ecae6'}, {'Mocha', '#a47551'}, {'Frosty', '#dff3ff'}, {'Shadow Bun', '#3a3a4a'}, {'Sunbeam', '#ffd23f'}}},
  {name = 'Cool Crew', acc = 'visor', color = '#1d2340', noEyes = true, items = {
    {'Surfer', '#3fb6ff'}, {'Skater', '#ff6b6b'}, {'DJ', '#a855f7'}, {'Rockstar', '#4b5563'}, {'Breezy', '#5eead4'},
    {'Boss', '#facc15'}, {'Chill', '#93c5fd'}, {'Hype', '#fb923c'}, {'Vibe', '#f472b6'}, {'Shades', '#a3e635'}}},
  {name = 'Planet Parade', acc = 'spots', color = 'rgba(0,0,0,.18)', items = {
    {'Mercury', '#b5a89a'}, {'Venus', '#e8c07d', {acc = 'bands', color = '#c99a50'}}, {'Mars', '#d1495b'}, {'Jupiter', '#d9a066', {acc = 'bands', color = '#a86b3c'}},
    {'Saturn', '#e9d29c', {acc = 'ring', color = '#c9a96e'}}, {'Uranus', '#7fdbda', {acc = 'ring', color = '#bff3f2'}}, {'Neptune', '#3f6fd8', {acc = 'bands', color = '#2c4fa8'}},
    {'Pluto', '#c9b8a8'}, {'Luna', '#d8d8d2'}, {'Sol', '#ffb000', {acc = 'flame', color = '#ff5e3a'}}}},
  {name = 'Elementals', acc = 'cracks', items = {
    {'Ember', '#3b1d1d', {color = '#ff7a1a'}}, {'Frostbite', '#1d2b3b', {color = '#8fe3ff'}}, {'Toxic', '#1f2b1a', {color = '#9cff57'}}, {'Voltage', '#1d1d2b', {color = '#ffe14d', acc = {'cracks', 'bolt'}}},
    {'Abyss', '#0d1b2a', {color = '#3fa9ff'}}, {'Venom', '#2b1a2b', {color = '#d65cff'}}, {'Inferno', '#2b0f0f', {color = '#ff3b3b', acc = {'cracks', 'flame'}}}, {'Tide', '#10283b', {color = '#4fd1c5'}},
    {'Quake', '#2b241a', {color = '#d9a066'}}, {'Plasma', '#1a1030', {color = '#ff5edb'}}}},
  {name = 'Metal Works', acc = 'none', fill = 'metal', items = {
    {'Copper', '#c77b4a'}, {'Bronze', '#b08d57'}, {'Iron', '#8a8f98'}, {'Steel', '#a7b1bd'}, {'Silver', '#d4d8de'},
    {'Cobalt', '#3d5fbf'}, {'Titanium', '#9aa5b1', {acc = 'antenna', color = '#4fd1c5'}}, {'Chrome', '#e6ebf0'}, {'Gold', '#f2c230'}, {'Platinum', '#e5e4e2', {acc = 'halo', color = '#ffffff'}}}},
  {name = 'Gem Vault', acc = 'none', fill = 'gem', items = {
    {'Amethyst', '#9966cc'}, {'Topaz', '#ffc87c'}, {'Garnet', '#9b111e'}, {'Peridot', '#b4c424'}, {'Aquamarine', '#7fffd4'},
    {'Sapphire', '#0f52ba'}, {'Emerald', '#50c878'}, {'Ruby', '#e0115f'}, {'Opal', '#a8c3bc', {fill = 'rainbow'}}, {'Diamond', '#b9f2ff', {acc = 'crown', color = '#ffffff'}}}},
  {name = 'Mythic Beasts', acc = 'horns', color = '#fff3d6', items = {
    {'Imp', '#ff4d6d'}, {'Angel', '#fff7e6', {acc = {'wings', 'halo'}, color = '#ffd23f'}}, {'Gremlin', '#7bd389', {acc = 'ears', color = '#ff9fb8'}}, {'Griffin', '#d9a066', {acc = 'wings', color = '#f6e3b4'}},
    {'Pegasus', '#f5f5ff', {acc = {'wings', 'unicorn'}, color = '#bfe3ff'}}, {'Kraken', '#6b3fa0', {acc = 'spots', color = '#c39bff'}}, {'Yeti', '#eaf6ff', {acc = 'horns', color = '#c9d2e3'}}, {'Minotaur', '#8b5a2b'},
    {'Pixie', '#9be7ff', {acc = 'wings', color = '#ffd6f5'}}, {'Djinn', '#5b8def', {acc = {'horns', 'halo'}, color = '#ffd23f'}}}},
  {name = 'Legends', acc = 'none', items = {
    {'Phoenix', '#ff6b2b', {acc = {'wings', 'flame'}, color = '#ffd23f'}}, {'Dragon', '#2fa860', {fill = 'metal', acc = {'wings', 'horns'}, color = '#ffe9a8'}}, {'Unicorn', '#ffffff', {acc = 'unicorn', color = '#ffd23f'}},
    {'Titan', '#6b7280', {fill = 'metal', acc = 'crown', color = '#ffd23f'}}, {'Nebula', '#2a1650', {fill = 'galaxy', acc = 'ring', color = '#ff8fe0'}}, {'Aurora', '#7dffb0', {fill = 'rainbow', acc = 'wings', color = '#ffffff'}},
    {'Eclipse', '#111111', {fill = 'galaxy', acc = 'halo', color = '#ffb000'}}, {'Celestial', '#2a1650', {fill = 'galaxy', acc = {'wings', 'halo'}, color = '#fff3b0'}}, {'Infinity', '#ffffff', {fill = 'rainbow', acc = {'halo', 'crown'}, color = '#ffd23f'}},
    {'Sky Emperor', '#ffffff', {fill = 'rainbow', acc = {'wings', 'crown'}, color = '#ffd23f', perk = 'jet', perkText = '10% jetpack chance'}}}},
}
do
  local price = 0
  for _, col in ipairs(D.COLLECTIONS) do
    for _, it in ipairs(col.items) do
      price = price + 10000
      local ch = {name = it[1], price = price, body = it[2], acc = col.acc, color = col.color or '#ffffff', fill = col.fill, noEyes = col.noEyes, group = col.name}
      for k, v in pairs(it[3] or {}) do ch[k] = v end
      if ch.fill == 'rainbow' or ch.fill == 'galaxy' then ch.trail = '255,255,255'
      else ch.trail = string.format('%d,%d,%d', tonumber(it[2]:sub(2, 3), 16), tonumber(it[2]:sub(4, 5), 16), tonumber(it[2]:sub(6, 7), 16)) end
      D.CHARS[#D.CHARS + 1] = ch
    end
  end
  -- pre-parse: accessory sets and trail colours
  for _, ch in ipairs(D.CHARS) do
    local accs = type(ch.acc) == 'table' and ch.acc or {ch.acc}
    ch.accs = accs
    ch.has = {}
    for _, a in ipairs(accs) do ch.has[a] = true end
    ch.fillType = ch.fill or (ch.has.rainbow and 'rainbow') or (ch.has.galaxy and 'galaxy') or nil
    local r, g, b = ch.trail:match('(%d+),(%d+),(%d+)')
    ch.trailRGB = {tonumber(r) / 255, tonumber(g) / 255, tonumber(b) / 255}
  end
end

-- power-ups
D.POWERS = {
  magnet = {name = 'Coin Magnet', rarity = 'COMMON',     color = '#c3cbe0', time = 9,  sub = 'Pulls nearby coins to you'},
  shield = {name = 'Shield',      rarity = 'RARE',       color = '#3fa9ff', time = 15, sub = 'Blocks one hit, or saves you from a fall'},
  star   = {name = 'Super Star',  rarity = 'EPIC',       color = '#b45cff', time = 6,  sub = 'Invincible · smash through monsters'},
  double = {name = 'Double Coins', rarity = 'COMMON',    color = '#ffd23f', time = 12, sub = 'Every coin counts twice'},
  jump   = {name = 'Super Jump',  rarity = 'COMMON',     color = '#7bd389', time = 10, sub = 'Jump way higher'},
  slow   = {name = 'Slow-Mo',     rarity = 'RARE',       color = '#4fd1c5', time = 5,  sub = 'Time slows right down'},
  shrink = {name = 'Shrink',      rarity = 'RARE',       color = '#ff8fb1', time = 9,  sub = 'Tiny you · tiny hitbox'},
  gold   = {name = 'Gold Rush',   rarity = 'EPIC',       color = '#ffb000', time = 0,  sub = 'A shower of coins ahead!'},
  jet    = {name = 'JETPACK',     rarity = 'ULTRA RARE', color = 'rainbow', time = 7,  sub = 'Blasting you up to the next layer of the sky!'},
}
-- drop weights, in the same order as the web version (the order matters for the Daily Challenge)
D.POW_W = {{'magnet', 17}, {'double', 15}, {'jump', 13}, {'shield', 18}, {'slow', 12}, {'shrink', 10}, {'star', 7}, {'gold', 5}}
-- order power-up timers are listed in (matches the web's object order)
D.PW_KEYS = {'magnet', 'shield', 'star', 'jet', 'double', 'jump', 'slow', 'shrink'}

D.TIERS = {
  {min = 0,     name = 'Bronze',   color = '#c07a3a'},
  {min = 1000,  name = 'Silver',   color = '#d9dde8'},
  {min = 2500,  name = 'Gold',     color = '#ffd23f'},
  {min = 5000,  name = 'Platinum', color = '#7fe0e8'},
  {min = 8000,  name = 'Diamond',  color = '#8fd3ff'},
  {min = 12000, name = 'Master',   color = '#b47cff'},
  {min = 20000, name = 'Legend',   color = '#ffe14d'},
}
function D.tierOf(sc) local t, idx = D.TIERS[1], 1; for i, T in ipairs(D.TIERS) do if sc >= T.min then t, idx = T, i end end; return t, idx end

-- trophies that can be earned offline (the leaderboard ones need the online version)
D.TROPHIES = {
  {id = 'first', name = 'Lift-off',        desc = 'Finish your first run',                   ok = function(r, s) return s.comp.runs >= 1 end},
  {id = 'ft1k',  name = 'Cloud Walker',    desc = 'Reach 1,000 ft in one run',               ok = function(r) return (r.ft or 0) >= 1000 end},
  {id = 'ft3k',  name = 'Stratonaut',      desc = 'Reach 3,000 ft, the stratosphere',        ok = function(r) return (r.ft or 0) >= 3000 end},
  {id = 'ft6k',  name = 'Kármán Line',     desc = 'Reach space at 6,000 ft',                 ok = function(r) return (r.ft or 0) >= 6000 end},
  {id = 'ft10k', name = 'Moonshot',        desc = 'Reach 10,000 ft in one run',              ok = function(r) return (r.ft or 0) >= 10000 end},
  {id = 'c50',   name = 'Pocket Money',    desc = 'Grab 50 coins in one run',                ok = function(r) return (r.coins or 0) >= 50 end},
  {id = 'c150',  name = 'Treasure Hunter', desc = 'Grab 150 coins in one run',               ok = function(r) return (r.coins or 0) >= 150 end},
  {id = 's10',   name = 'Stomper',         desc = 'Stomp 10 monsters in one run',            ok = function(r) return (r.stomps or 0) >= 10 end},
  {id = 's100',  name = 'Monster Masher',  desc = 'Stomp 100 monsters in total',             ok = function(r, s) return s.comp.stompsTot >= 100 end},
  {id = 'jet',   name = 'Rocketeer',       desc = 'Ride the ULTRA RARE jetpack',             ok = function(r, s) return s.comp.jets >= 1 end},
  {id = 'p5',    name = 'Powered Up',      desc = 'Grab 5 power-ups in one run',             ok = function(r) return (r.pw or 0) >= 5 end},
  {id = 'zen',   name = 'Minimalist',      desc = 'Reach 1,000 ft without grabbing a coin',  ok = function(r) return (r.ft or 0) >= 1000 and r.coins == 0 end},
  {id = 'buy1',  name = 'First Purchase',  desc = 'Buy a skin from the shop',                ok = function(r, s) return s.ownedCount() >= 1 end},
  {id = 'own10', name = 'Wardrobe',        desc = 'Own 10 shop skins',                       ok = function(r, s) return s.ownedCount() >= 10 end},
  {id = 'rich',  name = 'Saver',           desc = 'Have 10,000 coins in the bank',           ok = function(r, s) return s.bank >= 10000 end},
  {id = 'r25',   name = 'Regular',         desc = 'Play 25 runs',                            ok = function(r, s) return s.comp.runs >= 25 end},
  {id = 'r100',  name = 'Marathoner',      desc = 'Play 100 runs',                           ok = function(r, s) return s.comp.runs >= 100 end},
  {id = 'd50k',  name = 'Globetrotter',    desc = 'Travel 50,000 ft in total',               ok = function(r, s) return s.comp.distTot >= 50000 end},
  {id = 'daily', name = 'Daily Dasher',    desc = 'Play a Daily Challenge',                  ok = function(r) return r.daily == true end},
  {id = 'gold',  name = 'Gold Rank',       desc = 'Reach Gold rank (2,500 best score)',      ok = function(r, s) return s.best >= 2500 end},
  {id = 'diam',  name = 'Diamond Rank',    desc = 'Reach Diamond rank (8,000 best score)',   ok = function(r, s) return s.best >= 8000 end},
  {id = 'beat',  name = 'Personal Best',   desc = 'Beat your own best score during a run',   ok = function(r, s) return s.comp.passes >= 1 end},
}

return D
