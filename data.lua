-- ============================================================================
-- Advanced Drone Logistics (Factorio 2.1 Space Age) - Prototype Definitions
-- Defines:
-- 1. Buildings: Drone Dispatch Center (4x4, 12 ports) & Promethium Drone Hub (6x6, 60 ports)
--    with custom idle animations (base_animation), circular iris door animations,
--    and custom recharging effects.
-- 2. Robots: Ion Logistic & Construction Robots (-25% energy/m, fire immune),
--    Inertialess Logistic & Construction Robots (-60% energy/m, specialized for speed vs survival).
-- 3. Technologies: 4 Port Expansion tiers, 12 Charging Speed tiers (up to x10),
--    Infinite Drone Battery (+10%/lvl), and Unlock Techs for both new tiers.
-- ============================================================================

local hit_effects = require("__base__.prototypes.entity.hit-effects")
local item_sounds = require("__base__.prototypes.item_sounds")

local MOD_PATH = "__advanced-drone-logistics__"

--- Generates clustered charging offsets around specified anchor points.
--- @param anchors table List of {x, y} cluster center coordinates in tiles.
--- @param per_anchor integer Number of charging points per anchor.
--- @param spread number Radial micro-offset in tiles.
--- @return table Array of Vector {x, y}.
local function make_clustered_offsets(anchors, per_anchor, spread)
  local out = {}
  for k = 0, per_anchor - 1 do
    local ang = (k / per_anchor) * 2.0 * math.pi
    local r = (per_anchor == 1) and 0 or (spread * (0.55 + 0.45 * ((k % 2 == 0) and 1.0 or 0.55)))
    for _, a in ipairs(anchors) do
      table.insert(out, {
        math.floor((a[1] + math.cos(ang) * r) * 100 + 0.5) / 100,
        math.floor((a[2] + math.sin(ang) * r) * 100 + 0.5) / 100
      })
    end
  end
  return out
end

local DISPATCH_ANCHORS = {
  {-1.35, -1.25}, {1.35, -1.25},
  {-1.35,  1.15}, {1.35,  1.15}
}

local HUB_ANCHORS = {
  {-2.35, -1.15}, { 2.35, -1.15},
  {-2.35,  0.0 }, { 2.35,  0.0 },
  {-2.35,  1.15}, { 2.35,  1.15}
}

--- Helper to build 16-direction RotatedAnimation for our custom drones.
--- @param filename string Path inside mod folder.
--- @param is_shadow boolean|nil
--- @return table
local function make_drone_anim(filename, is_shadow)
  return {
    filename = MOD_PATH .. "/" .. filename,
    priority = "high",
    line_length = 4,
    width = 160,
    height = 160,
    frame_count = 4,
    direction_count = 16,
    animation_speed = 0.25,
    scale = 0.31,
    draw_as_shadow = is_shadow or false,
    shift = is_shadow and {0.55, 0.70} or {0, 0}
  }
end

