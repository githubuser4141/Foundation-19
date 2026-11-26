/obj/item/frame_holder
	matter = list(MATERIAL_STEEL = 175000, MATERIAL_PLASTIC = 50000, MATERIAL_OSMIUM = 30000)

/obj/item/frame_holder/Initialize(mapload, newloc)
	..()
	new /obj/structure/heavy_vehicle_frame(newloc)
	return  INITIALIZE_HINT_QDEL

/obj/structure/heavy_vehicle_frame
	name = "exosuit frame"
	desc = "The frame for an exosuit, apparently."
	icon = 'icons/mecha/mech_parts.dmi'
	icon_state = "backbone"
	density = TRUE
	pixel_x = -8
	atom_flags = ATOM_FLAG_CAN_BE_PAINTED

	// Holders for the final product. Arms and legs by side; a pair is in both.
	var/obj/item/mech_component/manipulators/left_arm
	var/obj/item/mech_component/manipulators/right_arm
	var/obj/item/mech_component/propulsion/left_leg
	var/obj/item/mech_component/propulsion/right_leg
	var/obj/item/mech_component/sensors/head
	var/obj/item/mech_component/chassis/body
	var/is_wired = 0
	var/is_reinforced = 0
	var/set_name
	dir = SOUTH

/obj/structure/heavy_vehicle_frame/set_color(new_colour)
	var/painted_component = FALSE
	for(var/obj/item/mech_component/comp in get_parts())
		if(comp.set_color(new_colour))
			painted_component = TRUE
	if(painted_component)
		queue_icon_update()

/obj/structure/heavy_vehicle_frame/Destroy()
	for(var/obj/item/mech_component/part in get_parts())
		qdel(part)
	clear_parts()
	. = ..()

/obj/structure/heavy_vehicle_frame/examine(mob/user)
	. = ..()
	if(!body)
		to_chat(user, SPAN_WARNING("It is missing a chassis."))
	if(!body || body.allows_arms)
		if(!left_arm)
			to_chat(user, SPAN_NOTICE("It has no left arm."))
		if(!right_arm)
			to_chat(user, SPAN_NOTICE("It has no right arm."))
	if(!left_leg)
		to_chat(user, SPAN_NOTICE("It has no left leg."))
	if(!right_leg)
		to_chat(user, SPAN_NOTICE("It has no right leg."))
	if(!head && (!body || body.allows_sensors))
		to_chat(user, SPAN_NOTICE("It has no sensors."))
	if(is_wired == FRAME_WIRED)
		to_chat(user, SPAN_WARNING("It has not had its wiring adjusted."))
	else if(!is_wired)
		to_chat(user, SPAN_WARNING("It has not yet been wired."))
	if(is_reinforced == FRAME_REINFORCED)
		to_chat(user, SPAN_WARNING("It has not had its internal reinforcement secured."))
	else if(is_reinforced == FRAME_REINFORCED_SECURE)
		to_chat(user, SPAN_WARNING("It has not had its internal reinforcement welded in."))
	else if(!is_reinforced)
		to_chat(user, SPAN_WARNING("It does not have any internal reinforcement."))

/obj/structure/heavy_vehicle_frame/on_update_icon()
	var/list/new_overlays = get_mech_images(list(body, head), layer)
	if(body)
		density = TRUE
		var/image/cockpit = body.get_mech_overlay(layer, "_cockpit", FALSE)
		if(cockpit)
			new_overlays += cockpit
		if(body.pilot_coverage < 100 || body.transparent_cabin)
			var/image/cage = body.get_mech_overlay(layer, "_overlay_open")
			if(cage)
				new_overlays += cage
	new_overlays += get_mech_images(get_leg_parts(), layer)
	new_overlays += get_mech_images(get_arm_parts(), layer)
	if(!body)
		density = FALSE
	set_overlays(new_overlays)
	if(density != opacity)
		set_opacity(density)

/obj/structure/heavy_vehicle_frame/setDir()
	..(SOUTH)

