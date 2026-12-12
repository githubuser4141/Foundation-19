GLOBAL_LIST_EMPTY(mech_icon_state_cache)
GLOBAL_LIST_EMPTY(mech_mask_cache)
GLOBAL_LIST_EMPTY(mech_half_icon_cache)

/// TRUE if `icon_file` has `state`. Cached per file as a lookup table, since icon updates check
/// many states.
/proc/mech_icon_has_state(icon_file, state)
	var/key = "[icon_file]"
	var/list/states = GLOB.mech_icon_state_cache[key]
	if(!states)
		states = list()
		for(var/icon_state in icon_states(icon_file))
			states[icon_state] = TRUE
		GLOB.mech_icon_state_cache[key] = states
	return !!states[state]

GLOBAL_LIST_EMPTY(mech_pilot_mask_cache)

/// The pilot mask for one facing of a cockpit, as a one-direction icon. Cached.
/proc/get_mech_pilot_mask(mask_state, dir)
	var/key = "[mask_state]-[dir]"
	. = GLOB.mech_pilot_mask_cache[key]
	if(!.)
		. = icon(MECH_PARTS_EXTRA_ICON, mask_state, dir)
		GLOB.mech_pilot_mask_cache[key] = .

/proc/get_mech_image(decal, cache_key, cache_icon, image_colour, overlay_layer = FLOAT_LAYER)
	return get_mech_part_image(cache_key, cache_icon, image_colour, decal, overlay_layer)

/**
 * The paintable area of `state`, or null if there's none.
 * Normally the "[state]_mask" state next to it. Sprites without masks of their own (single arms,
 * some broken parts) borrow `borrowed_mask_state` from mech_parts.dmi, cut down to their own outline.
 * Sprites with no mask anywhere (the Eris chassis) get one made from their bare metal.
 */
/proc/get_mech_mask(state, icon_file, borrowed_mask_state)
	var/key = "[icon_file]-[state]-[borrowed_mask_state]"
	if(key in GLOB.mech_mask_cache)
		return GLOB.mech_mask_cache[key]
	var/icon/mask
	if(mech_icon_has_state(icon_file, "[state]_mask"))
		mask = icon(icon_file, "[state]_mask")
	else if(borrowed_mask_state && mech_icon_has_state('icons/mecha/mech_parts.dmi', borrowed_mask_state))
		mask = icon('icons/mecha/mech_parts.dmi', borrowed_mask_state)
		mask.AddAlphaMask(icon(icon_file, state))
	else if(mech_icon_has_state(icon_file, state))
		mask = get_mech_auto_mask(icon_file, state)
	GLOB.mech_mask_cache[key] = mask
	return mask

/// A paint mask made from a sprite's grey metal: coloured, dark and glass pixels are left out.
/proc/get_mech_auto_mask(icon_file, state)
	var/icon/mask = new
	for(var/dir in GLOB.cardinal)
		var/icon/frame = icon(icon_file, state, dir, 1)
		for(var/x in 1 to frame.Width())
			for(var/y in 1 to frame.Height())
				var/pixel = frame.GetPixel(x, y)
				if(!pixel)
					continue
				var/list/rgb = rgb2num(pixel)
				var/brightest = max(rgb[1], rgb[2], rgb[3])
				var/darkest = min(rgb[1], rgb[2], rgb[3])
				if(brightest - darkest > 40 || brightest < 70)
					frame.DrawBox(null, x, y)
		mask.Insert(frame, dir = dir)
	return mask

/**
 * `state` from `icon_file` with one side of the exosuit cut away, for single legs. Facing south, the
 * exosuit's left is on the viewer's right; facing north, on the left. Side views keep the whole
 * sprite, since the near and far legs overlap there anyway.
 */
/proc/get_mech_half_icon(icon/icon_file, state, side)
	var/key = "[icon_file]-[state]-[side]"
	if(key in GLOB.mech_half_icon_cache)
		return GLOB.mech_half_icon_cache[key]
	var/icon/result = new
	for(var/dir in GLOB.cardinal)
		var/icon/frame = icon(icon_file, state, dir, 1)
		if(dir == NORTH || dir == SOUTH)
			var/width = frame.Width()
			var/half = round(width / 2)
			var/keep_screen_right = (dir == SOUTH) == (side == MECH_SIDE_LEFT)
			if(keep_screen_right)
				frame.DrawBox(null, 1, 1, half, frame.Height())
			else
				frame.DrawBox(null, half + 1, 1, width, frame.Height())
		result.Insert(frame, dir = dir)
	GLOB.mech_half_icon_cache[key] = result
	return result