-- ============================================================================
-- 1. Tier 1 Next-Gen Building: Drone Dispatch Center (4x4, 12 ports, 750 kW/port)
-- ============================================================================
local dispatch_center = {
  type = "roboport",
  name = "drone-dispatch-center",
  icon = MOD_PATH .. "/graphics/icons/drone-dispatch-center.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation"},
  fast_replaceable_group = "roboport",
  minable = {mining_time = 0.25, result = "drone-dispatch-center"},
  max_health = 900,
  corpse = "roboport-remnants",
  dying_explosion = "roboport-explosion",
  collision_box = {{-1.75, -1.75}, {1.75, 1.75}},
  selection_box = {{-2.0, -2.0}, {2.0, 2.0}},
  damaged_trigger_effect = hit_effects.entity(),
  resistances = {
    {type = "fire", percent = 80},
    {type = "impact", percent = 50}
  },
  energy_source = {
    type = "electric",
    usage_priority = "secondary-input",
    input_flow_limit = "18MW",
    buffer_capacity = "300MJ"
  },
  recharge_minimum = "60MJ",
  energy_usage = "100kW",
  charging_energy = "750kW",
  logistics_radius = 40,
  construction_radius = 88,
  radar_range = 4,
  charge_approach_distance = 4.0,
  robot_slots_count = 14,
  material_slots_count = 10,
  stationing_offset = {0, 0.02},
  charging_offsets = make_clustered_offsets(DISPATCH_ANCHORS, 3, 0.28),
  base = {
    layers = {
      {
        filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-base.png",
        width = 256,
        height = 256,
        scale = 0.5,
        shift = {0, 0}
      },
      {
        filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-shadow.png",
        width = 256,
        height = 256,
        scale = 0.5,
        shift = {0.25, 0.15},
        draw_as_shadow = true
      }
    }
  },
  base_patch = util.empty_sprite(),
  base_animation = {
    filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-idle.png",
    priority = "medium",
    width = 256,
    height = 256,
    frame_count = 16,
    line_length = 4,
    scale = 0.5,
    animation_speed = 0.35,
    blend_mode = "additive",
    shift = {0, 0}
  },
  door_animation_up = {
    filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-door-up.png",
    priority = "medium",
    width = 90,
    height = 90,
    frame_count = 8,
    line_length = 8,
    scale = 0.5,
    shift = {0, -0.08}
  },
  door_animation_down = {
    filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-door-down.png",
    priority = "medium",
    width = 90,
    height = 90,
    frame_count = 8,
    line_length = 8,
    scale = 0.5,
    shift = {0, -0.08}
  },
  recharging_animation = {
    filename = MOD_PATH .. "/graphics/entity/drone-dispatch-center-recharge.png",
    priority = "high",
    width = 48,
    height = 48,
    frame_count = 16,
    line_length = 4,
    scale = 0.5,
    animation_speed = 0.5,
    blend_mode = "additive"
  },
  recharging_light = {intensity = 0.35, size = 4, color = {r = 0.3, g = 0.85, b = 1.0}},
  request_to_open_door_timeout = 15,
  spawn_and_station_height = -0.1,
  robots_shrink_when_entering_and_exiting = true,
  spawn_and_station_shadow_height_offset = 0.5,
  draw_logistic_radius_visualization = true,
  draw_construction_radius_visualization = true,
  working_sound = data.raw["roboport"]["roboport"].working_sound,
  open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.6},
  close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.6},
  circuit_wire_max_distance = default_circuit_wire_max_distance,
  circuit_connector = circuit_connector_definitions["roboport"],
  default_available_logistic_output_signal = {type = "virtual", name = "signal-X"},
  default_total_logistic_output_signal = {type = "virtual", name = "signal-Y"},
  default_available_construction_output_signal = {type = "virtual", name = "signal-Z"},
  default_total_construction_output_signal = {type = "virtual", name = "signal-T"},
  default_roboport_count_output_signal = {type = "virtual", name = "signal-R"},
  custom_tooltip_fields = {
    {
      name = {"adl-tooltip.charging-ports-label"},
      value = "12 (4×3)"
    }
  }
}

