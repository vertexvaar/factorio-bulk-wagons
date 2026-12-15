-- Stops a train of empty bulk wagons from east-west track through a curve onto a
-- diagonal, one northbound and one southbound train on north-south track, and puts a
-- wagon that never moved beside them. Then draws test heaps on all wagons, one
-- screenshot per wagon and placement variant (tests/curve_calib.py):
-- 1 at the wagon position, 2 where the wagon is drawn (draw_data.position),
-- 3 at the wagon position without the heap sheets' baked north-south drop,
-- 4 where the wagon is drawn, without that drop.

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

local VARIANTS = 4
local WAGONS = 8
local DRIVE = 520 -- ticks at 0.12 tiles/tick
local HEAP_DROP = 0.55 -- tools/blender/build_sprites.py
local PROJECTION = math.sqrt(0.5)

local function frame_of(wagon)
  local angle = wagon.draw_data.orientation * 2 * math.pi
  local turned = math.atan2(PROJECTION * math.sin(angle), math.cos(angle)) / (2 * math.pi)
  return math.floor(turned * 256 + 0.5) % 128
end

local function setup()
  local surface = game.surfaces.nauvis
  surface.always_day = true
  surface.request_to_generate_chunks({ 0, 0 }, 5)
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered({ area = { { -150, -120 }, { 120, 120 } } })) do
    if e.type ~= "character" then e.destroy() end
  end
  local tiles = {}
  for x = -150, 120 do
    for y = -120, 120 do tiles[#tiles + 1] = { name = "concrete", position = { x, y } } end
  end
  surface.set_tiles(tiles)
  lay_track(surface)
  for x = -93, -141, -2 do
    surface.create_entity({ name = "straight-rail", position = { x, 1 }, direction = defines.direction.east, force = "player" })
  end
  local loco = surface.create_entity({ name = "locomotive", force = "player", direction = defines.direction.east, position = { -50, 1 } })
  local wagons = {}
  for i = 1, WAGONS do
    wagons[i] = surface.create_entity({ name = "bulk-wagon", force = "player", direction = defines.direction.east, raise_built = true, position = { -50 - 7 * i, 1 } })
  end
  loco.train.manual_mode = true
  local trains = { loco.train }
  -- north-south: x = 81 northbound, x = 91 southbound, x = 101 a wagon that never moves
  for _, x in pairs({ 81, 91, 101 }) do
    for y = -101, 101, 2 do
      surface.create_entity({ name = "straight-rail", position = { x, y }, direction = defines.direction.north, force = "player" })
    end
  end
  for _, run in pairs({ { 81, 1, defines.direction.north }, { 91, -1, defines.direction.south } }) do
    local x, sign, dir = run[1], run[2], run[3]
    local front = surface.create_entity({ name = "locomotive", force = "player", direction = dir, position = { x, sign * 70 } })
    for i = 1, 2 do
      wagons[#wagons + 1] = surface.create_entity({ name = "bulk-wagon", force = "player", direction = dir, raise_built = true, position = { x, sign * (70 + 7 * i) } })
    end
    front.train.manual_mode = true
    trains[#trains + 1] = front.train
  end
  wagons[#wagons + 1] = surface.create_entity({ name = "bulk-wagon", force = "player", direction = defines.direction.north, raise_built = true, position = { 101, 41 } })
  storage.s = { loco = loco, wagons = wagons, trains = trains, renders = {} }
end


script.on_event(defines.events.on_tick, function()
  if not storage.s then
    setup()
    storage.start = game.tick
    return
  end
  local s = storage.s
  local age = game.tick - storage.start
  if age < 60 then return end
  if age < 60 + DRIVE then
    for _, t in pairs(s.trains) do
      if t.valid then t.speed = 0.12 end
    end
    return
  end
  for _, t in pairs(s.trains) do
    if t.valid then t.speed = 0 end
  end
  s.stopped = s.stopped or age
  local step = age - s.stopped - 30
  if step < 0 then return end
  local v = math.floor(step / 3) + 1
  if v > VARIANTS or step % 3 ~= 0 then return end
  for _, r in pairs(s.renders) do
    if r.valid then r.destroy() end
  end
  s.renders = {}
  for i, w in ipairs(s.wagons) do
    local d = w.draw_data
    local dx, dy = d.position.x - w.position.x, d.position.y - w.position.y
    if v == 1 then
      log(string.format("BULKCALIB wagon %d orientation %.4f draw %.4f offset %.3f,%.3f", i, w.orientation, d.orientation, dx, dy))
    end
    local frame = frame_of(w)
    local ox, oy = 0, 0
    if v == 2 or v == 4 then ox, oy = dx, dy end
    if v >= 3 then oy = oy - HEAP_DROP * math.cos(2 * math.pi * frame / 256) ^ 2 end
    s.renders[i] = rendering.draw_animation({
      animation = "bulk-wagon-load-4",
      surface = w.surface,
      target = { entity = w, offset = { ox, oy } },
      render_layer = "cargo-hatch",
      animation_speed = 0,
      animation_offset = frame,
      tint = { 0.55, 0.62, 0.75 },
    })
  end
  for i, w in ipairs(s.wagons) do
    game.take_screenshot({
      surface = w.surface,
      position = w.position,
      resolution = { 640, 640 },
      zoom = 2,
      path = string.format("bulk-calib/w%d-f%d.png", i, v),
      show_entity_info = false,
      daytime = 0,
      allow_in_replay = true,
      anti_alias = true,
    })
  end
end)
