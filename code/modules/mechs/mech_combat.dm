/*
 * Shoulder aim and automatic fire.
 *
 * Shoulder weapons don't follow the cursor. They fire along a fixed line set on the hardpoint,
 * straight ahead by default; clicking anywhere in the world fires them along it. The pilot traverses
 * that line from the AIM button, a step at a time, up to MECH_SHOULDER_AIM_MAX either side.
 *
 * Holding the mouse button down with an automatic gun selected keeps firing at the cursor (or along
 * a shoulder's aim) at the gun's own rate until the button is let go. Dragging moves the aim.
 */

/// Furthest a shoulder weapon can be traversed either side of straight ahead, in degrees.
#define MECH_SHOULDER_AIM_MAX 80
/// Traverse step sizes for shoulder weapons, finest first, in degrees.
#define MECH_SHOULDER_AIM_STEPS list(1, 2, 5, 10, 20)

/mob/living/exosuit
	/// Hardpoint -> aim offset in degrees from straight ahead. Positive is to the exosuit's right.
	var/list/shoulder_aim = list()
	/// Degrees one traverse turns. One of MECH_SHOULDER_AIM_STEPS.
	var/aim_step = 5
	/// Pilot holding the trigger down, while automatic fire runs.
	var/mob/autofire_pilot
	/// The system and hardpoint firing automatically.
	var/obj/item/mech_equipment/autofire_system
	var/autofire_hardpoint
	var/atom/autofire_target
	var/autofire_timer
	/// TRUE once automatic fire has fired, so the click when the button comes up doesn't fire again.
	var/autofire_fired = FALSE
	/// Clicks before this time are the end of an automatic burst and are ignored.
	var/autofire_swallow_until = 0

/// TRUE if `system` fires along its hardpoint's set aim instead of at the cursor.
/mob/living/exosuit/proc/uses_fixed_aim(obj/item/mech_equipment/system)
	if(!istype(system))
		return FALSE
	var/hardpoint = get_inventory_slot(system)
	if(!(hardpoint in list(HARDPOINT_LEFT_SHOULDER, HARDPOINT_RIGHT_SHOULDER)))
		return FALSE
	return istype(system.get_effective_obj(), /obj/item/gun)

/mob/living/exosuit/proc/get_aim_offset(hardpoint)
	return shoulder_aim[hardpoint] || 0

/// A far-off turf along `hardpoint`'s aim line, never past the edge of the map.
/mob/living/exosuit/proc/get_aim_target(hardpoint)
	var/turf/here = get_turf(src)
	if(!here)
		return null
	var/angle = dir2angle(dir) + get_aim_offset(hardpoint)
	var/step_x = sin(angle)
	var/step_y = cos(angle)
	var/range = 30
	if(step_x > 0.001)
		range = min(range, (world.maxx - here.x) / step_x)
	else if(step_x < -0.001)
		range = min(range, (here.x - 1) / -step_x)
	if(step_y > 0.001)
		range = min(range, (world.maxy - here.y) / step_y)
	else if(step_y < -0.001)
		range = min(range, (here.y - 1) / -step_y)
	range = max(range, 1)
	return locate(clamp(here.x + round(step_x * range), 1, world.maxx), clamp(here.y + round(step_y * range), 1, world.maxy), here.z)

/// Aim as text, for the HUD: "AHEAD", "20° R", "40° L".
/mob/living/exosuit/proc/get_aim_text(hardpoint)
	var/offset = get_aim_offset(hardpoint)
	if(!offset)
		return "AHEAD"
	return "[abs(offset)]° [offset > 0 ? "R" : "L"]"

/// Points `hardpoint`'s aim at `new_offset` degrees. Returns TRUE if it moved.
/mob/living/exosuit/proc/set_aim(hardpoint, new_offset, mob/user)
	new_offset = clamp(new_offset, -MECH_SHOULDER_AIM_MAX, MECH_SHOULDER_AIM_MAX)
	if(new_offset == get_aim_offset(hardpoint))
		to_chat(user, SPAN_WARNING(new_offset ? "The [hardpoint] is at its limit." : "The [hardpoint] already aims straight ahead."))
		return FALSE
	if(power != MECH_POWER_ON)
		to_chat(user, SPAN_WARNING("\The [src] is powered off."))
		return FALSE
	shoulder_aim[hardpoint] = new_offset
	playsound(src, 'sounds/mecha/mechmove01.ogg', 25, TRUE)
	return TRUE

/**
 * Aim menu for the selected shoulder hardpoint. Stays open between adjustments until the pilot
 * closes it. "finer" and "coarser" change how far one traverse turns.
 */
/mob/living/exosuit/proc/open_aim_menu(mob/user)
	var/hardpoint = selected_hardpoint
	if(!uses_fixed_aim(selected_system))
		to_chat(user, SPAN_WARNING("Select a weapon on a shoulder hardpoint to aim it."))
		return
	var/obj/item/mech_equipment/system = selected_system
	while(TRUE)
		if(selected_system != system || !(user in pilots) || user.incapacitated())
			return
		var/left_label = "left [aim_step]°"
		var/right_label = "right [aim_step]°"
		var/picked = input(user, "[capitalize(hardpoint)] aim: [get_aim_text(hardpoint)]. Step: [aim_step]°.", "Shoulder aim") as null|anything in list(left_label, right_label, "centre", "finer", "coarser")
		if(!picked || selected_system != system || !(user in pilots))
			return
		switch(picked)
			if("centre")
				set_aim(hardpoint, 0, user)
			if("finer", "coarser")
				var/list/steps = MECH_SHOULDER_AIM_STEPS
				aim_step = steps[clamp(steps.Find(aim_step) + (picked == "finer" ? -1 : 1), 1, length(steps))]
			else
				set_aim(hardpoint, get_aim_offset(hardpoint) + (picked == left_label ? -aim_step : aim_step), user)
		handle_hud_icons()