-- ============================================================================
-- 2. Tier 2 Next-Gen Building: Promethium Drone Hub (6x6, 60->90 ports, 1.5 MW/port)
-- ============================================================================
local promethium_hub = {
  type = "roboport",
  name = "promethium-drone-hub",
  icon = MOD_PATH .. "/graphics/icons/promethium-drone-hub.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation"},
  fast_replaceable_group = "promethium-drone-hub",
  minable = {mining_time = 0.4, result = "promethium-drone-hub"},
  max_health = 2400,
  corpse = "big-remnants",
  dying_explosion = "big-explosion",
  collision_box = {{-2.75, -2.75}, {2.75, 2.75}},
  selection_box = {{-3.0, -3.0}, {3.0, 3.0}},
  damaged_trigger_effect = hit_effects.entity(),
  resistances = {
    {type = "fire", percent = 95},
    {type = "impact", percent = 80},
    {type = "explosion", percent = 60}
  },
  energy_source = {
    type = "electric",
    usage_priority = "secondary-input",
    input_flow_limit = "180MW",
    buffer_capacity = "1800MJ"
  },
  recharge_minimum = "200MJ",
  energy_usage = "350kW",
  charging_energy = "1500kW",
  logistics_radius = 80,
  construction_radius = 176,
  radar_range = 12,
  charge_approach_distance = 4.5,
  robot_slots_count = 42,
  material_slots_count = 16,
  stationing_offset = {0, 0.02},
  charging_offsets = make_clustered_offsets(HUB_ANCHORS, 8, 0.40),
  base = {
    layers = {
      {
        filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-base.png",
        width = 384,
        height = 384,
        scale = 0.5,
        shift = {0, 0}
      },
      {
        filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-shadow.png",
        width = 384,
        height = 384,
        scale = 0.5,
        shift = {0.35, 0.22},
        draw_as_shadow = true
      }
    }
  },
  base_patch = util.empty_sprite(),
  base_animation = {
    layers = {
      {
        filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-radar.png",
        priority = "high",
        width = 384,
        height = 384,
        frame_count = 32,
        line_length = 8,
        scale = 0.5,
        animation_speed = 0.35,
        shift = {0, 0}
      },
      {
        filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-idle.png",
        priority = "medium",
        width = 384,
        height = 384,
        frame_count = 16,
        line_length = 4,
        repeat_count = 2,
        scale = 0.5,
        animation_speed = 0.35,
        blend_mode = "additive",
        shift = {0, 0}
      }
    }
  },
  door_animation_up = {
    filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-door-up.png",
    priority = "medium",
    width = 100,
    height = 100,
    frame_count = 8,
    line_length = 8,
    scale = 0.5,
    shift = {0, -0.05}
  },
  door_animation_down = {
    filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-door-down.png",
    priority = "medium",
    width = 100,
    height = 100,
    frame_count = 8,
    line_length = 8,
    scale = 0.5,
    shift = {0, -0.05}
  },
  recharging_animation = {
    filename = MOD_PATH .. "/graphics/entity/promethium-drone-hub-recharge.png",
    priority = "high",
    width = 48,
    height = 48,
    frame_count = 16,
    line_length = 4,
    scale = 0.55,
    animation_speed = 0.55,
    blend_mode = "additive"
  },
  recharging_light = {intensity = 0.4, size = 5, color = {r = 1.0, g = 0.2, b = 0.3}},
  request_to_open_door_timeout = 15,
  spawn_and_station_height = -0.1,
  robots_shrink_when_entering_and_exiting = true,
  spawn_and_station_shadow_height_offset = 0.6,
  draw_logistic_radius_visualization = true,
  draw_construction_radius_visualization = true,
  working_sound = data.raw["roboport"]["roboport"].working_sound,
  open_sound = {filename = "__base__/sound/machine-open.ogg", volume = 0.6},
  close_sound = {filename = "__base__/sound/machine-close.ogg", volume = 0.6},
  circuit_wire_max_distance = default_circuit_wire_max_distance,
  circuit_connector = circuit_connector_definitions["roboport"],
  default_available_logistic_output_signal = {type = "virtual", name = "signal-X"},
  default_total_logistic_output_signal = {type = "virtual", name = "signal-Y"},
  default_available_construction_output_signal = {type = "virtual", name = "signal-Z"},
  default_total_construction_output_signal = {type = "virtual", name = "signal-T"},
  default_roboport_count_output_signal = {type = "virtual", name = "signal-R"},
  custom_tooltip_fields = {
    {
      name = {"adl-tooltip.charging-ports-label"},
      value = "48 (6×8)"
    }
  }
}

-- ============================================================================
-- 3. New Robots: Ion Series & Inertialess Series
-- ============================================================================
local ion_logistic_robot = {
  type = "logistic-robot",
  name = "ion-logistic-robot",
  icon = MOD_PATH .. "/graphics/icons/ion-logistic-robot.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation", "placeable-off-grid", "not-on-map"},
  minable = {mining_time = 0.1, result = "ion-logistic-robot"},
  max_health = 200,
  collision_box = {{0, 0}, {0, 0}},
  selection_box = {{-0.5, -1.5}, {0.5, -0.5}},
  hit_visualization_box = {{-0.1, -1.1}, {0.1, -1.0}},
  dying_explosion = "logistic-robot-explosion",
  max_payload_size = 9,
  speed = 0.075,
  max_energy = "3.75MJ",
  energy_per_tick = "0.0375kJ",
  speed_multiplier_when_out_of_energy = 0.25,
  energy_per_move = "3.75kJ",
  min_to_charge = 0.2,
  max_to_charge = 0.95,
  resistances = {
    {type = "fire", percent = 100},
    {type = "electric", percent = 50}
  },
  idle = make_drone_anim("graphics/entity/ion-logistic-robot-idle.png", false),
  idle_with_cargo = make_drone_anim("graphics/entity/ion-logistic-robot-idle.png", false),
  in_motion = make_drone_anim("graphics/entity/ion-logistic-robot-in-motion.png", false),
  in_motion_with_cargo = make_drone_anim("graphics/entity/ion-logistic-robot-in-motion.png", false),
  shadow_idle = make_drone_anim("graphics/entity/ion-logistic-robot-shadow.png", true),
  shadow_idle_with_cargo = make_drone_anim("graphics/entity/ion-logistic-robot-shadow.png", true),
  shadow_in_motion = make_drone_anim("graphics/entity/ion-logistic-robot-shadow.png", true),
  shadow_in_motion_with_cargo = make_drone_anim("graphics/entity/ion-logistic-robot-shadow.png", true)
}

