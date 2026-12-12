/mob/living/MouseDrop(atom/over)
	if(usr == src && usr != over)
		if(istype(over, /mob/living/exosuit))
			var/mob/living/exosuit/exosuit = over
			if(exosuit.body)
				if(usr.mob_size >= exosuit.body.min_pilot_size && usr.mob_size <= exosuit.body.max_pilot_size)
					if(exosuit.enter(src))
						return
				else
					to_chat(usr, SPAN_WARNING("You cannot pilot a exosuit of this size."))
					return
	return ..()

/mob/living/exosuit/MouseDrop_T(atom/dropping, mob/user)
	var/obj/machinery/portable_atmospherics/canister/C = dropping
	if(istype(C))
		body.MouseDrop_T(dropping, user)
	else . = ..()

/mob/living/exosuit/MouseDrop(mob/living/carbon/human/over_object) //going from assumption none of previous options are relevant to exosuit
	if(body)
		if(!body.MouseDrop(over_object))
			return ..()

/mob/living/exosuit/RelayMouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params, mob/user)
	if(user && (user in pilots) && user.loc == src)
		return OnMouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params, user)
	return ..()

/mob/living/exosuit/OnMouseDrag(src_object, over_object, src_location, over_location, src_control, over_control, params, mob/user)
	if(!user || incapacitated() || user.incapacitated())
		return FALSE

	if(!(user in pilots) && user != src)
		return FALSE

	// Holding the trigger: dragging moves the aim.
	if(autofire_drag(user, over_object))
		return TRUE

	//This is handled at active module level really, it is the one who has to know if it's supposed to act
	if(selected_system)
		return selected_system.MouseDragInteraction(src_object, over_object, src_location, over_location, src_control, over_control, params, user)

/datum/click_handler/default/mech/OnClick(atom/A, params)
	var/mob/living/exosuit/E = user.loc
	if(!istype(E))
		//If this happens something broke tbh
		user.RemoveClickHandler(src)
		return

	return E.ClickOn(A, params, user)

/datum/click_handler/default/mech/OnDblClick(atom/A, params)
	OnClick(A, params)

/mob/living/exosuit/allow_click_through(atom/A, params, mob/user)
	if(LAZYISIN(pilots, user) && !hatch_closed)
		return TRUE
	. = ..()

//UI distance checks
/mob/living/exosuit/contents_nano_distance(src_object, mob/living/user)
	. = ..()
	if(!hatch_closed)
		return max(shared_living_nano_distance(src_object), .) //Either visible to mech(outside) or visible to user (inside)