/**
 * Returns a cached image of one part sprite, painted through its mask and with a decal.
 *
 * Arguments:
 * * state - icon_state in `icon_file`.
 * * icon_file - the icon to draw from.
 * * image_colour - paint, or null for unpainted.
 * * decal - mech_decals.dmi state, or null.
 * * overlay_layer - layer of the image.
 * * borrowed_mask_state - mech_parts.dmi mask to cut down if the sprite has none of its own.
 * * half_side - MECH_SIDE_* to draw only that side of the sprite (single legs), or null.
 */
/proc/get_mech_part_image(state, icon_file, image_colour, decal, overlay_layer = FLOAT_LAYER, borrowed_mask_state, half_side)
	var/use_key = "[state]-[icon_file]-[overlay_layer]-[decal || "none"]-[image_colour || "none"]-[borrowed_mask_state || "own"]-[half_side || "whole"]"
	if(GLOB.mech_image_cache[use_key])
		return GLOB.mech_image_cache[use_key]
	var/image/I
	var/icon/half_icon
	if(half_side)
		half_icon = get_mech_half_icon(icon_file, state, half_side)
		I = image(icon = half_icon)
	else
		I = image(icon = icon_file, icon_state = state)
	if(image_colour || decal)
		var/icon/mask = get_mech_mask(state, icon_file, borrowed_mask_state)
		if(mask)
			if(half_icon)
				mask = icon(mask)
				mask.AddAlphaMask(half_icon)
			if(image_colour)
				var/image/masked_color = image(icon = mask)
				masked_color.color = image_colour
				masked_color.blend_mode = BLEND_MULTIPLY
				I.add_overlay(masked_color)
			if(decal)
				var/decal_key = "[decal]-[use_key]"
				if(!GLOB.mech_icon_cache[decal_key])
					var/icon/decal_icon = icon('icons/mecha/mech_decals.dmi', decal)
					decal_icon.AddAlphaMask(mask)
					GLOB.mech_icon_cache[decal_key] = decal_icon
				var/image/decal_image = image(icon = GLOB.mech_icon_cache[decal_key])
				decal_image.blend_mode = BLEND_MULTIPLY
				I.add_overlay(decal_image)
	I.appearance_flags |= RESET_COLOR
	I.layer = overlay_layer
	I.plane = FLOAT_PLANE
	GLOB.mech_image_cache[use_key] = I
	return I

/proc/get_mech_images(list/components = list(), overlay_layer = FLOAT_LAYER)
	var/list/all_images = list()
	for(var/obj/item/mech_component/comp in components)
		var/image/I = comp.get_mech_overlay(overlay_layer)
		if(I)
			all_images += I
	return all_images

/// The state this part is drawn with on an exosuit.
/obj/item/mech_component/proc/get_mech_state()
	return on_mech_state || icon_state

/// This part's wrecked sprite as list(state, icon), or null if it has none.
/obj/item/mech_component/proc/get_broken_sprite()
	var/base = get_mech_state()
	if(on_mech_icon == 'icons/mecha/mech_parts.dmi' && mech_icon_has_state(on_mech_icon, "[base]_broken"))
		return list("[base]_broken", on_mech_icon)
	for(var/candidate in list("[base]-broken", "[replacetext(base, "_arms", "-arms")]-broken"))
		if(mech_icon_has_state(MECH_PARTS_EXTRA_ICON, candidate))
			return list(candidate, MECH_PARTS_EXTRA_ICON)
	return null

/**
 * This part's on-exosuit image (painted, with decal), or null if the sprite doesn't exist.
 * Wrecked parts (or `broken`) use their broken sprite where there is one.
 */
/obj/item/mech_component/proc/get_mech_overlay(overlay_layer = FLOAT_LAYER, state_suffix = "", painted = TRUE, broken = FALSE)
	var/state = "[get_mech_state()][state_suffix]"
	var/icon_file = on_mech_icon
	if(!state_suffix && (broken || is_wrecked()))
		var/list/broken_sprite = get_broken_sprite()
		if(broken_sprite)
			state = broken_sprite[1]
			icon_file = broken_sprite[2]
	if(!mech_icon_has_state(icon_file, state))
		return null
	return get_mech_part_image(state, icon_file, painted ? color : null, painted ? decal : null, overlay_layer, "[icon_state][state_suffix]_mask", get_half_side(state_suffix))

/// For single legs: the side of the pair's sprite to draw. Null to draw it whole.
/obj/item/mech_component/proc/get_half_side(state_suffix)
	return null

