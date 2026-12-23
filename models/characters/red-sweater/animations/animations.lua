-- Directional animations for the red-sweater character.
-- aseprite -b --script-param out=<dir> --script animations.lua
-- The first block is copied from ../draw.lua so idle-front stays pixel-identical.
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

-- ---------------------------------------------------------------- guards
-- fail loudly instead of silently dropping pixels that leave the canvas
local paintRaw = paint
local function paint(img, rows, c)
  for _, r in ipairs(rows) do
    assert(r[1] >= 0 and r[1] <= 47 and r[2] >= 0 and r[3] <= 47, "off canvas at row " .. r[1])
  end
  paintRaw(img, rows, c)
end
local function blank() return Image(48, 48, ColorMode.RGB) end
local function shift(img, dx, dy)
  local o = blank(); o:drawImage(img, Point(dx, dy)); return o
end
local function flip(img)
  local o = blank()
  for y = 0, 47 do for x = 0, 47 do o:drawPixel(47 - x, y, img:getPixel(x, y)) end end
  return o
end
local function round(v) return math.floor(v + 0.5) end

-- ---------------------------------------------------------------- limbs
-- A limb is a rounded stroke through joint points, outlined like every other
-- part. Coordinates are pixel-corner based, so width 6 centres on an integer.
local function stroke(pts, r)
  local m = {}
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i+1]
    local n = math.max(1, math.ceil(math.max(math.abs(b[1]-a[1]), math.abs(b[2]-a[2])) * 2))
    for s = 0, n do
      local cx = a[1] + (b[1]-a[1]) * s / n
      local cy = a[2] + (b[2]-a[2]) * s / n
      for y = math.floor(cy - r), math.ceil(cy + r) do
        for x = math.floor(cx - r), math.ceil(cx + r) do
          if (x+.5-cx)^2 + (y+.5-cy)^2 <= r*r then m[y*100+x] = true end
        end
      end
    end
  end
  local rows = {}
  for k in pairs(m) do rows[#rows+1] = { k // 100, k % 100, k % 100 } end
  return rows
end
local function limb(img, pts, r, c) paint(img, stroke(pts, r), c) end
-- a 1px crease/highlight along a limb, only where the fill colour already is
local function stripe(img, pts, on, c)
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i+1]
    for s = 0, 20 do
      local x = math.floor(a[1] + (b[1]-a[1]) * s / 20)
      local y = math.floor(a[2] + (b[2]-a[2]) * s / 20)
      if img:getPixel(x, y) == on then img:drawPixel(x, y, c) end
    end
  end
end
local function hand(img, x, y)          -- same small rounded mitt as the idle art
  x, y = round(x), round(y)
  paint(img, { {y-2,x-1,x}, {y-1,x-2,x+1}, {y,x-2,x+1}, {y+1,x-1,x} }, skin)
end

-- ---------------------------------------------------------------- front / back
local function torsoFB(img, dy, lift, back)
  local t = 23 - lift
  local n = 34 - t + 1
  local halves = {}
  for i = 1, n do
    local fromHem = n - i
    local h = fromHem <= 1 and 7 or fromHem <= 5 and 6 or 7
    if i == 1 then h = 5 elseif i == 2 then h = 7 elseif i <= 4 then h = 8 end
    halves[i] = h
  end
  paint(img, centred(t + dy, halves), red)
  rect(img, 19, 32+dy, 28, 32+dy, redS)
  if back then
    rect(img, 21, t+dy, 26, t+dy, redS)
    rect(img, 23, t+4+dy, 24, t+8+dy, redS)            -- soft spine fold
  else
    rect(img, 21, t+dy, 26, t+dy, redS)
    rect(img, 22, t+1+dy, 25, t+1+dy, redS)
    rect(img, 19, t+4+dy, 19, t+7+dy, redL)
  end
end