/// The exosuit's own click handling, after mech_controls.dm has routed the click by mouse button.
/mob/living/exosuit/proc/handle_click(atom/A, params, mob/user)

	if(!user || incapacitated() || user.incapacitated())
		return

	if(!loc) return
	var/adj = A.Adjacent(src) // Why in the fuck isn't Adjacent() commutative.

	var/modifiers = params2list(params)
	if(modifiers["shift"])
		user.examinate(A)
		return

	if(modifiers["ctrl"])
		if(selected_system)
			if(selected_system == A)
				selected_system.CtrlClick(user)
				setClickCooldown(3)
			return
	if(modifiers["alt"])
		return user.AltClickOn(A)

	if(!(user in pilots) && user != src)
		return

	if(!canClick())
		return

	// The button coming up at the end of an automatic burst.
	if(world.time <= autofire_swallow_until)
		return

	// Shoulder weapons fire along their set aim, not at the cursor.
	var/fixed_aim = FALSE
	if(uses_fixed_aim(selected_system) && A.loc != src && !istype(A, /obj/item/mech_equipment))
		var/turf/aim = get_aim_target(selected_hardpoint)
		if(aim)
			A = aim
			adj = A.Adjacent(src)
			fixed_aim = TRUE

	// Are we facing the target?
	if(!fixed_aim && A.loc != src && !(get_dir(src, A) & dir))
		return

	// Which arm does the work: the one holding the selected hand hardpoint, or the best one for a
	// punch. Shoulder, back and head systems need no arm at all.
	var/obj/item/mech_component/manipulators/using_arm = get_click_arm()
	var/needs_arm = !selected_system || (selected_hardpoint in list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND))
	if(flipped && !is_weapon_system(selected_system))
		to_chat(user, SPAN_WARNING("The arms are pinned while \the [src] is down! Only its weapons still work."))
		setClickCooldown(5)
		return
	if(needs_arm && !using_arm)
		if(!length(get_arm_parts()))
			to_chat(user, SPAN_WARNING("\The [src] has no manipulators!"))
		else if(selected_system)
			to_chat(user, SPAN_WARNING("The arm holding \the [selected_system] is not responding!"))
		else
			to_chat(user, SPAN_WARNING("Your motivators are damaged! You can't use your manipulators!"))
		setClickCooldown(using_arm ? 3 : 15)
		return
	if(selected_system && !(selected_system.equipment_flags & ME_ARM_INDEPENDENT))
		if(!get_cell(FALSE, ME_ANY_POWER)?.checked_use((using_arm ? using_arm.power_use : 0) * CELLRATE))
			to_chat(user, power == MECH_POWER_ON ? SPAN_WARNING("Error: Power levels insufficient.") :  SPAN_WARNING("\The [src] is powered off."))
			return

	// User is not necessarily the exosuit, or the same person, so update intent.
	if(user != src)
		a_intent = user.a_intent
		if(user.zone_sel)
			zone_sel.set_selected_zone(user.zone_sel.selecting)
		else
			zone_sel.set_selected_zone(BP_CHEST)
	// You may attack the target with your exosuit FIST if you're malfunctioning.
	var/atom/movable/AM = A
	var/fail_prob = (user != src && istype(AM) && AM.loc != src) ? (user.skill_check(SKILL_WEAPONS, HAS_PERK) ? 0: 15 ) : 0
	var/failed = FALSE
	if(prob(fail_prob))
		to_chat(user, SPAN_DANGER("Your incompetence leads you to target the wrong thing with the exosuit!"))
		failed = TRUE
	else if(emp_damage > EMP_ATTACK_DISRUPT && prob(emp_damage*2))
		to_chat(user, SPAN_DANGER("The wiring sparks as you attempt to control the exosuit!"))
		failed = TRUE

	if(!failed)
		if(istype(A, /obj/item/mech_equipment))
			var/obj/item/mech_equipment/cast = A
			if(cast.equipment_flags & ME_NOT_SELECTABLE)
				setClickCooldown(5)
				cast.attack_self(user)
				return
		if(selected_system)
			if(selected_system == A)
				selected_system.attack_self(user)
				setClickCooldown(5)
				return

			// Mounted non-exosuit systems have some hacky loc juggling
			// to make sure that they work.
			var/system_moved = FALSE
			var/obj/item/temp_system
			var/obj/item/mech_equipment/ME
			if(istype(selected_system, /obj/item/mech_equipment))
				ME = selected_system
				temp_system = ME.get_effective_obj()
				if(temp_system in ME)
					system_moved = 1
					temp_system.forceMove(src)
			else
				temp_system = selected_system

			// Slip up and attack yourself maybe.
			failed = FALSE
			if(prob(fail_prob))
				to_chat(user, SPAN_DANGER("You artlessly shove the exosuit controls the wrong way!"))
				failed = TRUE
			else if(emp_damage>EMP_MOVE_DISRUPT && prob(10))
				failed = TRUE

			if(failed)
				var/list/other_atoms = orange(1, A)
				A = null
				while(LAZYLEN(other_atoms))
					var/atom/picked = pick_n_take(other_atoms)
					if(istype(picked) && picked.simulated)
						A = picked
						break
				if(!A)
					A = src
				adj = A.Adjacent(src)

			var/resolved

			if(adj) resolved = temp_system.resolve_attackby(A, src, params)
			if(!resolved && A && temp_system)
				var/mob/ruser = src
				if(!system_moved) //It's more useful to pass along clicker pilot when logic is fully mechside
					ruser = user
				temp_system.afterattack(A,ruser,adj,params)
			if(system_moved) //We are using a proxy system that may not have logging like mech equipment does
				admin_attack_log(user, A, "Attacked using \a [temp_system] (MECH)", "Was attacked with \a [temp_system] (MECH)", "used \a [temp_system] (MECH) to attack")
			//Mech equipment subtypes can add further click delays
			var/extra_delay = 0
			if(!isnull(selected_system))
				ME = selected_system
				extra_delay = ME.equipment_delay
			setClickCooldown(using_arm ? using_arm.action_delay + extra_delay : 15 + extra_delay)
			if(system_moved)
				temp_system.forceMove(selected_system)
			return

	if(A == src)
		setClickCooldown(5)
		return attack_self(user)
	else if(adj && using_arm)
		INVOKE_ASYNC(src, PROC_REF(wind_up_punch), user, A, using_arm)
		return
	return

