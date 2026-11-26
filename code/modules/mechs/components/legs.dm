/**
 * Exosuit legs. Ordinary legs come one at a time and go on whichever side they're fitted to, so an
 * exosuit has a left and a right leg (they needn't match). Quadlegs and tracks are one stiff
 * two-in-one unit that fills both sides. One working leg can only hop (slow and unsteady); with
 * none the exosuit sits where it is.
 */
/obj/item/mech_component/propulsion
	name = "leg"
	pixel_y = 12
	icon_state = "loader_legs"
	paired = FALSE
	matter = list(MATERIAL_STEEL = 7500, MATERIAL_PLASTIC = 500, MATERIAL_OSMIUM = 250)
	var/move_delay = 5
	var/turn_delay = 5
	var/obj/item/robot_parts/robot_component/actuator/motivator
	power_use = 25
	var/max_fall_damage = 30
	var/mech_turn_sound = 'sounds/mecha/mechturn.ogg'
	var/mech_step_sound = 'sounds/mecha/mechstep.ogg'
	var/movement_flags = 0
	/// Percent chance to stay upright when something tries to topple the exosuit, before width.
	var/stability = 40
	/// How wide the legs stand, 1-3. Wider legs hold up a wider chassis. See MECH_STABILITY_PER_WIDTH.
	var/footprint = 2
	/// Damaged legs can stumble and topple the exosuit. Off for legs that can't trip, like tracks.
	var/trips_when_damaged = TRUE

/obj/item/mech_component/propulsion/Destroy()
	QDEL_NULL(motivator)
	. = ..()

/obj/item/mech_component/propulsion/examine(mob/user)
	. = ..()
	if(!paired)
		to_chat(user, SPAN_NOTICE("It fits either side of an exosuit. Aim at the leg you want when fitting it."))

/obj/item/mech_component/propulsion/show_missing_parts(mob/user)
	if(!motivator)
		to_chat(user, SPAN_WARNING("It is missing an actuator."))

/obj/item/mech_component/propulsion/ready_to_install()
	return motivator

/obj/item/mech_component/propulsion/update_components()
	motivator = locate() in src

/obj/item/mech_component/propulsion/attackby(obj/item/thing, mob/user)
	if(istype(thing,/obj/item/robot_parts/robot_component/actuator))
		if(motivator)
			to_chat(user, SPAN_WARNING("\The [src] already has an actuator installed."))
			return
		if(install_component(thing, user)) motivator = thing
	else
		return ..()

/obj/item/mech_component/propulsion/prebuild()
	motivator = new(src)

/// TRUE if the leg can carry the exosuit: working actuator and not wrecked.
/obj/item/mech_component/propulsion/proc/is_functional()
	return motivator && motivator.is_functional() && !is_wrecked()

/// Step delay, including damage.
/obj/item/mech_component/propulsion/proc/get_move_delay()
	. = move_delay
	if(damage_state >= MECH_COMPONENT_DAMAGE_DAMAGED_BAD)
		. *= 2
	else if(damage_state == MECH_COMPONENT_DAMAGE_DAMAGED)
		. *= 1.25

/// Turn delay, including damage.
/obj/item/mech_component/propulsion/proc/get_turn_delay()
	. = turn_delay
	if(damage_state >= MECH_COMPONENT_DAMAGE_DAMAGED_BAD)
		. *= 2

// A single leg is the pair's sprite with the other side cut away.
/obj/item/mech_component/propulsion/get_half_side(state_suffix)
	if(paired || state_suffix)
		return null
	return side

/obj/item/mech_component/propulsion/proc/can_move_on(turf/location, turf/target_loc)
	if(!location) //Unsure on how that'd even work
		return 0
	if(!istype(location))
		return 1 // Inside something, assume you can get out.
	if(!istype(target_loc))
		return 0 // What are you even doing.
	return 1

/obj/item/mech_component/propulsion/get_damage_string()
	if(!motivator || !motivator.is_functional())
		return SPAN_DANGER("disabled")
	return ..()

/obj/item/mech_component/propulsion/return_diagnostics(mob/user)
	..()
	if(motivator)
		to_chat(user, SPAN_NOTICE(" Actuator Integrity: <b>[round((((motivator.max_dam - motivator.total_dam) / motivator.max_dam)) * 100)]%</b>"))
	else
		to_chat(user, SPAN_WARNING(" Actuator Missing or Non-functional."))
