/*
 * Exosuit parts on a built exosuit. The chassis is the core; arms, legs and sensors are optional.
 * Arms and legs go on a left and a right side, one at a time, except quadlegs, tracks and built-in
 * claws, which are a two-in-one unit filling both sides. Parts can be fitted and removed in
 * maintenance mode, and a wrecked arm, leg or sensor pod can be shot clean off.
 */

/// All installed parts, chassis first.
/mob/living/exosuit/proc/get_parts()
	. = list()
	if(body)
		. += body
	. += get_arm_parts()
	. += get_leg_parts()
	if(head)
		. += head

/// Fitted arm parts, left first. A pair is listed once.
/mob/living/exosuit/proc/get_arm_parts()
	. = list()
	if(left_arm)
		. += left_arm
	if(right_arm && right_arm != left_arm)
		. += right_arm

/// Fitted leg parts, left first. A pair is listed once.
/mob/living/exosuit/proc/get_leg_parts()
	. = list()
	if(left_leg)
		. += left_leg
	if(right_leg && right_leg != left_leg)
		. += right_leg

/// The arm holding a hand hardpoint, or null.
/mob/living/exosuit/proc/get_arm_for_hand(hardpoint)
	switch(hardpoint)
		if(HARDPOINT_LEFT_HAND)
			return left_arm
		if(HARDPOINT_RIGHT_HAND)
			return right_arm
	return null

/// TRUE if any fitted arm works.
/mob/living/exosuit/proc/has_working_arm()
	for(var/obj/item/mech_component/manipulators/arm in get_arm_parts())
		if(arm.is_functional())
			return TRUE
	return FALSE

/// The fastest working arm, for click delays and punches. Null if none work.
/mob/living/exosuit/proc/get_best_arm()
	var/obj/item/mech_component/manipulators/best
	for(var/obj/item/mech_component/manipulators/arm in get_arm_parts())
		if(arm.is_functional() && (!best || arm.action_delay < best.action_delay))
			best = arm
	return best

/// How many sides (0-2) have a working leg under them.
/mob/living/exosuit/proc/get_working_leg_sides()
	. = 0
	if(left_leg?.is_functional())
		.++
	if(right_leg?.is_functional())
		.++

/// Strafing support: only what both legs can do.
/mob/living/exosuit/proc/get_leg_movement_flags()
	var/list/leg_parts = get_leg_parts()
	if(!length(leg_parts))
		return 0
	. = ~0
	for(var/obj/item/mech_component/propulsion/leg in leg_parts)
		. &= leg.movement_flags

/// The legs' sounds: the first fitted leg's.
/mob/living/exosuit/proc/get_step_sound()
	var/obj/item/mech_component/propulsion/leg = left_leg || right_leg
	return leg?.mech_step_sound

/mob/living/exosuit/proc/get_turn_sound()
	var/obj/item/mech_component/propulsion/leg = left_leg || right_leg
	return leg?.mech_turn_sound

/**
 * Step and turn delays from the legs. Mismatched legs go at the pace of the slower one; one
 * working leg can only hop. Returns list(move_delay, turn_delay).
 */
/mob/living/exosuit/proc/get_leg_delays()
	var/move = 0
	var/turn_time = 0
	for(var/obj/item/mech_component/propulsion/leg in get_leg_parts())
		move = max(move, leg.get_move_delay())
		turn_time = max(turn_time, leg.get_turn_delay())
	if(get_working_leg_sides() < 2)
		move *= 3
		turn_time *= 1.5
	return list(move, turn_time)

/// What the cockpit door is called in messages.
/mob/living/exosuit/proc/get_hatch_name()
	return body?.hatch_descriptor || "cockpit"

/// The part on `side` of the same slot type as `part` (arms or legs).
/mob/living/exosuit/proc/get_limb_like(obj/item/mech_component/part, side)
	if(istype(part, /obj/item/mech_component/manipulators))
		return side == MECH_SIDE_LEFT ? left_arm : right_arm
	if(istype(part, /obj/item/mech_component/propulsion))
		return side == MECH_SIDE_LEFT ? left_leg : right_leg
	return null

