-- Entity prototypes that exist before this mod adds its own.
local foreign = {}
for type in pairs(defines.prototypes.entity) do
  for name in pairs(data.raw[type] or {}) do
    foreign[type .. "/" .. name] = true
  end
end

require("prototypes.wagon")
require("prototypes.stations")
require("prototypes.technology")
require("prototypes.graphics").publish()

-- Space Exploration gives loaders and most containers a "space" collision layer unless
-- they carry se_allow_in_space. Our connectors (loaders) and the hidden bunker windows
-- (containers covering the whole station) would then both have that layer and collide,
-- so no connector could be built onto a bunker. None of our entities can stand in space
-- anyway (stations need rails, which SE keeps out of space), so all of them opt out.
for type in pairs(defines.prototypes.entity) do
  for name, prototype in pairs(data.raw[type] or {}) do
    if not foreign[type .. "/" .. name] then prototype.se_allow_in_space = true end
  end
end
