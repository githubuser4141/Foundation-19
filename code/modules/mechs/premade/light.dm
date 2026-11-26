/mob/living/exosuit/premade/light
	name = "light exosuit"
	desc = "A light and agile exosuit."

/mob/living/exosuit/premade/light/Initialize()
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/light, COLOR_OFF_WHITE)
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/light, COLOR_OFF_WHITE)
	if(!head)
		head = new /obj/item/mech_component/sensors/light(src)
		head.color = COLOR_OFF_WHITE
	if(!body)
		body = new /obj/item/mech_component/chassis/light(src)
		body.color = COLOR_OFF_WHITE

	. = ..()

/mob/living/exosuit/premade/light/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/catapult(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/sleeper(src), HARDPOINT_BACK)
	install_system(new /obj/item/mech_equipment/light(src), HARDPOINT_HEAD)

/obj/item/mech_component/manipulators/light
	name = "light arm"
	exosuit_desc_string = "a lightweight, segmented manipulator"
	icon_state = "light_arms"
	single_state = "light_arms"
	melee_damage = 10
	action_delay = 5
	max_damage = 25
	power_use = 5
	desc = "As flexible as it is fragile, this Vey-Med manipulator can follow a pilot's movements in close to real time. Fits either side of an exosuit."

/obj/item/mech_component/propulsion/light
	name = "light leg"
	exosuit_desc_string = "a flexible electromechanic leg"
	icon_state = "light_legs"
	move_delay = 2
	turn_delay = 3
	max_damage = 25
	power_use = 3
	desc = "This Odysseus series leg is built from lightweight flexible polymers, making it capable of handling falls from up to 120 meters in 1g environments. Provided that the exosuit lands on its feet. Fits either side of an exosuit."
	max_fall_damage = 0
	movement_flags = PF_SIDE_STRAFE
	stability = 20
	footprint = 1

/obj/item/mech_component/sensors/light
	name = "light sensors"
	gender = PLURAL
	exosuit_desc_string = "advanced sensor array"
	icon_state = "light_head"
	max_damage = 50
	vision_flags = SEE_TURFS
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	power_use = 50
	desc = "A series of high resolution optical sensors. They can overlay several images to give the pilot a sense of location even in total darkness. "

/obj/item/mech_component/sensors/light/prebuild()
	..()
	software = new(src)
	software.installed_software = list(MECH_SOFTWARE_UTILITY, MECH_SOFTWARE_MEDICAL)

/obj/item/mech_component/chassis/light
	name = "light exosuit chassis"
	width = 1
	hatch_descriptor = "canopy"
	pilot_coverage = 100
	transparent_cabin =  TRUE
	hide_pilot = TRUE //Sprite too small, legs clip through, so for now hide pilot
	exosuit_desc_string = "an open and light chassis"
	icon_state = "light_body"
	max_damage = 75
	power_use = 5
	has_hardpoints = list(HARDPOINT_BACK, HARDPOINT_LEFT_SHOULDER, HARDPOINT_POWER, HARDPOINT_BACKUP_POWER)
	desc = "The Veymed Odysseus series cockpits combine ultralight materials and clear aluminium laminates to provide an optimized cockpit experience."
	climb_time = 15

/obj/item/mech_component/chassis/light/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit/radproof(src)

/obj/item/mech_component/chassis/light/Initialize()
	pilot_positions = list(
		list(
			"[NORTH]" = list("x" = 8,  "y" = -2),
			"[SOUTH]" = list("x" = 8,  "y" = -2),
			"[EAST]"  = list("x" = 1,  "y" = -2),
			"[WEST]"  = list("x" = 9,  "y" = -2)
		)
	)
	. = ..()