/// The arm a click works through: the arm holding the selected hand hardpoint, or for a punch the
/// best working arm. Null if that arm doesn't work.
/mob/living/exosuit/proc/get_click_arm()
	if(selected_hardpoint in list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND))
		var/obj/item/mech_component/manipulators/arm = get_arm_for_hand(selected_hardpoint)
		return arm?.is_functional() ? arm : null
	if(selected_system)
		return get_best_arm()
	// A punch: the arm the melee setting picks.
	return get_punching_arm()

/// TRUE if `system` is a weapon, which still works while the exosuit is down.
/mob/living/exosuit/proc/is_weapon_system(obj/item/mech_equipment/system)
	if(!istype(system))
		return FALSE
	return istype(system.get_effective_obj(), /obj/item/gun) || (MECH_SOFTWARE_WEAPONS in system.restricted_software)

/mob/living/exosuit/proc/set_hardpoint(hardpoint_tag)
	clear_selected_hardpoint()
	if(hardpoints[hardpoint_tag])
		// Set the new system.
		selected_system = hardpoints[hardpoint_tag]
		selected_hardpoint = hardpoint_tag
		// Mid-click (see mech_controls.dm): this is the pilot's new selection to keep afterwards.
		if(routed_clicks)
			real_selected_system = selected_system
			real_selected_hardpoint = selected_hardpoint
		return 1 // The element calling this proc will set its own icon.
	return 0

/mob/living/exosuit/proc/clear_selected_hardpoint()
	// An armed hand keeps its lit button: arming isn't selection.
	if(selected_hardpoint && !armed_hands[selected_hardpoint])
		var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[selected_hardpoint]
		if(istype(H))
			H.icon_state = "hardpoint"
	// Mid-click, the pilot's own selection goes too if that's what's being cleared.
	if(routed_clicks && real_selected_hardpoint == selected_hardpoint)
		real_selected_system = null
		real_selected_hardpoint = null
	selected_system = null
	selected_hardpoint = null

/mob/living/exosuit/proc/check_enter(mob/user)
	if(!user || user.incapacitated())
		return FALSE
	if(!user.Adjacent(src))
		return FALSE
	if(!body)
		to_chat(user, SPAN_WARNING("\The [src] has no cockpit to climb into."))
		return FALSE
	if(flipped)
		to_chat(user, SPAN_WARNING("You can't climb into \the [src] while it's lying on its [flipped]."))
		return FALSE
	if(hatch_locked)
		to_chat(user, SPAN_WARNING("The [get_hatch_name()] is locked."))
		return FALSE
	if(hatch_closed)
		to_chat(user, SPAN_WARNING("The [get_hatch_name()] is closed."))
		return FALSE
	if(LAZYLEN(pilots) >= LAZYLEN(body.pilot_positions))
		to_chat(user, SPAN_WARNING("\The [src] is occupied to capacity."))
		return FALSE
	return TRUE

/mob/living/exosuit/proc/enter(mob/user)
	if(!check_enter(user))
		return
	to_chat(user, SPAN_NOTICE("You start climbing into \the [src]..."))
	if(!body || !do_after(user, body.climb_time, bonus_percentage = 25))
		return
	if(!body)
		return
	if(!check_enter(user))
		return
	to_chat(user, SPAN_NOTICE("You climb into \the [src]."))
	user.forceMove(src)
	LAZYOR(pilots, user)
	sync_access()
	playsound(src, 'sounds/machines/windowdoor.ogg', 50, 1)
	if(user.client) user.client.screen |= hud_elements
	LAZYOR(user.additional_vision_handlers, src)
	update_pilots()
	user.PushClickHandler(/datum/click_handler/default/mech)
	var/mob/living/carbon/human/man = user
	man.reset_view(null)
	man.check_fov()
	return 1

