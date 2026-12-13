-- Mimics Space Exploration's data-final-fixes (phase-3/space-collision.lua, 0.7.x): loaders
-- and containers without se_allow_in_space get a "space" collision layer. Without the
-- opt-out, connectors and station windows both get it and collide.
local collision_mask_util = require("__core__/lualib/collision-mask-util")
local layer = "bulk-test-space-tile"
data:extend({ { type = "collision-layer", name = layer } })
local function block(prototype)
  if prototype.se_allow_in_space or not prototype.collision_mask and prototype.type == "container" then return end
  local mask = collision_mask_util.get_mask(prototype)
  if not mask then return end
  mask = table.deepcopy(mask)
  mask.layers[layer] = true
  prototype.collision_mask = mask
end
for _, type in pairs({ "loader", "loader-1x1" }) do
  for _, prototype in pairs(data.raw[type]) do block(prototype) end
end
for _, type in pairs({ "container", "logistic-container" }) do
  for name, prototype in pairs(data.raw[type]) do
    if not (name:find("silo", 1, true) or name:find("chest", 1, true)) then block(prototype) end
  end
end
