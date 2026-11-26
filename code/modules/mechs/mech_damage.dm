/*
 * Exosuit damage.
 *
 * The hull (the exosuit's health, which wrecks it at zero) and the parts are tracked side by side.
 * Hits aimed at an arm, leg or the sensors damage only that part, never the hull. Everything else
 * damages the hull and the chassis. A wrecked arm, leg or sensor pod drops its equipment and stops
 * working; keep hitting it and it's blown off entirely. Shots at a limb that isn't there mostly go
 * straight through. A wrecked chassis makes the hull take extra damage and leaves the pilot exposed.
 */

/mob/living/exosuit
	/// Hull damage, from hits on the chassis and explosions. The exosuit is wrecked when it reaches maxHealth.
	var/hull_brute = 0
	var/hull_burn = 0

/mob/living/exosuit/ex_act(severity)
	if(status_flags & GODMODE)
		return
	var/b_loss = 0
	var/f_loss = 0
	switch (severity)
		if (1)
			b_loss = 200
			f_loss = 200
		if (2)
			b_loss = 90
			f_loss = 90
		if(3)
			b_loss = 45

	// spread damage overall
	apply_damage(b_loss, BRUTE, null, DAM_EXPLODE | DAM_DISPERSED, used_weapon = "Explosive blast")
	apply_damage(f_loss, BURN, null, DAM_EXPLODE | DAM_DISPERSED, used_weapon = "Explosive blast")
	if(QDELETED(src) || stat == DEAD)
		return
	switch(severity)
		if(1)
			try_topple(80, "is blown off its feet")
		if(2)
			try_topple(40, "is blown off its feet")
		if(3)
			try_topple(10, "is rocked by the blast")

/// TRUE if a hit on the cockpit gets through to a pilot. `attack_dir` is the way the hit came from.
/mob/living/exosuit/proc/hit_reaches_pilot(attack_dir)
	if(!LAZYLEN(pilots))
		return FALSE
	if(!body || body.is_wrecked() || !hatch_closed)
		return TRUE
	return !prob(body.get_pilot_coverage(attack_dir, dir))

/mob/living/exosuit/apply_effect(effect = 0,effecttype = STUN, blocked = 0)
	if(!effect || (blocked >= 100))
		return 0
	if(hit_reaches_pilot())
		if(effect > 0 && effecttype == IRRADIATE)
			effect = max((1-(get_armors_by_zone(null, IRRADIATE)/100))*effect/(blocked+1),0)
		var/mob/living/pilot = pick(pilots)
		return pilot.apply_effect(effect, effecttype, blocked)
	if(!(effecttype in list(PAIN, STUN, WEAKEN)))
		. = ..()

/mob/living/exosuit/resolve_item_attack(obj/item/I, mob/living/user, def_zone)
	if(!I.force)
		user.visible_message(SPAN_NOTICE("\The [user] bonks \the [src] harmlessly with \the [I]."))
		return

	switch(def_zone)
		if(BP_HEAD , BP_CHEST, BP_MOUTH, BP_EYES)
			if(hit_reaches_pilot(get_dir(src, user)))
				var/mob/living/pilot = pick(pilots)
				var/zone = pilot.resolve_item_attack(I, user, def_zone)
				if(zone)
					var/datum/attack_result/AR = new()
					AR.hit_zone = zone
					AR.attackee = pilot
					return AR

	return def_zone //Careful with effects, mechs shouldn't be stunned

/mob/living/exosuit/hitby(atom/movable/AM, datum/thrownthing/TT)
	if(hit_reaches_pilot(get_dir(src, AM)))
		var/mob/living/pilot = pick(pilots)
		return pilot.hitby(AM, TT)
	. = ..()

/mob/living/exosuit/bullet_act(obj/item/projectile/P, def_zone, used_weapon)
	if(status_flags & GODMODE)
		return PROJECTILE_FORCE_MISS
	// Straight through the space where the limb used to be. A few strays catch the chassis.
	if(is_missing_limb_zone(def_zone))
		if(!prob(25))
			return PROJECTILE_CONTINUE
		def_zone = BP_CHEST
	switch(def_zone)
		if(BP_HEAD, BP_CHEST, BP_MOUTH, BP_EYES)
			var/attack_dir = P.starting ? get_dir(src, P.starting) : null
			if(hit_reaches_pilot(attack_dir) || (body && body.is_wrecked() && (P.penetrating || (P.armor_penetration > 10 && P.damage > 10))))
				var/mob/living/pilot = pick(pilots)
				return pilot.bullet_act(P, def_zone, used_weapon)
	..(P, def_zone, used_weapon)

/mob/living/exosuit/get_armors_by_zone(def_zone, damage_type, damage_flags)
	. = ..()
	if(body && body.m_armour)
		var/body_armor = get_extension(body.m_armour, /datum/extension/armor)
		if(body_armor)
			. += body_armor

/mob/living/exosuit/updatehealth()
	maxHealth = body ? body.mech_health : 0
	health = maxHealth - (hull_brute + hull_burn)

