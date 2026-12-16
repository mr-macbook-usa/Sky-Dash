-- Sound effects, synthesised once at start-up from the same tone recipes as the web version.
local A = {muted = false}
local RATE = 22050
local sounds = {}

-- tones: list of {type, f0, f1, dur, vol, delay}
local function render(tones)
  local len = 0
  for _, t in ipairs(tones) do len = math.max(len, t[6] + t[4] + 0.03) end
  local n = math.floor(len * RATE)
  local buf = {}
  for i = 1, n do buf[i] = 0 end
  for _, t in ipairs(tones) do
    local kind, f0, f1, dur, vol, delay = t[1], t[2], t[3], t[4], t[5], t[6]
    local start = math.floor(delay * RATE)
    local count = math.floor(dur * RATE)
    local phase = 0
    for k = 0, count - 1 do
      local u = k / count
      local f = f0 * (f1 / f0) ^ u              -- exponential frequency ramp
      local g = vol * (0.001 / vol) ^ u          -- exponential fade
      phase = phase + f / RATE
      local p = phase % 1
      local s
      if kind == 'sine' then s = math.sin(p * 2 * math.pi)
      elseif kind == 'square' then s = p < 0.5 and 1 or -1
      elseif kind == 'sawtooth' then s = 2 * p - 1
      else s = 1 - 4 * math.abs(p - 0.5) end     -- triangle
      local idx = start + k + 1
      if idx <= n then buf[idx] = buf[idx] + s * g end
    end
  end
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  for i = 1, n do sd:setSample(i - 1, math.max(-1, math.min(1, buf[i] * 2.2))) end
  return love.audio.newSource(sd, 'static')
end

local function seq(kind, freqs, dur, vol, step, delay0)
  local t = {}
  for i, f in ipairs(freqs) do t[#t + 1] = {kind, f, f, dur, vol, (delay0 or 0) + (i - 1) * step} end
  return t
end

function A.load()
  local ok = pcall(function()
    sounds.jump = render({{'square', 380, 720, 0.12, 0.07, 0}})
    sounds.djump = render({{'square', 620, 1100, 0.14, 0.07, 0}})
    sounds.coin = render({{'sine', 988, 988, 0.06, 0.1, 0}, {'sine', 1319, 1319, 0.12, 0.1, 0.06}})
    sounds.die = render({{'sawtooth', 320, 50, 0.55, 0.12, 0}})
    sounds.shieldPop = render({{'square', 900, 200, 0.25, 0.08, 0}, {'sine', 300, 80, 0.3, 0.1, 0}})
    sounds.stomp = render({{'square', 220, 90, 0.12, 0.1, 0}, {'square', 660, 990, 0.1, 0.06, 0.05}})
    sounds.level = render(seq('triangle', {523, 659, 784, 1047}, 0.14, 0.1, 0.08))
    sounds.unlock = render(seq('sine', {784, 988, 1175, 1568, 1976}, 0.18, 0.09, 0.07, 0.35))
    local P = {magnet = {660, 880}, double = {660, 880}, jump = {523, 1047}, shield = {523, 784, 1047}, slow = {784, 523, 392}, shrink = {1047, 784, 523},
               star = {523, 659, 784, 1047, 1319}, gold = {784, 988, 1175, 1568, 1976}, jet = {392, 523, 659, 784, 1047, 1319, 1568, 2093}}
    for k, f in pairs(P) do
      local t = seq(k == 'jet' and 'square' or 'triangle', f, 0.16, k == 'jet' and 0.07 or 0.1, 0.07)
      if k == 'jet' then t[#t + 1] = {'sawtooth', 120, 900, 0.8, 0.05, 0.1} end
      sounds['power_' .. k] = render(t)
    end
  end)
  if not ok then sounds = {} end
end

function A.play(name)
  if A.muted then return end
  local s = sounds[name]
  if not s then return end
  local c = s:clone()
  c:play()
end

return A