/// Sides `part` (an arm or leg) could go on. A pair needs both sides free and returns both.
/mob/living/exosuit/proc/get_free_sides_for(obj/item/mech_component/part)
	. = list()
	for(var/side in list(MECH_SIDE_LEFT, MECH_SIDE_RIGHT))
		if(!get_limb_like(part, side))
			. += side
	if(part.paired && length(.) < 2)
		return list()

/// The part that gives `hardpoint`, or null.
/mob/living/exosuit/proc/get_part_for_hardpoint(hardpoint)
	for(var/obj/item/mech_component/part in get_parts())
		if(hardpoint in part.get_hardpoints())
			return part
	return null

/**
 * Puts a part on the exosuit. Returns FALSE if its slot is taken.
 * Single arms and legs go on `side` (MECH_SIDE_*), or the first free side if it's null.
 * Doesn't refresh: callers do (refresh_parts()), except during Initialize.
 */
/mob/living/exosuit/proc/install_part(obj/item/mech_component/part, prebuild = FALSE, side)
	if(istype(part, /obj/item/mech_component/chassis))
		if(body)
			return FALSE
		body = part
	else if(istype(part, /obj/item/mech_component/sensors))
		if(head || (body && !body.allows_sensors))
			return FALSE
		head = part
	else if(istype(part, /obj/item/mech_component/manipulators) || istype(part, /obj/item/mech_component/propulsion))
		var/is_arm = istype(part, /obj/item/mech_component/manipulators)
		if(is_arm && body && !body.allows_arms && !part.integrated)
			return FALSE
		var/list/free = get_free_sides_for(part)
		if(!length(free))
			return FALSE
		if(part.paired)
			part.side = null
			if(is_arm)
				left_arm = part
				right_arm = part
			else
				left_leg = part
				right_leg = part
		else
			side = side || free[1]
			if(!(side in free))
				return FALSE
			part.side = side
			if(is_arm)
				if(side == MECH_SIDE_LEFT)
					left_arm = part
				else
					right_arm = part
			else
				if(side == MECH_SIDE_LEFT)
					left_leg = part
				else
					right_leg = part
	else
		return FALSE
	if(prebuild)
		part.prebuild()
	part.forceMove(src)
	part.wrecked_last_update = part.is_wrecked()
	// A chassis with manipulators built in comes with them.
	if(part == body && body.integrated_arms_type && !left_arm && !right_arm)
		install_part(new body.integrated_arms_type(src), prebuild = TRUE)
	return TRUE

/// Premades: fits a prebuilt arm or leg of `part_type` on each side (one part for a pair).
/mob/living/exosuit/proc/install_limb_pair(part_type, part_colour)
	var/obj/item/mech_component/first = new part_type(src)
	if(part_colour)
		first.color = part_colour
	install_part(first, side = MECH_SIDE_LEFT)
	if(!first.paired)
		var/obj/item/mech_component/second = new part_type(src)
		if(part_colour)
			second.color = part_colour
		install_part(second, side = MECH_SIDE_RIGHT)

/mob/living/exosuit/proc/clear_part_ref(obj/item/mech_component/part)
	if(part == body)
		body = null
	if(part == left_arm)
		left_arm = null
	if(part == right_arm)
		right_arm = null
	if(part == left_leg)
		left_leg = null
	if(part == right_leg)
		right_leg = null
	if(part == head)
		head = null

/// Takes a part off the exosuit and puts it at `drop_to`. Returns the part.
/mob/living/exosuit/proc/remove_part(obj/item/mech_component/part, atom/drop_to)
	if(!(part in get_parts()))
		return null
	clear_part_ref(part)
	part.side = null
	part.forceMove(drop_to || get_turf(src))
	refresh_parts()
	return part