local ion_construction_robot = {
  type = "construction-robot",
  name = "ion-construction-robot",
  icon = MOD_PATH .. "/graphics/icons/ion-construction-robot.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation", "placeable-off-grid", "not-on-map"},
  minable = {mining_time = 0.1, result = "ion-construction-robot"},
  max_health = 300,
  collision_box = {{0, 0}, {0, 0}},
  selection_box = {{-0.5, -1.5}, {0.5, -0.5}},
  hit_visualization_box = {{-0.1, -1.1}, {0.1, -1.0}},
  dying_explosion = "construction-robot-explosion",
  max_payload_size = 9,
  speed = 0.075,
  max_energy = "4.5MJ",
  energy_per_tick = "0.0375kJ",
  speed_multiplier_when_out_of_energy = 0.25,
  energy_per_move = "3.75kJ",
  min_to_charge = 0.2,
  max_to_charge = 0.95,
  construction_vector = {0.30, 0.22},
  sparks = data.raw["construction-robot"]["construction-robot"].sparks,
  smoke = data.raw["construction-robot"]["construction-robot"].smoke,
  working_light = {intensity = 0.8, size = 3, color = {r = 0.4, g = 0.9, b = 1.0}},
  resistances = {
    {type = "physical", decrease = 5, percent = 30},
    {type = "acid", decrease = 5, percent = 40},
    {type = "explosion", decrease = 5, percent = 30},
    {type = "electric", percent = 75},
    {type = "fire", percent = 100}
  },
  idle = make_drone_anim("graphics/entity/ion-construction-robot-idle.png", false),
  in_motion = make_drone_anim("graphics/entity/ion-construction-robot-in-motion.png", false),
  working = make_drone_anim("graphics/entity/ion-construction-robot-working.png", false),
  shadow_idle = make_drone_anim("graphics/entity/ion-construction-robot-shadow.png", true),
  shadow_in_motion = make_drone_anim("graphics/entity/ion-construction-robot-shadow.png", true),
  shadow_working = make_drone_anim("graphics/entity/ion-construction-robot-shadow.png", true)
}

local inertialess_logistic_robot = {
  type = "logistic-robot",
  name = "inertialess-logistic-robot",
  icon = MOD_PATH .. "/graphics/icons/inertialess-logistic-robot.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation", "placeable-off-grid", "not-on-map"},
  minable = {mining_time = 0.1, result = "inertialess-logistic-robot"},
  max_health = 400,
  collision_box = {{0, 0}, {0, 0}},
  selection_box = {{-0.5, -1.5}, {0.5, -0.5}},
  hit_visualization_box = {{-0.1, -1.1}, {0.1, -1.0}},
  dying_explosion = "logistic-robot-explosion",
  max_payload_size = 21,
  speed = 0.15,
  max_energy = "11.25MJ",
  energy_per_tick = "0.02kJ",
  speed_multiplier_when_out_of_energy = 0.35,
  energy_per_move = "2kJ",
  min_to_charge = 0.2,
  max_to_charge = 0.95,
  resistances = {
    {type = "physical", decrease = 8, percent = 40},
    {type = "acid", decrease = 8, percent = 50},
    {type = "explosion", decrease = 8, percent = 40},
    {type = "electric", percent = 85},
    {type = "fire", percent = 100}
  },
  idle = make_drone_anim("graphics/entity/inertialess-logistic-robot-idle.png", false),
  idle_with_cargo = make_drone_anim("graphics/entity/inertialess-logistic-robot-idle.png", false),
  in_motion = make_drone_anim("graphics/entity/inertialess-logistic-robot-in-motion.png", false),
  in_motion_with_cargo = make_drone_anim("graphics/entity/inertialess-logistic-robot-in-motion.png", false),
  shadow_idle = make_drone_anim("graphics/entity/inertialess-logistic-robot-shadow.png", true),
  shadow_idle_with_cargo = make_drone_anim("graphics/entity/inertialess-logistic-robot-shadow.png", true),
  shadow_in_motion = make_drone_anim("graphics/entity/inertialess-logistic-robot-shadow.png", true),
  shadow_in_motion_with_cargo = make_drone_anim("graphics/entity/inertialess-logistic-robot-shadow.png", true)
}