/mob/living/exosuit/proc/sync_access()
	access_card.access = saved_access.Copy()
	if(sync_access)
		for(var/mob/pilot in pilots)
			access_card.access |= pilot.GetAccess()
			to_chat(pilot, SPAN_NOTICE("Security access permissions synchronized."))

/mob/living/exosuit/proc/eject(mob/user, silent, force)
	if(!user || !(user in src.contents))
		return
	// Out of a toppled exosuit takes a struggle, unless it's being thrown out.
	if(flipped && !force && !climb_out_toppled(user))
		return
	if(hatch_closed)
		if(hatch_locked)
			if(!silent)
				to_chat(user, SPAN_WARNING("The [get_hatch_name()] is locked."))
			return
		hud_open.toggled()
		if(!silent)
			to_chat(user, SPAN_NOTICE("You open the hatch and climb out of \the [src]."))
	else
		if(!silent)
			to_chat(user, SPAN_NOTICE("You climb out of \the [src]."))

	user.RemoveClickHandler(/datum/click_handler/default/mech)
	user.clear_alert(ALERT_CHARGE)
	user.dropInto(loc)
	LAZYREMOVE(user.additional_vision_handlers, src)
	if(user.client)
		user.client.screen -= hud_elements
		user.client.eye = user
	if(user in pilots)
		a_intent = I_HURT
		LAZYREMOVE(pilots, user)
		UNSETEMPTY(pilots)
		update_pilots()
		pilot_left(user)
	var/mob/living/carbon/human/man = user
	man.check_fov()
	return 1

