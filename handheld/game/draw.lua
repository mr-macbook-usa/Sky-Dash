-- Characters, power-up icons and monsters: line-for-line ports of the web drawing code.
local G = require('gfx')
local D = require('data')
local lg = love.graphics
local sin, cos, pi, max, min, floor = math.sin, math.cos, math.pi, math.max, math.min, math.floor
local TAU = pi * 2
local INK = '#1d2340'
local Dr = {}

local function hsl(h) return G.hsl(h, 0.9, 0.62) end

-- draws a character centred on (0,0); w/h = body size
function Dr.char(ch, w, h, vy, t)
  local r, top = ch.r or 10, -h / 2
  local has, fillType = ch.has, ch.fillType
  local color = ch.color

  -- things behind the body
  if has.ninja then
    for k = 0, 1 do
      local wv = sin(t * 22 + k * 1.4) * 4
      G.begin(); G.moveTo(-w / 2 + 2, -3); G.quadTo(-w / 2 - 9, -6 + wv + k * 4, -w / 2 - 17, -1 + wv * 1.3 + k * 7); G.stroke(color, 3.5)
    end
  end
  if has.wings then
    local f = sin(t * 12) * 4
    G.begin(); G.moveTo(-w / 2 + 3, -6); G.quadTo(-w / 2 - 20, -20 - f, -w / 2 - 17, 2 - f / 2)
    G.quadTo(-w / 2 - 12, -2, -w / 2 - 10, 6); G.quadTo(-w / 2 - 4, 2, -w / 2 + 3, 6); G.close()
    G.fill(color); G.stroke(INK, 1.6)
  end
  if has.ring then G.begin(); G.ellipse(0, 4, 27, 7, -0.2, pi, TAU); G.stroke(color, 3.5) end
  if has.ears then
    for _, e in ipairs({{-13, -8, -3}, {4, 10, 15}}) do
      G.begin(); G.moveTo(e[1], top + 4); G.lineTo(e[2], top - 8); G.lineTo(e[3], top + 2); G.close(); G.fill(ch.body); G.stroke(INK, 2)
    end
    for _, e in ipairs({{-10.5, -8, -5}, {6.5, 9.5, 12.5}}) do
      G.begin(); G.moveTo(e[1], top + 2); G.lineTo(e[2], top - 4); G.lineTo(e[3], top + 1); G.close(); G.fill(color)
    end
  end
  if has.bunny then
    for _, e in ipairs({{-6, -0.15}, {7, 0.2}}) do G.begin(); G.ellipse(e[1], top - 9, 4.5, 12, e[2]); G.fill(ch.body); G.stroke(INK, 2) end
    for _, e in ipairs({{-6, -0.15}, {7, 0.2}}) do G.begin(); G.ellipse(e[1], top - 9, 2, 8, e[2]); G.fill(color) end
  end
  if has.panda or has.frog then
    local bumps = has.panda and {{-9, top + 2, 5.5}, {9, top + 2, 5.5}} or {{4, top + 1, 7}, {13, top + 1, 6}}
    for _, b in ipairs(bumps) do G.begin(); G.circle(b[1], b[2], b[3]); G.fill(has.panda and INK or ch.body); G.stroke(INK, 2) end
  end

  -- body
  G.rrect(-w / 2 + 2, top + 4, w, h, r); G.fill({0, 0, 0, 0.18})
  local fill = ch.body
  if fillType == 'rainbow' then
    local st = {}
    for i = 0, 6 do st[#st + 1] = {i / 6, hsl((t * 140 + i * 60) % 360)} end
    fill = G.linear(-w / 2, top, w / 2, top + h, st)
  elseif fillType == 'galaxy' then
    fill = G.radial(1, -1, 2, h * 0.7, {{0, '#6b3fb8'}, {1, ch.body == '#111111' and '#000000' or '#170a33'}})
  elseif fillType == 'metal' or fillType == 'gem' then
    fill = G.linear(-w / 2, top, w / 2, top + h, {{0, G.mix(ch.body, '#ffffff', 0.6)}, {0.45, ch.body}, {1, G.mix(ch.body, '#000000', 0.35)}})
  end
  G.rrect(-w / 2, top, w, h, r); G.fill(fill); G.stroke(INK, 2.5)

  -- surface patterns, clipped to the body
  local patterns = fillType == 'galaxy' or fillType == 'metal' or fillType == 'gem' or has.galaxy or has.bands or has.spots or has.cracks or has.bolt
  if patterns then
    G.save(); G.rrect(-w / 2, top, w, h, r); G.clip()
    if fillType == 'galaxy' or has.galaxy then
      for _, s in ipairs({{-10, -12, 1.6}, {-4, 8, 1.2}, {-12, 10, 1}, {10, 12, 1.4}, {2, -14, 1}, {-8, 0, 0.9}}) do
        G.fillRect({1, 1, 1, 0.6 + 0.4 * sin(t * 5 + s[1])}, s[1] - s[3], s[2] - s[3], s[3] * 2, s[3] * 2)
      end
      G.begin(); G.ellipse(-6, 4, 7, 3, 0.5); G.fill({1, 143 / 255, 224 / 255, 0.35})
    end
    if fillType == 'metal' then
      G.begin(); G.moveTo(-w / 2, top + 14); G.lineTo(-w / 2 + 10, top); G.lineTo(-w / 2 + 16, top); G.lineTo(-w / 2, top + 22); G.fill({1, 1, 1, 0.35})
    end
    if fillType == 'gem' then
      G.begin(); G.moveTo(-w / 2, top + 12); G.lineTo(-4, top); G.moveTo(-w / 2, h / 2 - 6); G.lineTo(-6, 4); G.lineTo(w / 2, -6); G.moveTo(-6, 4); G.lineTo(2, h / 2)
      G.stroke({1, 1, 1, 0.45}, 1.2)
      local tw = 0.5 + 0.5 * sin(t * 4)
      local c = {1, 1, 1, 0.5 + tw * 0.5}
      G.begin(); G.moveTo(-9, top + 9 - 4 * tw); G.lineTo(-8, top + 8); G.lineTo(-9, top + 7 + 4 * tw); G.lineTo(-10, top + 8); G.close(); G.fill(c)
      G.fillRect(c, -13 - 2 * tw, top + 7.5, 8 + 4 * tw, 1)
    end
    if has.bands then for _, y in ipairs({top + 7, top + 17, top + 29}) do G.fillRect(color, -w / 2, y, w, 4) end end
    if has.spots then
      for _, s in ipairs({{-9, -11, 4}, {-6, 9, 3}, {9, 12, 3.5}, {-12, 2, 2}, {2, 15, 2}}) do G.begin(); G.circle(s[1], s[2], s[3]); G.fill(color) end
    end
    if has.cracks then
      G.begin(); G.moveTo(-w / 2 + 2, top + 12); G.lineTo(-8, top + 16); G.lineTo(-11, top + 24); G.lineTo(-4, top + 30)
      G.moveTo(-w / 2 + 4, h / 2 - 4); G.lineTo(-2, h / 2 - 10); G.lineTo(6, h / 2 - 6); G.moveTo(2, top + 3); G.lineTo(-2, top + 8)
      G.stroke(color, 2, 0.75 + 0.25 * sin(t * 4))
    end
    if has.bolt then
      G.begin(); G.moveTo(-6, 2); G.lineTo(-11, 12); G.lineTo(-7, 12); G.lineTo(-10, 19); G.lineTo(-3, 8); G.lineTo(-7, 8); G.close(); G.fill(color)
    end
    G.restore()
  end

  -- accessories on top
  local eyeDrop = vy > 200 and 2 or 0
  for _, acc in ipairs(ch.accs) do
    if acc == 'band' then
      G.rrect(-w / 2, top + 6, w, 6, 2); G.fill(color)
    elseif acc == 'bow' then
      G.begin(); G.moveTo(-2, top + 1); G.lineTo(-12, top - 6); G.lineTo(-12, top + 8); G.close(); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.moveTo(-2, top + 1); G.lineTo(8, top - 6); G.lineTo(8, top + 8); G.close(); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.circle(-2, top + 1, 3.5); G.fill(color); G.stroke(INK, 1.5)
    elseif acc == 'leaf' then
      G.begin(); G.moveTo(0, top); G.quadTo(-1, top - 6, 2, top - 9); G.stroke(INK, 2)
      G.begin(); G.ellipse(8, top - 10, 7, 3.5, -0.4); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.ellipse(-5, top - 8, 5, 2.5, 0.5); G.fill(color); G.stroke(INK, 1.5)
    elseif acc == 'ninja' then
      G.rrect(-w / 2, -9, w, 13, 3); G.fill(color)
    elseif acc == 'antenna' then
      G.begin(); G.moveTo(0, top); G.lineTo(0, top - 10); G.stroke(INK, 2)
      G.begin(); G.circle(0, top - 12, 3.5); G.fill(sin(t * 6) > -0.3 and color or '#2a6f69'); G.stroke(INK, 2)
      for i = 0, 2 do G.fillRect({29 / 255, 35 / 255, 64 / 255, 0.25}, -w / 2 + 7 + i * 7, h / 2 - 9, 4, 4) end
    elseif acc == 'star' then
      G.begin()
      for i = 0, 9 do local a = -pi / 2 + i * pi / 5; local rr = i % 2 == 1 and 3.5 or 8.5; G.lineTo(3 + cos(a) * rr, top - 3 + sin(a) * rr) end
      G.close(); G.fill(color); G.stroke(INK, 1.5)
    elseif acc == 'crown' then
      G.begin(); G.moveTo(-11, top + 3); G.lineTo(-11, top - 7); G.lineTo(-5.5, top - 2); G.lineTo(0, top - 10); G.lineTo(5.5, top - 2)
      G.lineTo(11, top - 7); G.lineTo(11, top + 3); G.close(); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.circle(0, top - 1, 2.2); G.fill('#e0457b')
    elseif acc == 'cheeks' then
      G.begin(); G.ellipse(-1, 7, 3.6, 2.3, 0); G.ellipse(16, 7, 3, 2.1, 0); G.fill(color)
      G.begin(); G.arc(8, 6, 2.5, 0.2, pi - 0.2); G.stroke(INK, 1.5)
    elseif acc == 'spines' then
      G.begin(); G.moveTo(-7, top + 5); G.lineTo(-7, h / 2 - 4); G.moveTo(0, top + 5); G.lineTo(0, h / 2 - 4); G.stroke({0, 0, 0, 0.15}, 2)
      G.begin()
      for i = 0, 3 do local y = top + 9 + i * 8; G.moveTo(-w / 2, y); G.lineTo(-w / 2 - 4, y - 2); G.moveTo(w / 2, y + 4); G.lineTo(w / 2 + 4, y + 2) end
      G.stroke(INK, 1.3)
      for i = 0, 4 do local a = i / 5 * TAU; G.begin(); G.circle(-2 + cos(a) * 3.5, top - 2 + sin(a) * 3.5, 2.6); G.fill(color) end
      G.begin(); G.circle(-2, top - 2, 2); G.fill('#ffd23f')
    elseif acc == 'penguin' then
      G.begin(); G.ellipse(3, 7, 11, 11, 0); G.fill('#ffffff')
      G.begin(); G.moveTo(14, 2); G.lineTo(22, 4.5); G.lineTo(14, 7); G.close(); G.fill(color); G.stroke(INK, 1.3)
    elseif acc == 'frog' then
      G.begin(); G.arc(8, 2, 7, 0.3, pi - 0.3); G.stroke(INK, 1.8)
      G.begin(); G.ellipse(-3, 4, 3, 2, 0); G.fill({1, 140 / 255, 170 / 255, 0.6})
    elseif acc == 'stripes' then
      for i = 0, 2 do local y = top + 10 + i * 9; G.begin(); G.moveTo(-w / 2 + 1, y); G.quadTo(-w / 2 + 7, y + 2, -w / 2 + 10, y - 3); G.stroke(color, 2.6) end
      for _, x in ipairs({-4, 3, 10}) do G.begin(); G.moveTo(x, top + 1); G.lineTo(x + 1, top + 6); G.stroke(color, 2.6) end
      G.begin(); G.ellipse(10, 7, 8, 5, 0); G.fill('#ffffff')
    elseif acc == 'panda' then
      G.begin(); G.ellipse(4, -2, 6.5, 8, -0.3); G.ellipse(12.5, -2, 5.5, 8, 0.3); G.fill(color)
      G.begin(); G.ellipse(9, 6, 2.5, 1.8, 0); G.fill(color)
    elseif acc == 'helmet' then
      G.rrect(-w / 2 - 5, -8, 6, 17, 2); G.fill('#c9d2e3'); G.stroke(INK, 1.5)
      G.rrect(-4, -11, 22, 17, 7); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.arc(11, -4, 6, -1.6, -0.6); G.stroke({1, 1, 1, 0.6}, 2)
    elseif acc == 'lava' then
      G.begin(); G.moveTo(-w / 2 + 2, top + 12); G.lineTo(-8, top + 16); G.lineTo(-11, top + 24); G.lineTo(-4, top + 30)
      G.moveTo(-w / 2 + 4, h / 2 - 4); G.lineTo(-2, h / 2 - 10); G.lineTo(6, h / 2 - 6); G.moveTo(2, top + 3); G.lineTo(-2, top + 8)
      G.stroke({1, (120 + floor(sin(t * 4) * 40)) / 255, 30 / 255, 0.95}, 2)
    elseif acc == 'ring' then
      G.begin(); G.ellipse(0, 4, 27, 7, -0.2, 0, pi); G.stroke(color, 3.5)
    elseif acc == 'horns' then
      G.begin(); G.moveTo(-11, top + 3); G.quadTo(-15, top - 4, -12, top - 10); G.quadTo(-9, top - 3, -4, top + 1); G.close(); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.moveTo(7, top + 1); G.quadTo(12, top - 3, 15, top - 10); G.quadTo(17, top - 3, 14, top + 4); G.close(); G.fill(color); G.stroke(INK, 1.5)
    elseif acc == 'halo' then
      G.begin(); G.ellipse(2, top - 9, 10, 3, 0); G.stroke(color == '#ffffff' and '#fff8d6' or color, 3, 0.8 + 0.2 * sin(t * 3))
    elseif acc == 'unicorn' then
      G.begin(); G.moveTo(3, top + 1); G.lineTo(10, top - 15); G.lineTo(11, top + 2); G.close(); G.fill(color); G.stroke(INK, 1.5)
      G.begin(); G.moveTo(5, top - 3); G.lineTo(10, top - 1); G.moveTo(7, top - 8); G.lineTo(10.5, top - 7); G.stroke({29 / 255, 35 / 255, 64 / 255, 0.4}, 1)
    elseif acc == 'flame' then
      local fl = sin(t * 14) * 2
      G.begin(); G.moveTo(-9, top + 2); G.quadTo(-10, top - 10 - fl, -3, top - 15 - fl); G.quadTo(-4, top - 6, 2, top - 12 + fl)
      G.quadTo(5, top - 4, 9, top - 10 - fl); G.quadTo(12, top - 2, 9, top + 2); G.close(); G.fill(color)
      G.begin(); G.moveTo(-5, top + 2); G.quadTo(-4, top - 6, 0, top - 7 - fl); G.quadTo(3, top - 2, 5, top + 2); G.close(); G.fill('#ffd23f')
    elseif acc == 'visor' then
      G.rrect(-2, -8, 9, 8, 3); G.fill(color); G.rrect(9, -8, 8, 8, 3); G.fill(color)
      G.begin(); G.moveTo(7, -6); G.lineTo(9, -6); G.moveTo(-2, -6); G.lineTo(-w / 2, -8); G.stroke(INK, 1.5)
      G.begin(); G.moveTo(0, -6); G.lineTo(3, -6); G.moveTo(11, -6); G.lineTo(13, -6); G.stroke({1, 1, 1, 0.65}, 1.4)
      G.begin(); G.arc(8, 5, 3, 0.2, pi - 0.2); G.stroke(INK, 1.5)
    end
  end
  if ch.noEyes then return end
  local ey = ch.ey or -2
  G.begin(); G.ellipse(4, ey, 5, 6, 0); G.ellipse(12, ey, 4, 6, 0); G.fill('#ffffff')
  G.begin(); G.circle(6, ey + 1 + eyeDrop, 2.5); G.circle(13, ey + 1 + eyeDrop, 2.2); G.fill(INK)
end

function Dr.jetpack(flame)
  if flame then
    local fl = 6 + love.math.random() * 6
    for _, x in ipairs({-4.5, 4.5}) do
      G.begin(); G.moveTo(x - 3, 7); G.lineTo(x, 7 + fl); G.lineTo(x + 3, 7); G.fill('#ff5e3a')
      G.begin(); G.moveTo(x - 1.5, 7); G.lineTo(x, 7 + fl * 0.6); G.lineTo(x + 1.5, 7); G.fill('#ffd23f')
    end
  end
  for _, x in ipairs({-8, 1}) do
    G.rrect(x, -9, 7, 16, 3); G.fill('#c9d2e3'); G.stroke(INK, 1.8)
    G.rrect(x, -9, 7, 5, 2); G.fill('#e63946'); G.stroke(INK, 1.8)
  end
end

-- power-up icons, centred on (0,0), about 20px across
function Dr.icon(kind)
  if kind == 'magnet' then
    G.begin(); G.moveTo(-7, -8); G.lineTo(-7, 0); G.arc(0, 0, 7, pi, 0, true); G.lineTo(7, -8); G.stroke('#e63946', 6)
    G.begin(); G.moveTo(-7, -10); G.lineTo(-7, -5); G.moveTo(7, -10); G.lineTo(7, -5); G.stroke('#e8ebf3', 6)
  elseif kind == 'shield' then
    G.begin(); G.moveTo(0, -11); G.lineTo(9, -7); G.quadTo(9, 5, 0, 11); G.quadTo(-9, 5, -9, -7); G.close(); G.fill('#3fa9ff'); G.stroke(INK, 2)
    G.begin(); G.moveTo(0, -7); G.lineTo(0, 7); G.stroke({1, 1, 1, 0.8}, 2)
  elseif kind == 'star' then
    G.begin()
    for i = 0, 9 do local a = -pi / 2 + i * pi / 5; local r = i % 2 == 1 and 4.8 or 11; G.lineTo(cos(a) * r, sin(a) * r) end
    G.close(); G.fill('#ffd23f'); G.stroke(INK, 2)
  elseif kind == 'double' then
    G.begin(); G.circle(0, 0, 10); G.fill('#ffd23f'); G.stroke('#c98a00', 2)
    G.text('x2', 0, 1, {weight = 700, size = 11, align = 'center', base = 'middle', fill = INK})
  elseif kind == 'jump' then
    G.begin(); G.moveTo(0, -11); G.lineTo(8, -2); G.lineTo(3, -2); G.lineTo(3, 5); G.lineTo(-3, 5); G.lineTo(-3, -2); G.lineTo(-8, -2); G.close(); G.fill('#3f9e5a'); G.stroke(INK, 1.8)
    G.begin(); G.moveTo(-6, 7); G.lineTo(6, 7); G.moveTo(-6, 10); G.lineTo(6, 10); G.stroke(INK, 1.8)
  elseif kind == 'slow' then
    G.begin(); G.circle(0, 1, 9.5); G.fill('#ffffff'); G.stroke('#2a8f87', 2.5)
    G.begin(); G.moveTo(0, 1); G.lineTo(0, -5); G.moveTo(0, 1); G.lineTo(4, 3); G.stroke(INK, 2)
    G.fillRect('#2a8f87', -2.5, -12, 5, 3)
  elseif kind == 'shrink' then
    G.rrect(-10, -10, 20, 20, 4); G.dashed('#e0457b', 1.6, 3, 2)
    G.rrect(-4.5, -4.5, 9, 9, 2.5); G.fill('#ff8fb1'); G.stroke(INK, 1.6)
  elseif kind == 'gold' then
    for _, p in ipairs({{-5, 4}, {5, 4}, {0, -4}}) do G.begin(); G.circle(p[1], p[2], 6); G.fill('#ffd23f'); G.stroke('#c98a00', 1.8) end
  else
    Dr.jetpack(true)
  end
end

-- a floating power-up capsule
function Dr.power(x, y, kind, time, rainbow)
  local P = D.POWERS[kind]
  local ultra = kind == 'jet'
  local col = ultra and rainbow() or G.parse(P.color)
  y = y + sin(time * 3 + x * 0.01) * 5
  G.save(); lg.translate(x, y)
  if ultra then
    for i = 0, 9 do
      G.save(); lg.rotate(time * 1.5 + i * pi / 5)
      G.begin(); G.moveTo(0, 0); G.lineTo(-5, -44); G.lineTo(5, -44); G.close(); G.fill(rainbow(i * 36), 0.45)
      G.restore()
    end
    for i = 0, 3 do
      local a = time * 2 + i * pi / 2; local r = 28 + sin(time * 5 + i) * 4
      G.fillRect('#ffffff', cos(a) * r - 1.5, sin(a) * r - 1.5, 3, 3)
    end
  end
  -- soft glow (stands in for the canvas shadow blur)
  local glow = ultra and 10 or kind == 'magnet' and 4 or 7
  for k = 3, 1, -1 do G.fillCircle(col, 0, 0, 18 + glow * k / 3, 0.12) end
  G.begin(); G.circle(0, 0, 18); G.fill({1, 1, 1, 0.92}); G.stroke(col, ultra and 4 or 3)
  Dr.icon(kind)
  G.restore()
end

-- little spiky ball
function Dr.ball(x, y, rot)
  G.save(); lg.translate(x, y); lg.rotate(rot)
  G.begin()
  for i = 0, 19 do local a = i / 20 * TAU; local r = i % 2 == 1 and 11 or 18; G.lineTo(cos(a) * r, sin(a) * r) end
  G.close(); G.fill('#e8ebf3'); G.stroke(INK, 1.5)
  G.begin(); G.circle(0, 0, 11); G.fill('#4b3f72'); G.stroke(INK, 1.5)
  G.fillCircle({1, 1, 1, 0.35}, -3, -3, 3)
  G.restore()
end

-- walking monster ("grumble")
function Dr.blob(x, y, m, time)
  G.save(); lg.translate(x, y); if m.dead then lg.rotate(m.rot) end
  local step, face = sin(time * 14 + m.x), m.dir or 1
  G.fillRect(INK, -11, 10 + max(0, step) * 2, 8, 4); G.fillRect(INK, 3, 10 + max(0, -step) * 2, 8, 4)
  lg.scale(1 + step * 0.04, 1 - step * 0.04)
  G.begin(); G.moveTo(-17, 12); G.quadTo(-18, -16, 0, -16); G.quadTo(18, -16, 17, 12); G.close(); G.fill('#ff6b6b'); G.stroke(INK, 2.5)
  for _, sx in ipairs({-1, 1}) do G.begin(); G.moveTo(sx * 8, -14); G.lineTo(sx * 13, -25); G.lineTo(sx * 14, -12); G.close(); G.fill('#ffffff'); G.stroke(INK, 1.5) end
  G.begin(); G.ellipse(face * 3 - 5, -3, 4.5, 5, 0); G.ellipse(face * 3 + 5, -3, 4.5, 5, 0); G.fill('#ffffff')
  G.begin(); G.circle(face * 5 - 5, -2, 2.2); G.circle(face * 5 + 5, -2, 2.2); G.fill(INK)
  G.begin(); G.moveTo(face * 3 - 10, -10); G.lineTo(face * 3 - 2, -7); G.moveTo(face * 3 + 10, -10); G.lineTo(face * 3 + 2, -7); G.stroke(INK, 2.5)
  G.begin(); G.moveTo(face * 3 - 6, 5); G.lineTo(face * 3 - 3, 9); G.lineTo(face * 3, 5); G.lineTo(face * 3 + 3, 9); G.lineTo(face * 3 + 6, 5); G.close(); G.fill('#ffffff')
  G.restore()
end

-- flying monster
function Dr.bat(x, y, m, time)
  G.save(); lg.translate(x, y); if m.dead then lg.rotate(m.rot) end
  local flap = sin(time * 18 + m.ph)
  for _, sx in ipairs({-1, 1}) do
    G.begin(); G.moveTo(sx * 10, -2); G.lineTo(sx * 30, -10 - flap * 12); G.lineTo(sx * 24, 2 - flap * 4); G.lineTo(sx * 18, -1 - flap * 6); G.lineTo(sx * 12, 6); G.close()
    G.fill('#5b3f9e'); G.stroke(INK, 2)
  end
  G.begin(); G.circle(0, 0, 14); G.fill('#8e6bd6'); G.stroke(INK, 2)
  G.begin(); G.moveTo(-9, -10); G.lineTo(-7, -20); G.lineTo(-2, -13); G.fill('#8e6bd6'); G.stroke(INK, 2)
  G.begin(); G.moveTo(9, -10); G.lineTo(7, -20); G.lineTo(2, -13); G.fill('#8e6bd6'); G.stroke(INK, 2)
  G.begin(); G.ellipse(-5, -2, 4, 3.5, 0.3); G.ellipse(5, -2, 4, 3.5, -0.3); G.fill('#ffe14d')
  G.begin(); G.circle(-5, -1.5, 1.7); G.circle(5, -1.5, 1.7); G.fill(INK)
  G.begin(); G.moveTo(-4, 5); G.lineTo(-2.5, 10); G.lineTo(-1, 5); G.fill('#ffffff')
  G.begin(); G.moveTo(1, 5); G.lineTo(2.5, 10); G.lineTo(4, 5); G.fill('#ffffff')
  G.restore()
end

return Dr
