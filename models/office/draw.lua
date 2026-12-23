-- Draws the office (a small game studio): floors, walls and shadows (ground.png),
-- furniture (objects.png), map data (map.json) and a mock-up (preview.png).
-- One light, from the top left. Run from the project root:
--   aseprite -b --script models/office/draw.lua
local dir = app.fs.filePath(debug.getinfo(1, "S").source:sub(2))
local T, W, H = 32, 32, 26
local pc = app.pixelColor

---------------------------------------------------------------- colour
local function hex(h)
  return pc.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255)
end
-- ramps run dark -> light; shadows lean cool, highlights lean warm
local function ramp(...) local r = {} for i, h in ipairs({...}) do r[i] = hex(h) end return r end
local oak    = ramp("7d5f55","a98468","c2a07c","d1b28b","dfc59e")
local walnut = ramp("2e1c2b","4a2c33","6b4038","8c5940","ad774c")
local paint  = ramp("6f6a86","a7a0ae","cfc5c0","e4dacb","f3ebd8")
local teal   = ramp("1f2b45","2b4260","34566f","40697c","558189")
local stone  = ramp("1f1b2e","332e47","4b4563","6a6384","8e87a3")
local metal  = ramp("2b2d42","4a5070","737c99","a5adc2","dbe0e8")
local leaf   = ramp("17352f","235239","35733f","559447","8dbb53")
local pine   = ramp("122b33","1b4442","286150","3f7f57","6ea562")
local grass  = ramp("3b7048","4d8a49","62a34e","79b755","99ca62")
local sand   = ramp("93765f","b89a6e","d2b881","e2cc96","efdeae")
local water  = ramp("243a6b","2d5a8c","3b7fa8","57a3bd","a6dcd8")
local bark   = ramp("2b1a28","46282c","653b30","865234","a8713f")
local coral  = ramp("5e2140","8f2f45","bf4a47","df7052","f19c68")
local mustard= ramp("6e3d35","a5642f","d29433","eebd48","fbe07a")
local violet = ramp("2a1f4a","43316e","604a94","8468b4","ad92d2")
local white, ink = hex("f8f4ea"), hex("1a1420")

local function blend(a, b, t)
  return pc.rgba(
    math.floor(pc.rgbaR(a)*(1-t) + pc.rgbaR(b)*t + 0.5),
    math.floor(pc.rgbaG(a)*(1-t) + pc.rgbaG(b)*t + 0.5),
    math.floor(pc.rgbaB(a)*(1-t) + pc.rgbaB(b)*t + 0.5), 255)
end
local shade, warm = hex("1d1640"), hex("fff0b8")

---------------------------------------------------------------- drawing
local function hash(x, y, s)
  local n = (x*374761393 + y*668265263 + (s or 0)*1442695041) & 0xffffffff
  n = ((n ~ (n >> 13)) * 1274126177) & 0xffffffff
  return ((n ~ (n >> 16)) & 0xffff) / 65536
end
local function smooth(x, y, size, s)  -- soft value noise
  local gx, gy = x // size, y // size
  local fx, fy = (x % size)/size, (y % size)/size
  local a = hash(gx, gy, s)*(1-fx) + hash(gx+1, gy, s)*fx
  local b = hash(gx, gy+1, s)*(1-fx) + hash(gx+1, gy+1, s)*fx
  return a*(1-fy) + b*fy
end
local function inside(img, x, y) return x >= 0 and y >= 0 and x < img.width and y < img.height end
local function px(img, x, y, c) if inside(img, x, y) then img:drawPixel(x, y, c) end end
local function rect(img, x, y, w, h, c)
  for j = y, y+h-1 do for i = x, x+w-1 do px(img, i, j, c) end end
end
local function tint(img, x, y, c, t)  -- blend over what is already there
  if not inside(img, x, y) then return end
  local under = img:getPixel(x, y)
  if pc.rgbaA(under) > 0 then img:drawPixel(x, y, blend(under, c, t)) end