/mob/living/exosuit/attackby(obj/item/thing, mob/user)

	if(user.a_intent != I_HURT && istype(thing, /obj/item/mech_equipment))
		if(hardpoints_locked)
			to_chat(user, SPAN_WARNING("Hardpoint system access is disabled."))
			return

		var/obj/item/mech_equipment/realThing = thing
		if(realThing.owner)
			return

		var/free_hardpoints = list()
		for(var/hardpoint in hardpoints)
			if(hardpoints[hardpoint] == null)
				free_hardpoints += hardpoint
		var/to_place = input("Where would you like to install it?") as null|anything in (realThing.restricted_hardpoints & free_hardpoints)
		if(!to_place)
			to_chat(user, SPAN_WARNING("There is no room to install \the [thing]."))
			return
		if(install_system(thing, to_place, user))
			return
		to_chat(user, SPAN_WARNING("\The [thing] could not be installed in that hardpoint."))
		return

	else if(user.a_intent != I_HURT && istype(thing, /obj/item/mech_component))
		try_install_part_from(thing, user)
		return

	else if(istype(thing, /obj/item/mech_ammo_box))
		try_load_ammo(thing, user)
		return

	else if(user.a_intent != I_HURT && istype(thing, /obj/item/stack/material) && try_load_bolts(thing, user))
		return

	else if(istype(thing, /obj/item/device/kit/paint))
		user.visible_message(SPAN_NOTICE("\The [user] opens \the [thing] and spends some quality time customising \the [src]."))
		var/obj/item/device/kit/paint/P = thing
		SetName(P.new_name)
		desc = P.new_desc
		for(var/obj/item/mech_component/comp in get_parts())
			comp.decal = P.new_icon
		if(P.new_icon_file)
			icon = P.new_icon_file
		queue_icon_update()
		P.use(1, user)
		return 1

	else
		if(user.a_intent != I_HURT)
			if(istype(thing, /obj/item/reagent_containers))
				var/obj/item/reagent_containers/W = thing
				if(!(HARDPOINT_POWER in hardpoints))
					to_chat(user, SPAN_WARNING("There is no engine to try refueling!"))
					return
				if(!istype(hardpoints[HARDPOINT_POWER], /obj/item/mech_equipment/engine ))
					to_chat(user, SPAN_WARNING("There is no engine to try refueling!"))
					return
				W.standard_pour_into(user, hardpoints[HARDPOINT_POWER])
				return
			if(isMultitool(thing))
				if(hardpoints_locked)
					to_chat(user, SPAN_WARNING("Hardpoint system access is disabled."))
					return

				var/list/parts = list()
				for(var/hardpoint in hardpoints)
					if(hardpoints[hardpoint])
						parts += hardpoint

				var/to_remove = input("Which component would you like to remove") as null|anything in parts

				if(remove_system(to_remove, user))
					return
				to_chat(user, SPAN_WARNING("\The [src] has no hardpoint systems to remove."))
				return
			else if(isWrench(thing))
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The securing bolts are not visible while maintenance protocols are disabled."))
					return

				visible_message(SPAN_WARNING("\The [user] begins unwrenching the securing bolts holding \the [src] together."))
				var/delay = 6 SECONDS * user.skill_delay_mult(SKILL_DEVICES)
				if(!do_after(user, delay, bonus_percentage = 25) || !maintenance_protocols)
					return
				visible_message(SPAN_NOTICE("\The [user] loosens and removes the securing bolts, dismantling \the [src]."))
				dismantle()
				return
			else if(isWelder(thing))
				var/list/damaged_parts = list()
				if(hull_brute)
					damaged_parts["hull"] = "hull"
				for(var/obj/item/mech_component/MC in get_parts())
					if(MC.brute_damage)
						damaged_parts[MC.get_side_name()] = MC
				if(!length(damaged_parts))
					return
				var/picked = input(user,"Which component would you like to fix") as null|anything in damaged_parts
				var/to_fix = damaged_parts[picked]
				if(!to_fix || !CanPhysicallyInteract(user))
					return
				if(to_fix == "hull")
					repair_hull_generic(thing, user, BRUTE)
					return
				var/obj/item/mech_component/part = to_fix
				if(!QDELETED(part) && (part in get_parts()) && part.brute_damage)
					part.repair_brute_generic(thing, user)
				return
			else if(isCoil(thing))
				var/list/damaged_parts = list()
				if(hull_burn)
					damaged_parts["hull"] = "hull"
				for(var/obj/item/mech_component/MC in get_parts())
					if(MC.burn_damage)
						damaged_parts[MC.get_side_name()] = MC
				if(!length(damaged_parts))
					return
				var/picked = input(user,"Which component would you like to fix") as null|anything in damaged_parts
				var/to_fix = damaged_parts[picked]
				if(!to_fix || !CanPhysicallyInteract(user))
					return
				if(to_fix == "hull")
					repair_hull_generic(thing, user, BURN)
					return
				var/obj/item/mech_component/part = to_fix
				if(!QDELETED(part) && (part in get_parts()) && part.burn_damage)
					part.repair_burn_generic(thing, user)
				return
			else if(isScrewdriver(thing))
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The power supply compartment remains locked while maintenance protocols are disabled."))
					return
				var/chosen_hardpoint
				if(hardpoints[HARDPOINT_POWER] && hardpoints[HARDPOINT_BACKUP_POWER])
					chosen_hardpoint = input(user, "Choose power hardpoint to interact with", "MechEngineer3000", HARDPOINT_POWER) as anything in list(HARDPOINT_POWER, HARDPOINT_BACKUP_POWER)
				else if(hardpoints[HARDPOINT_POWER])
					chosen_hardpoint = HARDPOINT_POWER
				else if(hardpoints[HARDPOINT_BACKUP_POWER])
					chosen_hardpoint = HARDPOINT_BACKUP_POWER

				if(!chosen_hardpoint)
					to_chat(user, SPAN_WARNING("There is nothing to remove with the use of a screwdriver!"))
					return
				if(!hardpoints[chosen_hardpoint])
					to_chat(user, SPAN_WARNING("There is nothing to remove with the use of a screwdriver!"))
					return

				if(!body)
					to_chat(user, SPAN_WARNING("There is no power provider here for you to remove!"))
					return
				var/delay = 2.5 SECONDS * user.skill_delay_mult(SKILL_DEVICES)
				if(!do_after(user, delay, bonus_percentage = 25) || !maintenance_protocols || !body || !hardpoints[chosen_hardpoint])
					return

				var/atom/movable/power_provider = hardpoints[chosen_hardpoint]
				if(istype(power_provider, /obj/item/mech_equipment/power_cell))
					var/obj/item/mech_equipment/power_cell/cast = power_provider
					remove_system(chosen_hardpoint, null, TRUE)
					power_provider = cast.internal_cell
					power_provider.forceMove(get_turf(src))
					cast.internal_cell = null
					qdel(cast)
				else
					remove_system(chosen_hardpoint, null, TRUE)
				user.put_in_hands(power_provider)
				to_chat(user, SPAN_NOTICE("You remove \the [power_provider] from \the [src]."))
				playsound(user.loc, 'sounds/items/Crowbar.ogg', 50, 1)
				visible_message(SPAN_NOTICE("\The [user] pries out \the [power_provider] using \the [thing]."))
				power = MECH_POWER_OFF
				return

			else if(isCrowbar(thing))
				if(flipped)
					crowbar_upright(user, thing)
					return
				if(!hatch_locked && maintenance_protocols)
					try_remove_part(user)
					return
				if(!hatch_locked)
					to_chat(user, SPAN_NOTICE("The cockpit isn't locked. There is no need for this."))
					return
				if(!body) //Error
					return
				var/delay = min(50 * user.skill_delay_mult(SKILL_DEVICES), 50 * user.skill_delay_mult(SKILL_HAULING))
				visible_message(SPAN_NOTICE("\The [user] starts forcing the \the [src]'s emergency [get_hatch_name()] release using \the [thing]."))
				if(!do_after(user, delay, src))
					return
				visible_message(SPAN_NOTICE("\The [user] forces \the [src]'s [get_hatch_name()] open using the \the [thing]."))
				playsound(user.loc, 'sounds/machines/bolts_up.ogg', 25, 1)
				hatch_locked = FALSE
				hatch_closed = FALSE
				for(var/mob/pilot in pilots)
					eject(pilot, silent = 1, force = TRUE)
				hud_open.queue_icon_update()
				queue_icon_update()
				return
			else if(istype(thing, /obj/item/cell))
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The power supply compartment remains locked while maintenance protocols are disabled."))
					return
				if(hardpoints[HARDPOINT_POWER] || !body)
					to_chat(user, SPAN_WARNING("There is already a power provider installed in there!"))
					return
				if(user.unEquip(thing))
					var/obj/item/mech_equipment/power_cell/holder = new(null)
					holder.set_power_cell(thing)
					install_system(holder, HARDPOINT_POWER, null)
					to_chat(user, SPAN_NOTICE("You install \the [thing] into \the [src]."))
					playsound(user.loc, 'sounds/items/Screwdriver.ogg', 50, 1)
					visible_message(SPAN_NOTICE("\The [user] installs \the [thing] into \the [src]."))
				return
			else if(istype(thing, /obj/item/device/robotanalyzer))
				to_chat(user, SPAN_NOTICE("Diagnostic Report for \the [src]:"))
				to_chat(user, SPAN_NOTICE("Hull Integrity: <b>[round(100 * max(0, health) / max(1, maxHealth))]%</b>"))
				for(var/obj/item/mech_component/MC in get_parts())
					MC.return_diagnostics(user)
				report_software_boards(user)
				return
	return ..()

