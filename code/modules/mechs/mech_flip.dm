/*
 * Toppling. An exosuit can fall over: stumbling on damaged legs, slipping on wet floor, catching a
 * foot on stairs or broken flooring, landing from a fall, losing a leg, or in an explosion.
 *
 * How likely it is depends on stability: the legs' own stability, plus a bonus or penalty for how
 * the legs' footprint compares with the chassis width (wide legs under a narrow chassis are steady,
 * a wide chassis on narrow legs is not).
 *
 * The exosuit falls onto its front, back, or a side. A working arm catches it, so it never lands on
 * a side that has one. Equipment on the back props it up, so it rarely falls backwards.
 *
 * A toppled exosuit can't move or turn, and can only use its weapons. It can't get itself up:
 * someone outside has to lever it upright with a crowbar, or another exosuit pulls it up with a
 * clamp (much faster).
 *
 * Pilots: a locked, sealed cockpit keeps them in. Otherwise they might be fine, might fall out, or
 * might fall out and have the exosuit land on them. Getting out of an exosuit lying on its cockpit
 * side is a long struggle.
 */

/mob/living/exosuit
	/// Side the exosuit is lying on (MECH_FLIP_*), or null when upright.
	var/flipped
	/// Map direction the exosuit fell towards.
	var/flip_dir

/// Percent chance the exosuit stays upright when something tries to topple it.
/mob/living/exosuit/proc/get_stability()
	var/list/leg_parts = get_leg_parts()
	// No legs: it sits flat on the ground and won't go over easily.
	if(!length(leg_parts))
		return MECH_MAX_STABILITY
	// Mismatched legs are only as steady as the less steady one.
	var/stability = INFINITY
	var/footprint = INFINITY
	for(var/obj/item/mech_component/propulsion/leg in leg_parts)
		stability = min(stability, leg.stability)
		footprint = min(footprint, leg.footprint)
	switch(get_working_leg_sides())
		if(0)
			return 5
		if(1) // Hopping on one leg.
			stability /= 3
			footprint = 1
	var/width = body ? body.width : 1
	return clamp(stability + (footprint - width) * MECH_STABILITY_PER_WIDTH, 0, MECH_MAX_STABILITY)

/**
 * Something tries to topple the exosuit.
 *
 * Arguments:
 * * chance - percent chance to topple before stability.
 * * cause - what did it, for messages and logs ("stumbles", "slips"...).
 * * likely_side - MECH_FLIP_* side it most likely falls to, or null.
 * Returns TRUE if the exosuit fell.
 */
/mob/living/exosuit/proc/try_topple(chance, cause, likely_side)
	if(flipped || chance <= 0 || QDELETED(src) || stat == DEAD)
		return FALSE
	if(!prob(chance * (100 - get_stability()) / 100))
		return FALSE
	fall_over(pick_fall_side(likely_side), cause)
	return TRUE

/// Picks the side the exosuit falls on.
/mob/living/exosuit/proc/pick_fall_side(likely_side)
	var/list/weights = list(MECH_FLIP_FRONT = 40, MECH_FLIP_BACK = 30, MECH_FLIP_LEFT = 15, MECH_FLIP_RIGHT = 15)
	if(likely_side)
		weights[likely_side] *= 3
	// A working arm catches the exosuit before it lands on that side.
	if(left_arm?.covers_side(HARDPOINT_LEFT_HAND))
		weights -= MECH_FLIP_LEFT
	if(right_arm?.covers_side(HARDPOINT_RIGHT_HAND))
		weights -= MECH_FLIP_RIGHT
	// Equipment on the back props it up.
	if(hardpoints[HARDPOINT_BACK])
		weights[MECH_FLIP_BACK] = round(weights[MECH_FLIP_BACK] / 4)
	return pickweight(weights) || MECH_FLIP_FRONT

/// Map direction of `side` for an exosuit facing `facing`.
/proc/mech_flip_side_to_dir(side, facing)
	switch(side)
		if(MECH_FLIP_BACK)
			return turn(facing, 180)
		if(MECH_FLIP_LEFT)
			return turn(facing, 90)
		if(MECH_FLIP_RIGHT)
			return turn(facing, -90)
	return facing

/// Knocks the exosuit over onto `side`.
/mob/living/exosuit/proc/fall_over(side, cause = "topples")
	if(flipped)
		return FALSE
	flipped = side
	flip_dir = mech_flip_side_to_dir(side, dir)
	visible_message(SPAN_DANGER("\The [src] [cause] and crashes down onto its [side]!"), SPAN_WARNING("You hear a tremendous crash of metal."))
	playsound(src, 'sounds/effects/bang.ogg', 70, TRUE)
	playsound(src, 'sounds/effects/meteorimpact.ogg', 40, TRUE)
	for(var/mob/living/viewer in viewers(3, src))
		if(!(viewer in pilots))
			shake_camera(viewer, 2, 1)
	log_game("[src] ([x],[y],[z]) toppled onto its [side] ([cause]).")
	update_flip_transform()
	apply_damage(rand(10, 20), BRUTE, BP_CHEST)
	if(QDELETED(src) || stat == DEAD)
		return TRUE
	for(var/mob/living/pilot in pilots?.Copy())
		pilot_falls(pilot, side)
	return TRUE