end
-- a slab: rounded corners, lit top and left edge, dark bottom and right, own-colour outline
local function slab(img, x, y, w, h, r, base)
  base = base or 3
  rect(img, x+1, y, w-2, h, r[1]); rect(img, x, y+1, w, h-2, r[1])
  rect(img, x+1, y+1, w-2, h-2, r[base])
  rect(img, x+1, y+1, w-2, 1, r[math.min(base+2, #r)]); rect(img, x+1, y+1, 1, h-2, r[math.min(base+1, #r)])
  rect(img, x+1, y+h-2, w-2, 1, r[math.max(base-1, 1)]); rect(img, x+w-2, y+2, 1, h-3, r[math.max(base-1, 1)])
end
local function ball(img, cx, cy, rx, ry, r)  -- shaded from the top left
  for j = -ry, ry do for i = -rx, rx do
    local d = (i/(rx+0.4))^2 + (j/(ry+0.4))^2
    if d <= 1 then
      local l = -(i/rx + j/ry)*0.65 - d*0.35 + (hash(cx+i, cy+j, 5)-0.5)*0.25
      local n = d > 0.82 and (l > 0.2 and 2 or 1) or l > 0.55 and 5 or l > 0.2 and 4 or l > -0.3 and 3 or 2
      px(img, cx+i, cy+j, r[n])
    end
  end end
end
local function art(img, x, y, rows, pal)  -- hand-placed pixels
  for j, row in ipairs(rows) do
    for i = 1, #row do
      local c = pal[row:sub(i, i)]
      if c then px(img, x+i-1, y+j-1, c) end
    end
  end
end
local leafShape = { ".lll.", "lllll", "mmmm.", ".dd.." }
-- foliage: a dark mass, then clumps of leaves that get lighter toward the light
local function canopy(img, lobes, r, seed)
  for _, b in ipairs(lobes) do
    for j = -b[4], b[4] do for i = -b[3], b[3] do
      if (i/b[3])^2 + (j/b[4])^2 <= 1 + (hash(b[1]+i, b[2]+j, seed)-0.6)*0.35 then px(img, b[1]+i, b[2]+j, r[2]) end
    end end
  end
  for li, b in ipairs(lobes) do
    for n = 1, (b[3]*b[4])//7 do
      local a, d = hash(n, li, seed)*6.283, math.sqrt(hash(n, li, seed+1))*0.88
      local x, y = math.floor(b[1] + math.cos(a)*d*b[3]), math.floor(b[2] + math.sin(a)*d*b[4])
      local l = -((x-b[1])/b[3] + (y-b[2])/b[4])
      local k = l > 0.55 and 4 or l > -0.35 and 3 or 2
      art(img, x-2, y-2, leafShape, { l=r[k+1], m=r[k], d=r[k-1] })
    end
  end
  local edge = {}
  for y = 0, img.height-1 do for x = 0, img.width-1 do
    if pc.rgbaA(img:getPixel(x, y)) > 0 then
      for _, o in ipairs({{-1,0},{1,0},{0,-1},{0,1}}) do
        local nx, ny = x+o[1], y+o[2]
        if not inside(img, nx, ny) or pc.rgbaA(img:getPixel(nx, ny)) == 0 then edge[#edge+1] = {x, y} break end
      end
    end
  end end
  for _, p in ipairs(edge) do px(img, p[1], p[2], r[1]) end
end

---------------------------------------------------------------- map
-- # wall, . wood, m carpet, k kitchen tile, g grass, p path, w pond
local function rep(c, n) return string.rep(c, n) end
local wall   = rep("#", 32)
local studio = "#" .. rep(".", 13) .. "#" .. rep("m", 8) .. "#" .. rep("k", 7) .. "#"
local doorway = "#" .. rep(".", 14) .. rep("m", 8) .. "." .. rep("k", 7) .. "#"
local gap    = "######" .. ".." .. rep("#", 18) .. ".." .. "####"
local rooms  = "#" .. rep(".", 13) .. "#" .. rep("m", 16) .. "#"
local rooms2 = "#" .. rep(".", 13) .. "." .. rep("m", 16) .. "#"
local shut   = "######" .. ".." .. rep("#", 24)
local layout = {
  wall, wall,
  studio, studio, studio, studio,
  doorway, doorway,
  studio, studio,
  gap, gap,
  rooms, rooms, rooms2, rooms2, rooms, rooms,
  shut, shut,
  "#" .. "gggggpp" .. rep("g", 13) .. "ww" .. rep("g", 8) .. "#",
  "#" .. "gggggpp" .. rep("g", 10) .. rep("w", 5) .. rep("g", 8) .. "#",
  "#" .. rep("p", 17) .. rep("w", 5) .. rep("g", 8) .. "#",
  "#" .. rep("g", 18) .. rep("w", 4) .. rep("g", 8) .. "#",
  "#" .. rep("g", 30) .. "#",  -- no water here, so the east end stays reachable
  wall,
}
local function cell(x, y)
  if x < 0 or y < 0 or x >= W or y >= H then return "#" end
  return layout[y+1]:sub(x+1, x+1)
end
-- how much of kind k surrounds a pixel; 0.5 is the tile border, so edges can curve
local function amount(k, x, y)
  local fx, fy = (x - T/2)/T, (y - T/2)/T
  local gx, gy = math.floor(fx), math.floor(fy)
  fx, fy = fx-gx, fy-gy
  local function v(i, j)
    local c = cell(i, j)
    if c == "#" then c = cell(math.max(1, math.min(W-2, i)), math.max(2, math.min(H-2, j))) end
    return c == k and 1 or 0
  end
  return (v(gx,gy)*(1-fx) + v(gx+1,gy)*fx)*(1-fy) + (v(gx,gy+1)*(1-fx) + v(gx+1,gy+1)*fx)*fy
end

---------------------------------------------------------------- ground
local g = Image(W*T, H*T, ColorMode.RGB)

local function woodPixel(x, y)
  local row = y // 8
  local u = x + (hash(row, 0, 2)*96)//1
  local plank = u // 48
  local tone = hash(plank, row, 3)
  local c = tone < 0.3 and blend(oak[3], oak[4], 0.3) or tone < 0.75 and oak[4] or blend(oak[4], oak[5], 0.5)
  if y % 8 == 7 then return oak[2] end
  if u % 48 == 0 then return oak[2] end
  if y % 8 == 0 then return blend(c, oak[5], 0.5) end
  if smooth(x*1, y*6, 12, 4) > 0.68 then return blend(c, oak[2], 0.28) end
  return c
end
local function carpetPixel(x, y)
  local c = teal[3]
  if (x + y) % 4 == 0 then c = blend(teal[3], teal[4], 0.45) end
  if hash(x, y, 6) < 0.06 then c = teal[2] elseif hash(x, y, 7) < 0.04 then c = teal[4] end
  return c
end
local function parkPixel(x, y)
  local n = (hash(x//2, y//2, 8)-0.5)*0.22 + (smooth(x, y, 14, 9)-0.5)*0.3
  local w = amount("w", x, y) + n*0.6
  if w > 0.52 then
    local c = w > 0.86 and water[2] or water[3]
    if w < 0.6 then c = water[4] end
    if (y + (smooth(x, y, 24, 10)*9)//1) % 11 == 0 and smooth(x, y, 9, 11) > 0.62 then c = water[4] end
    return c
  end
  if w > 0.45 then return sand[1] end
  if w > 0.36 then return sand[2] end
  if amount("p", x, y) + n > 0.5 then
    local c = smooth(x, y, 20, 12) > 0.55 and sand[4] or blend(sand[3], sand[4], 0.6)
    if hash(x, y, 13) < 0.035 then c = sand[2] elseif hash(x, y-1, 13) < 0.035 then c = sand[5] end
    return c
  end
  if amount("p", x, y) + n > 0.42 then return grass[2] end
  local patch = smooth(x, y, 40, 14) + (hash(x, y, 15)-0.5)*0.12
  return patch > 0.6 and blend(grass[3], grass[4], 0.55) or patch < 0.38 and blend(grass[3], grass[2], 0.4) or grass[3]
end

local function kitchenPixel(x, y)  -- checkered tiles with grout
  local c = ((x // 16) + (y // 16)) % 2 == 0 and paint[5] or paint[4]
  if x % 16 == 0 or y % 16 == 0 then c = paint[3] end
  if hash(x // 16, y // 16, 30) < 0.12 then c = blend(c, white, 0.25) end
  return c
end

local function face(x, y) return cell(x, y) == "#" and cell(x, y+1) ~= "#" end
local function upperFace(x, y) return cell(x, y) == "#" and y+2 < H and face(x, y+1) end

for y = 0, H*T-1 do for x = 0, W*T-1 do
  local tx, ty = x // T, y // T
  local k = cell(tx, ty)
  local c
  if k == "." then c = woodPixel(x, y)
  elseif k == "m" then c = carpetPixel(x, y)
  elseif k == "k" then c = kitchenPixel(x, y)
  elseif k ~= "#" then c = parkPixel(x, y)
  elseif face(tx, ty) or upperFace(tx, ty) then
    local h = y % T + (face(tx, ty) and upperFace(tx, ty-1) and T or 0)  -- 0 top .. 63 floor
    if h < 3 then c = stone[4] elseif h == 3 then c = stone[1]
    elseif h < 8 then c = paint[3]
    elseif h < 44 then
      c = paint[4]
      if hash(x, y, 16) < 0.05 then c = blend(paint[4], paint[3], 0.6) end
    elseif h == 44 then c = paint[5] elseif h == 45 then c = paint[2]
    elseif h < 58 then  -- wood panelling
      c = x % 16 == 0 and walnut[3] or x % 16 == 1 and walnut[5] or walnut[4]
      if h == 46 then c = walnut[5] elseif h == 57 then c = walnut[3] end
    elseif h < 63 then c = h == 58 and walnut[3] or walnut[2]
    else c = walnut[1] end
  else
    c = stone[2]
    local lx, ly = x % T, y % T
    if cell(tx-1, ty) ~= "#" then if lx < 1 then c = stone[1] elseif lx < 4 then c = stone[4] end end
    if cell(tx+1, ty) ~= "#" then if lx > 30 then c = stone[1] elseif lx > 27 then c = stone[3] end end
    if cell(tx, ty-1) ~= "#" then if ly < 1 then c = stone[1] elseif ly < 4 then c = stone[4] end end
  end
  g:drawPixel(x, y, c)
end end

-- soft shadows thrown by walls onto whatever lies below or to the right
for y = 0, H*T-1 do for x = 0, W*T-1 do
  local tx, ty = x // T, y // T
  if cell(tx, ty) ~= "#" then
    if cell(tx, ty-1) == "#" and y % T < 9 then tint(g, x, y, shade, y % T < 4 and 0.34 or 0.2) end
    if cell(tx-1, ty) == "#" and x % T < 6 then tint(g, x, y, shade, x % T < 3 and 0.26 or 0.14) end
  end
end end

local function window(tx, w)
  local x, y = tx*T+3, 8
  slab(g, x, y, w*T-6, 34, metal, 4)
  for j = 3, 28 do for i = 3, w*T-10 do
    local c = j < 10 and water[5] or j < 20 and blend(water[5], white, 0.35) or blend(water[5], white, 0.6)
    if j > 20 + math.sin((x+i)*0.14)*3 then c = leaf[4] end
    if j > 24 + math.sin((x+i)*0.3)*2 then c = leaf[3] end
    if (i - j) % 34 < 4 then c = blend(c, white, 0.4) end
    px(g, x+i, y+j, c)
  end end
  rect(g, x + (w*T-6)//2 - 1, y+2, 3, 30, metal[4])
  slab(g, x-2, y+32, w*T-2, 5, walnut, 4)
  for j = 0, 46 do for i = 0, w*T-14 do  -- sunlight on the floor
    local lx, ly = x+8+i+j//2, 2*T+6+j
    if cell(lx//T, ly//T) ~= "#" then tint(g, lx, ly, warm, j < 40 and 0.15 or 0.07) end
  end end
end
window(2, 2); window(9, 2); window(15, 2); window(21, 2); window(26, 2)

local function poster(x, y, bg, rows, pal)
  slab(g, x, y, 24, 30, walnut, 4)
  rect(g, x+3, y+3, 18, 24, bg)
  art(g, x+4, y+8, rows, pal)
end
poster(8*T+4, 10, violet[2], {
  "......yyyy......", "....yyyyyyyy....", "...yyyy..yyyy...", "...yyy....yyy...",
  "...yyyy..yyyy...", "....yyyyyyyy....", "......yyyy......", "....w......w....",
  "...w...ww...w...", "..w..........w..",
}, { y=mustard[4], w=white })
-- clock
ball(g, 13*T+10, 20, 9, 9, metal); ball(g, 13*T+10, 20, 6, 6, ramp("a7a0ae","cfc5c0","e4dacb","f8f4ea","f8f4ea"))
rect(g, 13*T+10, 15, 1, 6, ink); rect(g, 13*T+10, 20, 4, 1, ink)

-- door frames and mats
for _, d in ipairs({ {6*T, 10*T, 2*T, 2*T}, {26*T, 10*T, 2*T, 2*T} }) do
  local x, y, w, h = table.unpack(d)
  for j = y, y+h-1 do for i = x, x+w-1 do g:drawPixel(i, j, woodPixel(i, j)) end end
  slab(g, x-5, y-2, 7, h+4, walnut, 4); slab(g, x+w-2, y-2, 7, h+4, walnut, 4)
  for j = 0, 8 do for i = x+2, x+w-3 do tint(g, i, y+j, shade, 0.25) end end
end
slab(g, 6*T+6, 11*T+12, 52, 18, coral, 3)
for i = 0, 42, 6 do rect(g, 6*T+11+i, 11*T+17, 3, 8, coral[2]) end
slab(g, 26*T+6, 11*T+12, 52, 18, mustard, 3)
for i = 0, 42, 6 do rect(g, 26*T+11+i, 11*T+17, 3, 8, mustard[2]) end
for j = 6*T, 8*T-1 do for i = 14*T, 15*T-1 do g:drawPixel(i, j, woodPixel(i, j)) end end
for i = 14*T, 15*T-1 do for j = 0, 7 do tint(g, i, 6*T+j, shade, j < 4 and 0.3 or 0.15) end end
for j = 6*T, 8*T-1 do for i = 23*T, 24*T-1 do g:drawPixel(i, j, woodPixel(i, j)) end end
for i = 23*T, 24*T-1 do for j = 0, 7 do tint(g, i, 6*T+j, shade, j < 4 and 0.3 or 0.15) end end

-- rugs
local function rug(x, y, w, h, r, trim)
  slab(g, x, y, w, h, r, 3)
  for i = x+5, x+w-6 do px(g, i, y+5, trim); px(g, i, y+h-6, trim) end
  for j = y+5, y+h-6 do px(g, x+5, j, trim); px(g, x+w-6, j, trim) end
  for j = y+10, y+h-11, 8 do for i = x+10, x+w-11, 8 do
    if (i + j) % 16 == (x + y + 20) % 16 then art(g, i-1, j-1, {".a.","aaa",".a."}, {a=r[4]}) end
  end end
  for i = x+3, x+w-4, 4 do rect(g, i, y-3, 2, 3, paint[3]); rect(g, i, y+h, 2, 3, paint[3]) end
end
rug(8*T+10, 6*T+14, 5*T-6, 3*T+8, violet, mustard[4])
rug(16*T+4, 3*T+10, 6*T-8, 4*T+8, coral, mustard[4])

-- park details, scattered without a grid
for n = 1, 520 do
  local x, y = math.floor(hash(n, 1, 20)*W*T), math.floor(20*T + hash(n, 2, 20)*5*T)
  if inside(g, x, y) and cell(x//T, y//T) == "g" and amount("g", x, y) > 0.7 then
    art(g, x, y, hash(n, 3, 20) < 0.5 and {"a...a", ".a.a.", ".bab.", "..b.."} or {"..a", "a.a", "bab"},
      { a=grass[5], b=grass[1] })
  end
end
for n = 1, 90 do
  local x, y = math.floor(hash(n, 1, 21)*W*T), math.floor(20*T + hash(n, 2, 21)*5*T)
  if inside(g, x, y) and cell(x//T, y//T) == "p" then art(g, x, y, {".ll.", "lmmd", ".dd."}, { l=paint[4], m=paint[3], d=sand[1] }) end
end
for _, p in ipairs({{612,693},{690,708},{668,766},{724,730},{706,788}}) do
  art(g, p[1], p[2], {
    "....llllll....", "..llmmmmmmll..", ".lmmmmmmmm....", "lmmmmmmmm.....",
    "mmmmmmmmmmmmm.", ".mmmmmmmmmmmd.", "..ddmmmmmddd..", "....dddddd....",
  }, { l=leaf[5], m=leaf[4], d=leaf[2] })
end
art(g, 700, 705, {".w.w.", "wwwww", ".wyw.", "wwwww", ".w.w."}, { w=white, y=mustard[4] })
for n = 1, 26 do  -- reeds along the far bank
  local x, y = 600 + math.floor(hash(n, 1, 22)*135), 644 + math.floor(hash(n, 2, 22)*150)
  local w = amount("w", x, y)
  if w > 0.3 and w < 0.6 then
    for i = 0, 2 do
      local top = 8 + math.floor(hash(n, i, 23)*9)
      rect(g, x+i*3, y-top, 1, top, leaf[i == 1 and 4 or 2])
      if i == 1 then rect(g, x+i*3-1, y-top-4, 3, 5, bark[4]) end
    end
  end
end

---------------------------------------------------------------- furniture
-- w,h = footprint in tiles; up = extra pixels drawn above it; shadow = ground shadow
local kinds, order = {}, {}
local function kind(name, w, h, up, solid, shadow, draw)
  local img = Image(w*T, h*T+up, ColorMode.RGB)
  draw(img)
  kinds[name] = { img=img, w=w, h=h, up=up, solid=solid, shadow=shadow }
  order[#order+1] = name
end

local function desk(variant)
  return function(i)
    -- legs, drawer unit, then the top
    for _, x in ipairs({3, 57}) do slab(i, x, 30, 5, 17, walnut, 2) end
    slab(i, 38, 30, 20, 16, walnut, 3)
    rect(i, 41, 37, 14, 1, walnut[1]); rect(i, 46, 33, 5, 2, mustard[4]); rect(i, 46, 40, 5, 2, mustard[4])
    slab(i, 1, 18, 62, 13, walnut, 4); slab(i, 1, 29, 62, 5, walnut, 3)
    -- monitor on the left tile, where the chair is
    rect(i, 13, 20, 7, 4, metal[2]); slab(i, 9, 23, 15, 3, metal, 3)
    slab(i, 2, 1, 29, 21, metal, 2)
    rect(i, 4, 3, 25, 16, teal[1])
    if variant == 1 then  -- code
      for n, row in ipairs({{0,9,5},{3,14,3},{3,7,4},{6,11,5},{3,5,3},{0,12,4}}) do
        rect(i, 6+row[1], 2+n*2+1, row[2], 1, row[3] == 5 and water[5] or row[3] == 4 and mustard[4] or leaf[5])
      end
    elseif variant == 2 then  -- a level being built
      rect(i, 4, 3, 25, 11, water[3]); rect(i, 4, 14, 25, 5, leaf[4]); rect(i, 4, 16, 25, 3, bark[4])
      rect(i, 8, 10, 8, 2, mustard[3]); rect(i, 19, 7, 7, 2, mustard[3])
      art(i, 21, 3, {".cc.","cccc",".dd."}, {c=coral[4], d=coral[2]})
      art(i, 9, 6, {".h.","sss",".r.","p.p"}, {h=bark[2], s=mustard[5], r=coral[3], p=ink})
    else  -- pixel art on screen
      rect(i, 4, 3, 5, 16, stone[3])
      for n, c in ipairs({coral[4], mustard[4], leaf[4], water[4], violet[4]}) do rect(i, 5, 1+n*3, 3, 2, c) end
      art(i, 14, 5, {
        "...kkkk...", "..khhhhk..", "..ksssk...", "..ksksk...", "..ksssk...",
        ".krrrrrk..", "ksrrrrrsk.", "..kpppk...", "..kp.pk...", ".kww.wwk..",
      }, {k=ink, h=bark[3], s=mustard[5], r=coral[3], p=stone[3], w=white})
    end
    for n = 0, 5 do px(i, 5+n, 4, blend(i:getPixel(5+n, 4), white, 0.35)) end
    slab(i, 6, 24, 21, 6, metal, 4)
    for x = 8, 24, 3 do rect(i, x, 26, 2, 1, metal[2]); rect(i, x, 28, 2, 1, metal[2]) end
    if variant == 1 then
      slab(i, 47, 17, 8, 10, coral, 4); rect(i, 55, 19, 2, 4, coral[2]); rect(i, 49, 18, 4, 2, bark[2])
      slab(i, 33, 20, 11, 9, ramp("737c99","a5adc2","dbe0e8","f8f4ea","f8f4ea"), 4)
      for y = 23, 27, 2 do rect(i, 35, y, 6, 1, metal[3]) end
    elseif variant == 2 then  -- lamp and figurine
      slab(i, 48, 24, 11, 4, metal, 3); rect(i, 53, 10, 2, 15, metal[2])
      slab(i, 45, 5, 14, 8, mustard, 4); rect(i, 47, 13, 10, 2, mustard[5])
      for j = 15, 23 do for x = 44-(j-15)//2, 56 do tint(i, x, j, warm, 0.3) end end
      art(i, 36, 17, {".gg.","gkgk","gggg",".gg.","g..g"}, {g=leaf[4], k=ink})
    else  -- drawing tablet and pens
      slab(i, 34, 20, 19, 10, stone, 3); rect(i, 37, 22, 13, 5, stone[2]); rect(i, 40, 21, 2, 5, metal[4])
      slab(i, 54, 17, 7, 10, teal, 4)
      rect(i, 55, 11, 1, 7, coral[4]); rect(i, 57, 13, 1, 5, mustard[4]); rect(i, 59, 12, 1, 6, leaf[5])
    end
  end
end
for v = 1, 3 do kind("desk"..v, 2, 1, 16, true, {4, 24, 60, 12}, desk(v)) end

local function chairBase(i)
  rect(i, 15, 27, 3, 7, metal[2])
  rect(i, 8, 33, 17, 2, metal[2]); rect(i, 15, 33, 3, 5, metal[2])
  for _, x in ipairs({6, 23, 14}) do slab(i, x, x == 14 and 35 or 33, 4, 3, stone, 2) end
end
kind("chair_front", 1, 1, 6, false, {9, 24, 16, 6}, function(i)  -- faces down
  chairBase(i)
  slab(i, 8, 6, 17, 17, violet, 3); rect(i, 11, 9, 11, 1, violet[2])
  slab(i, 6, 21, 21, 8, violet, 4)
  slab(i, 4, 17, 4, 9, stone, 3); slab(i, 25, 17, 4, 9, stone, 3)
end)
kind("chair_back", 1, 1, 6, false, {9, 24, 16, 6}, function(i)  -- faces up
  chairBase(i)
  slab(i, 6, 20, 21, 8, violet, 2)
  slab(i, 4, 17, 4, 9, stone, 3); slab(i, 25, 17, 4, 9, stone, 3)
  slab(i, 7, 9, 19, 17, violet, 3)
  rect(i, 10, 13, 13, 1, violet[4]); rect(i, 10, 14, 13, 1, violet[2]); rect(i, 16, 15, 1, 8, violet[2])
end)

kind("table", 4, 3, 8, true, {6, 22, 124, 84}, function(i)
  for _, x in ipairs({8, 112}) do slab(i, x, 86, 9, 17, walnut, 2) end
  slab(i, 2, 4, 124, 86, walnut, 4); slab(i, 2, 87, 124, 9, walnut, 2)
  for y = 8, 84 do for x = 6, 121 do
    if smooth(x, y*7, 18, 24) > 0.64 then tint(i, x, y, walnut[3], 0.5) end
    if (x - y*2) % 190 < 26 then tint(i, x, y, white, 0.09) end
  end end
  slab(i, 14, 8, 100, 1+2, walnut, 3)
  local sheet = ramp("737c99","a5adc2","dbe0e8","f8f4ea","f8f4ea")
  for _, p in ipairs({{18,20},{88,56},{84,18}}) do
    slab(i, p[1], p[2], 19, 15, sheet, 4)
    art(i, p[1]+3, p[2]+3, {"kkk..kkkk...", "............", "k.k.kkk.kk..", "............", "kkkk.k......", "............", "......rrr..."}, {k=metal[3], r=coral[3]})
  end
  slab(i, 52, 34, 26, 17, metal, 3); rect(i, 55, 37, 20, 11, water[4])
  art(i, 57, 39, {"......w.........", "....www...y.....", "..wwwww..yyy....", "wwwwwww.yyyyy..."}, {w=white, y=mustard[4]})
  slab(i, 50, 50, 30, 6, metal, 4)
  for _, p in ipairs({{30,58,coral},{100,34,water},{42,22,mustard}}) do
    ball(i, p[1], p[2]+4, 5, 5, p[3]); ball(i, p[1], p[2], 5, 3, p[3]); rect(i, p[1]-3, p[2]-1, 7, 3, bark[2])
  end
  for n = 0, 5 do ball(i, 56 + (n%3)*9 + (n//3)*4, 68 + (n//3)*6, 4, 3, mustard) end
end)

kind("whiteboard", 3, 1, 8, true, nil, function(i)
  slab(i, 2, 1, 92, 33, metal, 4); rect(i, 5, 4, 86, 26, white)
  art(i, 10, 7, {
    "...kkkk........kkkk....", "..k....k......k....k...", "..k.kk.k......k.kk.k...",
    "..k....k......k....k...", "...kkkk........kkkk....", "..k.kk.k......k.kk.k.k.",
    ".k..kk..k....k..kk...k.", ".k..kk..k..k.....kk....", "....k.k.........k..k...",
    "...k...k.......k....k..", "..kk...kk.....kk....kk.",
  }, {k=teal[2]})
  art(i, 40, 12, {".......k.", "kkkkkkkkk", ".......k."}, {k=coral[3]})
  for n, c in ipairs({mustard[4], coral[4], leaf[5], water[5]}) do
    local x, y = 58 + ((n-1)%2)*15, 7 + ((n-1)//2)*11
    rect(i, x, y, 11, 9, c); rect(i, x+2, y+3, 7, 1, stone[3]); rect(i, x+2, y+5, 5, 1, stone[3])
  end
  slab(i, 20, 32, 56, 4, metal, 3); rect(i, 28, 31, 9, 2, coral[3]); rect(i, 41, 31, 9, 2, teal[3])
end)

kind("screen", 3, 1, 8, true, nil, function(i)
  slab(i, 3, 1, 90, 36, stone, 2); rect(i, 6, 4, 84, 30, teal[1])
  for n, h in ipairs({8, 13, 11, 18, 23}) do slab(i, 6+n*9, 31-h, 8, h, n == 5 and mustard or water, 3) end
  rect(i, 61, 9, 22, 2, white); rect(i, 61, 14, 17, 1, metal[3]); rect(i, 61, 18, 20, 1, metal[3])
  slab(i, 61, 23, 18, 7, coral, 3)
  for y = 4, 33 do for x = 6, 89 do if (x + y) % 90 < 9 then tint(i, x, y, white, 0.1) end end end
end)

kind("shelf", 2, 1, 24, true, {6, 26, 56, 10}, function(i)
  slab(i, 2, 1, 60, 54, walnut, 3)
  local spines = { coral, water, mustard, leaf, violet, metal }
  for row = 0, 2 do
    local y = 5 + row*16
    rect(i, 5, y, 54, 13, walnut[1])
    local x, n = 6, 0
    while x < 56 do
      n = n + 1
      local w, h = 3 + math.floor(hash(n, row, 25)*3), 8 + math.floor(hash(n, row, 26)*5)
      if hash(n, row, 27) < 0.12 then x = x + 4 else
        slab(i, x, y+13-h, w, h, spines[1 + math.floor(hash(n, row, 28)*6)], 3)
        rect(i, x+1, y+15-h, w-2, 1, mustard[5]); x = x + w
      end
    end
    slab(i, 3, y+12, 58, 4, walnut, 4)
  end
end)

local function pot(i, x, y, r)
  slab(i, x+2, y+4, 14, 14, r, 3); slab(i, x, y, 18, 6, r, 4); rect(i, x+3, y+1, 12, 2, bark[1])
end
kind("plant", 1, 1, 20, true, {7, 22, 22, 9}, function(i)
  canopy(i, {{16,18,10,12},{10,26,8,8},{22,25,8,9},{19,11,7,8}}, leaf, 30)
  pot(i, 7, 32, coral)
end)
kind("fern", 1, 1, 20, true, {7, 22, 22, 9}, function(i)
  for _, l in ipairs({{3,16,-1},{29,14,1},{6,4,-1},{24,2,1},{16,0,0},{2,28,-1},{30,27,1}}) do
    for n = 0, 20 do
      local t = n/20
      local x = math.floor(16 + (l[1]-16)*t)
      local y = math.floor(34 + (l[2]-34)*t - math.sin(t*3.14)*6*math.abs(l[3]))
      local half = math.floor(math.sin(t*3.14)*3.4 + 0.5)
      for d = -half, half do px(i, x+d, y, d == -half and leaf[5] or d == half and leaf[1] or d == 0 and leaf[2] or leaf[4]) end
    end
  end
  pot(i, 7, 32, mustard)
end)
kind("cooler", 1, 1, 18, true, {10, 24, 20, 9}, function(i)
  slab(i, 7, 21, 18, 27, metal, 4)
  ball(i, 16, 11, 9, 11, water); rect(i, 10, 7, 2, 8, water[5])
  rect(i, 10, 26, 12, 9, metal[2]); rect(i, 12, 27, 3, 4, water[4]); rect(i, 18, 27, 3, 4, coral[3])
  slab(i, 10, 34, 12, 3, metal, 3); rect(i, 10, 41, 12, 1, metal[2]); rect(i, 10, 44, 12, 1, metal[2])
end)

kind("arcade", 1, 1, 34, true, {6, 22, 26, 10}, function(i)
  slab(i, 3, 2, 26, 62, violet, 3)
  slab(i, 5, 4, 22, 11, mustard, 4)
  art(i, 11, 5, {"....k....","...kkk...","k.kkkkk.k","...kkk...","..k...k.."}, {k=violet[1]})
  slab(i, 5, 17, 22, 20, stone, 2); rect(i, 7, 19, 18, 16, teal[1])
  art(i, 9, 21, {".g...g...g", "ggg.ggg.gg", "..........", ".....w....", "..........", "....w.....", "...........", "...ccc....", "..ccccc..."}, {g=leaf[5], w=white, c=water[5]})
  slab(i, 2, 37, 28, 9, violet, 4)
  rect(i, 9, 36, 2, 5, metal[3]); ball(i, 10, 36, 2, 2, coral)
  ball(i, 19, 41, 2, 2, mustard); ball(i, 24, 41, 2, 2, water)
  rect(i, 11, 52, 10, 7, stone[1]); rect(i, 13, 54, 2, 3, mustard[4]); rect(i, 17, 54, 2, 3, mustard[4])
end)

kind("sofa", 3, 1, 14, true, {6, 24, 90, 12}, function(i)
  slab(i, 6, 3, 84, 26, teal, 4)
  for _, x in ipairs({10, 48}) do slab(i, x, 6, 38, 19, teal, 4) end
  slab(i, 6, 23, 84, 17, teal, 3)
  rect(i, 48, 24, 1, 14, teal[1])
  for _, x in ipairs({1, 83}) do slab(i, x, 16, 12, 27, teal, 4) end
  slab(i, 15, 13, 16, 14, mustard, 4); slab(i, 67, 14, 15, 13, coral, 4)
  rect(i, 6, 43, 4, 3, walnut[2]); rect(i, 86, 43, 4, 3, walnut[2])
end)

kind("coffee", 1, 1, 0, true, {4, 14, 26, 14}, function(i)
  rect(i, 6, 20, 3, 9, walnut[1]); rect(i, 23, 20, 3, 9, walnut[1])
  slab(i, 2, 8, 28, 16, walnut, 5)
  slab(i, 5, 11, 11, 8, coral, 3); rect(i, 7, 13, 6, 1, mustard[5])
  ball(i, 22, 15, 4, 3, water); rect(i, 20, 13, 5, 2, bark[2])
end)

kind("fridge", 1, 1, 26, true, {8, 26, 18, 8}, function(i)
  slab(i, 5, 2, 22, 54, metal, 5)
  rect(i, 6, 26, 20, 1, metal[2])
  rect(i, 22, 9, 2, 14, metal[2]); rect(i, 22, 30, 2, 12, metal[2])
end)

kind("counter", 4, 1, 20, true, {4, 24, 120, 8}, function(i)
  slab(i, 2, 27, 124, 25, teal, 3)
  for x = 42, 82, 40 do rect(i, x, 31, 1, 18, teal[1]) end
  rect(i, 38, 34, 2, 6, metal[4]); rect(i, 80, 34, 2, 6, metal[4])
  slab(i, 0, 20, 128, 8, stone, 4)
  rect(i, 22, 22, 18, 4, metal[2]); rect(i, 23, 22, 16, 2, metal[4])  -- sink
  rect(i, 30, 15, 2, 6, metal[4]); rect(i, 30, 15, 6, 2, metal[4])    -- tap
  slab(i, 88, 6, 16, 16, metal, 4); rect(i, 91, 10, 10, 5, teal[1]); rect(i, 92, 18, 8, 2, coral[3])  -- coffee machine
  ball(i, 60, 16, 4, 3, coral)
end)

kind("dining", 3, 2, 8, true, {6, 22, 88, 46}, function(i)
  for _, x in ipairs({10, 80}) do slab(i, x, 38, 8, 30, walnut, 2) end
  slab(i, 2, 8, 92, 32, walnut, 4)
  rect(i, 6, 22, 84, 1, walnut[2]); rect(i, 6, 30, 84, 1, walnut[2])
  slab(i, 8, 40, 84, 6, walnut, 3)
  ball(i, 26, 22, 4, 3, paint); ball(i, 62, 22, 4, 3, coral); ball(i, 44, 18, 3, 2, mustard)
end)

kind("tv", 3, 1, 8, true, nil, function(i)
  -- a flat dark TV on a wall bracket: thin black bezel, glossy glass, a standby light
  slab(i, 3, 1, 90, 34, metal, 1)
  rect(i, 7, 5, 82, 26, metal[1])
  rect(i, 7, 5, 82, 12, teal[1])
  rect(i, 7, 5, 26, 2, metal[4])
  rect(i, 44, 35, 8, 2, metal[2])
  rect(i, 46, 31, 4, 1, leaf[5])
end)

kind("sofa_back", 3, 1, 14, true, {6, 24, 90, 12}, function(i)  -- seen from behind
  slab(i, 6, 3, 84, 26, teal, 4)
  for _, x in ipairs({36, 60}) do rect(i, x, 9, 1, 14, teal[2]) end
  slab(i, 1, 14, 12, 28, teal, 4); slab(i, 83, 14, 12, 28, teal, 4)
  slab(i, 6, 23, 84, 17, teal, 3)
  rect(i, 6, 40, 4, 3, walnut[2]); rect(i, 86, 40, 4, 3, walnut[2])
end)

local function tree(seed)
  return function(i)
    slab(i, 26, 52, 13, 34, bark, 3)
    rect(i, 29, 58, 1, 24, bark[1]); rect(i, 34, 54, 1, 20, bark[2]); rect(i, 28, 56, 1, 22, bark[5])
    slab(i, 20, 81, 10, 6, bark, 3); slab(i, 36, 82, 9, 5, bark, 2)
    local top = Image(i.width, i.height, ColorMode.RGB)
    canopy(top, {{32,40,26,19},{19,32,17,15},{45,31,17,16},{31,19,21,17}}, leaf, seed)
    i:drawImage(top, Point(0, 0))
  end
end
kind("tree", 2, 1, 56, true, {12, 20, 50, 16}, tree(31))
kind("pine", 1, 1, 52, true, {6, 18, 30, 13}, function(i)
  slab(i, 13, 68, 7, 14, bark, 3)
  for n, t in ipairs({{52,74,15},{38,62,14},{24,50,12},{10,36,10},{1,22,7}}) do
    for y = t[1], t[2] do
      local half = math.floor((y - t[1] + 2) / (t[2] - t[1] + 2) * t[3])
      for x = 16-half, 16+half do
        local edge = x == 16-half or x == 16+half or y == t[2]
        local l = (16 - x)/t[3] - (y - t[1])/(t[2]-t[1]) + (hash(x//2, y//2, 40+n)-0.5)
        px(i, x, y, edge and pine[1] or l > 0.25 and pine[4] or l > -0.35 and pine[3] or pine[2])
      end
      if y == t[2] then for x = 16-half, 16+half, 4 do rect(i, x, y+1, 2, 2, pine[1]) end end
    end
  end
end)

kind("bench", 2, 1, 10, true, {4, 24, 60, 12}, function(i)
  for _, x in ipairs({5, 55}) do slab(i, x, 4, 5, 38, stone, 3) end
  slab(i, 2, 5, 60, 7, walnut, 5); slab(i, 2, 14, 60, 7, walnut, 4)
  for n = 0, 2 do slab(i, 1, 24 + n*4, 62, 5, walnut, 5 - n//2) end
end)
kind("bush", 1, 1, 0, true, {4, 18, 28, 13}, function(i)
  canopy(i, {{16,19,13,10},{10,21,8,8},{23,21,8,8},{16,13,9,8}}, leaf, 50)
  for _, p in ipairs({{7,16},{17,10},{22,20},{13,22}}) do art(i, p[1], p[2], {".a.", "ayb", ".b."}, {a=coral[5], b=coral[3], y=mustard[5]}) end
end)
kind("flowers", 1, 1, 0, false, nil, function(i)
  local heads = { coral, mustard, violet, coral, mustard, violet, coral }
  for n, p in ipairs({{5,8},{19,5},{12,15},{24,18},{6,23},{18,25},{27,7}}) do
    rect(i, p[1]+2, p[2]+4, 1, 4, leaf[2]); art(i, p[1], p[2]+5, {"ll...ll", ".ll.ll."}, {l=leaf[4]})
    art(i, p[1], p[2], {".bb..", "bccb.", "bcyca", ".caa.", "..a.."}, {a=heads[n][3], b=heads[n][5], c=heads[n][4], y=white})
  end
end)

---------------------------------------------------------------- placement
local placed = {}
local function put(name, x, y) placed[#placed+1] = { name=name, x=x, y=y } end
-- studio floor
for _, d in ipairs({{1,2,3},{2,5,3},{3,9,3},{3,2,7},{1,5,7}}) do
  put("desk"..d[1], d[2], d[3]); put("chair_back", d[2], d[3]+1)
end
put("whiteboard", 5, 1); put("shelf", 11, 1); put("arcade", 13, 2)
put("plant", 1, 2); put("fern", 8, 3); put("fern", 1, 9); put("cooler", 13, 9)
put("sofa", 9, 7); put("coffee", 10, 8); put("fern", 13, 7)
-- meeting room
put("table", 17, 4); put("screen", 17, 1)
for x = 17, 20 do put("chair_front", x, 3); put("chair_back", x, 7) end
put("plant", 15, 2); put("fern", 22, 2); put("plant", 22, 9); put("fern", 15, 9)
-- kitchen
put("fridge", 24, 2); put("counter", 25, 2); put("dining", 26, 5)
for x = 26, 28 do put("chair_front", x, 4); put("chair_back", x, 7) end
-- TV lounge
put("tv", 21, 11); put("sofa_back", 21, 15); put("plant", 29, 12); put("plant", 16, 16)
-- park (shifted down 8 rows, extended east)
put("tree", 1, 21); put("tree", 9, 20); put("tree", 1, 24); put("tree", 14, 24)
put("pine", 15, 20); put("pine", 20, 20); put("pine", 11, 24); put("pine", 4, 20)
put("bench", 12, 21); put("bench", 4, 23)
for _, p in ipairs({{5,20},{9,23},{16,20},{8,24},{3,24}}) do put("bush", p[1], p[2]) end
for _, p in ipairs({{3,21},{10,21},{14,23},{13,24},{17,21},{8,20},{2,23}}) do put("flowers", p[1], p[2]) end
put("tree", 25, 21); put("pine", 29, 21); put("pine", 27, 23); put("bush", 28, 23)
-- computer room: desks 5 to 8, after the studio's five
for _, d in ipairs({{1,2,13},{2,9,13},{3,2,16},{1,9,16}}) do
  put("desk"..d[1], d[2], d[3]); put("chair_back", d[2], d[3]+1)
end
put("plant", 12, 12); put("fern", 1, 17)

local spawn = { x=7, y=6 }

-- shadows are part of the ground, falling down and to the right
for _, o in ipairs(placed) do
  local s = kinds[o.name].shadow
  if s then
    local cx, cy = o.x*T + s[1] + s[3]/2, o.y*T + s[2] + s[4]/2
    for y = math.floor(cy - s[4]/2) - 2, math.ceil(cy + s[4]/2) + 2 do
      for x = math.floor(cx - s[3]/2) - 2, math.ceil(cx + s[3]/2) + 2 do
        local e = o.name:match("^[tpb][rilu]") and 2 or 4
        local d = math.abs((x-cx)/(s[3]/2+2))^e + math.abs((y-cy)/(s[4]/2+2))^e
        if d <= 1 then tint(g, x, y, shade, d < 0.45 and 0.34 or 0.18) end
      end
    end
  end
end

---------------------------------------------------------------- collision
local solid = {}
for y = 0, H-1 do for x = 0, W-1 do
  local k = cell(x, y)
  solid[y*W+x] = (k == "#" or k == "w")
end end
for _, o in ipairs(placed) do
  local k = kinds[o.name]
  if k.solid then
    for y = o.y, o.y+k.h-1 do for x = o.x, o.x+k.w-1 do solid[y*W+x] = true end end
  end
end
-- every walkable tile must be reachable from the spawn point
assert(not solid[spawn.y*W+spawn.x], "spawn is blocked")
local seen, queue = { [spawn.y*W+spawn.x]=true }, { spawn.y*W+spawn.x }
for _, n in ipairs(queue) do
  for _, d in ipairs({-1, 1, -W, W}) do
    local m = n + d
    if solid[m] == false and not seen[m] then seen[m] = true; queue[#queue+1] = m end
  end
end
for n = 0, W*H-1 do
  assert(solid[n] or seen[n], ("unreachable tile %d,%d"):format(n % W, n // W))
end

---------------------------------------------------------------- export
g:saveAs(app.fs.joinPath(dir, "ground.png"))

local atlasW, atlasH = 0, 0
for _, name in ipairs(order) do
  local k = kinds[name]
  k.sx = atlasW; atlasW = atlasW + k.img.width; atlasH = math.max(atlasH, k.img.height)
end
local atlas = Image(atlasW, atlasH, ColorMode.RGB)
for _, name in ipairs(order) do atlas:drawImage(kinds[name].img, Point(kinds[name].sx, 0)) end
atlas:saveAs(app.fs.joinPath(dir, "objects.png"))

local j = { ('{"tile":%d,"width":%d,"height":%d,"spawn":{"x":%d,"y":%d},'):format(T, W, H, spawn.x, spawn.y) }
local rows = {}
for y = 0, H-1 do
  local r = {}
  for x = 0, W-1 do r[#r+1] = solid[y*W+x] and "1" or "0" end
  rows[#rows+1] = '"' .. table.concat(r) .. '"'
end
j[#j+1] = '"solid":[' .. table.concat(rows, ",") .. '],'
local ks = {}
for _, name in ipairs(order) do
  local k = kinds[name]
  ks[#ks+1] = ('"%s":{"sx":%d,"sw":%d,"sh":%d,"h":%d,"up":%d,"solid":%s}'):format(
    name, k.sx, k.img.width, k.img.height, k.h, k.up, tostring(k.solid))
end
j[#j+1] = '"kinds":{' .. table.concat(ks, ",") .. '},'
local out = {}
for _, o in ipairs(placed) do out[#out+1] = ('{"kind":"%s","x":%d,"y":%d}'):format(o.name, o.x, o.y) end
j[#j+1] = '"objects":[' .. table.concat(out, ",") .. ']}'
local f = assert(io.open(app.fs.joinPath(dir, "map.json"), "w"))
f:write(table.concat(j, "\n")); f:close()

---------------------------------------------------------------- mock-up
local preview = Image(g)
local chars = app.fs.joinPath(dir, "..", "characters")
local function frame(path)  -- first frame (idle-front) of a 48x48 sheet
  local sheet = Image{ fromFile = app.fs.joinPath(chars, path) }
  return Image(sheet, Rectangle(0, 0, 48, 48))
end
local draws = {}
for n, o in ipairs(placed) do
  local k = kinds[o.name]
  local flat = o.name == "flowers" or o.name:match("^chair")
  draws[#draws+1] = { img=k.img, x=o.x*T, y=o.y*T-k.up, z=flat and o.y*T or (o.y+k.h)*T, n=n }
end
local function person(path, tx, ty)  -- feet (pixel row 45) sit near the tile bottom
  for y = -4, 4 do for x = -11, 11 do  -- contact shadow
    if (x/11)^2 + (y/4)^2 <= 1 then tint(preview, tx*T+16+x, ty*T+27+y, shade, 0.3) end
  end end
  draws[#draws+1] = { img=frame(path), x=tx*T-8, y=ty*T-17, z=(ty+1)*T, n=1000+tx }
end
person("red-sweater/animations/red-sweater-sheet.png", spawn.x, spawn.y)
person("elder/animations/elder-sheet.png", 8, 22)
table.sort(draws, function(a, b) if a.z ~= b.z then return a.z < b.z end return a.n < b.n end)
for _, d in ipairs(draws) do preview:drawImage(d.img, Point(d.x, d.y)) end

local font = {
  J={"111","001","001","101","111"}, O={"111","101","101","101","111"},
  H={"101","101","111","101","101"}, N={"110","101","101","101","101"},
  E={"111","100","110","100","111"}, L={"100","100","100","100","111"},
  D={"110","101","101","101","110"}, R={"110","101","110","101","101"},
}
local function tag(text, cx, y)
  local w = #text*8 + 8
  local x0 = cx - w//2
  for j = 0, 15 do for i = 0, w-1 do
    if not ((i == 0 or i == w-1) and (j == 0 or j == 15)) then tint(preview, x0+i, y+j, ink, 0.82) end
  end end
  for c = 1, #text do
    local glyph = font[text:sub(c, c)]
    for r = 1, 5 do for b = 1, 3 do
      if glyph[r]:sub(b, b) == "1" then rect(preview, x0 + 5 + (c-1)*8 + (b-1)*2, y+3+(r-1)*2, 2, 2, white) end
    end end
  end
end
tag("JOHN", spawn.x*T+16, spawn.y*T-31)
tag("ELDER", 8*T+16, 22*T-31)
preview:saveAs(app.fs.joinPath(dir, "preview.png"))