/// "intact", "damaged"... for the hull, coloured.
/mob/living/exosuit/proc/get_hull_damage_string()
	var/ratio = maxHealth ? max(0, health) / maxHealth : 0
	if(ratio >= 0.85)
		return FONT_COLORED(COLOR_GREEN, "intact")
	if(ratio >= 0.5)
		return FONT_COLORED(COLOR_YELLOW, "damaged")
	if(ratio >= 0.25)
		return FONT_COLORED(COLOR_ORANGE, "badly damaged")
	return FONT_COLORED(COLOR_RED, "falling apart")

/// Damages the hull. Negative amounts repair it.
/mob/living/exosuit/proc/adjust_hull(brute, burn)
	hull_brute = clamp(hull_brute + brute, 0, max(maxHealth, 1))
	hull_burn = clamp(hull_burn + burn, 0, max(maxHealth, 1))
	updatehealth()

/// Repairs up to `amount` of hull damage of each type.
/mob/living/exosuit/proc/repair_hull(brute, burn)
	adjust_hull(-brute, -burn)

// Called with a part: damages that part. Without one: the hull and the chassis.
/mob/living/exosuit/adjustFireLoss(amount, obj/item/mech_component/MC)
	if(MC)
		MC.take_burn_damage(amount)
		MC.update_health()
		return
	adjust_hull(0, amount)
	if(amount > 0)
		body?.take_burn_damage(amount)

/mob/living/exosuit/adjustBruteLoss(amount, obj/item/mech_component/MC)
	if(MC)
		MC.take_brute_damage(amount)
		MC.update_health()
		return
	adjust_hull(amount, 0)
	if(amount > 0)
		body?.take_brute_damage(amount)

/// The arm, leg or sensors a hit on `zone` lands on, or null if it hits the chassis.
/mob/living/exosuit/proc/zone_to_limb(zone)
	switch(zone)
		if(BP_EYES, BP_HEAD, BP_MOUTH)
			return head
		if(BP_L_ARM, BP_L_HAND)
			return left_arm
		if(BP_R_ARM, BP_R_HAND)
			return right_arm
		if(BP_L_LEG, BP_L_FOOT)
			return left_leg
		if(BP_R_LEG, BP_R_FOOT)
			return right_leg
	return null

/mob/living/exosuit/proc/zoneToComponent(zone)
	return zone_to_limb(zone) || body

/// TRUE if `zone` is an arm, leg or head zone whose part isn't fitted.
/mob/living/exosuit/proc/is_missing_limb_zone(zone)
	if(!zone || zone == BP_CHEST || zone == BP_GROIN)
		return FALSE
	return !zone_to_limb(zone)

/**
 * A hit on an arm, leg or the sensors. Damages that part only. Once it's wrecked, further hits add
 * up until it's blown off.
 */
/mob/living/exosuit/proc/hit_limb(obj/item/mech_component/part, amount, damage_type)
	var/overflow = amount
	if(!part.is_wrecked())
		var/room = part.max_damage - part.total_damage
		overflow = max(0, amount - room)
		if(damage_type == BURN)
			part.take_burn_damage(amount - overflow)
		else
			part.take_brute_damage(amount - overflow)
	if(overflow <= 0 || QDELETED(part) || !(part in get_parts()) || part.integrated)
		return
	part.sever_damage += overflow
	if(part.sever_damage >= part.max_damage * MECH_LIMB_SEVER_FRACTION)
		blow_off_part(part)

/// A wrecked arm, leg or sensor pod is shot clean off and drops to the ground under the exosuit.
/mob/living/exosuit/proc/blow_off_part(obj/item/mech_component/part)
	var/turf/here = get_turf(src)
	var/was_leg = istype(part, /obj/item/mech_component/propulsion)
	var/part_name = part.get_side_name()
	visible_message(SPAN_DANGER("\The [src]'s [part_name] [part.gender == PLURAL ? "are" : "is"] blown off, crashing to the ground!"), SPAN_WARNING("You hear a shriek of tearing metal and a heavy crash."))
	playsound(src, 'sounds/mecha/critdestr.ogg', 60, TRUE)
	for(var/mob/pilot in pilots)
		to_chat(pilot, SPAN_DANGER("<b>[capitalize(part_name)] lost!</b>"))
	log_game("[src] ([x],[y],[z]): [part_name] was blown off.")
	part.sever_damage = 0
	remove_part(part, here)
	playsound(here, 'sounds/effects/bang.ogg', 50, TRUE)
	// Losing a leg out from under it.
	if(was_leg && length(get_leg_parts()) && has_gravity())
		try_topple(60, "lurches as its leg is torn away", pick(MECH_FLIP_LEFT, MECH_FLIP_RIGHT))