/mob/living/exosuit/on_update_icon()
	var/list/new_overlays = list()
	if(!body)
		set_overlays(get_mech_images(get_parts(), MECH_BASE_LAYER))
		return
	new_overlays += get_equipment_overlays(TRUE)
	new_overlays += get_mech_images(list(body, head), MECH_BASE_LAYER)
	var/image/cockpit = body.get_mech_overlay(MECH_INTERMEDIATE_LAYER, "_cockpit", FALSE)
	if(cockpit)
		new_overlays += cockpit
	update_pilots(FALSE)
	if(LAZYLEN(pilot_overlays))
		new_overlays += pilot_overlays
	// A wrecked chassis has no canopy or cage left to draw: its broken sprite stands in.
	var/image/canopy = body.is_wrecked() ? body.get_mech_overlay(MECH_COCKPIT_LAYER) : body.get_mech_overlay(MECH_COCKPIT_LAYER, "_overlay[hatch_closed ? "" : "_open"]")
	if(canopy)
		new_overlays += canopy
	for(var/obj/item/mech_component/manipulators/arm in get_arm_parts())
		var/image/I = arm.get_mech_overlay(MECH_ARM_LAYER)
		if(I)
			new_overlays += I
	for(var/obj/item/mech_component/propulsion/leg in get_leg_parts())
		var/image/I = leg.get_mech_overlay(MECH_LEG_LAYER)
		if(I)
			new_overlays += I
	new_overlays += get_equipment_overlays()
	set_overlays(new_overlays)

/// Overlays for mounted equipment. `behind`: only the ones drawn behind the exosuit.
/mob/living/exosuit/proc/get_equipment_overlays(behind = FALSE)
	. = list()
	for(var/hardpoint in hardpoints)
		var/obj/item/mech_equipment/hardpoint_object = hardpoints[hardpoint]
		if(!hardpoint_object)
			continue
		if(behind)
			. += hardpoint_object.get_mech_overlays_behind(hardpoint)
			continue
		. += hardpoint_object.get_mech_overlays(hardpoint)

/// Images drawn on the exosuit for this equipment on `hardpoint`.
/obj/item/mech_equipment/proc/get_mech_overlays(hardpoint)
	. = list()
	var/use_icon_state = "[get_overlay_state()]_[hardpoint]"
	if(mech_icon_has_state(overlay_icon, use_icon_state))
		. += get_mech_image(null, use_icon_state, overlay_icon, null, mech_layer)

/// Images drawn behind the exosuit for this equipment on `hardpoint` (shields on the far side).
/obj/item/mech_equipment/proc/get_mech_overlays_behind(hardpoint)
	return list()

/// icon_state prefix for the exosuit overlay: "[state]_[hardpoint]" in overlay_icon.
/obj/item/mech_equipment/proc/get_overlay_state()
	return icon_state

/mob/living/exosuit/proc/update_pilots(update_overlays = TRUE)
	if(update_overlays && LAZYLEN(pilot_overlays))
		cut_overlay(pilot_overlays)
	pilot_overlays = null
	if(!body || ((body.pilot_coverage < 100 || body.transparent_cabin) && !body.hide_pilot))
		var/mask_state = body ? "[body.icon_state]_pilot_mask[hatch_closed ? "" : "_open"]" : null
		var/has_mask = mask_state && mech_icon_has_state(MECH_PARTS_EXTRA_ICON, mask_state)
		for(var/i = 1 to LAZYLEN(pilots))
			var/mob/pilot = pilots[i]
			var/image/draw_pilot = new
			draw_pilot.appearance = pilot
			var/rel_pos = dir == NORTH ? -1 : 1
			draw_pilot.layer = MECH_PILOT_LAYER + (body ? ((LAZYLEN(body.pilot_positions)-i)*0.001 * rel_pos) : 0)
			draw_pilot.plane = FLOAT_PLANE
			if(body && i <= LAZYLEN(body.pilot_positions))
				var/list/offset_values = body.pilot_positions[i]
				var/list/directional_offset_values = offset_values["[FIRST_DIR(dir)]"]
				draw_pilot.pixel_x = pilot.default_pixel_x + directional_offset_values["x"]
				draw_pilot.pixel_y = pilot.default_pixel_y + directional_offset_values["y"]
				draw_pilot.pixel_z = 0
				draw_pilot.transform = null
				// Cut the pilot to the cockpit so they don't poke out through the hull.
				if(has_mask)
					draw_pilot.appearance_flags |= KEEP_TOGETHER
					draw_pilot.filters = filter(type = "alpha", icon = get_mech_pilot_mask(mask_state, dir), x = 8 - directional_offset_values["x"], y = 8 - directional_offset_values["y"])
			LAZYADD(pilot_overlays, draw_pilot)
		if(update_overlays && LAZYLEN(pilot_overlays))
			add_overlay(pilot_overlays)

/mob/living/exosuit/regenerate_icons()
	return
