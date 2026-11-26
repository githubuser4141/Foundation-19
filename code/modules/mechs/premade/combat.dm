/mob/living/exosuit/premade/combat
	name = "combat exosuit"
	desc = "A sleek, modern combat exosuit."

/mob/living/exosuit/premade/combat/Initialize()
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/combat, COLOR_GUNMETAL)
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/combat, COLOR_GUNMETAL)
	if(!head)
		head = new /obj/item/mech_component/sensors/combat(src)
		head.color = COLOR_GUNMETAL
	if(!body)
		body = new /obj/item/mech_component/chassis/combat(src)
		body.color = COLOR_GUNMETAL

	. = ..()

/mob/living/exosuit/premade/combat/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/mounted_system/taser(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/mounted_system/taser/ion(src), HARDPOINT_RIGHT_HAND)
	install_system(new /obj/item/mech_equipment/flash(src), HARDPOINT_LEFT_SHOULDER)
	install_system(new /obj/item/mech_equipment/light(src), HARDPOINT_RIGHT_SHOULDER)

/mob/living/exosuit/premade/combat/military
	decal = "cammo1"

/mob/living/exosuit/premade/combat/military/alpine
	decal = "cammo2"

/mob/living/exosuit/premade/combat/military/Initialize()
	. = ..()
	for(var/obj/thing in get_parts())
		thing.color = COLOR_WHITE

/obj/item/mech_component/manipulators/combat
	name = "combat arm"
	exosuit_desc_string = "a flexible, advanced manipulator"
	desc = "A fast, precise manipulator built to keep a weapon on target. Fits either side of an exosuit."
	icon_state = "combat_arms"
	single_state = "combat_arm"
	max_damage = 50
	melee_damage = 30
	action_delay = 7
	power_use = 25

/obj/item/mech_component/propulsion/combat
	name = "combat leg"
	exosuit_desc_string = "a sleek hydraulic leg"
	desc = "A fast, sure-footed leg for front-line exosuits. Fits either side of an exosuit."
	icon_state = "combat_legs"
	max_damage = 55
	move_delay = 3
	turn_delay = 2
	power_use = 10
	movement_flags = PF_OMNI_STRAFE
	stability = 40
	footprint = 2

/obj/item/mech_component/sensors/combat
	name = "combat sensors"
	gender = PLURAL
	exosuit_desc_string = "high-resolution thermal sensors"
	icon_state = "combat_head"
	vision_flags = SEE_MOBS
	see_invisible = SEE_INVISIBLE_NOLIGHTING
	max_damage = 75
	power_use = 200

/obj/item/mech_component/sensors/combat/prebuild()
	..()
	software = new(src)
	software.installed_software = list(MECH_SOFTWARE_WEAPONS)

/obj/item/mech_component/chassis/combat
	name = "sealed exosuit chassis"
	hatch_descriptor = "canopy"
	pilot_coverage = 100
	exosuit_desc_string = "an armoured chassis"
	icon_state = "combat_body"
	max_damage = 200
	mech_health = 500
	power_use = 40

/obj/item/mech_component/chassis/combat/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit/combat(src)

/obj/item/mech_component/chassis/combat/Initialize()
	pilot_positions = list(
		list(
			"[NORTH]" = list("x" = 8,  "y" = 8),
			"[SOUTH]" = list("x" = 8,  "y" = 8),
			"[EAST]"  = list("x" = 4,  "y" = 8),
			"[WEST]"  = list("x" = 12, "y" = 8)
		)
	)

	. = ..()
