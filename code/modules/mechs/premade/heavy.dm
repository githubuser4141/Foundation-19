/mob/living/exosuit/premade/heavy
	name = "Heavy exosuit"
	desc = "A heavily armored combat exosuit."

/mob/living/exosuit/premade/heavy/Initialize()
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/heavy, COLOR_TITANIUM)
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/heavy, COLOR_TITANIUM)
	if(!head)
		head = new /obj/item/mech_component/sensors/heavy(src)
		head.color = COLOR_TITANIUM
	if(!body)
		body = new /obj/item/mech_component/chassis/heavy(src)
		body.color = COLOR_TITANIUM

	. = ..()

/mob/living/exosuit/premade/heavy/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/mounted_system/taser/laser(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/mounted_system/taser/ion(src), HARDPOINT_RIGHT_HAND)
	install_system(new /obj/item/mech_equipment/shields(src), HARDPOINT_BACK)

/obj/item/mech_component/manipulators/heavy
	name = "heavy arm"
	exosuit_desc_string = "a super-heavy reinforced manipulator"
	icon_state = "heavy_arms"
	single_state = "heavy_arms"
	desc = "Designed to function where any other piece of equipment would have long fallen apart, the Hephaestus Superheavy Lifter series can take a beating and excel at delivering it. Fits either side of an exosuit."
	melee_damage = 50
	action_delay = 15
	max_damage = 100
	power_use = 30

/obj/item/mech_component/propulsion/heavy
	name = "heavy leg"
	exosuit_desc_string = "a heavy hydraulic leg"
	desc = "Oversized actuators struggle to move this armoured leg. Fits either side of an exosuit."
	icon_state = "heavy_legs"
	move_delay = 5
	turn_delay = 5
	max_damage = 125
	power_use = 50
	stability = 60
	footprint = 2

/obj/item/mech_component/sensors/heavy
	name = "heavy sensors"
	exosuit_desc_string = "a reinforced monoeye"
	desc = "A solitary sensor moves inside a recessed slit in the armour plates."
	icon_state = "heavy_head"
	max_damage = 175
	power_use = 50

/obj/item/mech_component/sensors/heavy/prebuild()
	..()
	software = new(src)
	software.installed_software = list(MECH_SOFTWARE_WEAPONS)

/obj/item/mech_component/chassis/heavy
	name = "reinforced exosuit chassis"
	width = 3
	hatch_descriptor = "hatch"
	desc = "The HI-Koloss chassis is a veritable juggernaut, capable of protecting a pilot even in the most hostile of environments. It handles like a battlecruiser, however."
	pilot_coverage = 100
	exosuit_desc_string = "a heavily armoured chassis"
	icon_state = "heavy_body"
	max_damage = 300
	mech_health = 700
	power_use = 50
	has_hardpoints = list(HARDPOINT_BACK, HARDPOINT_POWER, HARDPOINT_BACKUP_POWER)

/obj/item/mech_component/chassis/heavy/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit/combat(src)

/mob/living/exosuit/premade/heavy/merc/Initialize()
	. = ..()
	for(var/obj/item/mech_component/part in get_arm_parts())
		part.color = COLOR_RED
	for(var/obj/item/mech_component/part in get_leg_parts())
		part.color = COLOR_RED
	if(head)
		head.color = COLOR_RED
	if(body)
		body.color = COLOR_DARK_GUNMETAL

/mob/living/exosuit/premade/heavy/merc/spawn_mech_equipment()
	install_system(new /obj/item/mech_equipment/mounted_system/taser(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/mounted_system/taser/laser(src), HARDPOINT_RIGHT_HAND)
	install_system(new /obj/item/mech_equipment/shields(src), HARDPOINT_BACK)
