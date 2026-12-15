-- Drives loaded bulk wagons from straight track through a curve onto a diagonal and
-- into a second curve, and takes screenshots of one wagon on the way (tests/curve_shots.py).

local HEADINGS = { { 4, 14 }, { 2, 14 }, { 0, 12 } } -- direction (16ths), straight rails after it

-- the end of rail whose location points the way the track goes on
local function open_end(rail, location)
  for _, d in pairs({ defines.rail_direction.front, defines.rail_direction.back }) do
    local e = rail.get_rail_end(d)
    local l = e.location
    if l.position.x == location.position.x and l.position.y == location.position.y and l.direction == location.direction then
      return e
    end
  end
end

local function lay_track(surface)
  local first = surface.create_entity({ name = "straight-rail", position = { -41, 1 }, direction = defines.direction.east, force = "player" })
  local track_end = first.get_rail_end(defines.rail_direction.front)
  if track_end.location.direction ~= defines.direction.east then track_end = first.get_rail_end(defines.rail_direction.back) end
  for _, step in ipairs(HEADINGS) do
    local target, run = step[1], step[2]
    local guard = 0
    while true do
      guard = guard + 1
      if guard > 60 then error("track does not reach heading " .. target) end
      local heading = track_end.location.direction
      local straight = heading == target
      if straight then
        run = run - 1
        if run < 0 then break end
      end
      local best, best_d
      for _, ext in pairs(track_end.get_rail_extensions("rail")) do
        local d = (ext.goal.direction - target) % 16
        if d > 8 then d = 16 - d end
        local turn = (ext.goal.direction - heading) % 16
        if straight then
          if turn == 0 and ext.name == "straight-rail" then best, best_d = ext, -1 end
        elseif not best or d < best_d or (d == best_d and turn ~= 0 and best.name == "straight-rail") then
          best, best_d = ext, d
        end
      end
      local rail = surface.create_entity({ name = best.name, position = best.position, direction = best.direction, force = "player" })
      track_end = open_end(rail, best.goal)
      if not track_end then error("lost the track end at " .. serpent.line(best.goal)) end
    end
  end
  -- straight rails behind the start for the train
  for x = -43, -91, -2 do
    surface.create_entity({ name = "straight-rail", position = { x, 1 }, direction = defines.direction.east, force = "player" })
  end
end

local function setup()
  local surface = game.surfaces.nauvis
  surface.always_day = true
  for _, e in pairs(surface.find_entities_filtered({ area = { { -120, -120 }, { 120, 120 } } })) do
    if e.type ~= "character" then e.destroy() end
  end
  surface.request_to_generate_chunks({ 0, 0 }, 5)
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered({ area = { { -120, -120 }, { 120, 120 } } })) do
    if e.type ~= "character" then e.destroy() end
  end
  local tiles = {}
  for x = -120, 120 do
    for y = -120, 120 do tiles[#tiles + 1] = { name = "concrete", position = { x, y } } end
  end
  surface.set_tiles(tiles)
  lay_track(surface)
  local loco = surface.create_entity({ name = "locomotive", force = "player", direction = defines.direction.east, position = { -50, 1 } })
  local wagons = {}
  for i = 1, 3 do
    local w = surface.create_entity({ name = "bulk-wagon", force = "player", direction = defines.direction.east, raise_built = true, position = { -50 - 7 * i, 1 } })
    w.get_inventory(defines.inventory.cargo_wagon).insert({ name = ({ "stone", "iron-ore", "coal" })[i], count = 5000 })
    wagons[i] = w
  end
  loco.train.manual_mode = true
  storage.s = { loco = loco, wagons = wagons, train = loco.train }
end

script.on_event(defines.events.on_tick, function()
  if not storage.s then
    setup()
    storage.start = game.tick
    return
  end
  local s = storage.s
  local age = game.tick - storage.start
  if age < 120 then return end
  if s.train.valid then s.train.speed = 0.12 end
  if (age - 120) % 15 == 0 then
    local n = (age - 120) / 15
    local w = s.wagons[2]
    if not w.valid then return end
    local d = w.draw_data
    log(string.format("BULKCURVE %03d orientation %.4f draw %.4f pos %.3f,%.3f drawpos %.3f,%.3f", n, w.orientation, d.orientation,
      w.position.x, w.position.y, d.position.x, d.position.y))
    game.take_screenshot({
      surface = w.surface,
      position = w.position,
      resolution = { 640, 640 },
      zoom = 2,
      path = string.format("bulk-curve/%03d.png", n),
      show_entity_info = false,
      daytime = 0,
      allow_in_replay = true,
      anti_alias = true,
    })
  end
end)
