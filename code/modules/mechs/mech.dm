

// Big stompy robots.
/mob/living/exosuit
	name = "exosuit"
	desc = "A powerful machine piloted from a cockpit, but worn like a suit of armour."
	density =  TRUE
	opacity =  TRUE
	anchored = TRUE
	default_pixel_x = -8
	default_pixel_y = 0
	status_flags = PASSEMOTES
	a_intent = I_HURT
	mob_size = MOB_LARGE

	meat_type = null
	meat_amount = 0
	skin_material = null
	skin_amount = 0
	bone_material = null
	bone_amount = 0

	mob_bump_flag = HEAVY

	can_be_buckled = FALSE

	var/emp_damage = 0

	var/obj/item/device/radio/exosuit/radio

	var/wreckage_path = /obj/structure/mech_wreckage

	// Access updating/container.
	var/obj/item/card/id/access_card
	var/list/saved_access = list()
	var/sync_access = 1

	// Mob currently piloting the exosuit.
	var/list/pilots
	var/list/pilot_overlays

	// Visible external components. Arms and legs go on a left and a right side; a pair (quadlegs,
	// tracks, built-in claws) is in both.
	var/obj/item/mech_component/manipulators/left_arm
	var/obj/item/mech_component/manipulators/right_arm
	var/obj/item/mech_component/propulsion/left_leg
	var/obj/item/mech_component/propulsion/right_leg
	var/obj/item/mech_component/sensors/head
	var/obj/item/mech_component/chassis/body

	// Invisible components.
	var/datum/effect/effect/system/spark_spread/sparks

	// Equipment tracking vars.
	var/obj/item/mech_equipment/selected_system
	var/selected_hardpoint
	var/list/hardpoints = list()
	var/hardpoints_locked
	var/maintenance_protocols

	// Material
	var/material/material

	// Cockpit access vars.
	var/hatch_closed = FALSE
	var/hatch_locked = FALSE

	//Air!
	var/use_air      = FALSE

	// Interface stuff.
	var/list/hud_elements = list()
	var/list/hardpoint_hud_elements = list()
	var/atom/movable/screen/exosuit/health/hud_health
	var/atom/movable/screen/exosuit/toggle/hatch_open/hud_open
	var/atom/movable/screen/exosuit/power/hud_power
	var/atom/movable/screen/exosuit/toggle/camera/hud_camera
	var/atom/movable/screen/exosuit/toggle/strafe/strafing
	//POWER
	var/power = MECH_POWER_OFF
	// Mech flags
	var/mech_flags = 0

	roundstart_traits = list(TRAIT_ADVANCED_TOOL_USER)

/mob/living/exosuit/MayZoom()
	if(head?.vision_flags)
		return FALSE
	return TRUE

/mob/living/exosuit/is_flooded(lying_mob, absolute)
	. = (body && body.is_enclosed() && hatch_closed) ? FALSE : ..()

/mob/living/exosuit/Initialize(mapload, obj/structure/heavy_vehicle_frame/source_frame)
	. = ..()

	if(!access_card) access_card = new (src)

	pixel_x = default_pixel_x
	pixel_y = default_pixel_y
	sparks = new(src)

	// Grab all the supplied components.
	if(source_frame)
		if(source_frame.set_name)
			name = source_frame.set_name
		if(source_frame.body)
			install_part(source_frame.body)
		for(var/obj/item/mech_component/part in source_frame.get_parts())
			if(part != source_frame.body)
				install_part(part, side = part.side)
		source_frame.clear_parts()
		if(source_frame.material)
			material = source_frame.material
	else if(body && body.integrated_arms_type && !left_arm && !right_arm)
		install_part(new body.integrated_arms_type(src), prebuild = TRUE)

	updatehealth()

	// Generate hardpoint list.
	refresh_hardpoints(FALSE)
	update_exosuit_desc()

	// The radio only works while the sensors' radio does; see Life().
	radio = new(src)

	// Create HUD.
	InitializeHud()

	// Build icon.
	queue_icon_update()

