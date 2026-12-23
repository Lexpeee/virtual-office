-- Directional animations for the elder. Parts and palette come from ../draw.lua.
-- aseprite -b --script-param out=<dir> --script animations.lua
-- writes <out>/elder.aseprite with one tag per <action>-<direction>.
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
local pantF = hex("58433a")                       -- far leg, in shade

local function px(img, x, y, c)
  if x >= 0 and x < 48 and y >= 0 and y < 48 then img:drawPixel(x, y, c) end
end
local function rect(img, x1, y1, x2, y2, c)
  for y = y1, y2 do for x = x1, x2 do px(img, x, y, c) end end
end
-- outline traced inside the union of the rows {y, x1, x2}
local function paint(img, rows, c)
  local m = {}
  for _, r in ipairs(rows) do for x = r[2], r[3] do m[r[1]*100 + x] = true end end
  for k in pairs(m) do
    local edge = not (m[k-1] and m[k+1] and m[k-100] and m[k+100])
    px(img, k % 100, k // 100, edge and ink or c)
  end
end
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
local function shifted(rows, dx, dy)
  local t = {}
  for _, r in ipairs(rows) do t[#t+1] = { r[1]+dy, r[2]+dx, r[3]+dx } end
  return t
end
-- a limb: w pixels wide, running from (x1,y1) down to (x2,y2)
local function limb(x1, y1, x2, y2, w)
  local t = {}
  local n = math.max(y2 - y1, 1)
  for i = 0, math.max(y2 - y1, 0) do
    local x = math.floor(x1 + (x2 - x1) * i / n + 0.5)
    t[#t+1] = { y1+i, x, x+w-1 }
  end
  return t
end
-- a shape whose outline goes around the outside (used for the thin cane)
local function outlined(img, set, c)
  for k in pairs(set) do
    for _, n in ipairs({ k-1, k+1, k-100, k+100 }) do
      if not set[n] then px(img, n % 100, n // 100, ink) end
    end
  end
  for k in pairs(set) do px(img, k % 100, k // 100, c) end
end
local function add(set, x1, y1, x2, y2)
  for y = y1, y2 do for x = x1, x2 do set[y*100+x] = true end end
end

-- outlined from outside so a slanting sleeve keeps its colour
local function sideArm(img, sx, sy, hx, hy, far)
  local hand, arm = {}, {}
  add(hand, hx, hy, hx+1, hy+2)
  outlined(img, hand, far and skinS or skin)
  for _, r in ipairs(limb(sx-2, sy, hx, hy-1, 3)) do add(arm, r[2], r[1], r[3], r[1]) end
  outlined(img, arm, far and knitS or knit)
  local c = far and knitS or knit
  rect(img, sx-2, sy-1, sx, sy-1, c); rect(img, sx+1, sy, sx+1, sy+1, c)
end

----------------------------------------------------------------- front and back
-- Drawn in front-view coordinates: the cane hand is on the right. The back view
-- is flipped afterwards, which puts the cane on the viewer's left.
-- p.fl / p.fr are the foot lifts on the right / left of this drawing.

local function legs(img, p)
  local d = p.drop
  local pants = centred(33+d, d > 1 and {6,6,6,6} or {5,6,6,6})
  local bottom = math.max(36+d, 36)
  for y = 37+d, 42 - p.fr do pants[#pants+1] = { y, 19 - (d>1 and 1 or 0), 23 } end
  for y = 37+d, 42 - p.fl do pants[#pants+1] = { y, 24, 28 + (d>1 and 1 or 0) } end
  paint(img, pants, pant)
  rect(img, 23, 37+d, 24, 42 - math.max(p.fl, p.fr), ink)
  rect(img, 21, 36+d, 21, 40 - p.fr, pantL)
  rect(img, 26, 36+d, 26, 40 - p.fl, pantL)
  local foot = { {41,19,22}, {42,18,23}, {43,17,23}, {44,17,23}, {45,18,22} }
  paint(img, shifted(foot, 0, -p.fr), shoe); paint(img, shifted(mirror(foot), 0, -p.fl), shoe)
  rect(img, 18, 44 - p.fr, 22, 44 - p.fr, shoeS)
  rect(img, 25, 44 - p.fl, 29, 44 - p.fl, shoeS)
end

-- Sitting is on the floor with the knees drawn up. The legs are small pixel maps:
-- I outline, p/l trousers and light, d/m shaded trousers, s/S shoe and shade.
local INKS = { I=ink, p=pant, l=pantL, d=pantF, m=pant, s=shoe, S=shoeS }
local function stamp(img, x0, y0, rows, swap, flipped)
  for j, row in ipairs(rows) do
    for i = 1, #row do
      local ch = row:sub(i, i)
      if ch ~= "." then
        local x = x0 + i - 1
        px(img, flipped and 47-x or x, y0 + j - 1, INKS[swap and swap[ch] or ch])
      end
    end
  end
end

local function sitLegs(img)
  paint(img, centred(40, {7,8,8,8,7,6}), pantF)        -- seat on the floor
  local leg = {
    "...IIIII....",
    "..IlllllI...",
    ".IllllppI...",
    ".IlllpppI...",
    ".IpppppppI..",
    "..IppppppI..",
    "...IpppppI..",
    "..IIIIIIII..",
    ".IssssssssI.",
    ".ISSSSSSSSI.",
    "..IIIIIIII..",
  }
  stamp(img, 12, 35, leg); stamp(img, 12, 35, leg, nil, true)
end

-- from behind: the seat on the floor, a raised knee and a shoe showing each side
local function sitBack(img)
  local knee = {
    "..IIII...",
    ".ImmmmI..",
    "ImmmddI..",
    "ImmddddI.",
    "IddddddI.",
    ".IdddddI.",
    ".IdddddI.",
    "IIIddddI.",
    "IssIdddI.",
    "ISSIdddI.",
    ".IIIIIII.",
  }
  stamp(img, 11, 35, knee); stamp(img, 11, 35, knee, nil, true)
  paint(img, centred(39, {7,8,9,9,9,8,7}), pant)
  rect(img, 23, 42, 24, 45, ink)
  rect(img, 18, 42, 19, 43, pantL); rect(img, 28, 42, 29, 43, pantL)
end

local function freeArm(img, a, hd)
  local sleeve = {}
  local spans = { {16,18}, {15,18}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17}, {14,17} }
  for i, s in ipairs(spans) do
    if i <= 9 + hd then sleeve[#sleeve+1] = { a+i, s[1], s[2] } end
  end
  for i = 10, 9 + hd do sleeve[#sleeve+1] = { a+i, 14, 17 } end
  local h = a + hd
  paint(img, { {h+9,15,16}, {h+10,14,17}, {h+11,14,17}, {h+12,15,16} }, skin)
  paint(img, sleeve, knit)
end

-- k: how far the cane is raised (negative: the crook sits lower)
local function frontCane(img, a, k, tipLift)
  local cane = {}
  add(cane, 32, 38-k, 33, 44 - tipLift); add(cane, 33, 37-k, 37, 38-k); add(cane, 37, 39-k, 38, 41-k)
  outlined(img, cane, wood)
  local reach = { {a+1,29,32}, {a+2,30,33} }
  for y = a+3, 33-k do reach[#reach+1] = { y, 31, 34 } end
  paint(img, reach, knit)
  paint(img, shifted({ {33,32,33}, {34,31,34}, {35,31,34}, {36,31,34}, {37,32,33} }, 0, -k), skin)
end

-- seated: the cane stands just outside the knee, the hand resting on its crook
local function sitCane(img, a)
  local cane = {}
  add(cane, 37, 39, 38, 44); add(cane, 38, 38, 42, 39); add(cane, 42, 40, 43, 42)
  outlined(img, cane, wood)
  paint(img, { {a+1,29,33}, {a+2,30,35}, {a+3,31,37}, {a+4,33,38}, {a+5,34,39}, {a+6,35,39} }, knit)
  paint(img, { {37,36,39}, {38,35,39}, {39,35,39}, {40,36,38} }, skin)
end

local function torso(img, lift, d, bottom, back)
  local t = 26 - lift + d
  local n = bottom + 1 - t
  local halves = {}
  for i = 1, n do
    halves[i] = i == 1 and 7 or i == 2 and 8 or i <= 4 and 7 or i >= n-1 and 7 or 6
  end
  paint(img, centred(t, halves), knit)
  if not back then
    rect(img, 22, t, 25, bottom-1, shirt)
    rect(img, 23, t+4, 24, bottom-1, knit)
    rect(img, 22, t+4, 22, bottom-1, knitS); rect(img, 25, t+4, 25, bottom-1, knitS)
    for y = t+5, bottom-3, 3 do px(img, 23, y, shirt) end
  else
    rect(img, 18, bottom-1, 29, bottom-1, knitS)    -- ribbed hem
  end
end

local function head(img, lift, d0)
  local d = 7 - lift + d0
  paint(img, centred(2+d, {3,4,4,4}), hair)
  local face = centred(6+d, {6,7,8,8,8,8,8,8,8,8,7,7,6,5,4,3})
  paint(img, face, skin)
  for _, p in ipairs({ {18,17}, {18,18}, {19,19} }) do
    px(img, p[1], p[2]+d, skinS); px(img, 47-p[1], p[2]+d, skinS)
  end
  local cap = centred(5+d, {6,8,9,9})
  local lock = { {9+d,15,20}, {10+d,14,18}, {11+d,14,17}, {12+d,14,17}, {13+d,14,17},
                 {14+d,14,17}, {15+d,14,17}, {16+d,14,17}, {17+d,15,17}, {18+d,16,17} }
  for _, part in ipairs({ lock, mirror(lock) }) do
    for _, r in ipairs(part) do cap[#cap+1] = r end
  end
  paint(img, cap, hair)
  rect(img, 23, 6+d, 24, 8+d, hairS)
  for _, p in ipairs({ {19,7}, {20,6}, {21,6}, {27,6}, {28,7}, {16,10}, {15,12}, {32,11}, {22,3} }) do
    px(img, p[1], p[2]+d, hairL)
  end
  for _, p in ipairs({ {16,14}, {16,15}, {31,14}, {31,15} }) do px(img, p[1], p[2]+d, hairS) end
  local ey = 13 + d
  for _, x in ipairs({ 17, 25 }) do
    rect(img, x+1, ey-2, x+4, ey-2, frame); rect(img, x+1, ey+3, x+4, ey+3, frame)
    rect(img, x, ey-1, x, ey+2, frame); rect(img, x+5, ey-1, x+5, ey+2, frame)
  end
  rect(img, 23, ey, 24, ey, frame)
  rect(img, 19, ey, 20, ey+1, ink); rect(img, 27, ey, 28, ey+1, ink)
  px(img, 19, ey, hairL); px(img, 27, ey, hairL)
  rect(img, 22, ey+6, 25, ey+6, ink)
  px(img, 21, ey+5, ink); px(img, 26, ey+5, ink)
end

-- bob and bun from behind, then the rounded upper back rising over its hem
local function backHead(img, lift, d0, bodyLift)
  local d = 7 - lift + d0
  paint(img, centred(5+d, {6,8,9,9,9,9,9,9,8,7,6}), hair)
  for y = 12+d, 14+d do px(img, 18, y, hairS); px(img, 29, y, hairS) end
  rect(img, 22, 13+d, 22, 14+d, hairS); rect(img, 25, 13+d, 25, 14+d, hairS)
  for _, p in ipairs({ {17,9}, {18,8}, {19,7}, {29,8}, {16,11}, {16,12} }) do px(img, p[1], p[2]+d, hairL) end
  paint(img, centred(2+d, {3,4,5,5,5,4,3}), hair)      -- the bun
  rect(img, 22, 3+d, 23, 3+d, hairL); px(img, 21, 4+d, hairL)
  rect(img, 22, 6+d, 26, 6+d, hairS); px(img, 26, 5+d, hairS)
  -- hump: wider than the bob, rising over its hem
  local t = 21 - bodyLift + d0
  paint(img, centred(t, {4,7,9,10,11,11,11,10}), knit)
  rect(img, 18, t+7, 29, t+7, knit)
  rect(img, 20, t+1, 27, t+1, knitL); rect(img, 17, t+2, 21, t+2, knitL); rect(img, 16, t+3, 17, t+3, knitL)
  rect(img, 18, t+6, 21, t+6, knitS); rect(img, 26, t+6, 29, t+6, knitS)
  rect(img, 23, t+4, 24, t+7, knitS)                    -- curved spine seam
end

----------------------------------------------------------------- side views
-- Drawn facing left (forward is -x); the right-facing view is flipped.
-- p.fL / p.fR: how far forward each foot is; p.lL / p.lR: how high it is.

local function shoeSide(img, ax, lift, c)
  local b = 45 - lift
  paint(img, { {b-3,ax-1,ax+3}, {b-2,ax-3,ax+3}, {b-1,ax-4,ax+3}, {b,ax-4,ax+3} }, c)
  rect(img, ax-3, b-1, ax+2, b-1, shoeS)
end

local function sideLeg(img, f, lift, d, far)
  local ax = 27 - f
  paint(img, limb(25, 34+d, ax-2, 43-lift, 6), far and pantF or pant)
  shoeSide(img, ax, lift, far and shoeS or shoe)
end

-- a thick segment, for limbs that lie flat or angle upward
local function bone(set, x1, y1, x2, y2, w)
  local n = math.max(math.abs(x2-x1), math.abs(y2-y1), 1)
  for i = 0, n do
    local x = math.floor(x1 + (x2-x1)*i/n + 0.5)
    local y = math.floor(y1 + (y2-y1)*i/n + 0.5)
    add(set, x, y, x+w-1, y+w-1)
  end
end

-- from the side: shin up to a raised knee, thigh back down to the seat, with the
-- floor gap under the knee left open
local function sideSitLeg(img, far)
  local leg = {
    "....IIIII..............",
    "...IlllllI.............",
    "..IllllpppI............",
    "..IpppppppII...........",
    "..IpppIIppppII.........",
    "..IpppI.IIppppIIIIII...",
    "..IpppI...IIpppppppII..",
    "..IpppI.....IpppppppI..",
    ".IIIIIII....IpppppppI..",
    "IssssssI.....IpppppI...",
    "IIIIIIII......IIIII....",
  }
  if far then stamp(img, 10, 33, leg, { p="d", l="d", s="S" })
  else stamp(img, 12, 35, leg) end
end

local function sitArm(img, sx, sy, hx, hy, far)
  local arm, hand = {}, {}
  bone(arm, sx-1, sy, hx, hy-1, 3)
  outlined(img, arm, far and knitS or knit)
  add(hand, hx, hy, hx+1, hy+2)
  outlined(img, hand, far and skinS or skin)
end

local function sideTorso(img, lift, d, lean, bottom)
  local rows = { {23,27,31}, {24,26,33}, {25,24,34}, {26,21,35}, {27,20,35}, {28,19,35},
                 {29,20,35}, {30,21,34}, {31,22,33}, {32,22,32} }
  local t = {}
  for _, r in ipairs(rows) do
    local l = r[1] <= 29 and lean or math.max(lean - 1, 0)
    local up = r[1] <= 29 and lift or 0
    t[#t+1] = { r[1] + d - up, r[2] - l, r[3] - l }
  end
  if lift > 0 then t[#t+1] = { 29+d, 20, 35-lean } end
  for y = 33 + d, bottom do t[#t+1] = { y, 23, 32 } end
  paint(img, t, knit)
  local top = d - lift
  rect(img, 29-lean, 24+top, 31-lean, 24+top, knitL)    -- light along the hump
  rect(img, 31-lean, 25+top, 33-lean, 25+top, knitL)
  px(img, 33-lean, 26+top, knitL)
  rect(img, 33-lean, 29+d, 33-lean, 30+d, knitS)
  rect(img, 25, bottom-1, 30, bottom-1, knitS)
  rect(img, 22-lean, 29+d, 22-lean, 31+d, shirt)        -- shirt at the open front
  rect(img, 23, 32+d, 23, bottom-1, knitS)
end

local function sideHead(img, lift, d0, lean)
  local d = 7 - lift + d0
  local dx = -lean
  local function P(rows, c) paint(img, shifted(rows, dx, d), c) end
  local function R(x1, y1, x2, y2, c) rect(img, x1+dx, y1+d, x2+dx, y2+d, c) end
  P({ {2,24,28}, {3,23,29}, {4,23,30}, {5,23,30}, {6,23,29}, {7,24,28} }, hair)    -- bun
  P({ {8,15,24}, {9,14,24}, {10,13,24}, {11,13,24}, {12,13,24}, {13,13,24}, {14,13,24},
      {15,11,24}, {16,11,24}, {17,13,24}, {18,13,23}, {19,14,23}, {20,15,21}, {21,17,19} }, skin)
  P({ {5,17,23}, {6,15,26}, {7,14,28}, {8,13,29}, {9,12,29}, {10,12,29}, {11,20,29},
      {12,21,29}, {13,21,29}, {14,21,29}, {15,21,29}, {16,21,29}, {17,21,29}, {18,22,28}, {19,23,27} }, hair)
  R(12,15,12,16, skin); R(12,14,12,14, ink); R(12,17,12,17, ink)
  R(13,10,19,10, hairS)
  R(17,7,20,7, hairL); R(15,8,16,8, hairL); R(25,3,26,3, hairL)
  R(22,7,25,7, hairS); R(23,12,23,16, hairS); R(26,13,26,17, hairS)
  R(20,18,20,19, skinS)
  local ey = 13
  R(14,ey-2,17,ey-2, frame); R(14,ey+3,17,ey+3, frame)
  R(13,ey-1,13,ey+2, frame); R(18,ey-1,18,ey+2, frame)
  R(19,ey,21,ey, frame)
  R(15,ey,16,ey+1, ink); R(15,ey,15,ey, hairL)
  R(14,ey+5,15,ey+5, ink); R(16,ey+4,16,ey+4, ink)
end

-- crook under the hand, curving forward; the shaft slants down to the tip
local function sideCane(img, gx, gy, tx, ty)
  local cane = {}
  add(cane, gx-4, gy, gx+1, gy); add(cane, gx-5, gy+1, gx-5, gy+2)
  local n = ty - gy
  for i = 1, n do
    local x = math.floor(gx + (tx - gx) * i / math.max(n, 1) + 0.5)
    add(cane, x, gy+i, x+1, gy+i)
  end
  outlined(img, cane, wood)
end

----------------------------------------------------------------- poses
local LAYERS = { "far", "legs", "body", "head", "near" }
local base = { lift=0, head=0, arm=0, drop=0, air=0, fl=0, fr=0, fL=0, fR=0, lL=0, lR=0,
               cane=0, tip=0, hand=0, lean=0, sit=false, t=0.1 }
local function pose(o)
  local p = {}
  for k, v in pairs(base) do p[k] = v end
  for k, v in pairs(o) do p[k] = v end
  return p
end

-- {chest lift, head lift, arm lift, seconds}: the resting breath from draw.lua
local breath = { {0,0,0,1.20}, {1,0,0,0.22}, {1,0,1,0.22}, {1,1,1,1.10}, {0,1,1,0.28}, {0,1,0,0.30} }
local function breathing(sit)
  local t = {}
  for _, b in ipairs(breath) do
    t[#t+1] = pose{ lift=b[1], head=b[2], arm=b[3], t=b[4], sit=sit, fL=-1, fR=1,
                    drop = sit and 5 or 0, hand = sit and -4 or 0 }
  end
  return t
end

-- One gait table for the right foot; the left is half a cycle behind.
-- The cane is in the left hand, so it swings and plants with the right foot.
local function gait(g)
  local n, t = #g.f, {}
  for i = 1, n do
    local j = (i - 1 + n//2) % n + 1
    t[i] = pose{ t = g.t, fR = g.f[i], fL = g.f[j], lR = g.l[i], lL = g.l[j],
                 fr = g.l[i], fl = g.l[j], cane = g.cl[i], tip = g.l[i],
                 drop = g.drop[i], air = g.air[i], lean = g.lean, hand = g.hand[i] }
  end
  return t
end

local actions = {
  { "idle", breathing(false) },
  { "walk", gait{ t = 0.16, lean = 0,
      f = {4,2,0,-2,-4,-2,0,2}, l = {0,0,0,0,0,1,2,1}, cl = {0,0,0,0,0,1,2,1},
      drop = {1,0,0,0,1,0,0,0}, air = {0,0,0,0,0,0,0,0}, hand = {-1,-1,0,0,0,0,0,-1} } },
  { "run", gait{ t = 0.10, lean = 2,
      f = {5,1,-3,-5,0,4}, l = {0,0,0,2,4,2}, cl = {0,0,0,1,2,1},
      drop = {2,1,0,2,1,0}, air = {0,0,2,0,0,2}, hand = {-2,-1,0,-1,-2,-3} } },
  { "jump", {
      pose{ t=0.22, drop=3, lean=1, hand=-1 },                                    -- crouch
      pose{ t=0.10, air=2, hand=-2, fL=-1, fR=-1, lean=1 },                       -- take-off
      pose{ t=0.18, air=5, fl=2, fr=2, lL=2, lR=2, fL=1, fR=2, hand=-3, cane=1, tip=2 }, -- apex
      pose{ t=0.11, air=2, fL=2, fR=3, hand=-2 },                                 -- fall
      pose{ t=0.24, drop=3, lean=1, hand=-1 },                                    -- land
  } },
  { "sit", breathing(true) },
}

----------------------------------------------------------------- rendering
local function flip(img)
  local f = Image(48, 48, ColorMode.RGB)
  for y = 0, 47 do for x = 0, 47 do f:drawPixel(47-x, y, img:getPixel(x, y)) end end
  return f
end

-- lifts the whole figure off the ground for hops
local function raise(img, n)
  if n == 0 then return img end
  local r = Image(48, 48, ColorMode.RGB)
  r:drawImage(img, Point(0, -n))
  return r
end

local function render(p, dir)
  local L = {}
  for _, n in ipairs(LAYERS) do L[n] = Image(48, 48, ColorMode.RGB) end
  local a = 26 - p.arm + p.drop
  if dir == "front" then
    if p.sit then
      torso(L.body, p.lift, p.drop, 40, false); sitLegs(L.near)
      freeArm(L.near, a, p.hand)
      sitCane(L.near, a)
    else
      legs(L.legs, p); torso(L.body, p.lift, p.drop, 35 + p.drop, false)
      freeArm(L.body, a, p.hand)
      frontCane(L.body, a, p.cane, p.tip)
    end
    head(L.head, p.head, p.drop)
  elseif dir == "back" then
    if p.sit then
      sitBack(L.far); torso(L.body, p.lift, p.drop, 41, true)
      freeArm(L.body, a, p.hand)
      sitCane(L.near, a)
    else
      legs(L.legs, p); torso(L.body, p.lift, p.drop, 35 + p.drop, true)
      freeArm(L.body, a, p.hand)
      frontCane(L.body, a, p.cane, p.tip)
    end
    backHead(L.head, p.head, p.drop, p.lift)
  else
    local left = dir == "left"
    local caneLayer = left and L.near or L.far
    local freeLayer = left and L.far or L.near
    if p.sit then
      sideSitLeg(L.far, true)
    else
      local nf, nl, ff, fl = p.fL, p.lL, p.fR, p.lR
      if not left then nf, nl, ff, fl = p.fR, p.lR, p.fL, p.lL end
      sideLeg(L.far, ff, fl, p.drop, true)
      sideLeg(L.legs, nf, nl, p.drop, false)
    end
    local bottom = p.sit and 41 or 35 + p.drop
    sideTorso(L.body, p.lift, p.drop, p.lean, bottom)
    if p.sit then sideSitLeg(left and L.head or L.body, false) end
    sideHead(L.head, p.head, p.drop, p.lean)
    -- the cane hand follows the right foot; the free arm hangs and swings a little
    local swing = math.floor(p.fR / 3 + 0.5)
    local gx = p.sit and 10 or 19 - math.floor(p.fR / 2 + 0.5)
    local gy = p.sit and 39 or 37 - p.cane
    local tx = p.sit and 8 or 18 - math.floor(p.fR * 0.8 + 0.5)
    local hx = p.sit and 22 or 25 - p.lean + swing
    local hy = p.sit and 40 or 37 - p.arm + p.drop + p.hand
    local sy = 29 - p.arm + p.drop
    -- from the left the free arm is wholly behind the body
    if not left then sideArm(freeLayer, 26 - p.lean, sy, hx, math.max(hy, sy + 3), false) end
    sideCane(caneLayer, gx, gy, tx, 44 - p.tip)
    local caneArm = p.sit and sitArm or sideArm
    caneArm(caneLayer, 24 - p.lean, p.sit and 30 or sy - 1, gx - 1, gy - 3, not left)
  end
  for _, n in ipairs(LAYERS) do
    L[n] = raise(L[n], p.air)
    if dir == "back" or dir == "right" then L[n] = flip(L[n]) end
  end
  return L
end

local frames, tags = {}, {}
for _, act in ipairs(actions) do
  for _, dir in ipairs({ "front", "back", "left", "right" }) do
    local from = #frames + 1
    for _, p in ipairs(act[2]) do frames[#frames+1] = { render(p, dir), p.t } end
    tags[#tags+1] = { act[1] .. "-" .. dir, from, #frames }
  end
end

local spr = Sprite(48, 48, ColorMode.RGB)
local layers = { spr.layers[1] }
for i = 2, #LAYERS do layers[i] = spr:newLayer() end
for i, n in ipairs(LAYERS) do layers[i].name = n end
for i = 2, #frames do spr:newEmptyFrame() end
for i, f in ipairs(frames) do
  spr.frames[i].duration = f[2]
  for j, n in ipairs(LAYERS) do
    local old = layers[j]:cel(i)
    if old then spr:deleteCel(old) end
    if not f[1][n]:isEmpty() then spr:newCel(layers[j], i, f[1][n], Point(0, 0)) end
  end
end
for _, t in ipairs(tags) do local tag = spr:newTag(t[2], t[3]); tag.name = t[1] end
spr:saveAs(out .. "/elder.aseprite")
