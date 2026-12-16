-- The run itself: level generation, physics, power-ups and drawing the world.
-- Ported from the web version's reset / genNext / update / render.
local G = require('gfx')
local D = require('data')
local Dr = require('draw')
local A = require('audio')
local lg = love.graphics
local bit = require('bit')
local sin, cos, pi, abs, max, min, floor, sqrt, exp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.floor, math.sqrt, math.exp
local clamp, lerp, feet = D.clamp, D.lerp, D.feet
local H = D.H
local TAU = pi * 2

local M = {}
-- shared with main.lua
local S = {W = 720, viewTop = 0, state = 'menu', mode = 'normal'}
M.S = S

local function rand(a, b) return a + love.math.random() * (b - a) end

---------------------------------------------------------------- seeded random (same as the web's mulberry32)
local function imul(a, b)
  a = bit.tobit(a); b = bit.tobit(b)
  local ah, al = bit.band(bit.rshift(a, 16), 0xffff), bit.band(a, 0xffff)
  local bh, bl = bit.band(bit.rshift(b, 16), 0xffff), bit.band(b, 0xffff)
  return bit.tobit(al * bl + bit.lshift(bit.tobit(ah * bl + al * bh), 16))
end
local function mulberry(a)
  a = bit.tobit(a)
  return function()
    a = bit.tobit(a + 0x6D2B79F5)
    local t = imul(bit.bxor(a, bit.rshift(a, 15)), bit.bor(1, a))
    t = bit.bxor(bit.tobit(t + imul(bit.bxor(t, bit.rshift(t, 7)), bit.bor(61, t))), t)
    local r = bit.bxor(t, bit.rshift(t, 14))
    if r < 0 then r = r + 4294967296 end
    return r / 4294967296
  end
end
local function seedOf(str)
  local h = bit.tobit(2166136261)
  for i = 1, #str do h = imul(bit.bxor(h, str:byte(i)), 16777619) end
  if h < 0 then h = h + 4294967296 end
  return h
end
M.mulberry, M.seedOf = mulberry, seedOf
function M.dayKey() return os.date('!%Y-%m-%d') end
function M.weekKey()
  local now = os.time()
  local wd = tonumber(os.date('!%w', now))          -- 0 = Sunday
  return os.date('!%Y-%m-%d', now - ((wd + 6) % 7) * 86400)
end

local gr = love.math.random
local function grand(a, b) return a + gr() * (b - a) end

---------------------------------------------------------------- state
local plats, coins, parts, trail, pl, items, floats
local pw, pwBanner, banner, unlockBanner
S.time, S.camX = 0, 0

local function rainbow(o) return G.hsl((S.time * 240 + (o or 0)) % 360, 0.95, 0.62) end
M.rainbow = rainbow

local function jetChance() return (not S.dailyRun and S.P.char().perk == 'jet') and 0.10 or 0.03 end
local function rollPower()
  if gr() < jetChance() then return 'jet' end
  local tot = 0
  for _, w in ipairs(D.POW_W) do tot = tot + w[2] end
  local r = gr() * tot
  for _, w in ipairs(D.POW_W) do r = r - w[2]; if r < 0 then return w[1] end end
  return 'magnet'
end

local function mkPlat(x, y, w, type)
  return {x = x, y = y, baseY = y, prevY = y, w = w, type = type, spikes = {}, saws = {}, mons = {}, balls = {}, amp = 0, spd = 0, ph = 0, crumble = -1, gone = false, fallV = 0}
end
local function lastEnd() local l = plats[#plats]; return l.x + l.w end

local function burst(x, y, n, color, spread, up, life, size)
  spread, up, life, size = spread or 220, up or 120, life or 0.6, size or 4
  color = type(color) == 'function' and color or G.parse(color)
  for _ = 1, n do
    parts[#parts + 1] = {x = x, y = y, vx = rand(-spread, spread), vy = rand(-spread, 40) - up, life = life, max = life, color = color, size = rand(size * 0.6, size * 1.3)}
  end
end

---------------------------------------------------------------- level generation
local function genNext()
  local last = plats[#plats]
  local sx = last.x + last.w
  local d, sp = D.diffAt(sx), D.speedAt(sx)
  local sz = D.spaceAt(sx)
  local air = 2 * (-D.JUMP * D.jumpMul(sz)) / (D.GRAV * D.gravMul(sz))
  local reach = sp * air * 0.8
  local gap = grand(55 + 40 * d, 85 + (reach - 85) * (0.3 + 0.45 * d))
  local ny = clamp(last.baseY + grand(-1, 1) * (25 + 70 * d), 240, 470)
  if ny < last.baseY - 95 then ny = last.baseY - 95 end
  if ny < last.baseY - 40 then gap = gap * 0.8 end

  local p = mkPlat(sx + gap, ny, grand(lerp(460, 200, d), lerp(800, 400, d)), 'normal')
  local r = gr()
  local pMove = d > 0.3 and 0.08 + 0.12 * d or 0
  local pCrumble = d > 0.45 and 0.06 + 0.1 * d or 0

  if r < pMove then
    p.type = 'moving'; p.w = grand(150, 230)
    p.amp = grand(30, 50 + 50 * d); p.spd = grand(1.2, 1.8 + 1.2 * d); p.ph = grand(0, pi * 2)
    p.baseY = clamp(p.baseY, 240 + p.amp * 0.5, 470 - p.amp * 0.5); p.y = p.baseY; p.prevY = p.baseY
  elseif r < pMove + pCrumble then
    p.type = 'crumble'; p.w = grand(130, 220)
  else
    -- spikes
    if d > 0.05 and p.w > 260 and gr() < 0.18 + 0.4 * d then
      local n = 1 + floor(gr() * (1 + 3 * d))
      local sw = n * 28
      local x0 = grand(120, p.w - 120 - sw)
      if x0 > 100 then p.spikes[#p.spikes + 1] = {x = x0, w = sw} end
      if d > 0.5 and p.w > 560 and gr() < d * 0.6 then
        local x1 = x0 + sw + grand(200, 280)
        if x1 + 56 < p.w - 90 then p.spikes[#p.spikes + 1] = {x = x1, w = 28 * (1 + floor(gr() * 2))} end
      end
    end
    -- spinning saws (kept away from spikes so there's always a way through)
    if d > 0.5 and p.w > 260 and gr() < 0.1 + 0.35 * (d - 0.5) then
      local sxp = grand(110, p.w - 110)
      local near = false
      for _, s in ipairs(p.spikes) do if abs((s.x + s.w / 2) - sxp) < 170 then near = true end end
      if not near then
        local h = grand(85, 110); local amp = grand(25, 45); local spd = grand(2, 3.2 + 1.5 * d); local ph = grand(0, pi * 2)
        p.saws[#p.saws + 1] = {x = sxp, h = h, amp = amp, spd = spd, ph = ph}
      end
    end
    -- monsters + spiky balls, each spaced far enough apart to land and jump again
    local pad = max(200, sp * 0.55)
    local function free(x, rr)
      rr = rr or 0
      if not (x - rr > 110 and x + rr < p.w - 110) then return false end
      for _, s in ipairs(p.spikes) do if x + rr > s.x - pad and x - rr < s.x + s.w + pad then return false end end
      for _, s in ipairs(p.saws) do if abs(s.x - x) < pad + rr then return false end end
      for _, m in ipairs(p.mons) do if abs(m.x - x) < pad + rr + (m.range or 0) then return false end end
      for _, b in ipairs(p.balls) do if abs(b.x - x) < pad + rr + b.roll then return false end end
      return true
    end
    local function tryPlace(rr, make)
      for _ = 1, 4 do
        local x = grand(110 + rr, p.w - 110 - rr)
        if free(x, rr) then make(x); return end
      end
    end
    if d > 0.04 and p.w > 300 and gr() < 0.14 + 0.22 * d then
      local range = grand(30, 70)
      tryPlace(range, function(x)
        local off = grand(-range, range)
        local dir = gr() < 0.5 and -1 or 1
        p.mons[#p.mons + 1] = {kind = 'blob', x = x, range = range, off = off, dir = dir, spd = grand(40, 70 + 60 * d)}
      end)
    end
    if d > 0.07 and p.w > 260 and gr() < 0.12 + 0.25 * d then
      tryPlace(0, function(x)
        local h = grand(88, 112); local amp = grand(8, 16); local spd = grand(2.5, 4); local ph = grand(0, pi * 2)
        p.mons[#p.mons + 1] = {kind = 'bat', x = x, h = h, amp = amp, spd = spd, ph = ph}
      end)
    end
    if d > 0.02 and p.w > 240 and gr() < 0.15 + 0.22 * d then
      local roll = d > 0.35 and grand(30, 60) or 0
      tryPlace(roll, function(x)
        local spd = grand(1.5, 2.5); local ph = grand(0, pi * 2)
        p.balls[#p.balls + 1] = {x = x, roll = roll, spd = spd, ph = ph}
      end)
    end
    if sx > 1500 and p.w > 240 and gr() < 0.13 then
      tryPlace(0, function(x) items[#items + 1] = {x = p.x + x, y = p.baseY - 78, kind = rollPower(), got = false} end)
    end
  end
  -- high bat over a gap: only a careless double-jump hits it
  if d > 0.35 and gap > 150 and gr() < 0.1 + 0.15 * d then
    local h = p.baseY - min(last.baseY, p.baseY) + grand(240, 265) + 80 * sz
    local amp = grand(14, 24); local spd = grand(2, 3.5); local ph = grand(0, pi * 2)
    p.mons[#p.mons + 1] = {kind = 'bat', x = -gap / 2, h = h, amp = amp, spd = spd, ph = ph}
  end
  plats[#plats + 1] = p

  -- coins
  if gr() < 0.6 then
    local n, top = 4, min(last.baseY, p.baseY) - 70
    for i = 0, n - 1 do
      local t = (i + 1) / (n + 1)
      coins[#coins + 1] = {x = sx + gap * t, y = top - sin(pi * t) * 70, got = false}
    end
  elseif p.type == 'normal' and gr() < 0.5 and #p.spikes == 0 and #p.saws == 0 then
    for i = 0, 4 do coins[#coins + 1] = {x = p.x + p.w / 2 + (i - 2) * 36, y = p.baseY - 60, got = false} end
  end
end
M.genNext = genNext

function M.reset()
  S.dailyRun = S.mode == 'daily'; S.runDay = M.dayKey()
  gr = S.dailyRun and mulberry(seedOf('skydash-daily-' .. S.runDay)) or love.math.random
  plats = {mkPlat(-400, 400, 1400, 'normal')}
  coins, parts, trail, items, floats = {}, {}, {}, {}, {}
  S.newUnlocks = {}
  pl = {x = 0, y = 360, w = 32, h = 40, vy = 0, prevY = 360, ground = plats[1], jumps = 0, inv = 0, coyote = 0, buffer = 0, held = false, sx = 1, sy = 1, spin = 0}
  S.camX = pl.x - S.W * 0.28; S.time = 0; S.coinCount = 0; S.stomps = 0
  S.runJet = false; S.runPassed = 0
  pw = {magnet = 0, shield = 0, star = 0, jet = 0, double = 0, jump = 0, slow = 0, shrink = 0}
  pwBanner = {t = 0}; S.flash = 0; S.pwCount = 0; S.level = 1; S.shake = 0; banner = {t = 0, text = ''}; unlockBanner = {t = 0}
  S.theme = D.LAYERS[1]
  -- offline "rival": your own best score (and today's Daily best on the Daily)
  S.target = S.dailyRun and (S.P.comp.day == S.runDay and S.P.comp.dayBest or 0) or S.P.best
  S.beatTarget = false
  while lastEnd() < S.camX + S.W + 800 do genNext() end
  S.pl = pl
end

function M.score() return feet(pl.x) + S.coinCount * 15 + S.stomps * 25 end
local function ballPos(p, b) return p.x + b.x + (b.roll ~= 0 and sin(S.time * b.spd + b.ph) * b.roll or 0), p.y - 15 end
local function monPos(p, m)
  if m.kind == 'bat' then return p.x + m.x, p.y - m.h + sin(S.time * m.spd + m.ph) * m.amp + (m.dy or 0) end
  return p.x + m.x + m.off, p.y - 14 + (m.dy or 0)
end

local function die(reason)
  S.state = 'dead'; S.deadT = 0.9; S.shake = 14; A.play('die')
  burst(pl.x + pl.w / 2, min(pl.y + pl.h / 2, H), 28, '#ffcc33', 320, 200, 0.9, 5)
  S.deathReason = reason
  S.P.endRun(M.score())
end
local function hurt(reason)
  if pl.inv > 0 then return false end
  if pw.shield > 0 then
    pw.shield = 0; pl.inv = 1.0; A.play('shieldPop'); S.shake = 6
    burst(pl.x + pl.w / 2, pl.y + pl.h / 2, 20, '#3fa9ff', 220, 100, 0.6, 4)
    return false
  end
  die(reason); return true
end

function M.press()
  if S.state == 'play' then pl.buffer = 0.16; pl.held = true end
end
function M.release()
  if S.state == 'play' and pl.held then
    pl.held = false
    if pw.jet > 0 then return end
    local c = D.CUT * D.jumpMul(D.spaceAt(pl.x))
    if pl.vy < c then pl.vy = c end
  end
end
-- test helper: drop a power-up right on the player
function M.give(kind) items[#items + 1] = {x = pl.x + pl.w / 2, y = pl.y + pl.h / 2, kind = kind, got = false} end
function M.slowed() return pw and pw.slow > 0 end

---------------------------------------------------------------- update
function M.update(dt)
  S.time = S.time + dt
  local time = S.time
  local sp = D.speedAt(pl.x)
  local sz = D.spaceAt(pl.x)
  local gm, jm = D.gravMul(sz), D.jumpMul(sz)
  pl.inv = max(0, pl.inv - dt); S.flash = max(0, S.flash - dt * 2.5)
  if pwBanner.t > 0 then pwBanner.t = pwBanner.t - dt end
  for k, v in pairs(pw) do if v > 0 and k ~= 'jet' then pw[k] = v - dt end end
  local want = pw.shrink > 0 and 0.65 or 1
  if abs(pl.w - 32 * want) > 0.1 then local oh = pl.h; pl.w = 32 * want; pl.h = 40 * want; pl.y = pl.y + oh - pl.h end
  local jet = pw.jet > 0
  local invincible = jet or pw.star > 0

  -- platforms
  for _, p in ipairs(plats) do
    p.prevY = p.y
    if p.type == 'moving' and not p.gone then p.y = p.baseY + sin(time * p.spd + p.ph) * p.amp end
    if p.type == 'crumble' and p.crumble >= 0 and not p.gone then
      p.crumble = p.crumble - dt
      if p.crumble <= 0 then p.gone = true; burst(p.x + p.w / 2, p.y + 8, 14, '#8a6a4a', 140, 0, 0.7, 5) end
    end
    if p.gone then p.fallV = p.fallV + 1800 * dt; p.y = p.y + p.fallV * dt end
  end

  -- ride moving platforms
  if pl.ground then
    if pl.ground.gone then pl.ground = nil; pl.jumps = max(pl.jumps, 1)
    else pl.y = pl.y + pl.ground.y - pl.ground.prevY end
  end
  pl.prevY = pl.y

  -- run forward, blocked by pillar walls
  local prevRight = pl.x + pl.w
  pl.x = pl.x + (jet and pl.jetV or sp * (pw.star > 0 and 1.15 or 1)) * dt
  if jet then
    pw.jet = D.POWERS.jet.time * clamp((pl.jetTo - pl.x) / (pl.jetTo - pl.jetFrom), 0, 1)
    if pl.x >= pl.jetTo then
      pw.jet = 0; pw.shield = max(pw.shield, 8); pl.inv = 0.8; pl.jumps = 1; pl.vy = 0
      floats[#floats + 1] = {x = pl.x + pl.w / 2, y = pl.y - 10, t = 1.4, text = 'Next layer! · shield on'}
    end
  else
    for _, p in ipairs(plats) do
      if p.type == 'normal' and prevRight <= p.x + 1 and pl.x + pl.w > p.x and pl.y + pl.h > p.y + 8 then pl.x = p.x - pl.w end
    end
  end

  -- jumping (with buffering + coyote time)
  pl.buffer = pl.buffer - dt; pl.coyote = pl.coyote - dt
  if jet then pl.buffer = 0 end
  if pl.buffer > 0 then
    if pl.ground or pl.coyote > 0 then
      pl.vy = D.JUMP * jm * (pw.jump > 0 and 1.22 or 1); pl.jumps = 1; pl.ground = nil; pl.coyote = 0; pl.buffer = 0
      pl.sx = 0.7; pl.sy = 1.35; A.play('jump')
      burst(pl.x + pl.w / 2, pl.y + pl.h, 6, {1, 1, 1, 0.8}, 90, 20, 0.35, 3)
    elseif pl.jumps < 2 then
      pl.vy = D.DJUMP * jm * (pw.jump > 0 and 1.22 or 1); pl.jumps = 2; pl.buffer = 0; pl.spin = 1
      pl.sx = 0.75; pl.sy = 1.3; A.play('djump')
      burst(pl.x + pl.w / 2, pl.y + pl.h, 10, '#ffe27a', 160, -40, 0.4, 3)
    end
  end

  -- vertical movement
  if jet then
    pl.ground = nil; pl.vy = clamp((165 - pl.y) * 4, -900, 600); pl.y = pl.y + pl.vy * dt
    for _ = 1, 2 do
      parts[#parts + 1] = {x = pl.x - 4, y = pl.y + pl.h - 6, vx = rand(-260, -120), vy = rand(60, 200), life = 0.35, max = 0.35,
                           color = G.parse(love.math.random() < 0.5 and '#ffb347' or '#ff5e3a'), size = rand(3, 7)}
    end
  else
    if pl.ground then
      local g = pl.ground
      if pl.x + pl.w <= g.x + 2 or pl.x >= g.x + g.w - 2 then
        pl.ground = nil; pl.coyote = 0.14; pl.jumps = max(pl.jumps, 1)
      else pl.y = g.y - pl.h; pl.vy = 0 end
    end
    if not pl.ground then
      pl.vy = min(D.MAXFALL * lerp(1, 0.7, sz), pl.vy + D.GRAV * gm * dt)
      pl.y = pl.y + pl.vy * dt
      for _, p in ipairs(plats) do
        if not p.gone and pl.x + pl.w > p.x + 2 and pl.x < p.x + p.w - 2 and pl.vy >= 0 and pl.prevY + pl.h <= p.prevY + 6 and pl.y + pl.h >= p.y then
          pl.y = p.y - pl.h; pl.vy = 0; pl.ground = p; pl.jumps = 0; pl.spin = 0
          pl.sx = 1.3; pl.sy = 0.72
          burst(pl.x + pl.w / 2, pl.y + pl.h, 5, {1, 1, 1, 0.7}, 110, 0, 0.3, 3)
          if p.type == 'crumble' and p.crumble < 0 then p.crumble = 0.7 end
          break
        end
      end
    end
  end

  pl.sx = lerp(pl.sx, 1, min(1, dt * 12)); pl.sy = lerp(pl.sy, 1, min(1, dt * 12))
  if pl.spin > 0 then pl.spin = max(0, pl.spin - dt / 0.35) end
  trail[#trail + 1] = {x = pl.x, y = pl.y}
  if #trail > 8 then table.remove(trail, 1) end

  -- monsters move
  for _, p in ipairs(plats) do
    for _, m in ipairs(p.mons) do
      if m.dead then m.dvy = m.dvy + 1800 * dt; m.dy = m.dy + m.dvy * dt; m.rot = m.rot + 10 * dt
      elseif m.kind == 'blob' then
        m.off = m.off + m.dir * m.spd * dt
        if abs(m.off) > m.range then m.off = clamp(m.off, -m.range, m.range); m.dir = -m.dir end
      end
    end
  end

  -- hazards
  local bx, by, bw, bh = pl.x + 4, pl.y + 4, pl.w - 8, pl.h - 6
  local function hitCircle(cx, cy, r)
    local nx, ny = clamp(cx, bx, bx + bw), clamp(cy, by, by + bh)
    return (nx - cx) ^ 2 + (ny - cy) ^ 2 < r * r
  end
  for _, p in ipairs(plats) do
    if not (p.x > pl.x + 400 or p.x + p.w < pl.x - 400) then
      for _, s in ipairs(p.spikes) do
        local sx, sy, sw = p.x + s.x + 5, p.y - 14, s.w - 14
        if bx < sx + sw and bx + bw > sx and by < p.y and by + bh > sy then
          if not invincible and hurt('Spiked!') then return end
        end
      end
      for _, s in ipairs(p.saws) do
        local cx, cy = p.x + s.x, p.y - s.h + sin(time * s.spd + s.ph) * s.amp
        if hitCircle(cx, cy, 14) then if not invincible and hurt('Sawed!') then return end end
      end
      for _, b in ipairs(p.balls) do
        local cx, cy = ballPos(p, b)
        if hitCircle(cx, cy, 12) then if not invincible and hurt('Spiked!') then return end end
      end
      for _, m in ipairs(p.mons) do
        if not m.dead then
          local cx, cy = monPos(p, m)
          local r = m.kind == 'bat' and 12 or 13
          if hitCircle(cx, cy, r) then
            local col = m.kind == 'bat' and '#8e6bd6' or '#ff6b6b'
            if pl.vy > 0 and pl.prevY + pl.h <= cy - r * 0.3 + 6 then          -- landed on top: stomp!
              m.dead = true; m.dvy = -300; m.dy = 0; m.rot = 0; S.stomps = S.stomps + 1
              pl.vy = (pl.held and -760 or -560) * jm; pl.jumps = 1; pl.spin = 0; pl.sx = 1.3; pl.sy = 0.72
              A.play('stomp'); S.shake = 4; burst(cx, cy, 14, col, 180, 80, 0.5, 4)
              floats[#floats + 1] = {x = cx, y = cy - 20, t = 0.8, text = '+25'}
            elseif invincible then                                          -- star / jetpack: smash straight through
              m.dead = true; m.dvy = -500; m.dy = 0; m.rot = 0; S.stomps = S.stomps + 1
              A.play('stomp'); burst(cx, cy, 14, col, 200, 80, 0.5, 4)
              floats[#floats + 1] = {x = cx, y = cy - 20, t = 0.8, text = '+25'}
            else
              if hurt(m.kind == 'bat' and 'Bat attack!' or 'Chomped!') then return end
            end
          end
        end
      end
    end
  end
  if pl.y > H + 80 then
    if pw.shield > 0 then
      pw.shield = 0; pl.inv = 1.2; pl.y = H + 20; pl.vy = -1400 * sqrt(gm); pl.jumps = 1; pl.ground = nil
      A.play('shieldPop'); S.shake = 6; burst(pl.x + pl.w / 2, H, 20, '#3fa9ff', 220, 200, 0.6, 4)
      floats[#floats + 1] = {x = pl.x + pl.w / 2, y = H - 60, t = 1, text = 'Saved!'}
    else die('Fell!'); return end
  end

  -- coin magnet (the jetpack has one built in)
  if pw.magnet > 0 or jet then
    local cx, cy = pl.x + pl.w / 2, pl.y + pl.h / 2
    for _, c in ipairs(coins) do
      local dx, dy = cx - c.x, cy - c.y
      local dist = sqrt(dx * dx + dy * dy)
      if dist < 260 and dist > 1 then local v = min(dist, 900 * dt); c.x = c.x + dx / dist * v; c.y = c.y + dy / dist * v end
    end
  end
  -- power-up pickups
  for _, it in ipairs(items) do
    if not it.got and abs(it.x - (pl.x + pl.w / 2)) <= 30 and abs(it.y - (pl.y + pl.h / 2)) <= 34 then
      it.got = true; S.pwCount = S.pwCount + 1
      if it.kind == 'jet' then S.runJet = true end
      local P = D.POWERS[it.kind]
      if P.time > 0 then pw[it.kind] = P.time end
      A.play('power_' .. it.kind)
      if it.kind == 'gold' then for k = 0, 39 do coins[#coins + 1] = {x = pl.x + 260 + k * 48, y = 170 + sin(k * 0.45) * 55, got = false} end end
      if it.kind == 'jet' then
        local to = (floor(feet(pl.x) / D.LEVEL_FT) + 1) * D.LEVEL_FT
        if to - feet(pl.x) < 400 then to = to + D.LEVEL_FT end
        pl.jetFrom = pl.x; pl.jetTo = to * 12 + 6; pl.jetV = max(sp * 1.6, (pl.jetTo - pl.x) / 3.5); pl.ground = nil
      end
      pwBanner = {t = it.kind == 'jet' and 3 or 2, max = it.kind == 'jet' and 3 or 2, kind = it.kind}
      if it.kind == 'jet' then
        S.flash = 1; S.shake = 8
        for i = 0, 39 do burst(it.x, it.y, 1, G.hsl(i * 9, 0.95, 0.62), 320, 160, 1, 5) end
      else burst(it.x, it.y, 16, P.color, 200, 80, 0.6, 4) end
    end
  end
  local keep = {}
  for _, it in ipairs(items) do if not it.got and it.x > S.camX - 100 then keep[#keep + 1] = it end end
  items = keep

  -- coins
  for _, c in ipairs(coins) do
    if not c.got and abs(c.x - (pl.x + pl.w / 2)) < 26 and abs(c.y - (pl.y + pl.h / 2)) < 30 then
      c.got = true; S.coinCount = S.coinCount + (pw.double > 0 and 2 or 1); A.play('coin'); burst(c.x, c.y, 8, '#ffd23f', 120, 60, 0.4, 3)
    end
  end

  -- camera + world recycling
  S.camX = pl.x - S.W * 0.28
  while #plats > 1 and plats[1].x + plats[1].w < S.camX - 300 do table.remove(plats, 1) end
  keep = {}
  for _, c in ipairs(coins) do if c.x > S.camX - 100 and not c.got then keep[#keep + 1] = c end end
  coins = keep
  while lastEnd() < S.camX + S.W + 800 do genNext() end

  -- level-ups
  local ft = feet(pl.x)
  local nl = floor(ft / D.LEVEL_FT) + 1
  if nl > S.level then
    local prev = S.theme
    S.level = nl; S.theme = D.layerAt(ft)
    if S.theme == prev then banner = {t = 2.2, text = 'LEVEL ' .. S.level, sub = S.theme.name .. ' · faster!'}
    else banner = {t = 3, max = 3, text = S.theme.name == 'Space' and 'SPACE!' or S.theme.name:upper(), sub = S.theme.sub} end
    A.play('level')
    if S.theme.name == 'Space' and prev ~= S.theme then A.play('unlock') end
  end
  if banner.t > 0 then banner.t = banner.t - dt end

  -- character unlocks
  local P = S.P
  if ft > P.maxFt then
    local prev = P.maxFt; P.maxFt = ft
    for _, ch in ipairs(D.CHARS) do
      if ch.ft and ch.ft > prev and ch.ft <= ft then
        S.newUnlocks[#S.newUnlocks + 1] = ch.name
        unlockBanner = {t = 2.8, text = 'NEW CHARACTER!', sub = ch.name .. ' unlocked', ch = ch}
        A.play('unlock'); P.save()
      end
    end
  end
  -- passing your own best (the offline stand-in for overtaking other players)
  if not S.beatTarget and S.target > 0 and M.score() > S.target then
    S.beatTarget = true; S.runPassed = 1
    unlockBanner = {t = 2.8, text = 'NEW BEST!', sub = S.dailyRun and "You beat today's Daily best!" or 'You beat your best score!', ch = P.char()}
    A.play('unlock')
  end
  if unlockBanner.t > 0 then unlockBanner.t = unlockBanner.t - dt end
end

-- menu attract mode: the course scrolls by behind the menus
function M.idle(dt)
  S.time = S.time + dt; S.camX = S.camX + 120 * dt
  while lastEnd() < S.camX + S.W + 800 do genNext() end
  while #plats > 1 and plats[1].x + plats[1].w < S.camX - 300 do table.remove(plats, 1) end
end

function M.stepParticles(dt)
  local keep = {}
  for _, p in ipairs(parts) do
    p.life = p.life - dt; p.vy = p.vy + 900 * dt; p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
    if p.life > 0 then keep[#keep + 1] = p end
  end
  parts = keep
  keep = {}
  for _, f in ipairs(floats) do f.t = f.t - dt; f.y = f.y - 50 * dt; if f.t > 0 then keep[#keep + 1] = f end end
  floats = keep
  if S.shake > 0 then S.shake = max(0, S.shake - dt * 30) end
end

---------------------------------------------------------------- rendering
local function wrap(v, span) return ((v % span) + span) % span end

local function hills(par, base, amp, freq, color, a)
  local W = S.W
  G.color(color, a)
  local function hy(x)
    local wx = x + S.camX * par
    return base - (sin(wx * freq) * amp + sin(wx * freq * 2.3 + 1.7) * amp * 0.45 + sin(wx * freq * 0.37) * amp * 0.6)
  end
  local px, py = 0, hy(0)
  local x = 16
  while x <= W + 20 do
    local y = hy(x)
    lg.polygon('fill', px, py, x, y, x, H + 10, px, H + 10)
    px, py = x, y
    x = x + 16
  end
end

local function skyAt(ft)
  local SKY = D.SKY
  for i = 2, #SKY do
    if ft < SKY[i][1] then
      local t = (ft - SKY[i - 1][1]) / (SKY[i][1] - SKY[i - 1][1])
      return G.mix(SKY[i - 1][2], SKY[i][2], t), G.mix(SKY[i - 1][3], SKY[i][3], t)
    end
  end
  return G.parse(SKY[#SKY][2]), G.parse(SKY[#SKY][3])
end

function M.render()
  local W, viewTop, camX, time = S.W, S.viewTop, S.camX, S.time
  lg.push()
  lg.translate(0, viewTop)
  if S.shake > 0 then lg.translate(rand(-S.shake, S.shake), rand(-S.shake, S.shake)) end

  local f = feet(camX + W * 0.28)
  local function fd(a, b, e) e = e or 250; return clamp((f - a) / e + 1, 0, 1) * clamp((b - f) / e + 1, 0, 1) end
  local a

  -- sky: darkens continuously with altitude
  local skyTop, skyBot = skyAt(f)
  G.vgradRect(-30, -viewTop - 30, W + 60, H + viewTop + 60, {{0, skyTop}, {(viewTop + 30) / (H + viewTop + 60), skyTop}, {(H + viewTop + 30) / (H + viewTop + 60), skyBot}, {1, skyBot}})
  -- (the web gradient runs from the top of the screen to the bottom of the play area)
  G.vgradRect(-30, -viewTop, W + 60, H + viewTop, {{0, skyTop}, {1, skyBot}})

  -- stars come out as the air thins
  a = clamp((f - 2600) / 2200, 0, 1)
  if a > 0 then
    local sh = H + viewTop
    for i = 0, 119 do
      local depth, span = 0.02 + (i % 3) * 0.02, W + 40
      local sx = wrap(((i * 733) % 997) / 997 * span - camX * depth, span) - 20
      local sy = ((i * 389) % 1000) / 1000 * sh * 0.8 - viewTop
      local al = a * (f > 6000 and 1 or 0.5 + 0.5 * abs(sin(time * 1.5 + i)))
      local s = 1.4 + (i % 3) * 0.7
      G.fillRect(i % 7 ~= 0 and '#ffffff' or '#ffe9a8', sx, sy, s, s, al)
    end
  end
  -- the Moon, deep space
  a = clamp((f - 7600) / 400, 0, 1)
  if a > 0 then
    G.alpha = a
    local mx, my, mr = W * 0.8, 100 - viewTop * 0.4, 46
    G.fillCircle('#d8d8d2', mx, my, mr)
    for _, c in ipairs({{-14, -10, 10}, {12, 8, 8}, {-4, 18, 6}, {18, -16, 5}, {-22, 10, 4}}) do G.fillCircle({120 / 255, 120 / 255, 115 / 255, 0.35}, mx + c[1], my + c[2], c[3]) end
    -- shadowed side: inside the moon but outside the offset circle
    lg.stencil(function()
      lg.circle('fill', mx, my, mr, 48)
    end, 'replace', 1)
    lg.stencil(function() lg.circle('fill', mx - 18, my - 8, mr, 48) end, 'replace', 0, true)
    lg.setStencilTest('greater', 0)
    G.fillRect({0, 0, 0, 0.45}, mx - mr, my - mr, mr * 2, mr * 2)
    lg.setStencilTest()
    lg.clear(false, true, false)
    G.alpha = 1
  end
  -- auroras, thermosphere
  a = fd(4900, 6400)
  if a > 0 then
    for k = 0, 2 do
      local c1 = k == 1 and {190 / 255, 120 / 255, 1} or {80 / 255, 1, 170 / 255}
      G.alpha = a * 0.5
      local x = -10
      while x < W + 10 do
        local y = 40 + k * 30 + sin(x * 0.008 + time * 0.7 + k * 2 - camX * 0.0004) * 22 + sin(x * 0.03 + time * 1.3) * 5
        G.vgradRect(x, y, 6.5, 110, {{0, {c1[1], c1[2], c1[3], 0}}, {0.3, {c1[1], c1[2], c1[3], k == 1 and 0.55 or 0.6}}, {1, {80 / 255, 1, 170 / 255, 0}}})
        x = x + 6
      end
    end
    G.alpha = 1
  end

  -- the Earth below, curving more the higher you go
  a = clamp((f - 2700) / 500, 0, 1)
  if a > 0 then
    local t = clamp((f - 3000) / 4500, 0, 1)
    local R, ey = lerp(5000, 1000, t), lerp(400, 300, t) + (1 - a) * 120
    local cx, cy = W / 2, ey + R
    G.alpha = a
    local bottom = H + 40
    local function rimY(x, r) local dx = x - cx; if abs(dx) >= r then return nil end; return cy - sqrt(r * r - dx * dx) end
    -- atmosphere glow: a band from R+45 (clear) down to R-10 (bright)
    local verts = {}
    local x = -40
    local glowStops = {{0, {140 / 255, 210 / 255, 1, 0.9}}, {0.35, {90 / 255, 170 / 255, 1, 0.45}}, {1, {90 / 255, 170 / 255, 1, 0}}}
    while x <= W + 40 do
      local yo, yi = rimY(x, R + 45), rimY(x, R - 10)
      if yo and yi then
        local ym = rimY(x, R - 10 + 0.35 * 55) or yi
        verts[#verts + 1] = {x, yo, 0, 0, 90 / 255, 170 / 255, 1, 0}
        verts[#verts + 1] = {x, ym, 0, 0, 90 / 255, 170 / 255, 1, 0.45 * a}
      end
      x = x + 20
    end
    if #verts >= 4 then G.drawStrip(verts) end
    verts = {}
    x = -40
    while x <= W + 40 do
      local ym, yi = rimY(x, R - 10 + 0.35 * 55), rimY(x, R - 10)
      if ym and yi then
        verts[#verts + 1] = {x, ym, 0, 0, 90 / 255, 170 / 255, 1, 0.45 * a}
        verts[#verts + 1] = {x, yi + 10, 0, 0, 140 / 255, 210 / 255, 1, 0.9 * a}
      end
      x = x + 20
    end
    if #verts >= 4 then G.drawStrip(verts) end
    -- the planet itself, as vertical strips with the ocean gradient
    local function ecol(y)
      local u = clamp((y - ey) / (H - ey), 0, 1)
      if u < 0.5 then return G.mix('#3f86c9', '#1d5a96', u / 0.5) end
      return G.mix('#1d5a96', '#0d355e', (u - 0.5) / 0.5)
    end
    local earthPoly = {}
    x = -40
    while x <= W + 40 do
      local y = rimY(x, R)
      if y then earthPoly[#earthPoly + 1] = {x, y} end
      x = x + 12
    end
    verts = {}
    for _, p in ipairs(earthPoly) do
      local c1, c2 = ecol(p[2]), ecol(bottom)
      verts[#verts + 1] = {p[1], p[2], 0, 0, c1[1], c1[2], c1[3], a}
      verts[#verts + 1] = {p[1], bottom, 0, 0, c2[1], c2[2], c2[3], a}
    end
    if #verts >= 4 then G.drawStrip(verts) end
    -- land and cloud swirls, kept inside the disc
    G.save()
    lg.stencil(function()
      for i = 1, #earthPoly - 1 do
        local p, q = earthPoly[i], earthPoly[i + 1]
        lg.polygon('fill', p[1], p[2], q[1], q[2], q[1], bottom, p[1], bottom)
      end
    end, 'replace', 1)
    lg.setStencilTest('greater', 0)
    for i = 0, 8 do
      local ex, eyy = wrap(i * 263 - camX * 0.01, W + 300) - 150, ey + 14 + (i * 37 % 60)
      G.fillEllipse(i % 3 ~= 0 and {1, 1, 1, 0.55} or {96 / 255, 150 / 255, 84 / 255, 0.75}, ex, eyy, 70 + (i * 31 % 60), 6 + (i % 3) * 3)
    end
    lg.setStencilTest()
    lg.clear(false, true, false)
    G.restore()
    G.alpha = 1
  end
  -- sea of clouds below you at cruising altitude
  a = fd(1600, 3100)
  if a > 0 then
    G.alpha = a
    for i = 0, 13 do G.fillEllipse('#f4f8ff', wrap(i * 97 - camX * 0.18, W + 200) - 100, 425 + (i * 13 % 30), 70, 32) end
    G.fillRect('#f4f8ff', -30, 440, W + 60, H)
    G.fillRect({160 / 255, 190 / 255, 230 / 255, 0.35}, -30, 470, W + 60, H)
    G.alpha = 1
  end
  -- mountains near the ground, sinking away as you climb
  a = fd(-999, 1600)
  if a > 0 then
    hills(0.15, 330 + clamp(f / 1600, 0, 1) * 60, 40, 0.004, '#9cc4e6', a)
    hills(0.35, 410 + clamp(f / 1600, 0, 1) * 80, 35, 0.007, '#78a8d3', a)
  end
  -- puffy cumulus clouds, dropping below you
  a = fd(-999, 1000)
  if a > 0 then
    local c = {1, 1, 1, 0.88 * a}
    for i = 0, 6 do
      local x, y = wrap(i * 389 - camX * 0.08, W + 400) - 200, 50 + (i * 97 % 170) + clamp(f / 1000, 0, 1) * 170
      G.fillEllipse(c, x, y, 60, 18); G.fillEllipse(c, x + 34, y - 10, 38, 20); G.fillEllipse(c, x - 30, y - 6, 30, 14)
    end
  end
  -- birds
  a = fd(-999, 700)
  if a > 0 then
    for i = 0, 4 do
      local x = wrap(i * 271 + time * 35 - camX * 0.12, W + 200) - 100
      local y, fl = 80 + i * 24 + sin(time * 2 + i) * 6, sin(time * 9 + i * 1.7) * 4
      G.begin(); G.moveTo(x - 8, y - fl); G.quadTo(x - 3, y - 3, x, y); G.quadTo(x + 3, y - 3, x + 8, y - fl); G.stroke('#2b3a55', 2, a)
    end
  end
  -- wispy cirrus
  a = fd(900, 2200)
  if a > 0 then
    for i = 0, 5 do
      local x, y = wrap(i * 331 - camX * 0.05, W + 400) - 250, 40 + i * 34
      G.begin(); G.moveTo(x, y); G.bezierTo(x + 60, y - 9, x + 150, y + 7, x + 240, y - 5); G.stroke('#ffffff', 2 + (i % 3) * 2, a * 0.65)
    end
  end
  -- airliners with contrails
  a = fd(1900, 3100)
  if a > 0 then
    for k = 0, 1 do
      local span = W + 900
      local x, y = wrap(time * 45 + k * 620 - camX * 0.03, span) - 300, 70 + k * 80
      G.alpha = a
      G.drawStrip({{x - 320, y - 0.5, 0, 0, 1, 1, 1, 0}, {x - 320, y + 2.5, 0, 0, 1, 1, 1, 0}, {x - 18, y - 0.5, 0, 0, 1, 1, 1, 0.8 * a}, {x - 18, y + 2.5, 0, 0, 1, 1, 1, 0.8 * a}})
      G.begin(); G.ellipse(x, y, 22, 3.6, 0); G.fill('#e9eef6'); G.stroke('#5b6b8a', 1)
      G.begin(); G.moveTo(x + 2, y); G.lineTo(x - 9, y + 11); G.lineTo(x - 4, y + 11); G.lineTo(x + 8, y); G.fill('#e9eef6'); G.close(); G.stroke('#5b6b8a', 1)
      G.begin(); G.moveTo(x - 16, y - 1); G.lineTo(x - 22, y - 10); G.lineTo(x - 18, y - 10); G.lineTo(x - 11, y - 1); G.fill('#e9eef6'); G.close(); G.stroke('#5b6b8a', 1)
      G.alpha = 1
    end
  end
  -- weather balloons
  a = fd(2900, 4100)
  if a > 0 then
    G.alpha = a
    for k = 0, 2 do
      local x, y = wrap(k * 420 - camX * 0.06, W + 300) - 150, 260 - wrap(time * 10 + k * 90, 260)
      G.begin(); G.moveTo(x, y + 18); G.lineTo(x, y + 44); G.stroke({1, 1, 1, 0.6}, 1)
      G.fillRect('#ff8a3d', x - 4, y + 44, 8, 7)
      G.begin(); G.ellipse(x, y, 17, 20, 0); G.fill(G.radial(x - 4, y - 4, 2, 20, {{0, '#ffffff'}, {1, '#c9d6ea'}}))
    end
    G.alpha = 1
  end
  -- meteors burning up
  a = fd(3900, 5600)
  if a > 0 then
    for k = 0, 2 do
      local per = 2.4 + k * 0.7
      local cyc = floor((time + k * 1.1) / per)
      local pr = ((time + k * 1.1) % per) / 0.7
      if pr <= 1 then
        local sx = ((cyc * 577 + k * 311) % 1000) / 1000 * W + 100
        local sy = 20 + ((cyc * 313 + k * 97) % 140)
        local hx, hy = sx - pr * 220, sy + pr * 110
        local al = a * sin(pr * pi)
        -- a tapered streak from the bright head to the fading tail
        local nx, ny = 0.447 * 1.25, 0.894 * 1.25
        G.drawStrip({{hx - nx, hy - ny, 0, 0, 1, 240 / 255, 200 / 255, al}, {hx + nx, hy + ny, 0, 0, 1, 240 / 255, 200 / 255, al},
                     {hx + 90 - nx, hy - 45 - ny, 0, 0, 1, 160 / 255, 80 / 255, 0}, {hx + 90 + nx, hy - 45 + ny, 0, 0, 1, 160 / 255, 80 / 255, 0}})
      end
    end
  end
  -- the space station passing over
  a = fd(6600, 1e9)
  if a > 0 then
    G.alpha = a
    local x, y = wrap(time * 28 - camX * 0.02, W + 300) - 150, 70
    G.fillRect('#c9d2e3', x - 14, y - 3, 28, 6); G.fillRect('#c9d2e3', x - 2, y - 14, 4, 28)
    for _, ox in ipairs({-26, 14}) do for _, oy in ipairs({-12, 4}) do
      G.fillRect('#2f4f86', x + ox, y + oy, 12, 8); G.strokeRect('#9fb3d9', 0.8, x + ox, y + oy, 12, 8)
    end end
    G.alpha = 1
  end

  -- coins
  for _, c in ipairs(coins) do
    local sx = c.x - camX
    if sx >= -30 and sx <= W + 30 then
      local wob = abs(cos(time * 4 + c.x * 0.01))
      G.begin(); G.ellipse(sx, c.y, 10 * wob + 2, 11, 0); G.fill('#ffd23f'); G.stroke('#c98a00', 2.5)
    end
  end

  -- power-ups
  for _, it in ipairs(items) do
    local sx = it.x - camX
    if sx > -60 and sx < W + 60 then Dr.power(sx, it.y, it.kind, time, rainbow) end
  end

  -- platforms
  for _, p in ipairs(plats) do
    local x = p.x - camX
    if not (x - 300 > W + 20 or x + p.w < -20) then
      if p.type == 'normal' then
        G.fillRect(S.theme.body, x, p.y, p.w, H + 20 - p.y)
        local yy = p.y + 40
        while yy < H + 20 do G.fillRect({0, 0, 0, 0.12}, x, yy, p.w, 3); yy = yy + 36 end
        G.fillRect({1, 1, 1, 0.08}, x, p.y, 6, H + 20 - p.y)
        G.rrect(x - 3, p.y - 4, p.w + 6, 14, 6); G.fill(S.theme.top)
      elseif p.type == 'moving' then
        G.rrect(x, p.y, p.w, 20, 6); G.fill('#5b6b8a')
        local i = 8
        while i < p.w - 12 do
          G.begin(); G.moveTo(x + i, p.y + 20); G.lineTo(x + i + 10, p.y + 4); G.lineTo(x + i + 18, p.y + 4); G.lineTo(x + i + 8, p.y + 20); G.fill('#ffcf33')
          i = i + 22
        end
        G.rrect(x, p.y - 3, p.w, 7, 3); G.fill('#c8d3e8')
      else
        local jig = (p.crumble >= 0 and not p.gone) and rand(-2, 2) or 0
        lg.push(); lg.translate(jig, 0)
        G.rrect(x, p.y, p.w, 22, 5); G.fill('#9b7653')
        G.begin()
        local i = 20
        while i < p.w - 10 do G.moveTo(x + i, p.y + 2); G.lineTo(x + i + 8, p.y + 11); G.lineTo(x + i + 2, p.y + 20); i = i + 34 end
        G.stroke('#5e4330', 2)
        G.rrect(x, p.y - 3, p.w, 7, 3); G.fill('#c49a6c')
        lg.pop()
      end
      -- spikes
      for _, s in ipairs(p.spikes) do
        local i = 0
        while i < s.w do
          G.begin(); G.moveTo(x + s.x + i, p.y - 2); G.lineTo(x + s.x + i + 14, p.y - 26); G.lineTo(x + s.x + i + 28, p.y - 2); G.close()
          G.fill('#d9dde8'); G.stroke('#6b7186', 1.5)
          i = i + 28
        end
      end
      -- saws
      for _, s in ipairs(p.saws) do
        local cx, cy = x + s.x, p.y - s.h + sin(time * s.spd + s.ph) * s.amp
        G.begin(); G.moveTo(cx, p.y - s.h - s.amp - 20); G.lineTo(cx, cy); G.stroke({0, 0, 0, 0.25}, 3)
        lg.push(); lg.translate(cx, cy); lg.rotate(time * 12)
        G.begin()
        for i = 0, 23 do local an = i / 24 * TAU; local r = i % 2 == 1 and 15 or 21; G.lineTo(cos(an) * r, sin(an) * r) end
        G.close(); G.fill('#c9ced9'); G.stroke('#5a6070', 1.5)
        G.fillCircle('#e0457b', 0, 0, 6)
        lg.pop()
      end
      for _, b in ipairs(p.balls) do
        local cx, cy = ballPos(p, b)
        Dr.ball(cx - camX, cy, b.roll ~= 0 and time * b.spd * 1.2 or time * 0.6)
      end
      for _, m in ipairs(p.mons) do
        local cx, cy = monPos(p, m)
        if m.kind == 'bat' then Dr.bat(cx - camX, cy, m, time) else Dr.blob(cx - camX, cy, m, time) end
      end
    end
  end

  -- stomp score pop-ups
  for _, fl in ipairs(floats) do
    G.alpha = min(1, fl.t * 2)
    G.text(fl.text, fl.x - camX, fl.y, {weight = 700, size = 22, align = 'center', fill = '#ffd23f', stroke = '#1d2340', lw = 4})
  end
  G.alpha = 1

  -- player
  if pl and (S.state == 'play' or S.state == 'pause') and pl.y > -500 then
    local ch = S.P.char()
    for i, t in ipairs(trail) do
      local c = ch.trailRGB
      G.rrect(t.x - camX + 4, t.y + 4, pl.w - 8, pl.h - 8, 8); G.fill({c[1], c[2], c[3], 0.05 + (i - 1) * 0.03})
    end
    local px, py = pl.x - camX + pl.w / 2, pl.y + pl.h
    G.save(); lg.translate(px, py - pl.h / 2)
    if pl.spin > 0 then lg.rotate((1 - pl.spin) * pi * 2) end
    lg.scale(pl.sx, pl.sy)
    local blink = pl.inv > 0 and floor(time * 20) % 2 == 1
    if pw.star > 0 then G.fillCircle(rainbow(), 0, 0, 32, (blink and 0.45 or 1) * 0.4) end
    G.alpha = blink and 0.45 or 1
    lg.scale(pl.w / 32, pl.w / 32)
    if pw.jet > 0 then lg.push(); lg.translate(-19, 2); Dr.jetpack(true); lg.pop() end
    Dr.char(ch, 32, 40, pl.vy, time)
    if pw.star > 0 and love.math.random() < 0.5 then
      parts[#parts + 1] = {x = pl.x + rand(0, pl.w), y = pl.y + rand(0, pl.h), vx = rand(-60, 60), vy = rand(-120, -20), life = 0.4, max = 0.4, color = rainbow(rand(0, 360)), size = 3}
    end
    if pw.shield > 0 and (pw.shield > 2 or floor(time * 8) % 2 == 1) then
      G.begin(); G.circle(0, 0, 31 + sin(time * 6) * 1.5); G.fill({63 / 255, 169 / 255, 1, 0.16}); G.stroke({120 / 255, 200 / 255, 1, 0.9}, 2.5)
      G.begin(); G.arc(0, 0, 25, -2.4, -1.6); G.stroke({1, 1, 1, 0.7}, 2.5)
    end
    G.alpha = 1
    G.restore()
  end

  -- particles
  for _, p in ipairs(parts) do
    G.fillRect(p.color, p.x - camX - p.size / 2, p.y - p.size / 2, p.size, p.size, max(0, p.life / p.max))
  end

  local playing = S.state == 'play'
  -- level banner
  if banner.t > 0 and playing then
    G.alpha = min(1, banner.t * 2, ((banner.max or 2.2) - banner.t) * 4)
    G.text(banner.text, W / 2, 170, {weight = 700, size = 54, align = 'center', fill = '#ffffff', stroke = '#1d2340', lw = 8})
    G.text(banner.sub, W / 2, 206, {weight = 500, size = 22, align = 'center', fill = '#ffffff', stroke = '#1d2340', lw = 5})
    G.alpha = 1
  end
  if pw.jet > 0 and playing then
    for i = 0, 13 do
      local y, x = 30 + (i * 67 % 460), W - ((time * 2400 + i * 397) % (W + 300))
      G.begin(); G.moveTo(x, y); G.lineTo(x + 80 + (i % 3) * 40, y); G.stroke({1, 1, 1, 0.55}, 2)
    end
  end
  -- active power-ups: icons with a countdown ring, top centre
  local act = {}
  for _, k in ipairs(D.PW_KEYS) do if pw[k] > 0 then act[#act + 1] = k end end
  for i, k in ipairs(act) do
    local x, y, P = W / 2 + ((i - 1) - (#act - 1) / 2) * 50, 34, D.POWERS[k]
    G.save(); lg.translate(x, y)
    G.fillCircle({10 / 255, 14 / 255, 30 / 255, 0.55}, 0, 0, 21)
    G.begin(); G.arc(0, 0, 19, -pi / 2, -pi / 2 + pi * 2 * clamp(pw[k] / P.time, 0, 1)); G.stroke(k == 'jet' and rainbow() or P.color, 4)
    lg.scale(0.85, 0.85); Dr.icon(k)
    G.restore()
  end
  if pwBanner.t > 0 and playing then
    local P, ultra, y = D.POWERS[pwBanner.kind], pwBanner.kind == 'jet', 108
    G.alpha = min(1, pwBanner.t * 3, (pwBanner.max - pwBanner.t) * 6)
    lg.push(); lg.translate(W / 2, y)
    if ultra then local s = 1 + sin(time * 10) * 0.04; lg.scale(s, s) end
    G.text(P.rarity .. '!', 0, -28, {weight = 700, size = ultra and 22 or 16, align = 'center', fill = ultra and rainbow() or P.color, stroke = '#1d2340', lw = 5})
    G.text(P.name, 0, 10, {weight = 700, size = ultra and 44 or 32, align = 'center', fill = '#ffffff', stroke = '#1d2340', lw = 7,
                           colors = ultra and function(_, u) return rainbow(u * 360) end or nil})
    G.text(P.sub, 0, 36, {weight = 500, size = 17, align = 'center', fill = '#ffffff', stroke = '#1d2340', lw = 4})
    lg.pop()
    G.alpha = 1
  end
  if pw.slow > 0 and playing then G.fillRect({79 / 255, 209 / 255, 197 / 255, 0.12}, -30, -viewTop - 30, W + 60, H + viewTop + 60) end
  if S.flash > 0 then G.fillRect({1, 1, 1, S.flash * 0.7}, -30, -viewTop - 30, W + 60, H + viewTop + 60) end
  if unlockBanner.t > 0 and playing then
    local y = 345
    G.alpha = min(1, unlockBanner.t * 2, (2.8 - unlockBanner.t) * 4)
    lg.push(); lg.translate(W / 2, y - 62); lg.scale(1.4, 1.4); lg.rotate(sin(time * 6) * 0.12)
    Dr.char(unlockBanner.ch, 32, 40, 0, time)
    lg.pop()
    G.text(unlockBanner.text, W / 2, y, {weight = 700, size = 38, align = 'center', fill = '#ffd23f', stroke = '#1d2340', lw = 7})
    G.text(unlockBanner.sub, W / 2, y + 30, {weight = 500, size = 20, align = 'center', fill = '#ffffff', stroke = '#1d2340', lw = 5})
    G.alpha = 1
  end
  lg.pop()
end

return M