/mob/living/exosuit/apply_damage(damage = 0,damagetype = BRUTE, def_zone = null, damage_flags = 0, used_weapon = null, armor_pen, silent = FALSE)
	if(!damage)
		return 0

	if(!def_zone && (damage_flags & DAM_DISPERSED))
		// Explosions and the like: the hull takes it, and it's spread over every part by size.
		var/list/after_armor = modify_damage_by_armor(BP_CHEST, damage, damagetype, damage_flags, src, armor_pen, TRUE)
		var/dispersed = after_armor[1]
		damagetype = after_armor[2]
		if(!dispersed)
			return 0
		if(damagetype == BRUTE || damagetype == BURN)
			take_hull_damage(dispersed, damagetype)
			var/tally = 0
			for(var/obj/item/part in get_parts())
				tally += part.w_class
			for(var/obj/item/mech_component/part in get_parts())
				var/share = dispersed * part.w_class / max(1, tally)
				if(damagetype == BURN)
					part.take_burn_damage(share)
				else
					part.take_brute_damage(share)
		else if(damagetype == IRRADIATE)
			for(var/mob/living/pilot in pilots)
				pilot.apply_damage(dispersed, IRRADIATE, null, damage_flags, used_weapon)
		damage_effects(dispersed, damagetype)
		return 1

	if(!def_zone)
		def_zone = ran_zone(def_zone)

	var/list/after_armor = modify_damage_by_armor(def_zone, damage, damagetype, damage_flags, src, armor_pen, TRUE)
	damage = after_armor[1]
	damagetype = after_armor[2]

	if(!damage)
		return 0

	//Only 3 types of damage concern mechs and vehicles
	switch(damagetype)
		if(BRUTE, BURN)
			var/obj/item/mech_component/limb = zone_to_limb(def_zone)
			if(limb)
				hit_limb(limb, damage, damagetype)
			else
				take_hull_damage(damage, damagetype)
				if(damagetype == BURN)
					body?.take_burn_damage(damage)
				else
					body?.take_brute_damage(damage)
		if(IRRADIATE)
			for(var/mob/living/pilot in pilots)
				pilot.apply_damage(damage, IRRADIATE, def_zone, damage_flags, used_weapon)

	damage_effects(damage, damagetype)
	return 1

/// Hull damage, worse once the chassis is wrecked and no longer holds it together.
/mob/living/exosuit/proc/take_hull_damage(amount, damagetype)
	if(body?.is_wrecked())
		amount *= 1.5
	if(damagetype == BURN)
		adjust_hull(0, amount)
	else
		adjust_hull(amount, 0)

/mob/living/exosuit/proc/damage_effects(damage, damagetype)
	if((damagetype == BRUTE || damagetype == BURN) && prob(25+(damage*2)))
		sparks.set_up(3,0,src)
		sparks.start()
	updatehealth()

/mob/living/exosuit/rad_act(severity)
	return FALSE // Pilots already query rads, modify this for radiation alerts and such

/mob/living/exosuit/get_rads()
	. = ..()
	if(!hatch_closed || !body || !body.is_enclosed()) //Open, environment is the source
		return .
	var/list/after_armor = modify_damage_by_armor(null, ., IRRADIATE, DAM_DISPERSED, src, 0, TRUE)
	return after_armor[1]

// Total damage on the parts, for repair prompts. The hull has its own pool (see hull_brute).
/mob/living/exosuit/getFireLoss()
	var/total = 0
	for(var/obj/item/mech_component/MC in get_parts())
		total += MC.burn_damage
	return total

/mob/living/exosuit/getBruteLoss()
	var/total = 0
	for(var/obj/item/mech_component/MC in get_parts())
		total += MC.brute_damage
	return total

/mob/living/exosuit/emp_act(severity)
	if(status_flags & GODMODE)
		return

	var/ratio = get_blocked_ratio(null, BURN, null, (4-severity) * 20)

	if(ratio >= 0.5)
		for(var/mob/living/m in pilots)
			to_chat(m, SPAN_NOTICE("Your Faraday shielding absorbed the pulse!"))
		return
	else if(ratio > 0)
		for(var/mob/living/m in pilots)
			to_chat(m, SPAN_NOTICE("Your Faraday shielding mitigated the pulse!"))

	emp_damage += round((12 - (severity*3))*( 1 - ratio))
	if(severity <= 3)
		for(var/obj/item/thing in get_parts())
			thing.emp_act(severity)
		if(hit_reaches_pilot())
			for(var/thing in pilots)
				var/mob/pilot = thing
				pilot.emp_act(severity)

/mob/living/exosuit/get_bullet_impact_effect_type(def_zone)
	return BULLET_IMPACT_METAL

/mob/living/exosuit/electrocute_act(shock_damage, obj/source, siemens_coeff = 1.0, def_zone = null)
	if(LAZYLEN(pilots) && body?.is_wrecked())
		var/mob/living/pilot = pick(pilots)
		return pilot.electrocute_act(shock_damage, source, siemens_coeff, def_zone)
	else
		return ..()

/mob/living/exosuit/rejuvenate()
	. = ..()
	hull_brute = 0
	hull_burn = 0
	for(var/obj/item/mech_component/part in get_parts())
		part.brute_damage = 0
		part.burn_damage = 0
		part.update_health()
	if(flipped)
		set_upright()
	updatehealth()
	refresh_parts()
