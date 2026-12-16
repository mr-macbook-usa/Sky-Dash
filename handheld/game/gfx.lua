-- A small 2D "canvas" layer on top of LÖVE, so the drawing code can mirror the web version:
-- paths (moveTo / lineTo / curves / arcs / ellipses / rounded rects), fill and stroke,
-- linear and radial gradients, clipping, global alpha and outlined text.
local lg = love.graphics
local G = {alpha = 1, S = 1, clipDepth = 0}
local sin, cos, pi, abs, max, min, floor, ceil, sqrt = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.floor, math.ceil, math.sqrt
local TAU = pi * 2

---------------------------------------------------------------- colours
local hexCache = {}
function G.hex(s, a)
  local key = a and (s .. a) or s
  local c = hexCache[key]
  if c then return c end
  local r, g, b = tonumber(s:sub(2, 3), 16), tonumber(s:sub(4, 5), 16), tonumber(s:sub(6, 7), 16)
  c = {r / 255, g / 255, b / 255, a or 1}
  hexCache[key] = c
  return c
end
function G.rgba(r, g, b, a) return {r / 255, g / 255, b / 255, a or 1} end
-- parse '#rrggbb', 'rgba(r,g,b,a)' or 'rgb(r,g,b)'
function G.parse(s)
  if type(s) == 'table' then return s end
  if s:sub(1, 1) == '#' then return G.hex(s) end
  local nums = {}
  for n in s:gmatch('[%d%.]+') do nums[#nums + 1] = tonumber(n) end
  return {nums[1] / 255, nums[2] / 255, nums[3] / 255, nums[4] or 1}
end
local function hue2rgb(p, q, t)
  if t < 0 then t = t + 1 end
  if t > 1 then t = t - 1 end
  if t < 1 / 6 then return p + (q - p) * 6 * t end
  if t < 1 / 2 then return q end
  if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
  return p
end
function G.hsl(h, s, l, a)
  h = (h % 360) / 360
  local q = l < 0.5 and l * (1 + s) or l + s - l * s
  local p = 2 * l - q
  return {hue2rgb(p, q, h + 1 / 3), hue2rgb(p, q, h), hue2rgb(p, q, h - 1 / 3), a or 1}
end
function G.mix(a, b, t)
  a, b = G.parse(a), G.parse(b)
  return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, (a[4] or 1) + ((b[4] or 1) - (a[4] or 1)) * t}
end
function G.withA(c, a) c = G.parse(c); return {c[1], c[2], c[3], a} end
function G.color(c, a)
  c = G.parse(c)
  lg.setColor(c[1], c[2], c[3], (c[4] or 1) * (a or 1) * G.alpha)
end