/*
 * Automatic fire.
 */

/// The automatic gun `system` holds, or null.
/mob/living/exosuit/proc/get_autofire_gun(obj/item/mech_equipment/system)
	var/obj/item/mech_equipment/mounted_system/M = system
	if(!istype(M) || !(M in hardpoints_list()))
		return null
	var/obj/item/gun/G = M.holding
	if(!istype(G) || !G.autofire_enabled)
		return null
	return G

/// TRUE if `user` can fire `system` on `hardpoint` right now.
/mob/living/exosuit/proc/can_fire_system(mob/user, obj/item/mech_equipment/system, hardpoint)
	if(!(user in pilots) || user.incapacitated() || incapacitated())
		return FALSE
	if(power != MECH_POWER_ON || !get_cell(FALSE, ME_ANY_POWER))
		return FALSE
	if(flipped && !is_weapon_system(system))
		return FALSE
	if(is_hand_hardpoint(hardpoint))
		var/obj/item/mech_component/manipulators/arm = get_arm_for_hand(hardpoint)
		if(!arm?.is_functional())
			return FALSE
	if(emp_damage > EMP_ATTACK_DISRUPT && prob(emp_damage))
		return FALSE
	return TRUE

/mob/living/exosuit/proc/pilot_mouse_down(mob/user, atom/object, params)
	if(!(user in pilots))
		return
	var/list/modifiers = params2list(params)
	if(modifiers["shift"] || modifiers["ctrl"] || modifiers["alt"] || modifiers["middle"])
		return
	if(!istype(object) || istype(object, /atom/movable/screen) || !(isturf(object) || isturf(object.loc)))
		return
	var/list/use = get_click_system(!!modifiers["right"])
	var/obj/item/gun/G = get_autofire_gun(use[1])
	if(!G)
		return
	stop_autofire()
	autofire_system = use[1]
	autofire_hardpoint = use[2]
	autofire_pilot = user
	autofire_target = object
	autofire_fired = FALSE
	autofire_timer = addtimer(CALLBACK(src, PROC_REF(autofire_step)), max(1, G.burst_delay), TIMER_STOPPABLE | TIMER_LOOP)

/mob/living/exosuit/proc/pilot_mouse_up(mob/user)
	if(user != autofire_pilot)
		return
	if(autofire_fired)
		autofire_swallow_until = world.time + 1
	stop_autofire()

/mob/living/exosuit/proc/stop_autofire()
	if(autofire_timer)
		deltimer(autofire_timer)
	autofire_timer = null
	autofire_pilot = null
	autofire_target = null
	autofire_system = null
	autofire_hardpoint = null

/mob/living/exosuit/proc/autofire_step()
	var/obj/item/gun/G = get_autofire_gun(autofire_system)
	// A pilot who has lost the window (or the mouse-up) can't still be holding the trigger.
	if(!G || QDELETED(autofire_pilot) || !autofire_pilot.client || !can_fire_system(autofire_pilot, autofire_system, autofire_hardpoint))
		stop_autofire()
		return
	if(!G.can_autofire())
		return
	var/atom/target = autofire_target
	if(uses_fixed_aim(autofire_system))
		target = get_aim_target(autofire_hardpoint)
	else
		if(QDELETED(target) || get_dist(src, target) > world.view + 2)
			stop_autofire()
			return
		// Only at what's in front.
		if(get_turf(target) == get_turf(src) || !(get_dir(src, target) & dir))
			return
	if(!target)
		return
	// Out of rounds and nothing to reload from: let go of the trigger.
	var/obj/item/gun/mech_ballistic/ballistic = G
	if(istype(ballistic) && ballistic.rounds <= 0 && (ballistic.reserve <= 0 || !auto_reload))
		G.handle_click_empty(autofire_pilot)
		stop_autofire()
		return
	autofire_fired = TRUE
	G.Fire(target, src, null, (get_dist(target, src) <= 1), FALSE, FALSE)

/// While `user` holds the trigger, dragging moves the aim. Returns TRUE if it did.
/mob/living/exosuit/proc/autofire_drag(mob/user, atom/over)
	if(!autofire_timer || user != autofire_pilot)
		return FALSE
	if(istype(over) && !istype(over, /atom/movable/screen) && (isturf(over) || isturf(over.loc)))
		autofire_target = over
	return TRUE

/atom/movable/screen/exosuit/aim
	name = "shoulder aim"
	icon_state = "small"
	maptext = "<span style=\"font-family: 'Small Fonts'; -dm-text-outline: 1 black; font-size: 5px;\">AIM</span>"
	maptext_x = 10
	maptext_y = 13
	height = 12

/atom/movable/screen/exosuit/aim/Click()
	if(..())
		owner.open_aim_menu(usr)

#undef MECH_SHOULDER_AIM_MAX
#undef MECH_SHOULDER_AIM_STEPS