/// Recalculates everything the parts decide, after a part is fitted, lost, wrecked or repaired.
/mob/living/exosuit/proc/refresh_parts()
	if(QDELETED(src))
		return
	refresh_hardpoints()
	updatehealth()
	update_exosuit_desc()
	if(head && head.active_sensors && head.is_wrecked())
		head.active_sensors = FALSE
	if(body && !body.has_hatch)
		hatch_closed = FALSE
		hatch_locked = FALSE
	if(!(get_leg_movement_flags() & PF_OMNI_STRAFE))
		mech_flags &= ~MF_STRAFING
	queue_icon_update()
	for(var/atom/movable/screen/exosuit/toggle/T in hud_elements)
		T.queue_icon_update()

/// Software classes the exosuit can run: from the control modules in its sensors and its chassis,
/// plus any the chassis has built in.
/mob/living/exosuit/proc/get_software()
	. = list()
	if(head?.software && !head.is_wrecked())
		. |= head.software.installed_software
	if(body)
		. |= body.get_software()

/mob/living/exosuit/proc/update_exosuit_desc()
	var/list/component_descriptions
	for(var/obj/item/mech_component/comp in get_parts())
		if(comp.exosuit_desc_string && !comp.integrated)
			LAZYADD(component_descriptions, comp.side ? "[comp.exosuit_desc_string] on the [comp.side]" : comp.exosuit_desc_string)
	desc = initial(desc)
	if(LAZYLEN(component_descriptions))
		desc = "[desc] It has been built with [english_list(component_descriptions)]."

/// Names of the slots with nothing in them, for examine.
/mob/living/exosuit/proc/get_missing_part_names()
	. = list()
	if(!body)
		. += "chassis"
	if(!body || body.allows_arms)
		if(!left_arm && !right_arm)
			. += "arms"
		else if(!left_arm || !right_arm)
			. += left_arm ? "right arm" : "left arm"
	if(!left_leg && !right_leg)
		. += "legs"
	else if(!left_leg || !right_leg)
		. += left_leg ? "right leg" : "left leg"
	if(!head && (!body || body.allows_sensors))
		. += "sensors"

/// Parts that can be taken off: everything but the chassis and its built-in parts.
/mob/living/exosuit/proc/get_removable_parts()
	. = list()
	for(var/obj/item/mech_component/part in get_parts())
		if(part != body && !part.integrated)
			. += part

/*
 * Hardpoints come and go with the parts that hold them.
 */

/**
 * Rebuilds the hardpoint list from the fitted parts. Equipment on a hardpoint that's gone falls off.
 * Power hardpoints belong to the chassis and keep their order. Rebuilds the HUD if anything changed.
 */
/mob/living/exosuit/proc/refresh_hardpoints(update_hud = TRUE)
	var/list/wanted = list()
	for(var/obj/item/mech_component/part in get_parts())
		for(var/hardpoint in part.get_hardpoints())
			wanted |= hardpoint
	var/changed = FALSE
	for(var/hardpoint in hardpoints.Copy())
		if(hardpoint in wanted)
			continue
		if(hardpoints[hardpoint])
			drop_hardpoint_equipment(hardpoint)
		hardpoints -= hardpoint
		armed_hands -= hardpoint
		changed = TRUE
	// Keep a stable order: the full hardpoint list first, then anything else (power).
	var/list/ordered = list()
	for(var/hardpoint in ALL_MECH_HARDPOINTS + wanted)
		if(!(hardpoint in wanted) || (hardpoint in ordered))
			continue
		ordered += hardpoint
		if(!(hardpoint in hardpoints))
			changed = TRUE
	if(changed || hardpoints.len != ordered.len)
		var/list/new_hardpoints = list()
		for(var/hardpoint in ordered)
			new_hardpoints[hardpoint] = hardpoints[hardpoint]
		hardpoints = new_hardpoints
		if(update_hud && length(hud_elements))
			rebuild_hardpoint_hud()