local inertialess_construction_robot = {
  type = "construction-robot",
  name = "inertialess-construction-robot",
  icon = MOD_PATH .. "/graphics/icons/inertialess-construction-robot.png",
  icon_size = 64,
  flags = {"placeable-player", "player-creation", "placeable-off-grid", "not-on-map"},
  minable = {mining_time = 0.1, result = "inertialess-construction-robot"},
  max_health = 900,
  collision_box = {{0, 0}, {0, 0}},
  selection_box = {{-0.5, -1.5}, {0.5, -0.5}},
  hit_visualization_box = {{-0.1, -1.1}, {0.1, -1.0}},
  dying_explosion = "construction-robot-explosion",
  max_payload_size = 21,
  speed = 0.1125,
  max_energy = "9MJ",
  energy_per_tick = "0.02kJ",
  speed_multiplier_when_out_of_energy = 0.35,
  energy_per_move = "2kJ",
  min_to_charge = 0.2,
  max_to_charge = 0.95,
  construction_vector = {0.32, 0.22},
  sparks = data.raw["construction-robot"]["construction-robot"].sparks,
  smoke = data.raw["construction-robot"]["construction-robot"].smoke,
  working_light = {intensity = 0.9, size = 4, color = {r = 1.0, g = 0.3, b = 0.35}},
  resistances = {
    {type = "physical", decrease = 20, percent = 70},
    {type = "acid", decrease = 20, percent = 75},
    {type = "explosion", decrease = 15, percent = 65},
    {type = "electric", percent = 95},
    {type = "fire", percent = 100}
  },
  idle = make_drone_anim("graphics/entity/inertialess-construction-robot-idle.png", false),
  in_motion = make_drone_anim("graphics/entity/inertialess-construction-robot-in-motion.png", false),
  working = make_drone_anim("graphics/entity/inertialess-construction-robot-working.png", false),
  shadow_idle = make_drone_anim("graphics/entity/inertialess-construction-robot-shadow.png", true),
  shadow_in_motion = make_drone_anim("graphics/entity/inertialess-construction-robot-shadow.png", true),
  shadow_working = make_drone_anim("graphics/entity/inertialess-construction-robot-shadow.png", true)
}

data:extend({
  dispatch_center,
  promethium_hub,
  ion_logistic_robot,
  ion_construction_robot,
  inertialess_logistic_robot,
  inertialess_construction_robot
})

