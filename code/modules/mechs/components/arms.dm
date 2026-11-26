/**
 * Exosuit arms. Arms come one at a time and are ambidextrous: each goes on whichever side it's
 * fitted to and gives that side's hand hardpoint. An exosuit can have two arms (they needn't
 * match), one, or none.
 */
/obj/item/mech_component/manipulators
	name = "arm"
	pixel_y = -12
	icon_state = "loader_arms"
	has_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	paired = FALSE
	on_mech_icon = MECH_PARTS_EXTRA_ICON
	matter = list(MATERIAL_STEEL = 7500, MATERIAL_PLASTIC = 500, MATERIAL_OSMIUM = 250)

	var/melee_damage = 15
	var/action_delay = 15
	var/obj/item/robot_parts/robot_component/actuator/motivator
	power_use = 5
	w_class = ITEM_SIZE_LARGE
	/// Sprite prefix in mech_parts_extra.dmi, drawn as "[single_state]_left" or "_right".
	var/single_state = "loader_arms"

/obj/item/mech_component/manipulators/Destroy()
	QDEL_NULL(motivator)
	. = ..()

/obj/item/mech_component/manipulators/examine(mob/user)
	. = ..()
	if(!paired)
		to_chat(user, SPAN_NOTICE("It fits either side of an exosuit. Aim at the arm you want when fitting it."))

/obj/item/mech_component/manipulators/show_missing_parts(mob/user)
	if(!motivator)
		to_chat(user, SPAN_WARNING("It is missing an actuator."))

/obj/item/mech_component/manipulators/ready_to_install()
	return motivator

/obj/item/mech_component/manipulators/prebuild()
	motivator = new(src)

/obj/item/mech_component/manipulators/attackby(obj/item/thing, mob/user)
	if(istype(thing,/obj/item/robot_parts/robot_component/actuator))
		if(motivator)
			to_chat(user, SPAN_WARNING("\The [src] already has an actuator installed."))
			return
		if(install_component(thing, user)) motivator = thing
	else
		return ..()

/obj/item/mech_component/manipulators/update_components()
	motivator = locate() in src

/obj/item/mech_component/manipulators/get_hardpoints()
	if(paired)
		return has_hardpoints
	switch(side)
		if(MECH_SIDE_LEFT)
			return list(HARDPOINT_LEFT_HAND)
		if(MECH_SIDE_RIGHT)
			return list(HARDPOINT_RIGHT_HAND)
	return list()

// A loose arm (no side yet) is drawn as a left arm.
/obj/item/mech_component/manipulators/get_mech_state()
	if(single_state && !paired)
		return "[single_state]_[side || MECH_SIDE_LEFT]"
	return ..()

/// TRUE if the arm can be used: working actuator and not wrecked.
/obj/item/mech_component/manipulators/proc/is_functional()
	return motivator && motivator.is_functional() && !is_wrecked()

/// TRUE if this arm works and holds the exosuit's `hardpoint` hand.
/obj/item/mech_component/manipulators/proc/covers_side(hardpoint)
	return is_functional() && (hardpoint in get_hardpoints())

/obj/item/mech_component/manipulators/get_damage_string()
	if(!motivator || !motivator.is_functional())
		return SPAN_DANGER("disabled")
	return ..()

/obj/item/mech_component/manipulators/return_diagnostics(mob/user)
	..()
	if(motivator)
		to_chat(user, SPAN_NOTICE(" Actuator Integrity: <b>[round((((motivator.max_dam - motivator.total_dam) / motivator.max_dam)) * 100)]%</b>"))
	else
		to_chat(user, SPAN_WARNING(" Actuator Missing or Non-functional."))

/**
 * Manipulators built into a chassis (see /obj/item/mech_component/chassis/var/integrated_arms_type).
 * One part for both hands, drawn as part of the chassis sprite. They can't be taken off; they come
 * and go with the chassis.
 */
/obj/item/mech_component/manipulators/integrated
	name = "integrated manipulators"
	paired = TRUE
	integrated = TRUE
	single_state = null
	power_use = 0 // The chassis's own draw covers them.

/obj/item/mech_component/manipulators/integrated/get_mech_overlay(overlay_layer = FLOAT_LAYER, state_suffix = "", painted = TRUE, broken = FALSE)
	return null

/obj/item/mech_component/manipulators/integrated/crawler
	name = "crawler claws"
	gender = PLURAL
	exosuit_desc_string = "a pair of built-in claws"
	desc = "The crawler chassis's own heavy claws."
	icon_state = "heavy_arms"
	action_delay = 15
	melee_damage = 35
	max_damage = 150
