/*
 * Chassis from CEV-Eris (CC BY-SA 3.0), sprites in mech_parts_extra.dmi. Their sprites have no
 * paint masks of their own, so one is made from their bare metal (see get_mech_auto_mask()).
 */

/**
 * Crawler: CEV-Eris's "walker" chassis. A low, heavily armoured frame with its own pair of claws
 * built in, so it takes no arm parts, and no sensors either: the pilot sits out in the open and looks
 * around for themselves, fully covered from the front, a little from the sides and not at all from
 * behind. Its software comes from a control module fitted in the chassis itself.
 */
/obj/item/mech_component/chassis/crawler
	name = "crawler chassis"
	desc = "A low-slung, heavily armoured walker frame with a pair of claws built in. Very sturdy, but the pilot sits in the open and is only really covered from the front."
	icon = MECH_PARTS_EXTRA_ICON
	icon_state = "crawler_body"
	on_mech_icon = MECH_PARTS_EXTRA_ICON
	exosuit_desc_string = "a low, armoured crawler chassis"
	hatch_descriptor = "seat"
	has_hatch = FALSE
	allows_arms = FALSE
	allows_sensors = FALSE
	integrated_arms_type = /obj/item/mech_component/manipulators/integrated/crawler
	has_hardpoints = list(HARDPOINT_POWER, HARDPOINT_BACKUP_POWER)
	pilot_coverage = 30
	// Front 120, clamped to full cover; sides 45; behind nothing.
	coverage_multipliers = list(4, 1.5, 0)
	cockpit_side = null
	max_damage = 400
	mech_health = 900
	power_use = 40
	climb_time = 1 SECONDS
	width = 1 // Low to the ground: hard to tip.
	pilot_positions = list(
		list(
			"1" = list("x" = 8, "y" = 15),
			"2" = list("x" = 8, "y" = 20),
			"4" = list("x" = 0, "y" = 16),
			"8" = list("x" = 16, "y" = 16)
		)
	)

/obj/item/mech_component/chassis/crawler/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit/combat(src)
	// No sensors to hold software: the control module rides in the chassis.
	software = new(src)
	software.install_software(new /obj/item/circuitboard/exosystem/weapons(software))
	software.install_software(new /obj/item/circuitboard/exosystem/utility(software))

/**
 * Cubical: a boxy, sealed strongbox of a cockpit. Thick walls all round and a single cramped hatch:
 * slow to get into, hard to crack.
 */
/obj/item/mech_component/chassis/cubical
	name = "cubical exosuit chassis"
	desc = "A boxy, sealed cockpit built like a strongbox: thick walls on every side and one cramped hatch. Slow to climb into, hard to crack."
	icon = MECH_PARTS_EXTRA_ICON
	icon_state = "cubical_body"
	on_mech_icon = MECH_PARTS_EXTRA_ICON
	exosuit_desc_string = "a boxy, sealed chassis"
	hatch_descriptor = "hatch"
	max_damage = 250
	mech_health = 600
	power_use = 30
	climb_time = 3 SECONDS
	width = 2

/obj/item/mech_component/chassis/cubical/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit/combat(src)

/// After CEV-Eris's "Walker": the crawler chassis on heavy legs, a crossbow and a stun baton in its claws.
/mob/living/exosuit/premade/crawler
	name = "crawler exosuit"
	desc = "A low, heavily armoured walker with built-in claws. Its pilot rides in the open, covered only from the front."

/mob/living/exosuit/premade/crawler/Initialize()
	if(!body)
		body = new /obj/item/mech_component/chassis/crawler(src)
		body.color = "#5c5c4a"
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/heavy, "#5c5c4a")
	. = ..()

/mob/living/exosuit/premade/crawler/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/mounted_system/ballistic/crossbow/loaded(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/stun_baton(src), HARDPOINT_RIGHT_HAND)

/mob/living/exosuit/premade/cubical
	name = "cubical exosuit"
	desc = "A boxy, sealed exosuit built like a strongbox."

/mob/living/exosuit/premade/cubical/Initialize()
	if(!body)
		body = new /obj/item/mech_component/chassis/cubical(src)
		body.color = COLOR_GUNMETAL
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/heavy, COLOR_GUNMETAL)
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/heavy, COLOR_GUNMETAL)
	if(!head)
		head = new /obj/item/mech_component/sensors/heavy(src)
		head.color = COLOR_GUNMETAL
	. = ..()