local function headBack(img, lift)
  local d, yy0 = 2 - lift, 6
  local ear = { {13+d,15,17}, {14+d,14,17}, {15+d,14,17}, {16+d,15,17} }
  paint(img, ear, skin); paint(img, mirror(ear), skin)
  local face = centred(yy0+d, {6,7,8,8,8,8,8,8,8,8,7,7,6,5,4,3})
  paint(img, face, skin)
  for _, r in ipairs(face) do
    local y, yy = r[1], r[1] - d
    for x = r[2]+1, r[3]-1 do
      local dot = (x+y) % 2 == 0
      local side = (x <= 18 or x >= 29) and 0 or (x <= 20 or x >= 27) and 1 or 2
      local k = yy - side                    -- the fade sits lowest in the middle
      local c
      if k <= 11 then c = hair
      elseif k == 12 then c = dot and hair or fade1
      elseif k <= 14 then c = fade1
      elseif k == 15 then c = dot and fade1 or fade2
      elseif k <= 17 then c = fade2
      elseif k == 18 and dot then c = fade2 end
      if c then img:drawPixel(x, y, c) end
    end
  end
  paint(img, centred(2+d, {4,6,7,7,7,7}), hair)
  rect(img, 17, 7+d, 30, 9+d, hair)
  for _, p in ipairs({ {20,4}, {25,4}, {27,5}, {19,6}, {23,6}, {21,8}, {28,8}, {24,11}, {18,10} }) do
    img:drawPixel(p[1], p[2]+d, hairL)
  end
end

