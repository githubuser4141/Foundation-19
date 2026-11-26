/mob/living/exosuit/proc/dismantle()

	playsound(src.loc, 'sounds/items/Deconstruct.ogg', 50, 1)
	var/obj/structure/heavy_vehicle_frame/frame = new(get_turf(src))
	for(var/hardpoint in hardpoints)
		remove_system(hardpoint, force = 1)
	hardpoints.Cut()

	// Built-in parts are rebuilt when the chassis is next fitted.
	for(var/obj/item/mech_component/part in get_parts())
		if(part.integrated)
			clear_part_ref(part)
			qdel(part)
	for(var/obj/item/mech_component/part in get_parts())
		frame.take_part(part, part.side)
	left_arm = null
	right_arm = null
	left_leg = null
	right_leg = null
	body = null
	head = null

	frame.is_wired = FRAME_WIRED_ADJUSTED
	frame.is_reinforced = FRAME_REINFORCED_WELDED
	frame.set_name = name
	frame.name = "frame of \the [frame.set_name]"
	frame.material = material
	frame.queue_icon_update()

	qdel(src)

/mob/living/exosuit/proc/forget_module(module_to_forget)
	//Realistically a module disappearing without being uninstalled is wrong and a bug or adminbus
	var/target = null
	for(var/hardpoint in hardpoints)
		if(hardpoints[hardpoint]== module_to_forget)
			target = hardpoint
			break

	if(target in hardpoints)
		hardpoints[target] = null

	if(target == selected_hardpoint)
		clear_selected_hardpoint()

	UnregisterSignal(module_to_forget, COMSIG_PARENT_QDELETING)

	var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[target]
	if(H)
		H.holding = null

	hud_elements -= module_to_forget
	refresh_hud()
	queue_icon_update()

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot && pilot.client)
			pilot.client.screen -= module_to_forget

/mob/living/exosuit/proc/install_system(obj/item/system, system_hardpoint, mob/user)
	if(hardpoints_locked || !(system_hardpoint in hardpoints) || hardpoints[system_hardpoint])
		return FALSE

	var/obj/item/mech_equipment/ME = system
	if(istype(ME))
		if(ME.restricted_hardpoints && !(system_hardpoint in ME.restricted_hardpoints))
			return FALSE
		if(ME.restricted_software)
			var/list/software = get_software()
			var/found
			for(var/program in ME.restricted_software)
				if(program in software)
					found = TRUE
					break
			if(!found)
				return FALSE
	else
		return FALSE

	if(user)
		var/delay = 4 SECONDS * user.skill_delay_mult(SKILL_DEVICES)
		if(delay > 0)
			user.visible_message(
				SPAN_NOTICE("\The [user] begins trying to install \the [system] into \the [src]."),
				SPAN_NOTICE("You begin trying to install \the [system] into \the [src].")
			)
			if(!do_after(user, delay, src, bonus_percentage = 25) || user.get_active_hand() != system)
				return FALSE

		if(user.unEquip(system))
			to_chat(user, SPAN_NOTICE("You install \the [system] in \the [src]'s [system_hardpoint]."))
			playsound(user.loc, 'sounds/items/Screwdriver.ogg', 100, 1)
		else
			return FALSE

	RegisterSignal(system, COMSIG_PARENT_QDELETING, PROC_REF(forget_module))

	system.forceMove(src)
	hardpoints[system_hardpoint] = system
	ME.installed(src)

	var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[system_hardpoint]
	if(H)
		H.holding = system
		system.screen_loc = H.screen_loc
	system.hud_layerise()

	hud_elements |= system
	refresh_hud()
	queue_icon_update()

	return TRUE

/mob/living/exosuit/proc/remove_system(system_hardpoint, mob/user, force)

	if((hardpoints_locked && !force) || !hardpoints[system_hardpoint])
		return 0

	var/obj/item/system = hardpoints[system_hardpoint]
	if(user)
		var/delay = 30 * user.skill_delay_mult(SKILL_DEVICES)
		if(delay > 0)
			user.visible_message(SPAN_NOTICE("\The [user] begins trying to remove \the [system] from \the [src]."))
			if(!do_after(user, delay, src) || hardpoints[system_hardpoint] != system)
				return FALSE

	hardpoints[system_hardpoint] = null

	if(system_hardpoint == selected_hardpoint)
		clear_selected_hardpoint()

	var/obj/item/mech_equipment/ME = system
	if(istype(ME))
		ME.uninstalled()
	system.forceMove(get_turf(src))
	system.screen_loc = null
	system.layer = initial(system.layer)
	UnregisterSignal(system, COMSIG_PARENT_QDELETING)

	var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[system_hardpoint]
	if(H)
		H.holding = null

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot && pilot.client)
			pilot.client.screen -= system

	hud_elements -= system
	refresh_hud()
	queue_icon_update()

	if(user)
		system.forceMove(get_turf(user))
		user.put_in_hands(system)
		to_chat(user, SPAN_NOTICE("You remove \the [system] from \the [src]'s [system_hardpoint]."))
		playsound(user.loc, 'sounds/items/Screwdriver.ogg', 100, 1)

	return 1