/mob/living/exosuit/attack_hand(mob/user)
	// Drag the pilot out if possible.
	if(user.a_intent == I_HURT)
		if(!LAZYLEN(pilots))
			to_chat(user, SPAN_WARNING("There is nobody inside \the [src]."))
		else if(!hatch_closed)
			var/mob/pilot = pick(pilots)
			user.visible_message(SPAN_DANGER("\The [user] is trying to pull \the [pilot] out of \the [src]!"))
			if(do_after(user, 3 SECONDS, bonus_percentage = 25) && user.Adjacent(src) && (pilot in pilots) && !hatch_closed)
				user.visible_message(SPAN_DANGER("\The [user] drags \the [pilot] out of \the [src]!"))
				eject(pilot, silent=1, force = TRUE)
		else if(hatch_closed)
			if(MUTATION_FERAL in user.mutations)
				user.setClickCooldown(CLICK_CD_ATTACK)
				attack_generic(user, 5)
		return

	// Otherwise toggle the hatch.
	if(hud_open)
		hud_open.toggled()
	return

/mob/living/exosuit/attack_generic(mob/user, damage, attack_message = "smashes into")
	if(..())
		playsound(loc, 'sounds/effects/metal_close.ogg', 40, 1)
		playsound(loc, 'sounds/weapons/tablehit1.ogg', 40, 1)