/obj/structure/heavy_vehicle_frame/attackby(obj/item/thing, mob/user)

	// Removing components.
	if(isCrowbar(thing))
		if(is_reinforced == FRAME_REINFORCED)
			if(!do_after(user, 0.6 SECONDS * user.skill_delay_mult(SKILL_DEVICES), bonus_percentage = 25) || !material)
				return
			user.visible_message(SPAN_NOTICE("\The [user] crowbars the reinforcement off \the [src]."))
			material.place_sheet(src.loc, 10)
			material = null
			is_reinforced = 0
			return

		var/list/choices = list()
		for(var/obj/item/mech_component/part in get_parts())
			if(!part.integrated)
				choices[part.get_side_name()] = part
		var/picked = input("Which component would you like to remove") as null|anything in choices
		var/obj/item/mech_component/to_remove = choices[picked]

		if(!to_remove)
			to_chat(user, SPAN_WARNING("There are no components to remove."))
			return

		if(uninstall_component(to_remove, user))
			release_part(to_remove)

		update_icon()
		return

	// Final construction step.
	else if(isScrewdriver(thing))

		// Only the chassis is needed. Arms, legs and sensors are optional.
		if(!body)
			to_chat(user,  SPAN_WARNING("\The [src] has no chassis."))
			return

		// Check for wiring.
		if(is_wired < FRAME_WIRED_ADJUSTED)
			if(is_wired == FRAME_WIRED)
				to_chat(user, SPAN_WARNING("\The [src]'s wiring has not been adjusted!"))
			else
				to_chat(user, SPAN_WARNING("\The [src] is not wired!"))
			return

		// Check for basing metal internal plating.
		if(is_reinforced < FRAME_REINFORCED_WELDED)
			if(is_reinforced == FRAME_REINFORCED)
				to_chat(user, SPAN_WARNING("\The [src]'s internal reinforcement has not been secured!"))
			else if(is_reinforced == FRAME_REINFORCED_SECURE)
				to_chat(user, SPAN_WARNING("\The [src]'s internal reinforcement has not been welded down!"))
			else
				to_chat(user, SPAN_WARNING("\The [src] has no internal reinforcement!"))
			return

		visible_message(SPAN_NOTICE("\The [user] begins tightening screws, flipping connectors and finishing off \the [src]."))
		if(!user.do_skilled(50, SKILL_DEVICES, src))
			return

		if(is_reinforced < FRAME_REINFORCED_WELDED || is_wired < FRAME_WIRED_ADJUSTED || !body || QDELETED(src) || QDELETED(user))
			return

		// We're all done. Finalize the exosuit and pass the frame to the new system.
		var/mob/living/exosuit/M = new(get_turf(src), src)
		visible_message(SPAN_NOTICE("\The [user] finishes off \the [M]."))
		playsound(user.loc, 'sounds/items/Screwdriver.ogg', 100, 1)

		clear_parts()
		qdel(src)

		return

	// Installing wiring.
	else if(isCoil(thing))

		if(is_wired)
			to_chat(user, SPAN_WARNING("\The [src] has already been wired."))
			return

		var/obj/item/stack/cable_coil/CC = thing
		if(CC.get_amount() < 10)
			to_chat(user, SPAN_WARNING("You need at least ten units of cable to complete the exosuit."))
			return

		user.visible_message("\The [user] begins wiring \the [src]...")

		if(!do_after(user, 3 SECONDS * user.skill_delay_mult(SKILL_ELECTRICAL), bonus_percentage = 25))
			return

		if(!CC || !user || !src || CC.get_amount() < 10 || is_wired)
			return

		CC.use(10)
		user.visible_message("\The [user] installs wiring in \the [src].")
		playsound(user.loc, 'sounds/items/Deconstruct.ogg', 50, 1)
		is_wired = FRAME_WIRED
	// Securing wiring.
	else if(isWirecutter(thing))
		if(!is_wired)
			to_chat(user, "There is no wiring in \the [src] to neaten.")
			return

		user.visible_message("\The [user] begins adjusting the wiring inside \the [src]...")
		var/last_wiring_state = is_wired
		if(!do_after(user, 3 SECONDS * user.skill_delay_mult(SKILL_ELECTRICAL), bonus_percentage = 25) || last_wiring_state != is_wired)
			return

		visible_message("\The [user] [(is_wired == FRAME_WIRED_ADJUSTED) ? "snips some of" : "neatens"] the wiring in \the [src].")
		playsound(user.loc, 'sounds/items/Wirecutter.ogg', 100, 1)
		is_wired = (is_wired == FRAME_WIRED_ADJUSTED) ? FRAME_WIRED : FRAME_WIRED_ADJUSTED
	// Installing metal.
	else if(istype(thing, /obj/item/stack/material))
		var/obj/item/stack/material/M = thing
		if(M.material)
			if(is_reinforced)
				to_chat(user, SPAN_WARNING("There is already a material reinforcement installed in \the [src]."))
				return
			if(M.get_amount() < 10)
				to_chat(user, SPAN_WARNING("You need at least ten sheets to reinforce \the [src]."))
				return

			visible_message("\The [user] begins layering the interior of the \the [src] with \the [M].")

			if(!do_after(user, 4 SECONDS * user.skill_delay_mult(SKILL_DEVICES), bonus_percentage = 25) || is_reinforced)
				return

			visible_message("\The [user] reinforces \the [src] with \the [M].")
			playsound(user.loc, 'sounds/items/Deconstruct.ogg', 50, 1)
			material = M.material
			is_reinforced = FRAME_REINFORCED
			M.use(10)
		else
			return ..()
	// Securing metal.
	else if(isWrench(thing))
		if(!is_reinforced)
			to_chat(user, SPAN_WARNING("There is no metal to secure inside \the [src]."))
			return
		if(is_reinforced == FRAME_REINFORCED_WELDED)
			to_chat(user, SPAN_WARNING("\The [src]'s internal reinforcment has been welded in."))
			return

		var/last_reinforced_state = is_reinforced
		visible_message("\The [user] begins adjusting the metal reinforcement inside \the [src].")

		if(!user.do_skilled(4 SECONDS, SKILL_DEVICES,src) || last_reinforced_state != is_reinforced)
			return

		visible_message("\The [user] [(is_reinforced == 2) ? "unsecures" : "secures"] the metal reinforcement inside \the [src].")
		playsound(user.loc, 'sounds/items/Ratchet.ogg', 100, 1)
		is_reinforced = (is_reinforced == FRAME_REINFORCED_SECURE) ? FRAME_REINFORCED : FRAME_REINFORCED_SECURE
	// Welding metal.
	else if(isWelder(thing))
		var/obj/item/weldingtool/WT = thing
		if(!is_reinforced)
			to_chat(user, SPAN_WARNING("There is no metal to secure inside \the [src]."))
			return
		if(is_reinforced == FRAME_REINFORCED)
			to_chat(user, SPAN_WARNING("The reinforcement inside \the [src] has not been secured."))
			return
		if(!WT.isOn())
			to_chat(user, SPAN_WARNING("Turn \the [WT] on, first."))
			return
		if(WT.remove_fuel(1, user))

			var/last_reinforced_state = is_reinforced
			visible_message("\The [user] begins welding the metal reinforcement inside \the [src].")
			if(!do_after(user, 3 SECONDS * user.skill_delay_mult(SKILL_DEVICES), bonus_percentage = 25) || last_reinforced_state != is_reinforced)
				return

			visible_message("\The [user] [(is_reinforced == FRAME_REINFORCED_WELDED) ? "unwelds the reinforcement from" : "welds the reinforcement into"] \the [src].")
			is_reinforced = (is_reinforced == FRAME_REINFORCED_WELDED) ? FRAME_REINFORCED_SECURE : FRAME_REINFORCED_WELDED
			playsound(user.loc, 'sounds/items/Welder.ogg', 50, 1)
		else
			to_chat(user, SPAN_WARNING("Not enough fuel!"))
			return
	// Installing parts. Single arms and legs go on the side aimed at.
	else if(istype(thing, /obj/item/mech_component))
		fit_part(thing, user)
	else
		return ..()
	update_icon()