-- ============================================================================
-- 4. Items (in logistic-network subgroup right next to vanilla roboport & robots)
-- ============================================================================
data:extend({
  {
    type = "item",
    name = "drone-dispatch-center",
    icon = MOD_PATH .. "/graphics/icons/drone-dispatch-center.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "c[signal]-b[drone-dispatch-center]",
    inventory_move_sound = item_sounds.roboport_inventory_move,
    pick_sound = item_sounds.roboport_inventory_pickup,
    drop_sound = item_sounds.roboport_inventory_move,
    place_result = "drone-dispatch-center",
    stack_size = 10,
    weight = 100 * kg
  },
  {
    type = "item",
    name = "promethium-drone-hub",
    icon = MOD_PATH .. "/graphics/icons/promethium-drone-hub.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "c[signal]-c[promethium-drone-hub]",
    inventory_move_sound = item_sounds.roboport_inventory_move,
    pick_sound = item_sounds.roboport_inventory_pickup,
    drop_sound = item_sounds.roboport_inventory_move,
    place_result = "promethium-drone-hub",
    stack_size = 5,
    weight = 200 * kg
  },
  {
    type = "item",
    name = "ion-logistic-robot",
    icon = MOD_PATH .. "/graphics/icons/ion-logistic-robot.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "a[robot]-c[ion-logistic-robot]",
    inventory_move_sound = item_sounds.robotic_inventory_move,
    pick_sound = item_sounds.robotic_inventory_pickup,
    drop_sound = item_sounds.robotic_inventory_move,
    place_result = "ion-logistic-robot",
    stack_size = 50,
    weight = 20 * kg
  },
  {
    type = "item",
    name = "ion-construction-robot",
    icon = MOD_PATH .. "/graphics/icons/ion-construction-robot.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "a[robot]-d[ion-construction-robot]",
    inventory_move_sound = item_sounds.robotic_inventory_move,
    pick_sound = item_sounds.robotic_inventory_pickup,
    drop_sound = item_sounds.robotic_inventory_move,
    place_result = "ion-construction-robot",
    stack_size = 50,
    weight = 20 * kg
  },
  {
    type = "item",
    name = "inertialess-logistic-robot",
    icon = MOD_PATH .. "/graphics/icons/inertialess-logistic-robot.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "a[robot]-e[inertialess-logistic-robot]",
    inventory_move_sound = item_sounds.robotic_inventory_move,
    pick_sound = item_sounds.robotic_inventory_pickup,
    drop_sound = item_sounds.robotic_inventory_move,
    place_result = "inertialess-logistic-robot",
    stack_size = 50,
    weight = 20 * kg
  },
  {
    type = "item",
    name = "inertialess-construction-robot",
    icon = MOD_PATH .. "/graphics/icons/inertialess-construction-robot.png",
    icon_size = 64,
    subgroup = "logistic-network",
    order = "a[robot]-f[inertialess-construction-robot]",
    inventory_move_sound = item_sounds.robotic_inventory_move,
    pick_sound = item_sounds.robotic_inventory_pickup,
    drop_sound = item_sounds.robotic_inventory_move,
    place_result = "inertialess-construction-robot",
    stack_size = 50,
    weight = 20 * kg
  }
})

-- ============================================================================
-- 5. Recipes
-- ============================================================================
data:extend({
  {
    type = "recipe",
    name = "drone-dispatch-center",
    enabled = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "roboport", amount = 1},
      {type = "item", name = "supercapacitor", amount = 10},
      {type = "item", name = "tungsten-plate", amount = 15},
      {type = "item", name = "carbon-fiber", amount = 10},
      {type = "item", name = "processing-unit", amount = 15}
    },
    results = {{type = "item", name = "drone-dispatch-center", amount = 1}}
  },
  {
    type = "recipe",
    name = "ion-logistic-robot",
    enabled = false,
    energy_required = 2,
    ingredients = {
      {type = "item", name = "logistic-robot", amount = 1},
      {type = "item", name = "supercapacitor", amount = 2},
      {type = "item", name = "carbon-fiber", amount = 2},
      {type = "item", name = "superconductor", amount = 1}
    },
    results = {{type = "item", name = "ion-logistic-robot", amount = 1}}
  },
  {
    type = "recipe",
    name = "ion-construction-robot",
    enabled = false,
    energy_required = 2,
    ingredients = {
      {type = "item", name = "construction-robot", amount = 1},
      {type = "item", name = "supercapacitor", amount = 2},
      {type = "item", name = "carbon-fiber", amount = 2},
      {type = "item", name = "tungsten-plate", amount = 2}
    },
    results = {{type = "item", name = "ion-construction-robot", amount = 1}}
  },
  {
    type = "recipe",
    name = "promethium-drone-hub",
    categories = {"cryogenics", "crafting-with-fluid"},
    enabled = false,
    energy_required = 25,
    ingredients = {
      {type = "item", name = "drone-dispatch-center", amount = 2},
      {type = "item", name = "quantum-processor", amount = 20},
      {type = "item", name = "superconductor", amount = 40},
      {type = "item", name = "promethium-asteroid-chunk", amount = 6},
      {type = "fluid", name = "fluoroketone-cold", amount = 200}
    },
    results = {{type = "item", name = "promethium-drone-hub", amount = 1}}
  },
  {
    type = "recipe",
    name = "inertialess-logistic-robot",
    categories = {"cryogenics", "crafting-with-fluid"},
    enabled = false,
    energy_required = 4,
    ingredients = {
      {type = "item", name = "ion-logistic-robot", amount = 1},
      {type = "item", name = "quantum-processor", amount = 1},
      {type = "item", name = "superconductor", amount = 2},
      {type = "item", name = "promethium-asteroid-chunk", amount = 1}
    },
    results = {{type = "item", name = "inertialess-logistic-robot", amount = 1}}
  },
  {
    type = "recipe",
    name = "inertialess-construction-robot",
    categories = {"cryogenics", "crafting-with-fluid"},
    enabled = false,
    energy_required = 4,
    ingredients = {
      {type = "item", name = "ion-construction-robot", amount = 1},
      {type = "item", name = "quantum-processor", amount = 1},
      {type = "item", name = "superconductor", amount = 2},
      {type = "item", name = "tungsten-plate", amount = 4},
      {type = "item", name = "promethium-asteroid-chunk", amount = 1}
    },
    results = {{type = "item", name = "inertialess-construction-robot", amount = 1}}
  }
})

