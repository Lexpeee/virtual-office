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

-- feet and legs never move
local function legs(img)
  box(img, 23, 45, 40, 49, blk)          -- hips
  box(img, 23, 47, 31, 56, blk)
  box(img, 32, 47, 40, 56, blk)
  rect(img, 24, 47, 39, 48, blk)
  rect(img, 25, 49, 26, 54, blkL)
  rect(img, 34, 49, 35, 54, blkL)
  box(img, 20, 55, 31, 60, wht)
  box(img, 32, 55, 43, 60, wht)
  rect(img, 21, 58, 30, 59, whtS)
  rect(img, 33, 58, 42, 59, whtS)
end

-- lift: shoulders rise; puff: chest widens. Hem stays on the hips.
local function body(img, lift, puff, arm)
  local l, r, t = 21 - puff, 42 + puff, 29 - lift
  local a = 29 - arm
  box(img, l-5, a+1, l+1, a+13, red)      -- sleeves
  box(img, r-1, a+1, r+5, a+13, red)
  box(img, l-4, a+12, l, a+16, skin)      -- hands
  box(img, r, a+12, r+4, a+16, skin)
  box(img, l, t, r, 46, red)
  rect(img, l+1, 43, r-1, 43, redS)       -- ribbed hem
  rect(img, r-3, t+2, r-1, 42, redS)
  rect(img, l+2, t+3, l+3, t+9, redL)
  rect(img, 28, t+1, 35, t+2, redS)       -- collar
  rect(img, 29, t, 34, t, skinS)          -- neck
end

local function head(img, lift)
  local cx, cy, rad = 31.5, 17.5 - lift, 12.5
  local function inside(x, y, k) return (x-cx)^2 + (y-cy)^2 <= k*k end
  for y = 0, 34 do for x = 0, 63 do
    if inside(x, y, rad) then
      local c, yy = skin, y + lift
      if not inside(x, y, rad-1) then c = ink
      else
        if not inside(x+2, y-2, rad-1) then c = skinS end
        -- high fade: only the sides, stepping from hair to skin up past the eyes
        if x < cx-7 or x > cx+7 then
          local dot = (x+y) % 2 == 0
          if yy <= 10 then c = hair
          elseif yy == 11 then c = dot and hair or fade1
          elseif yy <= 13 then c = fade1
          elseif yy == 14 then c = dot and fade1 or fade2
          elseif yy <= 16 then c = fade2
          elseif yy == 17 and dot then c = fade2 end
        end
      end
      img:drawPixel(x, y, c)
    end
  end end
  -- flat, tall top with a sharp line-up, narrower than the head
  local d = 1 - lift   -- keeps the top outline on canvas at full inhale
  rect(img, 26, 1+d, 37, 1+d, ink)
  rect(img, 24, 2+d, 39, 2+d, ink)
  rect(img, 23, 3+d, 40, 9+d, ink)
  rect(img, 26, 2+d, 37, 2+d, hair)
  rect(img, 24, 3+d, 39, 10+d, hair)
  for _, p in ipairs({ {27,3}, {28,3}, {33,3}, {34,3}, {25,5}, {31,5}, {36,4}, {37,4}, {28,7}, {34,6} }) do
    img:drawPixel(p[1], p[2]+d, hairL)
  end
  local ey = 18 - lift
  rect(img, 26, ey, 27, ey+2, ink)
  rect(img, 36, ey, 37, ey+2, ink)
  img:drawPixel(26, ey, wht); img:drawPixel(36, ey, wht)
  rect(img, 30, ey+6, 33, ey+6, ink)
end

-- {chest lift, chest puff, head lift, arm lift, seconds}
-- each step moves a part by at most 1px; head and arms trail the chest
local frames = {
  {0,0,0,0,0.26}, {1,0,0,0,0.11}, {1,1,1,1,0.11}, {2,1,1,1,0.12},
  {2,1,2,2,0.30}, {1,1,2,2,0.11}, {1,0,1,1,0.12}, {0,0,1,1,0.11},
}

local spr = Sprite(64, 64, ColorMode.RGB)
local layers = { spr.layers[1], spr:newLayer(), spr:newLayer() }
local names = { "legs", "body", "head" }
for i, l in ipairs(layers) do l.name = names[i] end
for i = 2, #frames do spr:newEmptyFrame() end
for i, f in ipairs(frames) do
  spr.frames[i].duration = f[5]
  local draw = { legs, function(im) body(im, f[1], f[2], f[4]) end, function(im) head(im, f[3]) end }
  for j, l in ipairs(layers) do
    local img = Image(64, 64, ColorMode.RGB)
    draw[j](img)
    local old = l:cel(i)
    if old then spr:deleteCel(old) end
    spr:newCel(l, i, img, Point(0, 0))
  end
end
local tag = spr:newTag(1, #frames); tag.name = "breathe"
spr:saveAs(out .. "/character.aseprite")