/// Sets the exosuit back on its feet.
/mob/living/exosuit/proc/set_upright(mob/user)
	if(!flipped)
		return FALSE
	flipped = null
	flip_dir = null
	update_flip_transform()
	playsound(src, 'sounds/mecha/hydraulic.ogg', 50, TRUE)
	var/step_sound = get_step_sound()
	if(step_sound)
		playsound(src, step_sound, 50, TRUE)
	if(user)
		log_game("[key_name(user)] set [src] ([x],[y],[z]) upright.")
	for(var/mob/pilot in pilots)
		to_chat(pilot, SPAN_NOTICE("The exosuit is upright again."))
	return TRUE

/// Rotates the sprite to match `flip_dir`.
/mob/living/exosuit/proc/update_flip_transform(animated = TRUE)
	var/matrix/lying = matrix()
	if(flipped)
		switch(flip_dir)
			if(EAST)
				lying.Turn(90)
				lying.Translate(0, -8)
			if(WEST)
				lying.Turn(-90)
				lying.Translate(0, -8)
			if(SOUTH)
				// Face down towards the viewer: foreshortened.
				lying.Scale(1, 0.55)
				lying.Translate(0, -10)
			else
				// Lying away from the viewer: upside down and foreshortened.
				lying.Scale(1, -0.55)
				lying.Translate(0, -6)
	if(!animated)
		if(!flipped && transform == lying)
			return
		transform = lying
		return
	animate(src, transform = lying, time = flipped ? 0.3 SECONDS : 0.6 SECONDS, easing = flipped ? (BOUNCE_EASING | EASE_OUT) : SINE_EASING)

/**
 * What happens to a pilot when the exosuit topples. With a locked, sealed cockpit, nothing much.
 * Otherwise: nothing, falling out (minor injuries), or falling out and being landed on.
 */
/mob/living/exosuit/proc/pilot_falls(mob/living/pilot, side)
	shake_camera(pilot, 4, 3)
	if(issilicon(pilot) || isbrain(pilot))
		return
	var/open_cockpit = !body || !body.is_enclosed() || !hatch_closed
	if(!open_cockpit && hatch_locked)
		to_chat(pilot, SPAN_WARNING("You're thrown against your harness as \the [src] goes down!"))
		return
	var/list/outcomes = list("none" = 50, "thrown" = 35, "crushed" = 15)
	// Falling onto the cockpit side, anyone spilling out ends up underneath.
	if(!body?.cockpit_side || side == body.cockpit_side)
		outcomes = list("none" = 50, "thrown" = 15, "crushed" = 35)
	switch(pickweight(outcomes))
		if("none")
			to_chat(pilot, SPAN_WARNING("You're thrown about the [get_hatch_name()] as \the [src] goes down, but stay put."))
		if("thrown")
			throw_out_pilot(pilot)
			pilot.visible_message(SPAN_DANGER("\The [pilot] tumbles out of \the [src]!"), SPAN_DANGER("You tumble out of \the [src]!"))
			pilot.apply_damage(rand(5, 10), BRUTE)
			pilot.Weaken(2)
		if("crushed")
			throw_out_pilot(pilot)
			crush_pilot(pilot)

/// Drops a pilot out of the cockpit, away from the way the exosuit fell.
/mob/living/exosuit/proc/throw_out_pilot(mob/living/pilot)
	var/was_locked = hatch_locked
	hatch_locked = FALSE
	eject(pilot, TRUE, TRUE)
	hatch_locked = was_locked
	if(!isturf(loc) || pilot.loc != loc)
		return
	var/turf/landing = get_step(src, turn(flip_dir, 180))
	if(landing && !landing.density && landing.Enter(pilot, loc))
		pilot.forceMove(landing)

/// The exosuit lands on `pilot`: heavy damage to the chest or a limb, never the head.
/mob/living/exosuit/proc/crush_pilot(mob/living/pilot)
	var/zone = pick(BP_CHEST, BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG)
	var/zone_name = parse_zone(zone)
	pilot.visible_message(SPAN_DANGER("\The [pilot] spills out of \the [src], and it lands on [pilot.p_their()] [zone_name]!"), SPAN_DANGER("You spill out of \the [src], and it comes down on your [zone_name]!"))
	playsound(src, 'sounds/effects/bonebreak1.ogg', 70, TRUE)
	pilot.apply_damage(rand(30, 45), BRUTE, zone)
	if(ishuman(pilot) && prob(60))
		var/mob/living/carbon/human/H = pilot
		var/obj/item/organ/external/limb = H.get_organ(zone)
		limb?.fracture()
	pilot.Weaken(8)
	admin_attack_log(null, pilot, null, "Was crushed by a toppling exosuit ([src])", "toppled onto")

