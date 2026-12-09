-- ============================================================================
-- Advanced Drone Logistics - Hidden Upgraded Roboport Variant Generator
-- Generates exact hidden RoboportPrototype variants for:
-- - States 1..4  (Port Expansion L1..L4: +100%/-25%, +200%/-50%, +300%/-60%, +500%/-50%)
-- - States 5..16 (Charging Speed L1..L12 after Ports L4: up to exact x10.0 charging speed)
-- - Quality-port variants (q1..q5) for Promethium Drone Hub (60 -> 66 -> 72 -> 78 -> 90 base ports)
-- ============================================================================

local UPGRADE_STATES = {
  [1]  = {port_mult = 2.0, speed_mult = 0.75},
  [2]  = {port_mult = 3.0, speed_mult = 0.50},
  [3]  = {port_mult = 4.0, speed_mult = 0.40},
  [4]  = {port_mult = 5.0, speed_mult = 0.50},
  [5]  = {port_mult = 5.0, speed_mult = 0.55},
  [6]  = {port_mult = 5.0, speed_mult = 0.65},
  [7]  = {port_mult = 5.0, speed_mult = 0.85},
  [8]  = {port_mult = 5.0, speed_mult = 1.25},
  [9]  = {port_mult = 5.0, speed_mult = 1.75},
  [10] = {port_mult = 5.0, speed_mult = 2.35},
  [11] = {port_mult = 5.0, speed_mult = 3.00},
  [12] = {port_mult = 5.0, speed_mult = 3.85},
  [13] = {port_mult = 5.0, speed_mult = 4.90},
  [14] = {port_mult = 5.0, speed_mult = 6.20},
  [15] = {port_mult = 5.0, speed_mult = 7.90},
  [16] = {port_mult = 5.0, speed_mult = 10.00}
}

--- Parses a Factorio energy string (e.g. "500kW", "1.5MW", "1800MJ") into numeric Watts/Joules.
--- @param str string
--- @return number
local function parse_energy(str)
  if type(str) ~= "string" then
    return 0
  end
  local num, unit = string.match(str, "^([%d%.]+)%s*([a-zA-Z]+)$")
  num = tonumber(num) or 0
  local mults = {
    W = 1, J = 1,
    kW = 1e3, kJ = 1e3,
    MW = 1e6, MJ = 1e6,
    GW = 1e9, GJ = 1e9
  }
  return num * (mults[unit] or 1)
end

--- Formats Watts cleanly as kW or MW string.
--- @param watts number
--- @return string
local function format_power(watts)
  if watts >= 1e9 then
    return string.format("%.2fGW", watts / 1e9)
  elseif watts >= 1e6 then
    return string.format("%.2fMW", watts / 1e6)
  else
    return string.format("%.1fkW", watts / 1e3)
  end
end

--- Generates clustered charging offsets around anchors.
local function make_clustered_offsets(anchors, per_anchor, spread)
  local out = {}
  for k = 0, per_anchor - 1 do
    local ang = (k / per_anchor) * 2.0 * math.pi
    local ring = (k % 3 == 0) and 1.0 or ((k % 3 == 1) and 0.65 or 0.35)
    local r = (per_anchor == 1) and 0 or (spread * ring)
    for _, a in ipairs(anchors) do
      table.insert(out, {
        math.floor((a[1] + math.cos(ang) * r) * 100 + 0.5) / 100,
        math.floor((a[2] + math.sin(ang) * r) * 100 + 0.5) / 100
      })
    end
  end
  return out
end

local ROBOPORT_SPECS = {
  ["roboport"] = {
    anchors = {{-1.5, -0.5}, {1.5, -0.5}, {1.5, 1.5}, {-1.5, 1.5}},
    base_per_anchor = 1,
    spread = 0.22,
    quality_port_mults = nil
  },
  ["drone-dispatch-center"] = {
    anchors = {{-1.35, -1.25}, {1.35, -1.25}, {-1.35, 1.15}, {1.35, 1.15}},
    base_per_anchor = 3,
    spread = 0.32,
    quality_port_mults = nil
  },
  ["promethium-drone-hub"] = {
    anchors = {
      {-2.35, -1.15}, { 2.35, -1.15},
      {-2.35,  0.0 }, { 2.35,  0.0 },
      {-2.35,  1.15}, { 2.35,  1.15}
    },
    base_per_anchor = 8,
    spread = 0.42,
    quality_port_mults = nil
  }
}

local to_extend = {}

for base_name, spec in pairs(ROBOPORT_SPECS) do
  local base_proto = data.raw["roboport"][base_name]
  if base_proto then
    base_proto.fast_replaceable_group = base_proto.fast_replaceable_group or base_name
    local base_charge_w = parse_energy(base_proto.charging_energy or "500kW")
    local base_input_w = parse_energy(base_proto.energy_source and base_proto.energy_source.input_flow_limit or "5MW")
    local base_buf_j = parse_energy(base_proto.energy_source and base_proto.energy_source.buffer_capacity or "100MJ")

    local q_levels = spec.quality_port_mults or {[0] = 1.0}

    for q_lvl, q_port_mult in pairs(q_levels) do
      for state = 0, 16 do
        -- Skip (q_lvl == 0 and state == 0) because that is the original base_proto
        if not (q_lvl == 0 and state == 0) then
          local st = UPGRADE_STATES[state] or {port_mult = 1.0, speed_mult = 1.0}
          local clone = table.deepcopy(base_proto)
          local q_suffix = (q_lvl > 0) and ("-q" .. tostring(q_lvl)) or ""
          local s_suffix = (state > 0) and ("-u" .. tostring(state)) or ""
          clone.name = base_name .. q_suffix .. s_suffix
          clone.localised_name = {"entity-name." .. base_name}
          clone.localised_description = {"entity-description." .. base_name}
          clone.hidden = true
          clone.hidden_in_factoriopedia = true
          clone.placeable_by = {item = base_name, count = 1}
          if clone.minable then
            clone.minable.result = base_name
          end

          local desired_per_anchor = math.max(1, math.floor(spec.base_per_anchor * q_port_mult * st.port_mult + 0.5))
          local max_per_anchor = math.floor(255 / #spec.anchors) -- Factorio engine hard cap: max 255 charging_offsets (e.g. 6x42=252)
          local per_anchor = math.min(desired_per_anchor, max_per_anchor)
          local desired_ports = desired_per_anchor * #spec.anchors
          local total_ports = per_anchor * #spec.anchors
          clone.charging_offsets = make_clustered_offsets(spec.anchors, per_anchor, spec.spread)

          -- If desired ports exceed the 255 engine cap, compensate per-port charging power so total throughput is preserved
          local overflow_mult = desired_ports / total_ports
          local new_charge_w = base_charge_w * st.speed_mult * overflow_mult
          clone.charging_energy = format_power(new_charge_w)

          -- Scale input_flow_limit so the roboport never starves when all ports charge simultaneously
          local needed_input_w = math.max(base_input_w, total_ports * new_charge_w * 1.15)
          if clone.energy_source then
            clone.energy_source.input_flow_limit = format_power(needed_input_w)
            clone.energy_source.buffer_capacity = format_power(math.max(base_buf_j, needed_input_w * 20)):gsub("W", "J")
          end

          clone.custom_tooltip_fields = {
            {
              name = {"adl-tooltip.charging-ports-label"},
              value = tostring(total_ports) .. " (" .. tostring(#spec.anchors) .. "×" .. tostring(per_anchor) .. ")"
            }
          }

          table.insert(to_extend, clone)
        end
      end
    end
  end
end

data:extend(to_extend)