-- front-view shoe for one side, raised by `up` and pushed out by `out`
local shoeL = { {41,19,22}, {42,17,23}, {43,16,23}, {44,16,23}, {45,17,22} }
local function shoeFB(img, right, up, out)
  local rows = {}
  for _, r in ipairs(shoeL) do rows[#rows+1] = { r[1]-up, r[2]-out, r[3]-out } end
  if right then rows = mirror(rows) end
  paint(img, rows, wht)
  if right then rect(img, 25+out, 44-up, 30+out, 44-up, whtS)
  else rect(img, 17-out, 44-up, 22-out, 44-up, whtS) end
end

-- hips follow the body; each leg reaches down to its own shoe
local function legsFB(img, dy, upL, upR, knee)
  local hipTop = 32 + dy
  local hipEnd = math.min(hipTop + 4, 43 - math.max(upL, upR))
  local rows = {}
  for y = hipTop, hipEnd do rows[#rows+1] = { y, y == hipTop and 19 or 18, y == hipTop and 28 or 29 } end
  local up = { upL, upR }
  for side = 1, 2 do
    for y = hipEnd - 1, 42 - up[side] do
      local bend = (knee > 0 and y >= hipEnd - 1 and y <= hipEnd + 2) and knee or 0
      local x1 = (y < 40 - up[side] and 18 or 19) - bend
      local r = { y, x1, 23 }
      rows[#rows+1] = side == 1 and r or mirror({ r })[1]
    end
  end
  paint(img, rows, blk)
  for side = 1, 2 do
    local x = side == 1 and 20 or 26
    for y = hipTop + 3, 40 - up[side] do
      if img:getPixel(x, y) == blk then img:drawPixel(x, y, blkL) end
    end
  end
  for y = math.max(hipEnd, 37 + dy), 42 - math.min(upL, upR) do
    if img:getPixel(23, y) ~= 0 then img:drawPixel(23, y, ink) end
    if img:getPixel(24, y) ~= 0 then img:drawPixel(24, y, ink) end
  end
  shoeFB(img, false, upL, knee > 0 and 1 or 0)
  shoeFB(img, true, upR, knee > 0 and 1 or 0)
end

-- straight hanging arm (screen-left form), `ext` lengthens/shortens it
local function hangArm(img, right, dy, ext)
  local a = 23 + dy
  local sleeve = { {a+1,15,18}, {a+2,14,18} }
  for i = 3, 10 + ext do sleeve[#sleeve+1] = { a+i, 13, 17 } end
  local e = a + ext
  local x = ext > 0 and 1 or 0
  local mitt = { {e+10,14+x,16+x}, {e+11,13+x,16+x}, {e+12,13+x,16+x}, {e+13,14+x,15+x} }
  if right then mitt, sleeve = mirror(mitt), mirror(sleeve) end
  paint(img, mitt, skin)
  paint(img, sleeve, red)
end

-- jointed arm given in screen-left coordinates
local function bentArm(img, right, sh, el, wr, c)
  local function m(p) return right and { 48 - p[1], p[2] } or p end
  local pts = { m(sh), m(el), m(wr) }
  limb(img, pts, 2.6, c or red)
  hand(img, pts[3][1], pts[3][2])
end

-- ---------------------------------------------------------------- side (faces right)
local function headSide(img, lift)
  local d = 2 - lift
  local function rows(t) for _, r in ipairs(t) do r[1] = r[1] + d - 2 end return t end
  local face = rows{ {8,18,29}, {9,17,30}, {10,16,31}, {11,16,31}, {12,16,31}, {13,16,31}, {14,16,31},
    {15,16,31}, {16,16,31}, {17,16,32}, {18,17,32}, {19,18,31}, {20,19,31}, {21,21,31}, {22,23,30}, {23,25,29} }
  paint(img, face, skin)
  for _, r in ipairs(face) do
    local y, yy = r[1], r[1] - d + 2
    for x = r[2]+1, r[3]-1 do
      local dot = (x+y) % 2 == 0
      local c
      -- fade covers the back and side of the skull, with a short sideburn
      local back = x <= 19
      local above = x >= 20 and x <= 24
      local burn = x >= 24 and x <= 25
      if back or above or burn then
        if yy <= 10 then c = hair
        elseif yy == 11 then c = dot and hair or fade1
        elseif yy == 12 then c = fade1
        elseif yy == 13 then c = dot and fade1 or fade2
        elseif yy == 14 and (back or burn) then c = fade2
        elseif yy == 15 and (burn or (back and dot)) then c = fade2
        elseif yy == 16 and burn and dot then c = fade2 end
      end
      
      if c then img:drawPixel(x, y, c) end
    end
  end
  paint(img, rows{ {4,19,28}, {5,17,30}, {6,16,31}, {7,16,31}, {8,16,31}, {9,16,31} }, hair)
  rect(img, 17, 9+d-2, 24, 9+d-2, hair)
  rect(img, 25, 9+d-2, 30, 9+d-2, ink)
  for _, p in ipairs({ {20,4}, {25,4}, {29,6}, {22,6}, {18,7}, {27,7} }) do
    img:drawPixel(p[1], p[2]+d-2, hairL)
  end
  paint(img, rows{ {15,21,22}, {16,20,23}, {17,20,23}, {18,20,23}, {19,21,22} }, skin)
  for _, q in ipairs({ {21,16}, {22,16}, {21,17}, {22,17}, {21,18}, {22,18} }) do
    img:drawPixel(q[1], q[2]+d-2, skin)
  end
  img:drawPixel(22, 17+d-2, skinS)
  local ey = 13 + d
  rect(img, 27, ey, 28, ey+1, ink)
  img:drawPixel(27, ey, wht)
  rect(img, 28, ey+5, 29, ey+5, ink)
end

-- side torso; lean pushes the shoulders forward, depth never changes
local function torsoSide(img, dy, lift, lean, dx)
  local t = 23 - lift
  local rows, at = {}, {}
  for y = t, 34 do
    local i = y - t
    local x1, x2 = 19, 28
    if i == 0 then x1, x2 = 21, 26 elseif i == 1 then x1, x2 = 20, 28 elseif i <= 4 then x2 = 29 end
    local s = round(lean * math.max(0, 32 - y) / 9) + dx
    rows[#rows+1] = { y+dy, x1+s, x2+s }
    at[y] = s
  end
  paint(img, rows, red)
  rect(img, 20+at[32], 32+dy, 27+at[32], 32+dy, redS)
  rect(img, 22+at[t], t+dy, 25+at[t], t+dy, redS)
end

local shoes = {
  flat = { {-1,-2,2}, {0,-3,5}, {1,-3,6}, {2,-3,6}, {3,-2,5} },
  down = { {-2,-2,1}, {-1,-3,2}, {0,-3,3}, {1,-2,4}, {2,-1,4}, {3,1,3} },
  heel = { {-2,3,5}, {-1,-2,6}, {0,-3,6}, {1,-3,5}, {2,-3,3}, {3,-2,0} },
}
-- leg pose: {knee x, knee y, ankle x, ankle y, shoe}
local function legSide(img, hipx, hipy, p, near)
  local pts = { {hipx, hipy}, {p[1], p[2]}, {p[3], p[4]+0.5} }
  limb(img, pts, 3, blk)
  if near then stripe(img, { {hipx+1, hipy}, {p[1]+1, p[2]}, {p[3]+1, p[4]} }, blk, blkL) end
  local rows = {}
  for _, r in ipairs(shoes[p[5] or "flat"]) do
    rows[#rows+1] = { p[4]+r[1], p[3]+r[2], p[3]+r[3] }
  end
  paint(img, rows, near and wht or whtS)
  if near and (p[5] or "flat") == "flat" then rect(img, p[3]-2, p[4]+2, p[3]+5, p[4]+2, whtS) end
end
local function hips(img, x, y)
  paint(img, { {y,x-3,x+2}, {y+1,x-4,x+3}, {y+2,x-4,x+3}, {y+3,x-4,x+3}, {y+4,x-3,x+2} }, blk)
end
-- arm swinging from the shoulder: angle in degrees (+ forward), elbow bend
local function armSide(img, sx, sy, a, bend, c, upper, fore)
  upper, fore = upper or 4, fore or 3
  local r1, r2 = math.rad(a), math.rad(a + bend)
  local ex, ey = round(sx + upper*math.sin(r1)), round(sy + upper*math.cos(r1))
  local wx, wy = round(ex + fore*math.sin(r2)), round(ey + fore*math.cos(r2))
  local hx, hy = wx + round(2*math.sin(r2)), wy + round(2*math.cos(r2))
  limb(img, { {sx+.5, sy}, {ex+.5, ey}, {wx+.5, wy} }, 2.6, c)
  hand(img, hx, hy)
end

-- ---------------------------------------------------------------- composition
-- layers, back to front
local LAYERS = { "far", "legs", "body", "head", "near" }
local function new() local f = {}; for i = 1, 5 do f[i] = blank() end; return f end

local breath = {   -- same table as draw.lua: chest, puff, head, arm, seconds
  {0,0,0,0,1.20}, {1,0,0,0,0.22}, {1,0,0,1,0.22},
  {1,0,1,1,1.10}, {0,0,1,1,0.28}, {0,0,1,0,0.30},
}

local function idleFront(b)
  local f = new()
  legs(f[2]); body(f[3], b[1], b[2], b[4]); head(f[4], b[3])
  return f
end
local function idleBack(b)
  local f = new()
  legs(f[2])
  torsoFB(f[3], 0, b[1], true)
  hangArm(f[3], false, -b[4], 0); hangArm(f[3], true, -b[4], 0)
  headBack(f[4], b[3])
  return f
end
local function idleRight(b)
  local f = new()
  legSide(f[2], 24, 34, {25,38,24,42}, false)
  hips(f[2], 24, 32)
  legSide(f[2], 23, 34, {23,38,23,42}, true)
  torsoSide(f[3], 0, b[1], 0, 0)
  headSide(f[4], b[3])
  armSide(f[5], 23, 26-b[4], 0, 4, red)
  return f
end

-- front/back gait frame: dy body bob, shoe heights, arm states
-- arms: ext for walking, or a bent pose name for running
local runArm = {
  fore = { {15,26}, {13,30}, {17,29} },   -- swung forward: hand up by the chest
  mid  = { {15,26}, {13,31}, {14,34} },
  aft  = { {15,26}, {12,29}, {12,32} },   -- swung back: elbow out
}
local function gaitFB(back, dy, upL, upR, armL, armR)
  local f = new()
  legsFB(f[2], math.max(dy, -2), upL, upR, 0)
  torsoFB(f[3], dy, 0, back)
  for i, a in ipairs({ armL, armR }) do
    local right = i == 2
    if type(a) == "number" then
      -- the arm that is away from the viewer goes behind the torso
      local away
      if back then away = a > 0 else away = a < 0 end
      hangArm(away and f[1] or f[3], right, dy, a)
    else
      local p = runArm[a]
      local function at(q) return { q[1], q[2]+dy } end
      local layer = f[5]
      if (back and a == "fore") or (not back and a == "aft") then layer = f[1] end
      bentArm(layer, right, at(p[1]), at(p[2]), at(p[3]))
    end
  end
  if back then headBack(f[4], 0) else head(f[4], 0) end
  f[4] = shift(f[4], 0, dy)
  return f
end

-- {dy, left shoe up, right shoe up, left arm, right arm}
local walkFB = {
  {0,0,2,-2,1}, {1,0,1,-1,1}, {0,0,3,0,0}, {-1,0,2,1,-1},
  {0,2,0,1,-2}, {1,1,0,1,-1}, {0,3,0,0,0}, {-1,2,0,-1,1},
}
local runFB = {
  {0,0,5,"aft","fore"}, {1,0,6,"aft","fore"}, {0,0,4,"mid","mid"}, {-2,3,4,"fore","aft"},
  {0,5,0,"fore","aft"}, {1,6,0,"fore","aft"}, {0,4,0,"mid","mid"}, {-2,4,3,"aft","fore"},
}

-- side leg cycles for one leg; x relative to the hip, the other leg is 4 on
local walkLeg = {
  {3,38,6,42,"heel"}, {3,39,4,42}, {1,38,0,42}, {-1,38,-3,42},
  {-2,39,-6,41,"down"}, {0,38,-6,39,"down"}, {3,38,-1,39,"down"}, {4,37,4,40},
}
local runLeg = {
  {3,39,4,42}, {3,39,0,42}, {0,39,-5,42,"down"}, {-3,38,-9,38,"down"},
  {0,39,-8,35,"down"}, {3,39,-3,36,"down"}, {7,36,3,38}, {6,37,7,40},
}
local function place(p, hx) return { hx+p[1], p[2], hx+p[3], p[4], p[5] } end

local function walkSide(i)
  local f = new()
  local dy = ({0,1,0,-1})[(i-1) % 4 + 1]
  local j = (i+3) % 8 + 1
  local swing = ({26,18,3,-14,-26,-18,-3,14})[i]
  armSide(f[1], 25, 26+dy, swing, 12, redS)
  legSide(f[2], 25, 34+dy, place(walkLeg[j], 25), false)
  hips(f[2], 24, 32+dy)
  legSide(f[2], 23, 34+dy, place(walkLeg[i], 23), true)
  torsoSide(f[3], dy, 0, 0, 0)
  headSide(f[4], 0); f[4] = shift(f[4], 0, dy)
  armSide(f[5], 23, 26+dy, -swing, 12, red)
  return f
end
local function runSide(i)
  local f = new()
  local dy = ({0,1,0,-2})[(i-1) % 4 + 1]
  local j = (i+3) % 8 + 1
  local swing = ({-50,-40,-5,25,35,25,5,-35})[i]
  armSide(f[1], 27, 26+dy, -swing, 75, redS, 4, 4)
  legSide(f[2], 25, 34+dy, place(runLeg[j], 25), false)
  hips(f[2], 24, 32+dy)
  legSide(f[2], 23, 34+dy, place(runLeg[i], 23), true)
  torsoSide(f[3], dy, 0, 3, 0)
  headSide(f[4], 0); f[4] = shift(f[4], 3, dy)
  armSide(f[5], 25, 26+dy, swing, 75, red, 4, 4)
  return f
end

-- ---------------------------------------------------------------- jump
-- front/back: {dy, shoe up, knee spread, shoulder, elbow, wrist}
local jumpFB = {
  {4, 0,2, {15,26}, {12,29}, {12,33}},   -- crouch
  {-1,1,0, {15,26}, {11,25}, {9,21}},    -- take-off
  {-3,7,2, {15,26}, {11,23}, {10,18}},   -- apex, knees tucked
  {-2,3,1, {15,26}, {11,27}, {8,26}},    -- fall, arms out
  {4, 0,2, {15,26}, {11,28}, {10,31}},   -- land
}
local function jumpFrameFB(back, i)
  local p = jumpFB[i]
  local f = new()
  local dy, up = p[1], p[2]
  legsFB(f[2], dy, up, up, p[3])
  torsoFB(f[3], dy, 0, back)
  for _, right in ipairs({ false, true }) do
    local function at(q) return { q[1], q[2]+dy } end
    bentArm(f[5], right, at(p[4]), at(p[5]), at(p[6]))
  end
  if back then headBack(f[4], 0) else head(f[4], 0) end
  f[4] = shift(f[4], 0, dy)
  return f
end
-- side: {dy, lean, leg pose, arm angle, elbow bend}
local jumpSide = {
  {4, 3, {29,40,23,42},        -50, 25},
  {-1,2, {25,37,21,41,"down"},  65, 30},
  {-3,1, {30,33,25,37},         90, 30},
  {-2,0, {27,36,27,39},         55, 25},
  {4, 3, {29,40,24,42},         45, 30},
}
local function jumpFrameSide(i)
  local p = jumpSide[i]
  local dy, lean, l = p[1], p[2], p[3]
  local f = new()
  local far = { l[1]+1, l[2], l[3]+1, l[4], l[5] }
  armSide(f[1], 26+lean, 26+dy, p[4]-12, p[5], redS, 4, 4)
  legSide(f[2], 25, 34+dy, far, false)
  hips(f[2], 23, 32+dy)
  legSide(f[2], 23, 34+dy, l, true)
  torsoSide(f[3], dy, 0, lean, 0)
  headSide(f[4], 0); f[4] = shift(f[4], lean, dy)
  armSide(f[5], 23+lean, 26+dy, p[4], p[5], red, 4, 4)
  return f
end

-- ---------------------------------------------------------------- sit
-- on the floor with knees drawn up, hands resting on them
local SIT = 8
local function sitFrame(dir, b)
  local lift, hl, al = b[1], b[3], b[4]
  local f = new()
  if dir == "right" then
    local dx = -5
    armSide(f[1], 23, 34-al, 55, 25, redS, 5, 5)
    legSide(f[2], 20, 41, {29,35,32,42}, false)
    hips(f[2], 18, 41)
    torsoSide(f[3], SIT, lift, 0, dx)
    headSide(f[4], hl); f[4] = shift(f[4], dx, SIT)
    legSide(f[5], 19, 42, {28,36,31,42}, true)
    armSide(f[5], 19, 34-al, 62, 22, red, 5, 5)
    return f
  end
  local back = dir == "back"
  torsoFB(f[3], SIT, lift, back)
  if back then
    -- same knees-up pose as the side view: a raised knee on each side of the
    -- body, shins coming down to feet planted beyond the seat
    for _, m in ipairs({ false, true }) do
      local function x(v) return m and 48 - v or v end
      local pts = { {x(19),43}, {x(13),42}, {x(10),36}, {x(10),42} }
      limb(f[1], pts, 2.7, blk)
      stripe(f[1], { {x(10),35}, {x(10),39} }, blk, blkL)
      shoeFB(f[1], m, 0, 6)
    end
    paint(f[2], centred(40, {7,8,8,8,8,7}), blk)
    rect(f[2], 23, 43, 24, 44, ink)
    for _, right in ipairs({ false, true }) do
      bentArm(f[3], right, {16,34-al}, {15,37}, {15,39})
    end
    headBack(f[4], hl)
  else
    -- knees stay at hem height so the whole chest shows above them
    paint(f[2], centred(40, {7,8,8,8,7}), blk)
    for _, m in ipairs({ false, true }) do
      local function x(v) return m and 48 - v or v end
      limb(f[5], { {x(11),39}, {x(16),43} }, 2.8, blk)
      limb(f[5], { {x(12),38}, {x(14),39} }, 1.6, blkL)
      shoeFB(f[5], m, 0, 0)
    end
    for _, right in ipairs({ false, true }) do
      bentArm(f[5], right, {15,34-al}, {12,36}, {14,36})
    end
    head(f[4], hl)
  end
  f[4] = shift(f[4], 0, SIT)
  return f
end

-- ---------------------------------------------------------------- assemble
local anims = {}
local function add(name, frames) anims[#anims+1] = { name = name, frames = frames } end
local function seq(n, secs, fn)
  local t = {}
  for i = 1, n do t[i] = { fn(i), type(secs) == "table" and secs[i] or secs } end
  return t
end
local restSecs = {}
for i, b in ipairs(breath) do restSecs[i] = b[5] end
local jumpSecs = { 0.12, 0.09, 0.18, 0.11, 0.14 }
local dirs = { "front", "back", "left", "right" }

-- left is the mirror image of right
local function sided(dir, fn)
  if dir == "right" then return fn end
  return function(i)
    local f = fn(i)
    for k = 1, 5 do f[k] = flip(f[k]) end
    return f
  end
end
local function build(action, dir)
  local side = dir == "left" or dir == "right"
  local back = dir == "back"
  if action == "idle" then
    local fn = side and idleRight or back and idleBack or idleFront
    local g = function(i) return fn(breath[i]) end
    return seq(#breath, restSecs, side and sided(dir, g) or g)
  elseif action == "walk" then
    if side then return seq(8, 0.11, sided(dir, walkSide)) end
    return seq(8, 0.11, function(i) local p = walkFB[i]; return gaitFB(back, p[1], p[2], p[3], p[4], p[5]) end)
  elseif action == "run" then
    if side then return seq(8, 0.075, sided(dir, runSide)) end
    return seq(8, 0.075, function(i) local p = runFB[i]; return gaitFB(back, p[1], p[2], p[3], p[4], p[5]) end)
  elseif action == "jump" then
    if side then return seq(5, jumpSecs, sided(dir, jumpFrameSide)) end
    return seq(5, jumpSecs, function(i) return jumpFrameFB(back, i) end)
  else
    local g = function(i) return sitFrame(side and "right" or dir, breath[i]) end
    return seq(#breath, restSecs, side and sided(dir, g) or g)
  end
end
for _, action in ipairs({ "idle", "walk", "run", "jump", "sit" }) do
  for _, dir in ipairs(dirs) do add(action .. "-" .. dir, build(action, dir)) end
end

local spr = Sprite(48, 48, ColorMode.RGB)
local layers = { spr.layers[1] }
for i = 2, #LAYERS do layers[i] = spr:newLayer() end
for i, l in ipairs(layers) do l.name = LAYERS[i] end
local total = 0
for _, a in ipairs(anims) do total = total + #a.frames end
for i = 2, total do spr:newEmptyFrame() end
local n = 0
for _, a in ipairs(anims) do
  a.from = n + 1
  for _, fr in ipairs(a.frames) do
    n = n + 1
    spr.frames[n].duration = fr[2]
    for j, l in ipairs(layers) do
      local old = l:cel(n)
      if old then spr:deleteCel(old) end
      if not fr[1][j]:isEmpty() then spr:newCel(l, n, fr[1][j], Point(0, 0)) end
    end
  end
  a.to = n
end
for _, a in ipairs(anims) do
  local tag = spr:newTag(a.from, a.to); tag.name = a.name
end
spr:saveAs(out .. "/red-sweater.aseprite")

app.command.ExportSpriteSheet{
  ui = false, type = SpriteSheetType.ROWS, columns = 8,
  textureFilename = out .. "/red-sweater-sheet.png",
  dataFilename = out .. "/red-sweater-sheet.json",
  dataFormat = SpriteSheetDataFormat.JSON_ARRAY,
  listTags = true, listLayers = false, openGenerated = false,
}

app.fs.makeAllDirectories(out .. "/gifs")
for _, a in ipairs(anims) do
  local g = Sprite(48, 48, ColorMode.RGB)
  for i = 2, #a.frames do g:newEmptyFrame() end
  for i = 1, #a.frames do
    local img = blank(); img:drawSprite(spr, a.from + i - 1)
    local old = g.layers[1]:cel(i)
    if old then g:deleteCel(old) end
    g:newCel(g.layers[1], i, img, Point(0, 0))
    g.frames[i].duration = a.frames[i][2]
  end
  g:resize(384, 384)
  g:saveCopyAs(out .. "/gifs/" .. a.name .. ".gif")
  g:close()
end