/// Equipment on `hardpoint` tears loose and drops to the ground.
/mob/living/exosuit/proc/drop_hardpoint_equipment(hardpoint)
	var/obj/item/equip = hardpoints[hardpoint]
	if(!equip)
		return
	visible_message(SPAN_DANGER("\The [equip] tears loose from \the [src]'s [hardpoint] and crashes to the ground!"))
	remove_system(hardpoint, force = TRUE)

/// Called by a part when its damage state changes.
/mob/living/exosuit/proc/part_state_changed(obj/item/mech_component/part, previous_state, was_wrecked)
	var/now_wrecked = part.is_wrecked()
	if(part.damage_state > previous_state || (now_wrecked && !was_wrecked))
		if(now_wrecked && !was_wrecked)
			for(var/mob/pilot in pilots)
				to_chat(pilot, SPAN_DANGER("<b>Your [part.get_side_name()] [part.gender == PLURAL ? "have" : "has"] been wrecked!</b>"))
				sound_to(pilot, sound('sounds/mecha/internaldmgalarm.ogg', volume = 50))
		else if(part.damage_state == MECH_COMPONENT_DAMAGE_DAMAGED_BAD)
			for(var/mob/pilot in pilots)
				to_chat(pilot, SPAN_WARNING("Your [part.get_side_name()] [part.gender == PLURAL ? "are" : "is"] badly damaged."))
	// A wrecked arm, leg or sensor pod can't hold on to its equipment: it all falls off.
	if(now_wrecked && !was_wrecked && part != body)
		for(var/hardpoint in part.get_hardpoints())
			drop_hardpoint_equipment(hardpoint)
	check_part_topple(part, previous_state, was_wrecked)
	refresh_parts()

/*
 * Maintenance: fitting and removing parts on a built exosuit.
 */

/mob/living/exosuit/proc/try_install_part_from(obj/item/mech_component/part, mob/user)
	if(!maintenance_protocols)
		to_chat(user, SPAN_WARNING("\The [src]'s part mounts are locked while maintenance protocols are disabled."))
		return FALSE
	if(LAZYLEN(pilots))
		to_chat(user, SPAN_WARNING("\The [src] can't be worked on while it's occupied."))
		return FALSE
	var/side
	if(istype(part, /obj/item/mech_component/manipulators) && body && !body.allows_arms)
		to_chat(user, SPAN_WARNING("\The [body] has its own manipulators built in: it takes no arms."))
		return FALSE
	if(istype(part, /obj/item/mech_component/sensors) && body && !body.allows_sensors)
		to_chat(user, SPAN_WARNING("\The [body] has no mount for sensors: its pilot looks out for themselves."))
		return FALSE
	var/is_limb = istype(part, /obj/item/mech_component/manipulators) || istype(part, /obj/item/mech_component/propulsion)
	if(is_limb)
		if(!length(get_free_sides_for(part)))
			to_chat(user, SPAN_WARNING("\The [src] has no room for \the [part][part.paired ? ": both sides need to be free" : ""]."))
			return FALSE
		if(!part.paired)
			side = pick_limb_side(part, user)
			if(!side)
				return FALSE
	else if(istype(part, /obj/item/mech_component/chassis) || head)
		to_chat(user, SPAN_WARNING("\The [src] already has a part in that slot."))
		return FALSE
	if(!part.ready_to_install())
		to_chat(user, SPAN_WARNING("\The [part] isn't ready to be fitted."))
		part.show_missing_parts(user)
		return FALSE
	var/where = side ? " on the [side]" : ""
	user.visible_message(SPAN_NOTICE("\The [user] starts fitting \the [part] to \the [src][where]."), SPAN_NOTICE("You start fitting \the [part] to \the [src][where]."))
	if(!user.do_skilled(3 SECONDS, SKILL_DEVICES, src) || !maintenance_protocols || LAZYLEN(pilots))
		return FALSE
	if(!user.unEquip(part, src))
		return FALSE
	if(!install_part(part, FALSE, side))
		user.put_in_hands(part)
		to_chat(user, SPAN_WARNING("\The [src] already has a part in that slot."))
		return FALSE
	refresh_parts()
	user.visible_message(SPAN_NOTICE("\The [user] fits \the [part] to \the [src][where]."), SPAN_NOTICE("You fit \the [part] to \the [src][where]."))
	playsound(src, 'sounds/items/Ratchet.ogg', 50, TRUE)
	return TRUE

