local out = app.params.out
local function hex(h)
  return app.pixelColor.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255)
end
local ink, skin, skinS = hex("1a1420"), hex("cf935f"), hex("a96f45")
local hair, hairS, hairL = hex("b9bcc6"), hex("8d909e"), hex("e6e8ee")
local knit, knitS, knitL = hex("2f8f83"), hex("216a63"), hex("52ada0")
local shirt, pant, pantL = hex("f1e6cf"), hex("6b5142"), hex("86685a")
local wood = hex("8a5a32")
local shoe, shoeS, frame = hex("c9a06a"), hex("9c7747"), hex("4a4550")
local function rect(img, x1, y1, x2, y2, c)
  for y = y1, y2 do for x = x1, x2 do img:drawPixel(x, y, c) end end
end
-- outlined box with the four corner pixels left out
local function box(img, x1, y1, x2, y2, c)
  rect(img, x1+1, y1, x2-1, y2, ink)
  rect(img, x1, y1+1, x2, y2-1, ink)
  rect(img, x1+1, y1+1, x2-1, y2-1, c)
end

-- Every part is a list of pixel rows {y, x1, x2}; the outline is traced around
-- their union, so curves stay smooth and no part ends in a square corner.
local function paint(img, rows, c)
  local m = {}
  for _, r in ipairs(rows) do for x = r[2], r[3] do m[r[1]*100 + x] = true end end
  local pts = {}
  for k in pairs(m) do
    local edge = not (m[k-1] and m[k+1] and m[k-100] and m[k+100])
    img:drawPixel(k % 100, k // 100, edge and ink or c)
  end
end
-- rows centred on the sprite, given as half widths from row y0 down
local function centred(y0, halves)
  local t = {}
  for i, h in ipairs(halves) do t[#t+1] = { y0+i-1, 24-h, 23+h } end
  return t
end
local function mirror(rows)
  local t = {}
  for _, r in ipairs(rows) do t[#t+1] = { r[1], 47-r[3], 47-r[2] } end
  return t
end

local function legs(img)
  local pants = centred(33, {5,6,6,6})
  for y = 37, 42 do
    pants[#pants+1] = { y, 19, 23 }; pants[#pants+1] = { y, 24, 28 }
  end
  paint(img, pants, pant)
  rect(img, 23, 37, 24, 42, ink)
  rect(img, 21, 36, 21, 40, pantL)
  rect(img, 26, 36, 26, 40, pantL)
  local foot = { {41,19,22}, {42,18,23}, {43,17,23}, {44,17,23}, {45,18,22} }
  paint(img, foot, shoe); paint(img, mirror(foot), shoe)
  rect(img, 18, 44, 22, 44, shoeS)
  rect(img, 25, 44, 29, 44, shoeS)
end

-- slim cardigan over a cream shirt
local function body(img, lift, puff, arm)
  local t = 26 - lift                     -- lower, rounded shoulders
  local halves, n = {}, 36 - t
  for i = 1, n do
    halves[i] = i == 1 and 7 or i == 2 and 8 or i <= 4 and 7 or i >= n-1 and 7 or 6
  end
  paint(img, centred(t, halves), knit)
  rect(img, 22, t, 25, 34, shirt)
  rect(img, 23, t+4, 24, 34, knit)
  rect(img, 22, t+4, 22, 34, knitS); rect(img, 25, t+4, 25, 34, knitS)
  for y = t+5, 32, 3 do img:drawPixel(23, y, shirt) end
  local a = 26 - arm
  local sleeve = {}
  local spans = { {16,18}, {15,18}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17} }
  for i, p in ipairs(spans) do sleeve[i] = { a+i, p[1], p[2] } end
  local hand = { {a+9,15,16}, {a+10,14,17}, {a+11,14,17}, {a+12,15,16} }
  paint(img, hand, skin)
  paint(img, sleeve, knit)
  -- cane: planted on the floor, so it and the hand on it never move
  -- curved handle: wood pixels first, then an outline around the outside
  local cane = {}
  local function fill(x1, y1, x2, y2)
    for y = y1, y2 do for x = x1, x2 do cane[y*100+x] = true end end
  end
  fill(32,38,33,44); fill(33,37,37,38); fill(37,39,38,41)
  for k in pairs(cane) do
    for _, n in ipairs({ k-1, k+1, k-100, k+100 }) do
      if not cane[n] then img:drawPixel(n % 100, n // 100, ink) end
    end
  end
  for k in pairs(cane) do img:drawPixel(k % 100, k // 100, wood) end
  local reach = { {a+1,29,32}, {a+2,30,33} }        -- hangs down to the cane
  for y = a+3, 33 do reach[#reach+1] = { y, 31, 34 } end
  paint(img, reach, knit)
  paint(img, { {33,32,33}, {34,31,34}, {35,31,34}, {36,31,34}, {37,32,33} }, skin)
end

local function head(img, lift)
  local d = 7 - lift                      -- head sits low: the stoop
  paint(img, centred(2+d, {3,4,4,4}), hair)            -- bun
  local face = centred(6+d, {6,7,8,8,8,8,8,8,8,8,7,7,6,5,4,3})
  paint(img, face, skin)
  for _, p in ipairs({ {18,17}, {18,18}, {19,19} }) do
    img:drawPixel(p[1], p[2]+d, skinS); img:drawPixel(47-p[1], p[2]+d, skinS)
  end
  -- silver bob with a centre part, drawn as one shape
  local cap = centred(5+d, {6,8,9,9})
  local lock = { {9+d,15,20}, {10+d,14,18}, {11+d,14,17}, {12+d,14,17}, {13+d,14,17},
                 {14+d,14,17}, {15+d,14,17}, {16+d,14,17}, {17+d,15,17}, {18+d,16,17} }
  for _, part in ipairs({ lock, mirror(lock) }) do
    for _, r in ipairs(part) do cap[#cap+1] = r end
  end
  paint(img, cap, hair)
  rect(img, 23, 6+d, 24, 8+d, hairS)
  for _, p in ipairs({ {19,7}, {20,6}, {21,6}, {27,6}, {28,7}, {16,10}, {15,12}, {32,11}, {22,3} }) do
    img:drawPixel(p[1], p[2]+d, hairL)
  end
  for _, p in ipairs({ {16,14}, {16,15}, {31,14}, {31,15} }) do img:drawPixel(p[1], p[2]+d, hairS) end
  -- round glasses
  local ey = 13 + d
  for _, x in ipairs({ 17, 25 }) do
    rect(img, x+1, ey-2, x+4, ey-2, frame); rect(img, x+1, ey+3, x+4, ey+3, frame)
    rect(img, x, ey-1, x, ey+2, frame); rect(img, x+5, ey-1, x+5, ey+2, frame)
  end
  rect(img, 23, ey, 24, ey, frame)
  rect(img, 19, ey, 20, ey+1, ink); rect(img, 27, ey, 28, ey+1, ink)
  img:drawPixel(19, ey, hairL); img:drawPixel(27, ey, hairL)
  -- gentle smile
  rect(img, 22, ey+6, 25, ey+6, ink)
  img:drawPixel(21, ey+5, ink); img:drawPixel(26, ey+5, ink)
end

-- {chest lift, chest puff, head lift, arm lift, seconds}
-- resting breath, about 18 a minute: 1px of rise, no widening; chest leads,
-- arms and head follow, with a soft pause at the top and a longer one at rest
local frames = {
  {0,0,0,0,1.20}, {1,0,0,0,0.22}, {1,0,0,1,0.22},
  {1,0,1,1,1.10}, {0,0,1,1,0.28}, {0,0,1,0,0.30},
}

local spr = Sprite(48, 48, ColorMode.RGB)
local layers = { spr.layers[1], spr:newLayer(), spr:newLayer() }
local names = { "legs", "body", "head" }
for i, l in ipairs(layers) do l.name = names[i] end
for i = 2, #frames do spr:newEmptyFrame() end
for i, f in ipairs(frames) do
  spr.frames[i].duration = f[5]
  local draw = { legs, function(im) body(im, f[1], f[2], f[4]) end, function(im) head(im, f[3]) end }
  for j, l in ipairs(layers) do
    local img = Image(48, 48, ColorMode.RGB)
    draw[j](img)
    local old = l:cel(i)
    if old then spr:deleteCel(old) end
    spr:newCel(l, i, img, Point(0, 0))
  end
end
local tag = spr:newTag(1, #frames); tag.name = "breathe"
spr:saveAs(out .. "/elder-48.aseprite")
