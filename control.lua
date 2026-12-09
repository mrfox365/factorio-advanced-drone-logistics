-- ============================================================================
-- Advanced Drone Logistics (Factorio 2.1 Space Age) - Runtime Control Script
-- 100% Event-Driven (ZERO on_tick loop = 0.000 ms/tick UPS impact on megabases!)
-- Automatically upgrades vanilla roboport, drone-dispatch-center, and
-- promethium-drone-hub entities when placed or when port/speed research completes,
-- using in-place fast_replace + full state backup/restore so robot request filters,
-- logistic sections, inventory filters, circuit wires, control behavior, and open
-- player GUIs are never lost.
-- ============================================================================

local TRACKED_BASES = {
  ["roboport"] = {has_quality_ports = false},
  ["drone-dispatch-center"] = {has_quality_ports = false},
  ["promethium-drone-hub"] = {has_quality_ports = false}
}

--- Extracts the base roboport name from a possibly suffixed variant name.
--- @param name string
--- @return string|nil
local function get_base_name(name)
  if TRACKED_BASES[name] then
    return name
  end
  for base_name, _ in pairs(TRACKED_BASES) do
    if string.sub(name, 1, #base_name + 1) == (base_name .. "-") then
      return base_name
    end
  end
  return nil
end

--- Computes the active upgrade state (0..16) for a given LuaForce.
--- @param force LuaForce
--- @return integer
local function get_force_upgrade_state(force)
  if not (force and force.valid) then
    return 0
  end
  local techs = force.technologies
  if not techs then
    return 0
  end

  -- Check 12 charging speed levels first (only available after ports-4)
  for lvl = 12, 1, -1 do
    local t = techs["roboport-charging-speed-" .. tostring(lvl)]
    if t and t.researched then
      return 4 + lvl
    end
  end

  -- Otherwise check 4 port expansion levels
  for lvl = 4, 1, -1 do
    local t = techs["roboport-charging-ports-" .. tostring(lvl)]
    if t and t.researched then
      return lvl
    end
  end

  return 0
end

--- Computes the exact target prototype name for a roboport entity given its force & quality.
--- @param base_name string
--- @param quality LuaQualityPrototype|nil
--- @param state integer
--- @return string
local function get_target_entity_name(base_name, quality, state)
  local spec = TRACKED_BASES[base_name]
  local q_suffix = ""
  if spec and spec.has_quality_ports and quality then
    local qlvl = quality.level or 0
    if qlvl >= 5 then
      q_suffix = "-q5"
    elseif qlvl == 3 then
      q_suffix = "-q3"
    elseif qlvl == 2 then
      q_suffix = "-q2"
    elseif qlvl == 1 then
      q_suffix = "-q1"
    end
  end
  local s_suffix = (state > 0) and ("-u" .. tostring(state)) or ""
  local candidate = base_name .. q_suffix .. s_suffix
  if prototypes and prototypes.entity and prototypes.entity[candidate] then
    return candidate
  end
  return base_name
end

--- Captures all manual logistic sections (robot request filters/groups) from a roboport.
--- @param ent LuaEntity
--- @return table|nil
local function backup_logistic_sections(ent)
  if not ent.get_logistic_sections then
    return nil
  end
  local ok, secs = pcall(function() return ent.get_logistic_sections() end)
  if not (ok and secs and secs.valid) then
    return nil
  end
  local saved = {}
  for _, sec in ipairs(secs.sections) do
    if sec and sec.valid and sec.is_manual then
      table.insert(saved, {
        group = sec.group or "",
        active = sec.active,
        multiplier = sec.multiplier,
        filters = sec.filters
      })
    end
  end
  return saved
end

--- Restores manual logistic sections onto a roboport if needed.
--- @param ent LuaEntity
--- @param saved table|nil
local function restore_logistic_sections(ent, saved)
  if not (saved and #saved > 0 and ent.get_logistic_sections) then
    return
  end
  pcall(function()
    local secs = ent.get_logistic_sections()
    if not (secs and secs.valid) then
      return
    end
    -- Remove default/existing manual sections before restoring exact snapshot
    for i = secs.sections_count, 1, -1 do
      local existing = secs.get_section(i)
      if existing and existing.valid and existing.is_manual then
        secs.remove_section(i)
      end
    end
    for _, s in ipairs(saved) do
      local new_sec = (s.group ~= "" and secs.add_section(s.group)) or secs.add_section()
      if new_sec and new_sec.valid then
        new_sec.active = s.active
        if s.multiplier then
          new_sec.multiplier = s.multiplier
        end
        -- Only overwrite filters if section is ungrouped (grouped sections sync automatically)
        if (s.group == "" or s.group == nil) and s.filters then
          new_sec.filters = s.filters
        end
      end
    end
  end)
end

--- Backs up per-slot inventory filters if supported.
--- @param inv LuaInventory|nil
--- @return table|nil
local function backup_inventory_filters(inv)
  if not (inv and inv.valid and inv.supports_filters and inv.supports_filters()) then
    return nil
  end
  local filters = {}
  local any_filter = false
  for i = 1, #inv do
    local flt = inv.get_filter(i)
    if flt then
      filters[i] = flt
      any_filter = true
    end
  end
  return any_filter and filters or nil
end

--- Restores per-slot inventory filters if supported.
--- @param inv LuaInventory|nil
--- @param filters table|nil
local function restore_inventory_filters(inv, filters)
  if not (inv and inv.valid and filters and inv.supports_filters and inv.supports_filters()) then
    return
  end
  for i, flt in pairs(filters) do
    if i <= #inv then
      pcall(function() inv.set_filter(i, flt) end)
    end
  end
end

--- Seamlessly replaces a roboport entity with its upgraded variant while preserving all state.
--- @param old_ent LuaEntity
--- @param state integer
local function upgrade_roboport_entity(old_ent, state)
  if not (old_ent and old_ent.valid) then
    return
  end
  local base_name = get_base_name(old_ent.name)
  if not base_name then
    return
  end
  local target_name = get_target_entity_name(base_name, old_ent.quality, state)
  if old_ent.name == target_name then
    return
  end

  local surface = old_ent.surface
  local pos = old_ent.position
  local force = old_ent.force
  local quality = old_ent.quality
  local health = old_ent.health
  local energy = old_ent.energy
  local backer_name = old_ent.backer_name

  -- 0. Track any players who currently have this roboport's GUI open
  local opened_players = {}
  for _, player in pairs(game.connected_players) do
    if player and player.valid and player.opened == old_ent then
      table.insert(opened_players, player)
    end
  end

  -- 1. Backup logistic sections (robot request filters/groups) & inventory slot filters
  local saved_sections = backup_logistic_sections(old_ent)
  local rob_inv = old_ent.get_inventory(defines.inventory.roboport_robot)
  local mat_inv = old_ent.get_inventory(defines.inventory.roboport_material)
  local rob_filters = backup_inventory_filters(rob_inv)
  local mat_filters = backup_inventory_filters(mat_inv)

  -- 2. Try in-place fast_replace first (preserves inventories, wires, filters, requests natively!)
  local new_ent = surface.create_entity({
    name = target_name,
    position = pos,
    force = force,
    quality = quality,
    fast_replace = true,
    spill = false,
    create_build_effect_smoke = false,
    raise_built = false
  })

  if new_ent and new_ent.valid then
    -- Ensure health, energy, backer_name, logistic sections & slot filters are 100% intact
    new_ent.health = health
    new_ent.energy = energy
    if backer_name then
      new_ent.backer_name = backer_name
    end
    if saved_sections and #saved_sections > 0 then
      local cur_secs = backup_logistic_sections(new_ent)
      local has_filters = false
      if cur_secs then
        for _, s in ipairs(cur_secs) do
          if (s.group and s.group ~= "") or (s.filters and #s.filters > 0) then
            has_filters = true
            break
          end
        end
      end
      if not has_filters then
        restore_logistic_sections(new_ent, saved_sections)
      end
    end
    restore_inventory_filters(new_ent.get_inventory(defines.inventory.roboport_robot), rob_filters)
    restore_inventory_filters(new_ent.get_inventory(defines.inventory.roboport_material), mat_filters)

    -- Re-open GUI seamlessly for any player who was viewing this roboport
    for _, player in ipairs(opened_players) do
      if player.valid then
        player.opened = new_ent
      end
    end
    return
  end

  -- 3. Fallback path (if another mod altered fast_replaceable_group): full manual backup & restore
  if not old_ent.valid then
    return
  end

  local tmp_rob = nil
  if rob_inv and rob_inv.valid and #rob_inv > 0 then
    tmp_rob = game.create_inventory(#rob_inv)
    for i = 1, #rob_inv do
      if rob_inv[i].valid_for_read then
        tmp_rob[i].transfer_stack(rob_inv[i])
      end
    end
  end

  local tmp_mat = nil
  if mat_inv and mat_inv.valid and #mat_inv > 0 then
    tmp_mat = game.create_inventory(#mat_inv)
    for i = 1, #mat_inv do
      if mat_inv[i].valid_for_read then
        tmp_mat[i].transfer_stack(mat_inv[i])
      end
    end
  end

  local wire_backups = {}
  if old_ent.get_wire_connectors then
    local connectors = old_ent.get_wire_connectors(false)
    if connectors then
      for conn_id, connector in pairs(connectors) do
        for _, connection in ipairs(connector.connections) do
          if connection.target and connection.target.valid and connection.target.owner and connection.target.owner ~= old_ent then
            table.insert(wire_backups, {
              source_id = conn_id,
              target_connector = connection.target
            })
          end
        end
      end
    end
  end

  local cb_backup = nil
  local old_cb = old_ent.get_control_behavior()
  if old_cb and old_cb.valid then
    cb_backup = {
      read_items_mode = old_cb.read_items_mode,
      read_robot_stats = old_cb.read_robot_stats,
      available_logistic_output_signal = old_cb.available_logistic_output_signal,
      total_logistic_output_signal = old_cb.total_logistic_output_signal,
      available_construction_output_signal = old_cb.available_construction_output_signal,
      total_construction_output_signal = old_cb.total_construction_output_signal,
      roboport_count_output_signal = old_cb.roboport_count_output_signal
    }
    pcall(function() cb_backup.read_roboport_count = old_cb.read_roboport_count end)
  end

  old_ent.destroy()

  new_ent = surface.create_entity({
    name = target_name,
    position = pos,
    force = force,
    quality = quality,
    create_build_effect_smoke = false,
    raise_built = false
  })

  if not (new_ent and new_ent.valid) then
    if tmp_rob then tmp_rob.destroy() end
    if tmp_mat then tmp_mat.destroy() end
    return
  end

  new_ent.health = health
  new_ent.energy = energy
  if backer_name then
    new_ent.backer_name = backer_name
  end

  if tmp_rob then
    local new_rob = new_ent.get_inventory(defines.inventory.roboport_robot)
    if new_rob and new_rob.valid then
      restore_inventory_filters(new_rob, rob_filters)
      for i = 1, math.min(#tmp_rob, #new_rob) do
        if tmp_rob[i].valid_for_read then
          new_rob[i].transfer_stack(tmp_rob[i])
        end
      end
    end
    tmp_rob.destroy()
  end

  if tmp_mat then
    local new_mat = new_ent.get_inventory(defines.inventory.roboport_material)
    if new_mat and new_mat.valid then
      restore_inventory_filters(new_mat, mat_filters)
      for i = 1, math.min(#tmp_mat, #new_mat) do
        if tmp_mat[i].valid_for_read then
          new_mat[i].transfer_stack(tmp_mat[i])
        end
      end
    end
    tmp_mat.destroy()
  end

  restore_logistic_sections(new_ent, saved_sections)

  if new_ent.get_wire_connector then
    for _, wb in ipairs(wire_backups) do
      local src_conn = new_ent.get_wire_connector(wb.source_id, true)
      if src_conn and wb.target_connector and wb.target_connector.valid then
        src_conn.connect_to(wb.target_connector, false)
      end
    end
  end

  if cb_backup then
    local new_cb = new_ent.get_or_create_control_behavior()
    if new_cb and new_cb.valid then
      pcall(function()
        new_cb.read_items_mode = cb_backup.read_items_mode
        new_cb.read_robot_stats = cb_backup.read_robot_stats
        if cb_backup.read_roboport_count ~= nil then
          new_cb.read_roboport_count = cb_backup.read_roboport_count
        end
        new_cb.available_logistic_output_signal = cb_backup.available_logistic_output_signal
        new_cb.total_logistic_output_signal = cb_backup.total_logistic_output_signal
        new_cb.available_construction_output_signal = cb_backup.available_construction_output_signal
        new_cb.total_construction_output_signal = cb_backup.total_construction_output_signal
        new_cb.roboport_count_output_signal = cb_backup.roboport_count_output_signal
      end)
    end
  end

  for _, player in ipairs(opened_players) do
    if player.valid then
      player.opened = new_ent
    end
  end
end

--- Upgrades all roboports belonging to a specific force across all surfaces.
--- @param force LuaForce
local function upgrade_all_for_force(force)
  if not (force and force.valid) then
    return
  end
  local state = get_force_upgrade_state(force)
  for _, surface in pairs(game.surfaces) do
    local roboports = surface.find_entities_filtered({
      type = "roboport",
      force = force
    })
    for _, rp in ipairs(roboports) do
      if rp and rp.valid and get_base_name(rp.name) then
        upgrade_roboport_entity(rp, state)
      end
    end
  end
end

local function on_entity_created(event)
  local entity = event.created_entity or event.entity or event.destination
  if not (entity and entity.valid and entity.type == "roboport") then
    return
  end
  if get_base_name(entity.name) then
    local state = get_force_upgrade_state(entity.force)
    upgrade_roboport_entity(entity, state)
  end
end

local build_events = {
  defines.events.on_built_entity,
  defines.events.on_robot_built_entity,
  defines.events.script_raised_built,
  defines.events.script_raised_revive,
  defines.events.on_entity_cloned
}

for _, ev in ipairs(build_events) do
  if ev then
    script.on_event(ev, on_entity_created)
  end
end

local function on_tech_changed(event)
  local tech = event.research
  if not (tech and tech.valid) then
    return
  end
  if string.find(tech.name, "^roboport%-charging%-") then
    upgrade_all_for_force(tech.force)
  end
end

script.on_event(defines.events.on_research_finished, on_tech_changed)
if defines.events.on_research_reversed then
  script.on_event(defines.events.on_research_reversed, on_tech_changed)
end

script.on_configuration_changed(function()
  for _, force in pairs(game.forces) do
    upgrade_all_for_force(force)
  end
end)