-- ============================================================================
-- 6. Technologies: Unlock Techs + 4 Port Levels + 12 Speed Levels + Infinite Battery
-- ============================================================================
local BASE_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1}
}
local SPACE_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1}
}
local VULC_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"metallurgic-science-pack", 1}
}
local VULC_FULG_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"metallurgic-science-pack", 1},
  {"electromagnetic-science-pack", 1}
}
local FULG_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"electromagnetic-science-pack", 1}
}
local DISPATCH_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"metallurgic-science-pack", 1},
  {"agricultural-science-pack", 1},
  {"electromagnetic-science-pack", 1}
}
local BATTERY_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"metallurgic-science-pack", 1},
  {"electromagnetic-science-pack", 1},
  {"cryogenic-science-pack", 1}
}
local PROMETHIUM_PACKS = {
  {"automation-science-pack", 1},
  {"logistic-science-pack", 1},
  {"chemical-science-pack", 1},
  {"production-science-pack", 1},
  {"utility-science-pack", 1},
  {"space-science-pack", 1},
  {"metallurgic-science-pack", 1},
  {"agricultural-science-pack", 1},
  {"electromagnetic-science-pack", 1},
  {"cryogenic-science-pack", 1},
  {"promethium-science-pack", 1}
}

-- Unlock Technologies for Tier 1 (Dispatch + Ion) and Tier 2 (Hub + Inertialess)
data:extend({
  {
    type = "technology",
    name = "drone-dispatch-center",
    icon = MOD_PATH .. "/graphics/technology/drone-dispatch-center-tech.png",
    icon_size = 256,
    effects = {
      {type = "unlock-recipe", recipe = "drone-dispatch-center"},
      {type = "unlock-recipe", recipe = "ion-logistic-robot"},
      {type = "unlock-recipe", recipe = "ion-construction-robot"}
    },
    prerequisites = {"logistic-system", "electromagnetic-science-pack", "metallurgic-science-pack", "carbon-fiber"},
    unit = {count = 1500, ingredients = DISPATCH_PACKS, time = 60}
  },
  {
    type = "technology",
    name = "promethium-drone-hub",
    icon = MOD_PATH .. "/graphics/technology/promethium-drone-hub-tech.png",
    icon_size = 256,
    effects = {
      {type = "unlock-recipe", recipe = "promethium-drone-hub"},
      {type = "unlock-recipe", recipe = "inertialess-logistic-robot"},
      {type = "unlock-recipe", recipe = "inertialess-construction-robot"}
    },
    prerequisites = {"drone-dispatch-center", "promethium-science-pack", "fusion-reactor"},
    unit = {count = 4000, ingredients = PROMETHIUM_PACKS, time = 60}
  },
  -- Infinite Drone Battery Capacity (+10% per level, Vulcanus + Fulgora + Aquilo)
  {
    type = "technology",
    name = "drone-battery-capacity-1",
    icon = MOD_PATH .. "/graphics/technology/drone-battery-tech.png",
    icon_size = 256,
    effects = {
      {type = "worker-robot-battery", modifier = 0.10}
    },
    prerequisites = {"cryogenic-science-pack", "metallurgic-science-pack", "electromagnetic-science-pack"},
    unit = {
      count_formula = "1000*(1.5^(L-1))",
      ingredients = BATTERY_PACKS,
      time = 60
    },
    max_level = "infinite",
    upgrade = true
  }
})