/obj/structure/heavy_vehicle_frame/proc/install_component(obj/item/thing, mob/user)
	var/obj/item/mech_component/MC = thing
	if(istype(MC) && !MC.ready_to_install())
		to_chat(user, SPAN_WARNING("\The [MC] [MC.gender == PLURAL ? "are" : "is"] not ready to install."))
		return 0
	if(user)
		visible_message(SPAN_NOTICE("\The [user] begins installing \the [thing] into \the [src]."))
		if(!user.canUnEquip(thing) || !do_after(user, 4 SECONDS * user.skill_delay_mult(SKILL_DEVICES), bonus_percentage = 25) || user.get_active_hand() != thing)
			return
		if(!user.unEquip(thing))
			return
	thing.forceMove(src)
	visible_message(SPAN_NOTICE("\The [user] installs \the [thing] into \the [src]."))
	playsound(user.loc, 'sounds/machines/click.ogg', 50, 1)
	return 1

/obj/structure/heavy_vehicle_frame/proc/uninstall_component(obj/item/component, mob/user)
	if(!istype(component) || (component.loc != src) || !istype(user))
		return FALSE
	if(!do_after(user, 5 SECONDS * user.skill_delay_mult(SKILL_DEVICES), bonus_percentage = 25) || component.loc != src)
		return FALSE
	user.visible_message(SPAN_NOTICE("\The [user] crowbars \the [component] off \the [src]."))
	component.forceMove(get_turf(src))
	user.put_in_hands(component)
	playsound(user.loc, 'sounds/items/Deconstruct.ogg', 50, 1)
	return TRUE