/// Lets a pilot climb out of a toppled exosuit. Returns TRUE once they're out.
/mob/living/exosuit/proc/climb_out_toppled(mob/user)
	if(hatch_locked)
		to_chat(user, SPAN_WARNING("The [get_hatch_name()] is locked. Unlock it first."))
		return FALSE
	var/pinned = body?.cockpit_side == flipped
	if(pinned)
		to_chat(user, SPAN_WARNING("The [get_hatch_name()] is pinned against the ground! You start forcing it open and squeezing through the gap..."))
	else
		to_chat(user, SPAN_NOTICE("You start clambering out of the toppled exosuit..."))
	if(!do_after(user, pinned ? 25 SECONDS : 4 SECONDS, src) || !(user in pilots))
		to_chat(user, SPAN_NOTICE("You stop trying to get out."))
		return FALSE
	return TRUE

/// Time for one person with a crowbar to lever the exosuit upright. Heavier exosuits take longer.
/mob/living/exosuit/proc/get_crowbar_right_time()
	return 15 SECONDS * clamp(maxHealth / 300, 0.7, 2)

/// Someone outside levers the exosuit upright with a crowbar.
/mob/living/exosuit/proc/crowbar_upright(mob/user, obj/item/tool)
	if(user in pilots)
		to_chat(user, SPAN_WARNING("You can't lever \the [src] up from inside it!"))
		return
	user.visible_message(SPAN_NOTICE("\The [user] wedges \the [tool] under \the [src] and starts levering it upright."), SPAN_NOTICE("You wedge \the [tool] under \the [src] and start levering it upright. This is going to take a while..."))
	if(!do_after(user, get_crowbar_right_time(), src) || !flipped)
		return
	user.visible_message(SPAN_NOTICE("\The [user] heaves \the [src] back onto its feet!"), SPAN_NOTICE("You heave \the [src] back onto its feet!"))
	set_upright(user)

/*
 * What knocks it over.
 */

/// Chance to topple while stepping onto `T`: damaged legs stumbling, and treacherous floors.
/mob/living/exosuit/proc/check_step_topple(turf/T)
	var/list/leg_parts = get_leg_parts()
	if(!length(leg_parts) || !has_gravity(src, T))
		return
	var/stumble_chance = 0
	for(var/obj/item/mech_component/propulsion/leg in leg_parts)
		if(!leg.trips_when_damaged)
			continue
		switch(leg.damage_state)
			if(MECH_COMPONENT_DAMAGE_DAMAGED)
				stumble_chance = max(stumble_chance, 2)
			if(MECH_COMPONENT_DAMAGE_DAMAGED_BAD, MECH_COMPONENT_DAMAGE_DAMAGED_TOTAL)
				stumble_chance = max(stumble_chance, 8)
	// Hopping on one leg is always a little risky.
	if(get_working_leg_sides() == 1)
		stumble_chance += 4
	if(try_topple(stumble_chance, "stumbles on its damaged legs", MECH_FLIP_FRONT))
		return
	var/slip_chance = get_terrain_topple_chance(T)
	if(slip_chance)
		try_topple(slip_chance, "loses its footing", MECH_FLIP_BACK)

/// Percent chance (before stability) that stepping onto `T` topples an exosuit.
/proc/get_terrain_topple_chance(turf/T)
	. = 0
	if(istype(T, /turf/simulated))
		var/turf/simulated/S = T
		if(S.wet >= 2)
			. = max(., 60)
		else if(S.wet)
			. = max(., 15)
	if(locate(/obj/structure/stairs) in T)
		. = max(., 15)
	if(istype(T, /turf/simulated/floor))
		var/turf/simulated/floor/F = T
		if(F.broken || F.burnt)
			. = max(., 5)

/// Legs giving way under it. Called when a part's damage state changes.
/mob/living/exosuit/proc/check_part_topple(obj/item/mech_component/part, previous_state, was_wrecked)
	var/obj/item/mech_component/propulsion/leg = part
	if(!istype(leg) || !(leg in get_leg_parts()) || !leg.trips_when_damaged || !has_gravity(src))
		return
	if(leg.is_wrecked() && !was_wrecked)
		try_topple(60, "collapses as its legs give way", MECH_FLIP_FRONT)
	else if(leg.damage_state > previous_state && leg.damage_state >= MECH_COMPONENT_DAMAGE_DAMAGED_BAD)
		try_topple(15, "staggers as its legs buckle", MECH_FLIP_FRONT)

/mob/living/exosuit/examine(mob/user)
	. = ..()
	if(flipped)
		to_chat(user, SPAN_WARNING("It has toppled over onto its [flipped]!"))
		to_chat(user, SPAN_NOTICE("It can be levered upright with a crowbar, or hauled up by another exosuit's clamp."))
	if(maintenance_protocols)
		to_chat(user, SPAN_NOTICE("Its maintenance protocols are on: arms, legs and sensors can be fitted by hand or taken off with a crowbar."))