/mob/living/exosuit/Destroy()

	selected_system = null

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot && pilot.client)
			pilot.client.screen -= hud_elements
			pilot.client.images -= hud_elements
		pilot.forceMove(get_turf(src))
	pilots = null

	hud_health = null
	hud_open = null
	hud_power = null
	hud_camera = null

	for(var/thing in hud_elements)
		qdel(thing)
	hud_elements.Cut()

	for(var/hardpoint in hardpoints)
		qdel(hardpoints[hardpoint])
	hardpoints.Cut()

	QDEL_NULL(access_card)
	for(var/obj/item/mech_component/part in get_parts())
		qdel(part)
	left_arm = null
	right_arm = null
	left_leg = null
	right_leg = null
	head = null
	body = null

	for(var/hardpoint in hardpoint_hud_elements)
		var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[hardpoint]
		H.owner = null
		H.holding = null
		qdel(H)
	hardpoint_hud_elements.Cut()

	. = ..()

/mob/living/exosuit/examine(mob/user)
	. = ..()
	if(LAZYLEN(pilots) && (!hatch_closed || body.pilot_coverage < 100 || body.transparent_cabin))
		to_chat(user, "It is being piloted by [english_list(pilots, nothing_text = "nobody")].")
	if(body && LAZYLEN(body.pilot_positions))
		to_chat(user, "It can seat [body.pilot_positions.len] pilot\s total.")
	if(hardpoints.len)
		to_chat(user, "It has the following hardpoints:")
		for(var/hardpoint in hardpoints)
			var/obj/item/I = hardpoints[hardpoint]
			to_chat(user, "- [hardpoint]: [istype(I) ? "[I]" : "nothing"].")
	else
		to_chat(user, "It has no visible hardpoints.")

	to_chat(user, "Its hull is [get_hull_damage_string()].")
	for(var/obj/item/mech_component/thing in get_parts())
		var/damage_string = thing.get_damage_string()
		to_chat(user, "Its [thing.get_side_name()] [thing.gender == PLURAL ? "are" : "is"] [damage_string].")
	for(var/missing in get_missing_part_names())
		to_chat(user, SPAN_WARNING("It has no [missing]."))

	to_chat(user, "It menaces with reinforcements of [material].")

/mob/living/exosuit/return_air()
	return (body && body.is_enclosed() && hatch_closed && body.cockpit) ? body.cockpit : loc.return_air()

/mob/living/exosuit/GetIdCard()
	return access_card

/mob/living/exosuit/setDir()
	. = ..()
	if(.)
		update_pilots()

/mob/living/exosuit/proc/toggle_power(mob/user, time_override = 1.5 SECONDS)
	if(power == MECH_POWER_TRANSITION)
		if(user)
			to_chat(user, SPAN_NOTICE("Power transition in progress. Please wait."))
	else if(power == MECH_POWER_ON) //Turning it off is instant
		playsound(src, 'sounds/mecha/mech-shutdown.ogg', 100, 0)
		power = MECH_POWER_OFF
	else if(get_cell(TRUE, ME_ANY_POWER))
		//Start power up sequence
		power = MECH_POWER_TRANSITION
		playsound(src, 'sounds/mecha/powerup.ogg', 50, 0)
		if(user)
			if(time_override == 0)
				playsound(src, 'sounds/mecha/nominal.ogg', 50, 0)
				power = MECH_POWER_ON
			else if(user.do_skilled(time_override, SKILL_ELECTRICAL, src, 0.5) && power == MECH_POWER_TRANSITION)
				playsound(src, 'sounds/mecha/nominal.ogg', 50, 0)
				power = MECH_POWER_ON
			else
				to_chat(user, SPAN_WARNING("You abort the powerup sequence."))
				power = MECH_POWER_OFF
	else if(user)
		to_chat(user, SPAN_WARNING("Error: No power provider was detected."))

