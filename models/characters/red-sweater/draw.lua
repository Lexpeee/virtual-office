local out = app.params.out
local function hex(h)
  return app.pixelColor.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255)
end
local ink, skin, skinS, hair = hex("1a1420"), hex("f2c29a"), hex("d99a73"), hex("34211a")
local red, redS, redL = hex("d8303a"), hex("9e1f30"), hex("f0575a")
local blk, blkL, wht, whtS = hex("23222b"), hex("3d3b49"), hex("ffffff"), hex("c7ccd8")

local hairL, fade1, fade2 = hex("5c3d2c"), hex("7d5744"), hex("b98768")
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

-- feet and legs never move
local function legs(img)
  local pants = centred(32, {5,6,6,6,6})
  for y = 37, 42 do
    local x1 = y < 40 and 18 or 19
    pants[#pants+1] = { y, x1, 23 }; pants[#pants+1] = { y, 24, 47-x1 }
  end
  paint(img, pants, blk)
  rect(img, 23, 37, 24, 42, ink)
  rect(img, 20, 36, 20, 40, blkL)
  rect(img, 26, 36, 26, 40, blkL)
  local shoe = { {41,19,22}, {42,17,23}, {43,16,23}, {44,16,23}, {45,17,22} }
  for _, side in ipairs({ shoe, mirror(shoe) }) do paint(img, side, wht) end
  rect(img, 17, 44, 22, 44, whtS)
  rect(img, 25, 44, 30, 44, whtS)
end

-- lift: shoulders rise; puff: chest widens. Waist and hem stay put.
local function body(img, lift, puff, arm)
  local t = 23 - lift
  local halves = {}
  local n = 34 - t + 1
  for i = 1, n do
    local fromHem = n - i
    local h = fromHem <= 1 and 7 or fromHem <= 5 and 6 or 7 + puff
    if i == 1 then h = 5 elseif i == 2 then h = 7 elseif i <= 4 then h = 8 + puff end
    halves[i] = h
  end
  paint(img, centred(t, halves), red)
  rect(img, 19, 32, 28, 32, redS)                      -- ribbed hem
  rect(img, 21, t, 26, t, redS)                        -- collar, meets the chin
  rect(img, 22, t+1, 25, t+1, redS)                    -- collar
  rect(img, 19, t+4, 19, t+7, redL)
  local a = 23 - arm
  local sleeve = {}
  -- rounded shoulder, then the arm hangs straight down
  local spans = { {15,18}, {14,18}, {13,17}, {13,17}, {13,17}, {13,17}, {13,17}, {13,17}, {13,17}, {13,17} }
  for i, p in ipairs(spans) do sleeve[i] = { a+i, p[1]-puff, p[2]-puff } end
  local hand = { {a+10,14-puff,16-puff}, {a+11,13-puff,16-puff}, {a+12,13-puff,16-puff}, {a+13,14-puff,15-puff} }
  paint(img, hand, skin); paint(img, mirror(hand), skin)
  paint(img, sleeve, red); paint(img, mirror(sleeve), red)
end

local function head(img, lift)
  local d, yy0 = 2 - lift, 6   -- chin rests on the shoulders, no neck
  -- ears first, so the face outline overlaps them
  local ear = { {13+d,15,17}, {14+d,14,17}, {15+d,14,17}, {16+d,15,17} }
  paint(img, ear, skin); paint(img, mirror(ear), skin)
  -- slightly oval skull that narrows into the chin
  local face = centred(yy0+d, {6,7,8,8,8,8,8,8,8,8,7,7,6,5,4,3})
  paint(img, face, skin)
  for _, r in ipairs(face) do
    local y, yy = r[1], r[1] - d
    for x = r[2]+1, r[3]-1 do
      local dot = (x+y) % 2 == 0
      local c = (x >= r[3]-1 and yy > 12 and yy < 21) and skinS or nil
      if x <= 18 or x >= 29 then                       -- high fade
        if yy <= 8 then c = hair
        elseif yy == 9 then c = dot and hair or fade1
        elseif yy == 10 then c = fade1
        elseif yy == 11 then c = dot and fade1 or fade2
        elseif yy == 12 or (yy == 13 and dot) then c = fade2 end
      end
      if c and yy > 6 and yy < 21 then img:drawPixel(x, y, c) end
    end
  end
  -- textured top, rounded, with a clean line-up
  paint(img, centred(2+d, {4,6,7,7,7,7}), hair)
  rect(img, 18, 7+d, 29, 7+d, hair)
  for _, p in ipairs({ {20,4}, {21,4}, {25,4}, {26,4}, {19,6}, {23,5}, {28,6}, {25,7} }) do
    img:drawPixel(p[1], p[2]+d, hairL)
  end
  local ey = 13 + d
  rect(img, 19, ey, 20, ey+1, ink)
  rect(img, 27, ey, 28, ey+1, ink)
  img:drawPixel(19, ey, wht); img:drawPixel(27, ey, wht)
  rect(img, 22, ey+5, 25, ey+5, ink)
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
spr:saveAs(out .. "/character-48.aseprite")