/**
 * Which side a single arm or leg goes on: the side the fitter is aiming at (arm zones for arms, leg
 * zones for legs). Otherwise the only free side, or a prompt if both are free.
 * Returns MECH_SIDE_* or null.
 */
/mob/living/exosuit/proc/pick_limb_side(obj/item/mech_component/part, mob/user)
	var/list/free = get_free_sides_for(part)
	var/is_arm = istype(part, /obj/item/mech_component/manipulators)
	var/limb_word = is_arm ? "arm" : "leg"
	var/aimed
	switch(user?.zone_sel?.selecting)
		if(BP_L_ARM, BP_L_HAND)
			aimed = is_arm ? MECH_SIDE_LEFT : null
		if(BP_R_ARM, BP_R_HAND)
			aimed = is_arm ? MECH_SIDE_RIGHT : null
		if(BP_L_LEG, BP_L_FOOT)
			aimed = is_arm ? null : MECH_SIDE_LEFT
		if(BP_R_LEG, BP_R_FOOT)
			aimed = is_arm ? null : MECH_SIDE_RIGHT
	if(aimed)
		if(aimed in free)
			return aimed
		to_chat(user, SPAN_WARNING("\The [src] already has a [aimed] [limb_word]."))
		return null
	if(length(free) == 1)
		return free[1]
	var/picked = input(user, "Which side should \the [part] go on?", "Fit [limb_word]") as null|anything in free
	if(!picked || !(picked in get_free_sides_for(part)) || !CanPhysicallyInteract(user))
		return null
	return picked

/// A crowbar in maintenance mode takes off an arm, leg or the sensors.
/mob/living/exosuit/proc/try_remove_part(mob/user)
	if(!maintenance_protocols)
		to_chat(user, SPAN_WARNING("\The [src]'s part mounts are locked while maintenance protocols are disabled."))
		return FALSE
	if(LAZYLEN(pilots))
		to_chat(user, SPAN_WARNING("\The [src] can't be worked on while it's occupied."))
		return FALSE
	var/list/choices = list()
	for(var/obj/item/mech_component/part in get_removable_parts())
		choices[part.get_side_name()] = part
	if(!length(choices))
		to_chat(user, SPAN_WARNING("There's nothing to remove. The chassis comes off by dismantling the exosuit."))
		return FALSE
	var/picked = input(user, "Which part would you like to remove?", "Remove part") as null|anything in choices
	var/obj/item/mech_component/part = choices[picked]
	if(!part || !(part in get_parts()) || !CanPhysicallyInteract(user))
		return FALSE
	user.visible_message(SPAN_NOTICE("\The [user] starts removing \the [part] from \the [src]."), SPAN_NOTICE("You start removing \the [part] from \the [src]."))
	if(!user.do_skilled(3 SECONDS, SKILL_DEVICES, src) || !(part in get_parts()) || !maintenance_protocols || LAZYLEN(pilots))
		return FALSE
	remove_part(part, get_turf(user))
	user.put_in_hands(part)
	user.visible_message(SPAN_NOTICE("\The [user] removes \the [part] from \the [src]."), SPAN_NOTICE("You remove \the [part] from \the [src]."))
	playsound(src, 'sounds/items/Crowbar.ogg', 50, TRUE)
	return TRUE
