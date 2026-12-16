-- Progress saved on the device (LÖVE's save folder; PortMaster points it at the port's conf/ folder).
local Save = {}
local FILE = 'skydash_save.lua'

local function ser(v, ind)
  local t = type(v)
  if t == 'number' then return string.format('%.17g', v) end
  if t == 'boolean' then return tostring(v) end
  if t == 'string' then return string.format('%q', v) end
  if t == 'table' then
    local out = {'{'}
    local n = #v
    for i = 1, n do out[#out + 1] = ser(v[i]) .. ',' end
    for k, val in pairs(v) do
      if not (type(k) == 'number' and k >= 1 and k <= n and k % 1 == 0) then
        local key = type(k) == 'string' and k:match('^[%a_][%w_]*$') and k or '[' .. ser(k) .. ']'
        out[#out + 1] = key .. '=' .. ser(val) .. ','
      end
    end
    out[#out + 1] = '}'
    return table.concat(out)
  end
  return 'nil'
end

function Save.load()
  if not love.filesystem.getInfo(FILE) then return nil end
  local src = love.filesystem.read(FILE)
  if not src then return nil end
  local fn = load('return ' .. src, 'save', 't', {})
  if not fn then return nil end
  local ok, data = pcall(fn)
  if ok and type(data) == 'table' then return data end
  return nil
end

function Save.write(data)
  local tmp = FILE .. '.tmp'
  local ok = love.filesystem.write(tmp, ser(data))
  if ok then
    -- replace in one step where possible so a power-off mid-save can't wipe progress
    local dir = love.filesystem.getSaveDirectory()
    local renamed = os.rename(dir .. '/' .. tmp, dir .. '/' .. FILE)
    if not renamed then love.filesystem.write(FILE, ser(data)); love.filesystem.remove(tmp) end
  end
end

return Save