-- 4 Levels of Charging Port Expansion
data:extend({
  {
    type = "technology",
    name = "roboport-charging-ports-1",
    icon = MOD_PATH .. "/graphics/technology/roboport-ports-tech.png",
    icon_size = 256,
    effects = {{type = "nothing", effect_description = {"adl-tech-effect.ports-1"}}},
    prerequisites = {"robotics"},
    unit = {count = 250, ingredients = BASE_PACKS, time = 30},
    upgrade = true
  },
  {
    type = "technology",
    name = "roboport-charging-ports-2",
    icon = MOD_PATH .. "/graphics/technology/roboport-ports-tech.png",
    icon_size = 256,
    effects = {{type = "nothing", effect_description = {"adl-tech-effect.ports-2"}}},
    prerequisites = {"roboport-charging-ports-1", "space-science-pack"},
    unit = {count = 500, ingredients = SPACE_PACKS, time = 45},
    upgrade = true
  },
  {
    type = "technology",
    name = "roboport-charging-ports-3",
    icon = MOD_PATH .. "/graphics/technology/roboport-ports-tech.png",
    icon_size = 256,
    effects = {{type = "nothing", effect_description = {"adl-tech-effect.ports-3"}}},
    prerequisites = {"roboport-charging-ports-2", "metallurgic-science-pack"},
    unit = {count = 1000, ingredients = VULC_PACKS, time = 60},
    upgrade = true
  },
  {
    type = "technology",
    name = "roboport-charging-ports-4",
    icon = MOD_PATH .. "/graphics/technology/roboport-ports-tech.png",
    icon_size = 256,
    effects = {{type = "nothing", effect_description = {"adl-tech-effect.ports-4"}}},
    prerequisites = {"roboport-charging-ports-3", "electromagnetic-science-pack"},
    unit = {count = 1500, ingredients = VULC_FULG_PACKS, time = 60},
    upgrade = true
  }
})

-- 12 Levels of Charging Speed Boost (unlocked strictly AFTER roboport-charging-ports-4)
-- Progression: +5, +10, +20 (Space) | +40, +50, +60, +65 (Fulgora) | +85, +105, +130, +170, +210 (Promethium)
-- Total +950% -> net +900% (exact x10.0 base charging speed) after -50% from Ports L4!
local SPEED_LEVELS = {
  {lvl = 1,  add = 5,   count = 500,   packs = SPACE_PACKS,      extra_pre = nil},
  {lvl = 2,  add = 10,  count = 750,   packs = SPACE_PACKS,      extra_pre = nil},
  {lvl = 3,  add = 20,  count = 1000,  packs = SPACE_PACKS,      extra_pre = nil},
  {lvl = 4,  add = 40,  count = 1250,  packs = FULG_PACKS,       extra_pre = nil},
  {lvl = 5,  add = 50,  count = 1500,  packs = FULG_PACKS,       extra_pre = nil},
  {lvl = 6,  add = 60,  count = 2000,  packs = FULG_PACKS,       extra_pre = nil},
  {lvl = 7,  add = 65,  count = 2500,  packs = FULG_PACKS,       extra_pre = nil},
  {lvl = 8,  add = 85,  count = 3000,  packs = PROMETHIUM_PACKS, extra_pre = "promethium-science-pack"},
  {lvl = 9,  add = 105, count = 4500,  packs = PROMETHIUM_PACKS, extra_pre = nil},
  {lvl = 10, add = 130, count = 6500,  packs = PROMETHIUM_PACKS, extra_pre = nil},
  {lvl = 11, add = 170, count = 9000,  packs = PROMETHIUM_PACKS, extra_pre = nil},
  {lvl = 12, add = 210, count = 12000, packs = PROMETHIUM_PACKS, extra_pre = nil}
}

for _, s in ipairs(SPEED_LEVELS) do
  local prereqs = {s.lvl == 1 and "roboport-charging-ports-4" or ("roboport-charging-speed-" .. tostring(s.lvl - 1))}
  if s.extra_pre then
    table.insert(prereqs, s.extra_pre)
  end
  data:extend({
    {
      type = "technology",
      name = "roboport-charging-speed-" .. tostring(s.lvl),
      icon = MOD_PATH .. "/graphics/technology/roboport-speed-tech.png",
      icon_size = 256,
      effects = {
        {type = "nothing", effect_description = {"adl-tech-effect.speed-level", tostring(s.add)}}
      },
      prerequisites = prereqs,
      unit = {count = s.count, ingredients = s.packs, time = 60},
      upgrade = true
    }
  })
end
