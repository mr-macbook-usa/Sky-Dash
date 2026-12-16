-- Sky Dash for handhelds (LÖVE 11.5). An offline port of the web game in index.html.
local G = require('gfx')
local D = require('data')
local Dr = require('draw')
local A = require('audio')
local Save = require('save')
local M = require('game')
local lg = love.graphics
local S = M.S
local H = D.H
local floor, max, min, sin, pi = math.floor, math.max, math.min, math.sin, math.pi
local commas = D.commas

---------------------------------------------------------------- progress (saved on the device)
local P = {bank = 0, owned = {}, maxFt = 0, best = 0, charIdx = 1, muted = false}
local function freshComp()
  return {coinsRun = 0, stompsRun = 0, day = '', dayBest = 0, dayTries = 0, week = '', weekBest = 0, runs = 0, distTot = 0, coinsTot = 0, stompsTot = 0, jets = 0, passes = 0, ach = {}}
end
P.comp = freshComp()
S.P = P
function P.char() return D.CHARS[P.charIdx] or D.CHARS[1] end
function P.isUnlocked(i)
  local ch = D.CHARS[i]
  if ch.price then return P.owned[ch.name] == true end
  return P.maxFt >= ch.ft
end
function P.ownedCount() local n = 0; for _ in pairs(P.owned) do n = n + 1 end; return n end
function P.hasTrophy(id) for _, a in ipairs(P.comp.ach) do if a == id then return true end end; return false end
function P.save()
  local owned = {}
  for k in pairs(P.owned) do owned[#owned + 1] = k end
  table.sort(owned)
  Save.write({v = 1, bank = P.bank, owned = owned, maxFt = P.maxFt, best = P.best, char = P.char().name, comp = P.comp, muted = P.muted})
end
local function num(v) v = tonumber(v); if not v or v ~= v or v < 0 or v >= 1e9 then return 0 end; return floor(v) end
function P.load()
  local d = Save.load()
  if not d then return end
  P.bank, P.maxFt, P.best = num(d.bank), num(d.maxFt), num(d.best)
  P.owned = {}
  if type(d.owned) == 'table' then for _, n in ipairs(d.owned) do if type(n) == 'string' then P.owned[n] = true end end end
  for i, ch in ipairs(D.CHARS) do if ch.name == d.char then P.charIdx = i end end
  if not P.isUnlocked(P.charIdx) then P.charIdx = 1 end
  local c = freshComp()
  if type(d.comp) == 'table' then
    for k, v in pairs(c) do
      if k == 'ach' then
        if type(d.comp.ach) == 'table' then
          for _, id in ipairs(d.comp.ach) do for _, t in ipairs(D.TROPHIES) do if t.id == id then c.ach[#c.ach + 1] = id end end end
        end
      elseif type(v) == 'string' then c[k] = type(d.comp[k]) == 'string' and d.comp[k] or ''
      else c[k] = num(d.comp[k]) end
    end
  end
  P.comp = c
  P.muted = d.muted == true
  A.muted = P.muted
end
local function checkTrophies(r)
  local got = {}
  for _, t in ipairs(D.TROPHIES) do
    if not P.hasTrophy(t.id) then
      local ok, res = pcall(t.ok, r or {}, P)
      if ok and res then P.comp.ach[#P.comp.ach + 1] = t.id; got[#got + 1] = t end
    end
  end
  return got
end

local tierBefore
local newTrophies = {}
-- called by the game when a run ends
function P.endRun(sc)
  local isNew = sc > P.best
  if isNew then P.best = sc end
  S.newBest = isNew
  P.bank = P.bank + S.coinCount
  local c, pl = P.comp, S.pl
  local ft, wk = D.feet(pl.x), M.weekKey()
  c.runs = c.runs + 1; c.distTot = c.distTot + ft; c.coinsTot = c.coinsTot + S.coinCount; c.stompsTot = c.stompsTot + S.stomps
  c.coinsRun = max(c.coinsRun, S.coinCount); c.stompsRun = max(c.stompsRun, S.stomps)
  if S.runJet then c.jets = c.jets + 1 end
  c.passes = c.passes + S.runPassed
  if c.week ~= wk then c.week = wk; c.weekBest = 0 end
  c.weekBest = max(c.weekBest, sc)
  if S.dailyRun then
    if c.day ~= S.runDay then c.day = S.runDay; c.dayBest = 0; c.dayTries = 0 end
    c.dayTries = c.dayTries + 1; c.dayBest = max(c.dayBest, sc)
  end
  newTrophies = checkTrophies({ft = ft, coins = S.coinCount, stomps = S.stomps, pw = S.pwCount, daily = S.dailyRun, score = sc})
  P.save()
end

---------------------------------------------------------------- screen + scaling
local SC = 1
local function resize(w, h)
  SC = min(h / H, w / 720)
  S.W = w / SC
  S.viewTop = h / SC - H
  G.S = SC
end

---------------------------------------------------------------- UI helpers
local INK = '#1d2340'
local ui = {screen = 'menu', sel = 1, msg = '', confirm = nil, group = 1, card = 1, trScroll = 0}
local function T(str, x, y, o) return G.text(str, x, y, o) end
local function panel(x, y, w, h)
  G.rrect(x, y, w, h, 18); G.fill({15 / 255, 20 / 255, 45 / 255, 0.84}); G.stroke({1, 1, 1, 0.18}, 2)
end
local function coinIcon(x, y, r)
  r = r or 8
  G.begin(); G.ellipse(x, y, r * 0.85, r, 0); G.fill('#ffd23f'); G.stroke('#c98a00', 2)
end
local function button(label, x, y, w, h, on)
  G.rrect(x, y, w, h, h / 2)
  if on then G.fill('#ffd23f'); G.stroke('#ffffff', 2.5) else G.fill({1, 1, 1, 0.12}) end
  T(label, x + w / 2, y + h / 2 + 1, {weight = 700, size = 20, align = 'center', base = 'middle', fill = on and INK or '#ffffff'})
end
local function hint(str, y)
  T(str, S.W / 2, y, {weight = 500, size = 15, align = 'center', fill = {1, 1, 1, 0.75}})
end
local function drawCharAt(ch, x, y, s, a)
  G.save(); G.alpha = a or 1
  lg.translate(x, y); lg.scale(s, s)
  Dr.char(ch, 32, 40, 0, S.time)
  G.restore()
end
local function tierDiamond(x, y, r, color)
  G.begin(); G.moveTo(x, y - r); G.lineTo(x + r * 0.8, y); G.lineTo(x, y + r); G.lineTo(x - r * 0.8, y); G.close(); G.fill(color); G.stroke(INK, 1.5)
end
local function arrow(x, y, dir, on)
  G.begin(); G.moveTo(x + dir * 9, y); G.lineTo(x - dir * 7, y - 11); G.lineTo(x - dir * 7, y + 11); G.close()
  G.fill(on and '#ffd23f' or {1, 1, 1, 0.8}); G.stroke(INK, 2)
end

---------------------------------------------------------------- flow
local function start(mode)
  if mode then S.mode = mode end
  if S.state == 'pause' then S.state = 'play'; ui.screen = 'none'; return end
  M.reset(); tierBefore = D.tierOf(P.best); S.state = 'play'; ui.screen = 'none'
end
local function toMenu()
  S.state = 'menu'; ui.screen = 'menu'; ui.sel = 1
  M.reset(); S.pl.y = -999
end
local function pause()
  if S.state ~= 'play' then return end
  S.state = 'pause'; ui.screen = 'pause'; ui.sel = 1
end
local function gameOver() S.state = 'over'; ui.screen = 'over'; ui.sel = 1 end
local function cycleChar(dir)
  local n = #D.CHARS
  for k = 1, n do
    local i = ((P.charIdx - 1 + dir * k) % n + n) % n + 1
    if P.isUnlocked(i) then P.charIdx = i; break end
  end
  P.save()
end
local function toggleMute() P.muted = not P.muted; A.muted = P.muted; P.save() end

-- shop groups: starter skins, the 10 collections, then the distance unlocks
local groups = {}
do
  local starter, dist = {}, {}
  for i, ch in ipairs(D.CHARS) do
    if ch.price and not ch.group then starter[#starter + 1] = i elseif not ch.price then dist[#dist + 1] = i end
  end
  groups[#groups + 1] = {name = 'Starter skins', idx = starter}
  for _, col in ipairs(D.COLLECTIONS) do
    local g = {name = col.name, idx = {}}
    for i, ch in ipairs(D.CHARS) do if ch.group == col.name then g.idx[#g.idx + 1] = i end end
    groups[#groups + 1] = g
  end
  groups[#groups + 1] = {name = 'Earn by reaching a distance', idx = dist}
end
local function openShop()
  ui.screen = 'shop'; ui.confirm = nil; ui.msg = 'Collect coins on your runs to buy new skins.'
  -- start on the group holding the current skin
  for gi, g in ipairs(groups) do for ci, i in ipairs(g.idx) do if i == P.charIdx then ui.group, ui.card = gi, ci end end end
end
local function tapSkin(i)
  local ch = D.CHARS[i]
  if P.isUnlocked(i) then P.charIdx = i; ui.confirm = nil; P.save(); ui.msg = ch.name .. ' is now your skin.'; return end
  if not ch.price then ui.msg = 'Reach ' .. commas(ch.ft) .. ' ft in one run to unlock ' .. ch.name .. '.'; return end
  if P.bank < ch.price then ui.msg = 'You need ' .. commas(ch.price - P.bank) .. ' more coins for ' .. ch.name .. '.'; return end
  if ui.confirm ~= i then ui.confirm = i; ui.msg = 'Press A again to buy ' .. ch.name .. ' for ' .. commas(ch.price) .. ' coins.'; return end
  P.bank = P.bank - ch.price; P.owned[ch.name] = true; P.charIdx = i; ui.confirm = nil
  checkTrophies({}); P.save(); A.play('unlock')
  ui.msg = 'You bought ' .. ch.name .. '! It\'s now your skin.'
end

---------------------------------------------------------------- screens
local MENU = {'Play', 'Daily Challenge', 'Skin Shop', 'Trophies & Stats', 'Quit'}
local function drawMenu()
  local W = S.W
  local cx = W / 2
  panel(cx - 290, 12, 580, 516)
  T('SKY DASH', cx, 66, {weight = 700, size = 50, align = 'center', fill = '#ffd23f', stroke = INK, lw = 8})
  T('Run, jump and climb all the way to space', cx, 92, {weight = 500, size = 16, align = 'center', fill = {1, 1, 1, 0.85}})
  local ch = P.char()
  drawCharAt(ch, cx, 140, 1.5)
  arrow(cx - 70, 140, -1, false); arrow(cx + 70, 140, 1, false)
  T(ch.name, cx, 196, {weight = 700, size = 22, align = 'center', fill = '#ffffff'})
  local y = 216
  if ch.perk then T('Perk: ' .. ch.perkText, cx, y, {weight = 500, size = 15, align = 'center', fill = '#ffd23f'}); y = y + 4 end
  -- bank, rank and daily lines
  local bankStr = commas(P.bank) .. ' coins'
  local bw = G.textWidth(bankStr, 700, 18)
  coinIcon(cx - bw / 2 - 12, 236, 8)
  T(bankStr, cx + 4, 242, {weight = 700, size = 18, align = 'center', fill = '#ffffff'})
  local tier, ti = D.tierOf(P.best)
  local nx = D.TIERS[ti + 1]
  local tl = tier.name .. ' rank  ·  ' .. (nx and commas(nx.min - P.best) .. ' to ' .. nx.name or 'the top rank!')
  local tw = G.textWidth(tl, 500, 16)
  tierDiamond(cx - tw / 2 - 12, 262, 8, tier.color)
  T(tl, cx + 4, 268, {weight = 500, size = 16, align = 'center', fill = '#ffffff'})
  local today = P.comp.day == M.dayKey()
  local dl = today and ("Today's Daily: best " .. commas(P.comp.dayBest) .. ' after ' .. P.comp.dayTries .. (P.comp.dayTries == 1 and ' try' or ' tries'))
                    or 'Daily Challenge: the same course for every player, new each day'
  T(dl, cx, 292, {weight = 500, size = 15, align = 'center', fill = {1, 1, 1, 0.8}})
  T('Best ' .. commas(P.best) .. '  ·  Furthest ' .. commas(P.maxFt) .. ' ft  ·  Trophies ' .. #P.comp.ach .. '/' .. #D.TROPHIES,
    cx, 312, {weight = 500, size = 15, align = 'center', fill = {1, 1, 1, 0.8}})
  for i, label in ipairs(MENU) do button(label, cx - 140, 326 + (i - 1) * 36, 280, 31, ui.sel == i) end
  hint('A select  ·  Left/Right change skin  ·  Y sound ' .. (P.muted and 'off' or 'on'), 520)
end

local function statRow(label, value, y, hl)
  local x0, x1 = S.W / 2 - 220, S.W / 2 + 220
  T(label, x0, y, {weight = 500, size = 17, fill = {1, 1, 1, 0.85}})
  T(value, x1, y, {weight = 700, size = 17, align = 'right', fill = hl and '#ffd23f' or '#ffffff'})
end
local function drawOver()
  local W, cx = S.W, S.W / 2
  panel(cx - 260, 12, 520, 516)
  local pl = S.pl
  T((S.dailyRun and 'DAILY · ' or '') .. (S.deathReason or ''):upper(), cx, 62, {weight = 700, size = 40, align = 'center', fill = '#ffffff', stroke = INK, lw = 7})
  T(S.newBest and 'New best score!' or S.dailyRun and 'Same course for everyone today. Can you beat it?' or 'Give it another go.',
    cx, 90, {weight = 500, size = 17, align = 'center', fill = S.newBest and '#ffd23f' or {1, 1, 1, 0.85}})
  local y = 122
  local rows = {
    {'Distance', commas(D.feet(pl.x)) .. ' ft'},
    {'Coins', S.coinCount .. ' x 15'},
    {'Coin bank', '+' .. S.coinCount .. ' -> ' .. commas(P.bank)},
    {'Monsters stomped', S.stomps .. ' x 25'},
    {'Power-ups grabbed', tostring(S.pwCount)},
    {'Level reached', tostring(S.level)},
    {'Score', commas(M.score()), S.newBest},
    {'Best', commas(P.best)},
  }
  if #S.newUnlocks > 0 then rows[#rows + 1] = {'Unlocked', table.concat(S.newUnlocks, ', '), true} end
  local tier = D.tierOf(P.best)
  if tierBefore and tier.min > tierBefore.min then rows[#rows + 1] = {'Rank up!', tier.name, true} end
  if S.dailyRun then rows[#rows + 1] = {"Today's Daily best", commas(P.comp.dayBest) .. ' · try ' .. P.comp.dayTries} end
  if #newTrophies > 0 then
    rows[#rows + 1] = {'New trophies', #newTrophies == 1 and newTrophies[1].name or (#newTrophies .. ' earned'), true}
  end
  for _, r in ipairs(rows) do statRow(r[1], r[2], y, r[3]); y = y + 25 end
  local labels = {S.dailyRun and 'Try the Daily again' or 'Play again', 'Menu'}
  for i, l in ipairs(labels) do button(l, cx - 140, 430 + (i - 1) * 40, 280, 34, ui.sel == i) end
end
local function drawPause()
  local cx = S.W / 2
  panel(cx - 220, 130, 440, 280)
  T('PAUSED', cx, 196, {weight = 700, size = 44, align = 'center', fill = '#ffffff', stroke = INK, lw = 7})
  T(commas(D.feet(S.pl.x)) .. ' ft · Level ' .. S.level .. ' · ' .. S.theme.name, cx, 226, {weight = 500, size = 17, align = 'center', fill = {1, 1, 1, 0.85}})
  local labels = {'Resume', 'Quit to menu'}
  for i, l in ipairs(labels) do button(l, cx - 130, 260 + (i - 1) * 44, 260, 36, ui.sel == i) end
  hint('Start resumes', 396)
end

local function drawShop()
  local W, cx = S.W, S.W / 2
  panel(cx - 340, 8, 680, 524)
  T('Skin Shop', cx, 46, {weight = 700, size = 30, align = 'center', fill = '#ffffff'})
  local bs = commas(P.bank) .. ' coins'
  local bw = G.textWidth(bs, 700, 18)
  coinIcon(cx - bw / 2 - 12, 66, 8)
  T(bs, cx + 4, 72, {weight = 700, size = 18, align = 'center', fill = '#ffd23f'})
  local g = groups[ui.group]
  local ownedN, lo, hi = 0, math.huge, 0
  for _, i in ipairs(g.idx) do
    if P.isUnlocked(i) then ownedN = ownedN + 1 end
    local p = D.CHARS[i].price
    if p then lo = min(lo, p); hi = max(hi, p) end
  end
  arrow(cx - 300, 100, -1, false); arrow(cx + 300, 100, 1, false)
  T(g.name, cx, 106, {weight = 700, size = 22, align = 'center', fill = '#ffffff'})
  local sub = ownedN .. '/' .. #g.idx .. (g.name:sub(1, 4) == 'Earn' and ' unlocked' or ' owned') .. (hi > 0 and ('  ·  ' .. D.fmtC(lo) .. ' - ' .. D.fmtC(hi) .. ' coins') or '')
  T(sub .. '   (' .. ui.group .. '/' .. #groups .. ')', cx, 126, {weight = 500, size = 14, align = 'center', fill = {1, 1, 1, 0.7}})
  -- 5 x 2 grid of cards
  local cw, chh, gap = 122, 158, 8
  local x0 = cx - (5 * cw + 4 * gap) / 2
  for ci, i in ipairs(g.idx) do
    local col, row = (ci - 1) % 5, floor((ci - 1) / 5)
    local x, y = x0 + col * (cw + gap), 140 + row * (chh + gap)
    local ch = D.CHARS[i]
    local open, sel = P.isUnlocked(i), ci == ui.card
    G.rrect(x, y, cw, chh, 12)
    G.fill(i == P.charIdx and {1, 210 / 255, 63 / 255, 0.22} or {1, 1, 1, open and 0.1 or 0.05})
    if sel then G.stroke('#ffd23f', 3) elseif i == P.charIdx then G.stroke({1, 210 / 255, 63 / 255, 0.6}, 2) end
    drawCharAt(ch, x + cw / 2, y + 52, 1.35, open and 1 or 0.45)
    T(ch.name, x + cw / 2, y + 112, {weight = 700, size = 15, align = 'center', fill = open and '#ffffff' or {1, 1, 1, 0.6}})
    local req, can
    if open then req = i == P.charIdx and 'Selected' or 'Owned'
    elseif ch.price then
      can = P.bank >= ch.price
      req = (ui.confirm == i and 'Buy? ' or '') .. D.fmtC(ch.price)
    else req = 'Locked · ' .. commas(ch.ft) .. ' ft' end
    if ch.price and not open then
      local rw = G.textWidth(req, 700, 14)
      coinIcon(x + cw / 2 - rw / 2 - 8, y + 132, 6)
      T(req, x + cw / 2 + 6, y + 137, {weight = 700, size = 14, align = 'center', fill = can and '#7dffb0' or {1, 1, 1, 0.75}})
    else
      T(req, x + cw / 2, y + 137, {weight = 700, size = 14, align = 'center', fill = open and '#ffd23f' or {1, 1, 1, 0.65}})
    end
    if ch.perk then T('10% jetpack', x + cw / 2, y + 152, {weight = 500, size = 12, align = 'center', fill = '#ffd23f'}) end
  end
  T(ui.msg, cx, 488, {weight = 500, size = 16, align = 'center', fill = '#ffffff'})
  hint('D-pad pick  ·  A use or buy  ·  L1/R1 or edges change page  ·  B back', 516)
end

local STATS = {
  {'Runs', function(c) return commas(c.runs) end},
  {'Total distance', function(c) return commas(c.distTot) .. ' ft' end},
  {'Coins collected', function(c) return commas(c.coinsTot) end},
  {'Monsters stomped', function(c) return commas(c.stompsTot) end},
  {'Best score', function() return commas(P.best) end},
  {'Most coins in a run', function(c) return commas(c.coinsRun) end},
  {'Most stomps in a run', function(c) return commas(c.stompsRun) end},
  {'Jetpack rides', function(c) return commas(c.jets) end},
  {'Best this week', function(c) return c.week == M.weekKey() and commas(c.weekBest) or '0' end},
}
local function drawTrophies()
  local cx = S.W / 2
  panel(cx - 345, 6, 690, 528)
  T('Trophies & Stats', cx, 40, {weight = 700, size = 28, align = 'center', fill = '#ffffff'})
  T(#P.comp.ach .. ' of ' .. #D.TROPHIES .. ' trophies earned', cx, 62, {weight = 500, size = 15, align = 'center', fill = {1, 1, 1, 0.75}})
  for k, s in ipairs(STATS) do
    local col, row = (k - 1) % 3, floor((k - 1) / 3)
    local x, y = cx - 330 + col * 220, 74 + row * 40
    G.rrect(x, y, 212, 36, 8); G.fill({1, 1, 1, 0.08})
    T(s[2](P.comp), x + 10, y + 17, {weight = 700, size = 16, fill = '#ffd23f'})
    T(s[1], x + 10, y + 32, {weight = 500, size = 12, fill = {1, 1, 1, 0.75}})
  end
  -- trophies, two columns, scrollable
  local rowsShown = 8
  local nRows = math.ceil(#D.TROPHIES / 2)
  ui.trScroll = max(0, min(ui.trScroll, nRows - rowsShown))
  for k, t in ipairs(D.TROPHIES) do
    local col, row = (k - 1) % 2, floor((k - 1) / 2) - ui.trScroll
    if row >= 0 and row < rowsShown then
      local x, y = cx - 330 + col * 334, 200 + row * 38
      local got = P.hasTrophy(t.id)
      G.rrect(x, y, 326, 34, 8); G.fill(got and {1, 210 / 255, 63 / 255, 0.16} or {1, 1, 1, 0.05})
      G.begin(); G.circle(x + 18, y + 17, 11); G.fill(got and '#ffd23f' or {1, 1, 1, 0.2}); G.stroke(INK, 1.5)
      if got then G.begin(); G.moveTo(x + 12, y + 17); G.lineTo(x + 17, y + 22); G.lineTo(x + 25, y + 12); G.stroke(INK, 2.5) end
      T(t.name, x + 36, y + 15, {weight = 700, size = 14, fill = got and '#ffffff' or {1, 1, 1, 0.6}})
      T(t.desc, x + 36, y + 30, {weight = 500, size = 12, fill = {1, 1, 1, got and 0.8 or 0.5}})
    end
  end
  local more = nRows > rowsShown and ('  ·  rows ' .. (ui.trScroll + 1) .. '-' .. (ui.trScroll + rowsShown) .. ' of ' .. nRows) or ''
  hint('Up/Down scroll' .. more .. '  ·  B back', 527)
end

local function drawHUD()
  local W = S.W
  local pl = S.pl
  local ft = D.feet(pl.x)
  local o = {weight = 700, size = 30, fill = '#ffffff', stroke = {0, 0, 0, 0.35}, lw = 4}
  T(commas(ft) .. ' ft', 16, 40, o)
  T('Level ' .. S.level .. ' · ' .. S.theme.name, 16, 64, {weight = 700, size = 18, fill = '#ffffff', stroke = {0, 0, 0, 0.35}, lw = 3})
  local gm = D.gravMul(D.spaceAt(pl.x))
  T('Altitude ' .. D.fmtAlt(D.realAlt(ft)) .. ' · gravity ' .. floor(gm * 100 + 0.5) .. '%', 16, 84, {weight = 500, size = 14, fill = {1, 1, 1, 0.9}, stroke = {0, 0, 0, 0.35}, lw = 3})
  local cs = tostring(S.coinCount)
  local cw = G.textWidth(cs, 700, 30)
  coinIcon(W - 28 - cw, 30, 11)
  T(cs, W - 14, 40, {weight = 700, size = 30, align = 'right', fill = '#ffffff', stroke = {0, 0, 0, 0.35}, lw = 4})
  T('BEST ' .. commas(P.best), W - 14, 64, {weight = 700, size = 16, align = 'right', fill = '#ffffff', stroke = {0, 0, 0, 0.35}, lw = 3})
  local line
  local pre = S.dailyRun and ('Daily ' .. S.runDay .. ' · ') or ''
  if S.target and S.target > 0 then
    if S.beatTarget then line = pre .. 'New best! Keep going'
    else line = pre .. 'Next: ' .. (S.dailyRun and "today's best " or 'your best ') .. commas(S.target) .. ' (' .. commas(S.target - M.score() + 1) .. ' to go)' end
  elseif S.dailyRun then line = 'Daily Challenge · ' .. S.runDay end
  if line then T(line, W - 14, 84, {weight = 500, size = 14, align = 'right', fill = {1, 1, 1, 0.9}, stroke = {0, 0, 0, 0.35}, lw = 3}) end
end

---------------------------------------------------------------- input
local JUMP = {space = true, up = true, w = true, backspace = true, x = true, z = true}
local function menuMove(n, d) ui.sel = ((ui.sel - 1 + d) % n + n) % n + 1 end
local function back() ui.screen = 'menu'; ui.sel = 1; ui.confirm = nil end

function love.keypressed(key, _, isrepeat)
  if isrepeat then return end
  if key == 'y' or key == 'm' then toggleMute(); return end
  local s = ui.screen
  if S.state == 'play' then
    if JUMP[key] then M.press()
    elseif key == 'return' or key == 'escape' or key == 'p' then pause() end
    return
  end
  local confirm = key == 'space' or key == 'a'
  local cancel = key == 'backspace' or key == 'escape' or key == 'b'
  if s == 'menu' then
    if key == 'up' then menuMove(#MENU, -1) elseif key == 'down' then menuMove(#MENU, 1)
    elseif key == 'left' then cycleChar(-1) elseif key == 'right' then cycleChar(1)
    elseif key == 'return' then start('normal')
    elseif confirm then
      if ui.sel == 1 then start('normal') elseif ui.sel == 2 then start('daily')
      elseif ui.sel == 3 then openShop() elseif ui.sel == 4 then ui.screen = 'trophies'; ui.trScroll = 0
      else love.event.quit() end
    end
  elseif s == 'pause' then
    if key == 'up' or key == 'down' then menuMove(2, 1)
    elseif key == 'return' or cancel then start()
    elseif confirm then if ui.sel == 1 then start() else toMenu() end end
  elseif s == 'over' then
    if key == 'up' or key == 'down' then menuMove(2, 1)
    elseif key == 'left' then cycleChar(-1) elseif key == 'right' then cycleChar(1)
    elseif key == 'return' then start()
    elseif cancel then toMenu()
    elseif confirm then if ui.sel == 1 then start() else toMenu() end end
  elseif s == 'shop' then
    local g = groups[ui.group]
    local n = #g.idx
    local function page(d)
      ui.group = (ui.group - 1 + d) % #groups + 1
      ui.card = min(ui.card, #groups[ui.group].idx); ui.confirm = nil
    end
    if key == 'left' then
      if (ui.card - 1) % 5 == 0 then page(-1); ui.card = min(#groups[ui.group].idx, ui.card + 4) else ui.card = ui.card - 1 end
      ui.confirm = nil
    elseif key == 'right' then
      if (ui.card - 1) % 5 == 4 or ui.card == n then page(1); ui.card = ui.card - (ui.card - 1) % 5 else ui.card = ui.card + 1 end
      ui.card = max(1, min(ui.card, #groups[ui.group].idx)); ui.confirm = nil
    elseif key == 'up' then if ui.card > 5 then ui.card = ui.card - 5 end; ui.confirm = nil
    elseif key == 'down' then if ui.card + 5 <= n then ui.card = ui.card + 5 end; ui.confirm = nil
    elseif key == 'pageup' or key == 'l' then page(-1)
    elseif key == 'pagedown' or key == 'r' then page(1)
    elseif confirm or key == 'return' then tapSkin(groups[ui.group].idx[ui.card])
    elseif cancel then back() end
  elseif s == 'trophies' then
    if key == 'up' then ui.trScroll = ui.trScroll - 1
    elseif key == 'down' then ui.trScroll = ui.trScroll + 1
    elseif cancel or confirm or key == 'return' then back() end
  end
end
function love.keyreleased(key)
  if JUMP[key] then M.release() end
end
function love.focus(f) if not f then pause() end end
function love.resize(w, h) resize(w, h) end

---------------------------------------------------------------- main loop
function love.load()
  love.keyboard.setKeyRepeat(false)
  lg.setLineJoin('bevel')
  lg.setDefaultFilter('linear', 'linear')
  love.mouse.setVisible(false)
  resize(lg.getDimensions())
  A.load()
  P.load()
  toMenu()
  -- developer hook: run an automated test script (used to check the port off-device)
  local t = os.getenv('SKYDASH_AUTOTEST')
  if t then
    _G.SD = {M = M, S = S, P = P, ui = ui, groups = groups, start = start, toMenu = toMenu}
    local f = assert(loadfile(t)); f()
  end
end

function love.update(dt)
  dt = min(1 / 30, dt)
  if S.state == 'play' then M.update(M.slowed() and dt * 0.55 or dt)
  elseif S.state == 'menu' then M.idle(dt) end
  if S.state == 'dead' then S.deadT = S.deadT - dt; if S.deadT <= 0 then gameOver() end end
  if S.state ~= 'pause' then M.stepParticles(dt) end
  if S.state ~= 'play' then S.time = S.time + (S.state == 'menu' and 0 or dt) end
end

function love.draw()
  lg.clear(0, 0, 0, 1, true, true)
  lg.push()
  lg.scale(SC, SC)
  M.render()
  lg.push(); lg.translate(0, S.viewTop)
  if S.state == 'play' or S.state == 'pause' or S.state == 'dead' then drawHUD() end
  local s = ui.screen
  if s == 'menu' then drawMenu()
  elseif s == 'pause' then drawPause()
  elseif s == 'over' then drawOver()
  elseif s == 'shop' then drawShop()
  elseif s == 'trophies' then drawTrophies() end
  lg.pop()
  lg.pop()
end