/obj/structure/heavy_vehicle_frame/proc/get_parts()
	. = list()
	if(body)
		. += body
	if(left_arm)
		. += left_arm
	if(right_arm && right_arm != left_arm)
		. += right_arm
	if(left_leg)
		. += left_leg
	if(right_leg && right_leg != left_leg)
		. += right_leg
	if(head)
		. += head

/obj/structure/heavy_vehicle_frame/proc/get_arm_parts()
	. = list()
	if(left_arm)
		. += left_arm
	if(right_arm && right_arm != left_arm)
		. += right_arm

/obj/structure/heavy_vehicle_frame/proc/get_leg_parts()
	. = list()
	if(left_leg)
		. += left_leg
	if(right_leg && right_leg != left_leg)
		. += right_leg

/// Forgets every part (after they've been handed on).
/obj/structure/heavy_vehicle_frame/proc/clear_parts()
	left_arm = null
	right_arm = null
	left_leg = null
	right_leg = null
	head = null
	body = null

/// Forgets one part.
/obj/structure/heavy_vehicle_frame/proc/release_part(obj/item/mech_component/part)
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
	part.side = null

/// Puts `part` in its slot (on `side` for single limbs). Returns FALSE if that slot is taken.
/obj/structure/heavy_vehicle_frame/proc/take_part(obj/item/mech_component/part, side)
	if(istype(part, /obj/item/mech_component/chassis))
		if(body)
			return FALSE
		body = part
	else if(istype(part, /obj/item/mech_component/sensors))
		if(head)
			return FALSE
		head = part
	else if(istype(part, /obj/item/mech_component/manipulators) || istype(part, /obj/item/mech_component/propulsion))
		var/is_arm = istype(part, /obj/item/mech_component/manipulators)
		var/list/free = get_free_sides(is_arm)
		if(part.paired)
			if(length(free) < 2)
				return FALSE
			part.side = null
			if(is_arm)
				left_arm = part
				right_arm = part
			else
				left_leg = part
				right_leg = part
		else
			side = side || (length(free) ? free[1] : null)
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
	part.forceMove(src)
	return TRUE

/obj/structure/heavy_vehicle_frame/proc/get_free_sides(is_arm)
	. = list()
	if(!(is_arm ? left_arm : left_leg))
		. += MECH_SIDE_LEFT
	if(!(is_arm ? right_arm : right_leg))
		. += MECH_SIDE_RIGHT

/// A user fits a part to the frame.
/obj/structure/heavy_vehicle_frame/proc/fit_part(obj/item/mech_component/part, mob/user)
	var/side
	if(istype(part, /obj/item/mech_component/chassis))
		if(body)
			to_chat(user, SPAN_WARNING("\The [src] already has an outer chassis installed."))
			return
	else if(istype(part, /obj/item/mech_component/sensors))
		if(head)
			to_chat(user, SPAN_WARNING("\The [src] already has a sensor array installed."))
			return
		if(body && !body.allows_sensors)
			to_chat(user, SPAN_WARNING("\The [body] has no mount for sensors."))
			return
	else if(istype(part, /obj/item/mech_component/manipulators) || istype(part, /obj/item/mech_component/propulsion))
		var/is_arm = istype(part, /obj/item/mech_component/manipulators)
		if(is_arm && body && !body.allows_arms)
			to_chat(user, SPAN_WARNING("\The [body] has its own manipulators built in: it takes no arms."))
			return
		var/list/free = get_free_sides(is_arm)
		if(part.paired ? length(free) < 2 : !length(free))
			to_chat(user, SPAN_WARNING("\The [src] has no room for \the [part]."))
			return
		if(!part.paired)
			switch(user.zone_sel?.selecting)
				if(BP_L_ARM, BP_L_HAND, BP_L_LEG, BP_L_FOOT)
					side = MECH_SIDE_LEFT
				if(BP_R_ARM, BP_R_HAND, BP_R_LEG, BP_R_FOOT)
					side = MECH_SIDE_RIGHT
			if(side && !(side in free))
				to_chat(user, SPAN_WARNING("\The [src] already has a [side] [is_arm ? "arm" : "leg"]."))
				return
			if(!side)
				side = length(free) == 1 ? free[1] : input(user, "Which side should \the [part] go on?", "Fit part") as null|anything in free
			if(!side)
				return
	else
		return
	if(!install_component(part, user))
		return
	if(!take_part(part, side))
		part.dropInto(loc)
		to_chat(user, SPAN_WARNING("\The [src] has no room for \the [part]."))
		return
	// A crawler drops anything it has no mount for.
	if(part == body)
		for(var/obj/item/mech_component/other in get_parts())
			if((!body.allows_arms && istype(other, /obj/item/mech_component/manipulators)) || (!body.allows_sensors && other == head))
				release_part(other)
				other.dropInto(loc)