---------------------------------------------------------------- state stack
local stack = {}
function G.save()
  lg.push('all')
  stack[#stack + 1] = {alpha = G.alpha, clips = {}, clipDepth = G.clipDepth}
end
function G.restore()
  local s = table.remove(stack)
  if s and #s.clips > 0 then
    -- undo the stencil marks this level added
    for i = #s.clips, 1, -1 do
      local subs = s.clips[i]
      lg.stencil(function() G._fillSubsRaw(subs) end, 'decrement', 1, true)
    end
  end
  lg.pop()
  if s then G.alpha = s.alpha; G.clipDepth = s.clipDepth end
end

---------------------------------------------------------------- paths
local subs, cur, pend = {}, nil, nil
function G.begin() subs = {}; cur = nil; pend = nil end
function G.moveTo(x, y) cur = {x, y}; subs[#subs + 1] = cur; pend = nil end
function G.lineTo(x, y)
  if not cur then
    if pend then G.moveTo(pend[1], pend[2]) else return G.moveTo(x, y) end
  end
  local n = #cur
  if cur[n - 1] == x and cur[n] == y then return end
  cur[n + 1] = x; cur[n + 2] = y
end
function G.close()
  if cur then cur.closed = true; pend = {cur[1], cur[2]}; cur = nil end
end
local function lastPt()
  if cur then return cur[#cur - 1], cur[#cur] end
  if pend then return pend[1], pend[2] end
  return 0, 0
end
function G.quadTo(cx, cy, x, y)
  local x0, y0 = lastPt()
  if not cur then G.moveTo(x0, y0) end
  for i = 1, 8 do
    local t = i / 8; local u = 1 - t
    G.lineTo(u * u * x0 + 2 * u * t * cx + t * t * x, u * u * y0 + 2 * u * t * cy + t * t * y)
  end
end
function G.bezierTo(c1x, c1y, c2x, c2y, x, y)
  local x0, y0 = lastPt()
  if not cur then G.moveTo(x0, y0) end
  for i = 1, 12 do
    local t = i / 12; local u = 1 - t
    G.lineTo(u * u * u * x0 + 3 * u * u * t * c1x + 3 * u * t * t * c2x + t * t * t * x,
             u * u * u * y0 + 3 * u * u * t * c1y + 3 * u * t * t * c2y + t * t * t * y)
  end
end
local function sweepOf(a0, a1, ccw)
  if not ccw then
    if a1 - a0 >= TAU then return TAU end
    local s = (a1 - a0) % TAU
    if s == 0 and a1 ~= a0 then s = TAU end
    return s
  else
    if a0 - a1 >= TAU then return -TAU end
    local s = (a0 - a1) % TAU
    if s == 0 and a1 ~= a0 then s = TAU end
    return -s
  end
end
-- canvas ellipse(); arc() is the circular case
function G.ellipse(cx, cy, rx, ry, rot, a0, a1, ccw)
  a0 = a0 or 0; a1 = a1 or TAU; rot = rot or 0
  local sw = sweepOf(a0, a1, ccw)
  local full = abs(sw) >= TAU - 1e-6
  local r = max(rx, ry)
  local n = ceil(abs(sw) / TAU * min(96, max(12, 8 + r * 0.9)))
  local cr, sr = cos(rot), sin(rot)
  local last = full and n - 1 or n
  for i = 0, last do
    local a = a0 + sw * i / n
    local ex, ey = rx * cos(a), ry * sin(a)
    local x, y = cx + ex * cr - ey * sr, cy + ex * sr + ey * cr
    if i == 0 then
      if full then G.moveTo(x, y) else G.lineTo(x, y) end
    else
      G.lineTo(x, y)
    end
  end
  if full then cur.closed = true end
end
function G.arc(cx, cy, r, a0, a1, ccw) G.ellipse(cx, cy, r, r, 0, a0, a1, ccw) end
function G.circle(cx, cy, r) G.ellipse(cx, cy, r, r, 0, 0, TAU) end
function G.rect(x, y, w, h)
  G.moveTo(x, y); G.lineTo(x + w, y); G.lineTo(x + w, y + h); G.lineTo(x, y + h); G.close()
end
-- rounded rectangle as its own path (like the web's rrect helper)
function G.rrect(x, y, w, h, r)
  G.begin()
  r = min(r, abs(w) / 2, abs(h) / 2)
  if r <= 0.01 then G.rect(x, y, w, h); return end
  local n = r > 6 and 6 or 4
  local function corner(cx, cy, a)
    for i = 0, n do
      local t = a + (pi / 2) * i / n
      G.lineTo(cx + cos(t) * r, cy + sin(t) * r)
    end
  end
  G.moveTo(x + r, y)
  corner(x + w - r, y + r, -pi / 2)
  corner(x + w - r, y + h - r, 0)
  corner(x + r, y + h - r, pi / 2)
  corner(x + r, y + r, pi)
  G.close()
end

---------------------------------------------------------------- filling
local function convex(p)
  local n = #p / 2
  if n < 4 then return true end
  local sign = 0
  for i = 0, n - 1 do
    local ax, ay = p[i * 2 + 1], p[i * 2 + 2]
    local j = (i + 1) % n; local k = (i + 2) % n
    local bx, by = p[j * 2 + 1], p[j * 2 + 2]
    local cx, cy = p[k * 2 + 1], p[k * 2 + 2]
    local cr = (bx - ax) * (cy - by) - (by - ay) * (cx - bx)
    if cr > 1e-9 then
      if sign < 0 then return false end
      sign = 1
    elseif cr < -1e-9 then
      if sign > 0 then return false end
      sign = -1
    end
  end
  return true
end
local triangulate = love.math.triangulate
local function fillSub(p)
  if #p < 6 then return end
  if convex(p) then
    lg.polygon('fill', p)
  else
    local ok, tris = pcall(triangulate, p)
    if ok then
      for i = 1, #tris do lg.polygon('fill', tris[i]) end
    else
      -- fall back to a fan from the centroid (fine for star-shaped outlines)
      local cx, cy, n = 0, 0, #p / 2
      for i = 1, #p, 2 do cx = cx + p[i]; cy = cy + p[i + 1] end
      cx, cy = cx / n, cy / n
      for i = 1, #p, 2 do
        local j = i + 2 > #p and 1 or i + 2
        lg.polygon('fill', cx, cy, p[i], p[i + 1], p[j], p[j + 1])
      end
    end
  end
end
function G._fillSubsRaw(list)
  for i = 1, #list do fillSub(list[i]) end
end
local function bbox(list)
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, p in ipairs(list) do
    for i = 1, #p, 2 do
      local x, y = p[i], p[i + 1]
      if x < x0 then x0 = x end
      if x > x1 then x1 = x end
      if y < y0 then y0 = y end
      if y > y1 then y1 = y end
    end
  end
  return x0, y0, x1, y1
end

-- gradients: {kind='linear', x0,y0,x1,y1, stops={{t,color},...}} or {kind='radial', x,y,r0,r1, stops}
function G.linear(x0, y0, x1, y1, stops)
  for _, s in ipairs(stops) do s[2] = G.parse(s[2]) end
  return {kind = 'linear', x0 = x0, y0 = y0, x1 = x1, y1 = y1, stops = stops}
end
function G.radial(x, y, r0, r1, stops)
  for _, s in ipairs(stops) do s[2] = G.parse(s[2]) end
  return {kind = 'radial', x = x, y = y, r0 = r0, r1 = r1, stops = stops}
end
local stripMesh, triMesh
local function meshes()
  if not stripMesh then
    stripMesh = lg.newMesh(1024, 'strip', 'stream')
    triMesh = lg.newMesh(1200, 'triangles', 'stream')
  end
end
local function vcol(c, a) return c[1], c[2], c[3], (c[4] or 1) * (a or 1) * G.alpha end
-- paints a gradient over the box (bx0,by0)-(bx1,by1) (local coordinates)
local function paintBox(gr, bx0, by0, bx1, by1)
  meshes()
  local st = gr.stops
  if gr.kind == 'linear' then
    local dx, dy = gr.x1 - gr.x0, gr.y1 - gr.y0
    local L = sqrt(dx * dx + dy * dy)
    if L < 1e-6 then L = 1e-6 end
    local ang = math.atan2(dy, dx)
    local ca, sa = cos(-ang), sin(-ang)
    -- box corners in gradient space
    local umin, umax, vmin, vmax = math.huge, -math.huge, math.huge, -math.huge
    for _, c in ipairs({{bx0, by0}, {bx1, by0}, {bx1, by1}, {bx0, by1}}) do
      local x, y = c[1] - gr.x0, c[2] - gr.y0
      local u, v = x * ca - y * sa, x * sa + y * ca
      umin = min(umin, u); umax = max(umax, u); vmin = min(vmin, v); vmax = max(vmax, v)
    end
    local verts = {}
    local function add(u, c)
      local r, g, b, a = vcol(c)
      verts[#verts + 1] = {u, vmin - 1, 0, 0, r, g, b, a}
      verts[#verts + 1] = {u, vmax + 1, 0, 0, r, g, b, a}
    end
    add(min(umin, 0) - 1, st[1][2])
    for _, s in ipairs(st) do add(s[1] * L, s[2]) end
    add(max(umax, L) + 1, st[#st][2])
    stripMesh:setVertices(verts)
    stripMesh:setDrawRange(1, #verts)
    lg.push()
    lg.translate(gr.x0, gr.y0)
    lg.rotate(ang)
    lg.setColor(1, 1, 1, 1)
    lg.draw(stripMesh)
    lg.pop()
  else
    local far = sqrt(max((bx0 - gr.x) ^ 2, (bx1 - gr.x) ^ 2) + max((by0 - gr.y) ^ 2, (by1 - gr.y) ^ 2)) + 2
    local rings = {{0, st[1][2]}}
    for _, s in ipairs(st) do rings[#rings + 1] = {gr.r0 + s[1] * (gr.r1 - gr.r0), s[2]} end
    rings[#rings + 1] = {max(far, gr.r1 + 1), st[#st][2]}
    local verts, N = {}, 28
    for k = 1, #rings - 1 do
      local ra, ca_ = rings[k][1], rings[k][2]
      local rb, cb = rings[k + 1][1], rings[k + 1][2]
      if rb > ra then
        local r1, g1, b1, a1 = vcol(ca_)
        local r2, g2, b2, a2 = vcol(cb)
        for i = 0, N - 1 do
          local t0, t1 = i / N * TAU, (i + 1) / N * TAU
          local c0, s0, c1, s1 = cos(t0), sin(t0), cos(t1), sin(t1)
          local p1 = {gr.x + c0 * ra, gr.y + s0 * ra, 0, 0, r1, g1, b1, a1}
          local p2 = {gr.x + c1 * ra, gr.y + s1 * ra, 0, 0, r1, g1, b1, a1}
          local p3 = {gr.x + c0 * rb, gr.y + s0 * rb, 0, 0, r2, g2, b2, a2}
          local p4 = {gr.x + c1 * rb, gr.y + s1 * rb, 0, 0, r2, g2, b2, a2}
          verts[#verts + 1] = p1; verts[#verts + 1] = p3; verts[#verts + 1] = p2
          verts[#verts + 1] = p2; verts[#verts + 1] = p3; verts[#verts + 1] = p4
        end
      end
    end
    if #verts > 1200 then for i = #verts, 1201, -1 do verts[i] = nil end end
    triMesh:setVertices(verts)
    triMesh:setDrawRange(1, #verts)
    lg.setColor(1, 1, 1, 1)
    lg.draw(triMesh)
  end
end
-- a gradient-filled rectangle, no stencil needed
function G.gradRect(gr, x, y, w, h)
  lg.push('all')
  if gr.kind == 'linear' and G.clipDepth == 0 then
    lg.setScissor() -- (no-op; keeps state symmetrical)
  end
  G.begin(); G.rect(x, y, w, h)
  local list = subs
  lg.stencil(function() G._fillSubsRaw(list) end, 'increment', 1, true)
  lg.setStencilTest('greater', G.clipDepth)
  paintBox(gr, x, y, x + w, y + h)
  lg.setStencilTest()
  lg.stencil(function() G._fillSubsRaw(list) end, 'decrement', 1, true)
  lg.pop()
end
-- vertical linear gradient over a rectangle, drawn directly as a mesh (fast path for skies)
function G.vgradRect(x, y, w, h, stops)
  meshes()
  local verts = {}
  for _, s in ipairs(stops) do
    local c = G.parse(s[2])
    local r, g, b, a = vcol(c)
    local yy = y + s[1] * h
    verts[#verts + 1] = {x, yy, 0, 0, r, g, b, a}
    verts[#verts + 1] = {x + w, yy, 0, 0, r, g, b, a}
  end
  stripMesh:setVertices(verts)
  stripMesh:setDrawRange(1, #verts)
  lg.setColor(1, 1, 1, 1)
  lg.draw(stripMesh)
end
-- horizontal-strip gradient where every column can have its own top (used for the Earth's glow)
function G.drawStrip(verts)
  meshes()
  stripMesh:setVertices(verts)
  stripMesh:setDrawRange(1, #verts)
  lg.setColor(1, 1, 1, 1)
  lg.draw(stripMesh)
end

function G.fill(paint, a)
  if not paint then return end
  if type(paint) == 'table' and paint.kind then
    local list = subs
    local x0, y0, x1, y1 = bbox(list)
    if x0 > x1 then return end
    lg.push('all')
    lg.stencil(function() G._fillSubsRaw(list) end, 'increment', 1, true)
    lg.setStencilTest('greater', G.clipDepth)
    paintBox(paint, x0, y0, x1, y1)
    lg.setStencilTest()
    lg.stencil(function() G._fillSubsRaw(list) end, 'decrement', 1, true)
    lg.pop()
    return
  end
  G.color(paint, a)
  G._fillSubsRaw(subs)
end
function G.stroke(color, width, a)
  if not color then return end
  G.color(color, a)
  lg.setLineWidth(width or 1)
  for _, p in ipairs(subs) do
    local n = #p
    if n >= 4 then
      if p.closed and n >= 6 then
        local q = {}
        for i = 1, n do q[i] = p[i] end
        q[n + 1] = p[1]; q[n + 2] = p[2]
        lg.line(q)
      else
        lg.line(p)
      end
    end
  end
end
-- clip to the current path until the matching restore()
function G.clip()
  local list = subs
  lg.stencil(function() G._fillSubsRaw(list) end, 'increment', 1, true)
  G.clipDepth = G.clipDepth + 1
  lg.setStencilTest('greater', G.clipDepth - 1)
  local top = stack[#stack]
  if top then top.clips[#top.clips + 1] = list end
end
function G.path() return subs end

-- quick shapes
function G.fillRect(c, x, y, w, h, a) G.color(c, a); lg.rectangle('fill', x, y, w, h) end
function G.strokeRect(c, lw, x, y, w, h) G.color(c); lg.setLineWidth(lw); lg.rectangle('line', x, y, w, h) end
function G.fillCircle(c, x, y, r, a) G.color(c, a); lg.circle('fill', x, y, r, max(10, min(48, floor(8 + r * 0.9)))) end
function G.fillEllipse(c, x, y, rx, ry, a) G.color(c, a); lg.ellipse('fill', x, y, rx, ry, max(12, min(48, floor(8 + max(rx, ry) * 0.9)))) end

---------------------------------------------------------------- text
local fontFiles = {[700] = 'fonts/Fredoka-Bold.ttf', [500] = 'fonts/Fredoka-Medium.ttf'}
local fonts = {}
function G.font(weight, size)
  local px = max(6, floor(size * G.S + 0.5))
  local key = weight * 10000 + px
  local f = fonts[key]
  if not f then
    f = lg.newFont(fontFiles[weight] or fontFiles[500], px)
    fonts[key] = f
  end
  return f
end
function G.textWidth(str, weight, size) return G.font(weight, size):getWidth(str) / G.S end
local OFF8, OFF16 = {}, {}
for i = 0, 7 do OFF8[#OFF8 + 1] = {cos(i / 8 * TAU), sin(i / 8 * TAU)} end
for i = 0, 15 do OFF16[#OFF16 + 1] = {cos(i / 16 * TAU), sin(i / 16 * TAU)} end
-- o = {weight=, size=, align='left'|'center'|'right', base='alpha'|'middle'|'top', fill=, stroke=, lw=, colors=fn(i)}
function G.text(str, x, y, o)
  str = tostring(str)
  local f = G.font(o.weight or 700, o.size or 20)
  local S = G.S
  local w = f:getWidth(str)
  local ox = (o.align == 'center' and w / 2) or (o.align == 'right' and w) or 0
  local oy = (o.base == 'middle' and f:getHeight() / 2) or (o.base == 'top' and 0) or f:getBaseline()
  lg.push()
  lg.translate(x, y)
  lg.scale(1 / S)
  lg.setFont(f)
  if o.stroke and (o.lw or 0) > 0 then
    G.color(o.stroke)
    local r = o.lw / 2 * S
    local offs = r > 2.5 and OFF16 or OFF8
    for _, d in ipairs(offs) do lg.print(str, -ox + d[1] * r, -oy + d[2] * r) end
  end
  if o.colors then
    -- per-letter colours (rainbow titles)
    local xx = -ox
    local n = 0
    for _, cp in utf8.codes(str) do
      local ch = utf8.char(cp)
      G.color(o.colors(n, (xx + ox) / max(1, w)))
      lg.print(ch, xx, -oy)
      xx = xx + f:getWidth(ch)
      n = n + 1
    end
  else
    G.color(o.fill or '#ffffff')
    lg.print(str, -ox, -oy)
  end
  lg.pop()
  return w / S
end

-- dashed outline of the current path
function G.dashed(color, width, on, off)
  G.color(color); lg.setLineWidth(width)
  for _, p in ipairs(subs) do
    local q = {}
    for i = 1, #p do q[i] = p[i] end
    if p.closed then q[#q + 1] = p[1]; q[#q + 1] = p[2] end
    local draw, left = true, on
    for i = 1, #q - 2, 2 do
      local x0, y0, x1, y1 = q[i], q[i + 1], q[i + 2], q[i + 3]
      local seg = sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
      local pos = 0
      while pos < seg do
        local step = min(left, seg - pos)
        if draw then
          local t0, t1 = pos / seg, (pos + step) / seg
          lg.line(x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0, x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1)
        end
        pos = pos + step; left = left - step
        if left <= 1e-6 then draw = not draw; left = draw and on or off end
      end
    end
  end
end

return G