/mob/living/exosuit/proc/attack_self(mob/user)
	return visible_message("\The [src] pokes itself.")

/mob/living/exosuit/proc/rename(mob/user)
	if(user != src && !(user in pilots))
		return
	var/new_name = sanitize(input("Enter a new exosuit designation.", "Exosuit Name") as text|null, max_length = MAX_NAME_LEN)
	if(!new_name || new_name == name || (user != src && !(user in pilots)))
		return
	SetName(new_name)
	to_chat(user, SPAN_NOTICE("You have redesignated this exosuit as \the [name]."))

/mob/living/exosuit/get_inventory_slot(obj/item/I)
	for(var/h in hardpoints)
		if(hardpoints[h] == I)
			return h
	return 0

/// Checks the mech for places to store the ore.
/mob/living/exosuit/proc/getOreCarrier()
	for(var/hardpoint in hardpoints)
		if(istype(hardpoints[hardpoint], /obj/item/mech_equipment/clamp))
			var/obj/item/mech_equipment/clamp/holder = hardpoints[hardpoint]
			var/ore_box = locate(/obj/structure/ore_box) in holder.carrying
			if(ore_box)
				return ore_box
	return null

/// Welds the hull (BRUTE) or rewires it (BURN).
/mob/living/exosuit/proc/repair_hull_generic(obj/item/tool, mob/user, damage_type)
	if(damage_type == BRUTE)
		var/obj/item/weldingtool/WT = tool
		if(!istype(WT) || !hull_brute)
			return
		if(!WT.isOn())
			to_chat(user, SPAN_WARNING("Turn \the [WT] on, first."))
			return
		if(!WT.remove_fuel((SKILL_MAX + 1) - user.get_skill_value(SKILL_CONSTRUCTION), user))
			return
		user.visible_message(SPAN_NOTICE("\The [user] begins welding the damage on \the [src]'s hull..."), SPAN_NOTICE("You begin welding the damage on \the [src]'s hull..."))
		var/repair_value = 10 * max(user.get_skill_value(SKILL_CONSTRUCTION), user.get_skill_value(SKILL_DEVICES))
		if(user.do_skilled(10, SKILL_DEVICES, src, 0.6) && hull_brute)
			repair_hull(repair_value, 0)
			to_chat(user, SPAN_NOTICE("You mend some of the damage to \the [src]'s hull."))
			playsound(user.loc, 'sounds/items/Welder.ogg', 25, 1)
		return
	var/obj/item/stack/cable_coil/CC = tool
	if(!istype(CC) || !hull_burn)
		return
	var/needed_amount = 6 - user.get_skill_value(SKILL_ELECTRICAL)
	if(CC.get_amount() < needed_amount)
		to_chat(user, SPAN_WARNING("You need at least [needed_amount] unit\s of cable to repair this section."))
		return
	user.visible_message("\The [user] begins replacing the wiring in \the [src]'s hull...")
	if(user.do_skilled(10, SKILL_DEVICES, src, 0.6) && hull_burn)
		if(QDELETED(CC) || !CC.use(needed_amount))
			return
		repair_hull(0, 25)
		to_chat(user, SPAN_NOTICE("You replace some of the wiring in \the [src]'s hull."))
		playsound(user.loc, 'sounds/items/Deconstruct.ogg', 25, 1)
