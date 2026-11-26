/mob/living/exosuit/premade/powerloader
	name = "power loader"
	desc = "An ancient, but well-liked cargo handling exosuit."

/mob/living/exosuit/premade/powerloader/Initialize()
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/powerloader, "#ffbc37")
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/powerloader, "#ffbc37")
	if(!head)
		head = new /obj/item/mech_component/sensors/powerloader(src)
		head.color = "#ffbc37"
	if(!body)
		body = new /obj/item/mech_component/chassis/powerloader(src)
		body.color = "#ffbc37"

	. = ..()

/mob/living/exosuit/premade/powerloader/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/drill/steel(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/clamp(src), HARDPOINT_RIGHT_HAND)

/mob/living/exosuit/premade/powerloader/mechete/Initialize()
	. = ..()

	for(var/obj/item/mech_component/part in get_arm_parts())
		part.color = "#6c8aaf"
	for(var/obj/item/mech_component/part in get_leg_parts())
		part.color = "#6c8aaf"
	if (head)
		head.color = "#6c8aaf"
	if (body)
		body.color = "#6c8aaf"

/mob/living/exosuit/premade/powerloader/mechete/spawn_mech_equipment()
	install_system(new /obj/item/mech_equipment/ballistic_shield(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/mounted_system/melee/mechete(src), HARDPOINT_RIGHT_HAND)

/obj/item/mech_component/manipulators/powerloader
	name = "exosuit arm"
	exosuit_desc_string = "a heavy-duty industrial lifter"
	max_damage = 48
	power_use = 15
	single_state = "loader_arms"
	desc = "The Xion Industrial Digital Interaction Manifold lets you poke untold dangers from the relative safety of your cockpit. Fits either side of an exosuit."

/obj/item/mech_component/propulsion/powerloader
	name = "exosuit leg"
	exosuit_desc_string = "a reinforced hydraulic leg"
	desc = "Wide-set and stable but not particularly fast. Fits either side of an exosuit."
	max_damage = 40
	move_delay = 3
	turn_delay = 4
	power_use = 5
	stability = 55
	footprint = 3

/obj/item/mech_component/sensors/powerloader
	name = "exosuit sensors"
	gender = PLURAL
	exosuit_desc_string = "simple collision detection sensors"
	desc = "A primitive set of sensors designed to work in tandem with most MKI Eyeball platforms."
	max_damage = 100
	power_use = 0

/obj/item/mech_component/sensors/powerloader/prebuild()
	..()
	software = new(src)
	software.installed_software = list(MECH_SOFTWARE_UTILITY, MECH_SOFTWARE_ENGINEERING)

/obj/item/mech_component/chassis/powerloader
	name = "open exosuit chassis"
	hatch_descriptor = "roll cage"
	cockpit_side = null
	width = 2
	pilot_coverage = 40
	exosuit_desc_string = "an industrial rollcage"
	desc = "A Xion industrial brand roll cage. Technically OSHA compliant. Technically."
	max_damage = 100
	power_use = 0
	climb_time = 6

/obj/item/mech_component/chassis/powerloader/prebuild()
	. = ..()
	m_armour = new /obj/item/robot_parts/robot_component/armour/exosuit(src)

/obj/item/mech_component/chassis/powerloader/Initialize()
	pilot_positions = list(
		list(
			"[NORTH]" = list("x" = 8,  "y" = 8),
			"[SOUTH]" = list("x" = 8,  "y" = 8),
			"[EAST]"  = list("x" = 8,  "y" = 8),
			"[WEST]"  = list("x" = 8,  "y" = 8)
		),
		list(
			"[NORTH]" = list("x" = 8,  "y" = 16),
			"[SOUTH]" = list("x" = 8,  "y" = 16),
			"[EAST]"  = list("x" = 0,  "y" = 16),
			"[WEST]"  = list("x" = 16, "y" = 16)
		)
	)
	. = ..()

/mob/living/exosuit/premade/powerloader/flames_red
	name = "APLU \"Firestarter\""
	desc = "An ancient, but well-liked cargo handling exosuit. This one has cool red flames."
	decal = "flames_red"

/mob/living/exosuit/premade/powerloader/flames_blue
	name = "APLU \"Burning Chrome\""
	desc = "An ancient, but well-liked cargo handling exosuit. This one has cool blue flames."
	decal = "flames_blue"


/mob/living/exosuit/premade/firefighter
	name = "firefighting exosuit"
	desc = "A mix and match of industrial parts designed to withstand fires."

/mob/living/exosuit/premade/firefighter/New()
	if(!left_arm && !right_arm)
		install_limb_pair(/obj/item/mech_component/manipulators/powerloader, "#385b3c")
	if(!left_leg && !right_leg)
		install_limb_pair(/obj/item/mech_component/propulsion/powerloader, "#385b3c")
	if(!head)
		head = new /obj/item/mech_component/sensors/powerloader(src)
		head.color = "#385b3c"
	if(!body)
		body = new /obj/item/mech_component/chassis/heavy(src)
		body.color = "#385b3c"

	..()

	material = SSmaterials.get_material_by_name(MATERIAL_OSMIUM_CARBIDE_PLASTEEL)

/mob/living/exosuit/premade/firefighter/spawn_mech_equipment()
	..()
	install_system(new /obj/item/mech_equipment/drill/steel(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/mounted_system/extinguisher(src), HARDPOINT_RIGHT_HAND)

/obj/item/mech_component/sensors/firefighter/prebuild()
	..()
	software = new(src)
	software.installed_software = list(MECH_SOFTWARE_UTILITY, MECH_SOFTWARE_ENGINEERING)

/mob/living/exosuit/premade/powerloader/old
	name = "weathered power loader"
	desc = "An ancient, but well-liked cargo handling exosuit. The paint is starting to flake. Perhaps some maintenance is in order?"

/mob/living/exosuit/premade/powerloader/old/Initialize()
	. = ..()
	var/list/parts = get_parts()
	for(var/obj/item/mech_component/MC in parts)
		if(prob(35))
			MC.color = rgb(255,rand(188, 225),rand(55, 136))
	//Damage it
	var/obj/item/mech_component/damaged = pick(parts)
	damaged.take_brute_damage((damaged.max_damage / 4 ) * MECH_COMPONENT_DAMAGE_DAMAGED)
	if(prob(33))
		parts -= damaged
		damaged = pick(parts)
		damaged.take_brute_damage((damaged.max_damage / 4 ) * MECH_COMPONENT_DAMAGE_DAMAGED)

/mob/living/exosuit/premade/powerloader/old/spawn_mech_equipment()
	install_system(new /obj/item/mech_equipment/light(src), HARDPOINT_HEAD)
	install_system(new /obj/item/mech_equipment/clamp(src), HARDPOINT_LEFT_HAND)
	install_system(new /obj/item/mech_equipment/clamp(src), HARDPOINT_RIGHT_HAND)
