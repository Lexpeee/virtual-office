-- Makes coworker variants of the red-sweater character by swapping the sweater colours.
-- Run from the project root:
--   aseprite -b --script models/characters/recolor-sweater.lua
local root = app.fs.filePath(debug.getinfo(1, "S").source:sub(2))
local function rgb(h)
  return app.pixelColor.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255)
end
local from = { rgb("d8303a"), rgb("9e1f30"), rgb("f0575a") } -- base, shade, light
local variants = {
  ["blue-sweater"] = { rgb("3a6fd8"), rgb("26489c"), rgb("62a0f0") },
  ["green-sweater"] = { rgb("2f9e5c"), rgb("1f6b46"), rgb("56c47c") },
  ["violet-sweater"] = { rgb("7d52c4"), rgb("533388"), rgb("a67fe0") },
}
local source = app.fs.joinPath(root, "red-sweater", "animations", "red-sweater-sheet")
local json = assert(io.open(source .. ".json")):read("a")

for name, to in pairs(variants) do
  local image = Image{ fromFile = source .. ".png" }
  for it in image:pixels() do
    for i, c in ipairs(from) do if it() == c then it(to[i]) end end
  end
  local folder = app.fs.joinPath(root, name)
  app.fs.makeDirectory(folder)
  image:saveAs(app.fs.joinPath(folder, name .. "-sheet.png"))
  local out = assert(io.open(app.fs.joinPath(folder, name .. "-sheet.json"), "w"))
  out:write((json:gsub("red%-sweater", name))); out:close()
end
