/*
 * Exosuit firearms in real calibres: 5.7x28mm, 5.56x45mm, 7.62x51mm NATO, anti-materiel shells and
 * 40mm grenades. Each keeps a loaded belt and a reserve; clicking the selected hardpoint again (or
 * the gun's hardpoint while it's selected) reloads from the reserve, and matching exosuit ammo boxes
 * top the reserve up by hand. The automatic ones keep firing while the mouse button is held down
 * (see mech_combat.dm). On a shoulder they fire along the hardpoint's set aim, not at the cursor.
 */

/obj/item/mech_equipment
	/// Overlay state to use on hardpoints that overlay_state has no sprite for.
	var/overlay_fallback

// Equipment overlays: "[state]_[hardpoint]", or the fallback state if that one has no sprite.
/obj/item/mech_equipment/get_mech_overlays(hardpoint)
	. = list()
	for(var/state in list(get_overlay_state(), overlay_fallback))
		if(!state)
			continue
		var/use_icon_state = "[state]_[hardpoint]"
		if(mech_icon_has_state(overlay_icon, use_icon_state))
			. += get_mech_image(null, use_icon_state, overlay_icon, null, mech_layer)
			return

/*
 * The guns themselves, held inside the mounts.
 */

/obj/item/gun/mech_ballistic
	name = "mounted firearm"
	desc = "A firearm built to bolt onto an exosuit hardpoint."
	icon = 'icons/mecha/mech_equipment_extra.dmi'
	icon_state = "mech_ballistic"
	has_safety = FALSE
	w_class = ITEM_SIZE_HUGE
	fire_sound = 'sounds/weapons/gunshot/gunshot2.ogg'
	/// Rounds in the belt, ready to fire.
	var/rounds = 0
	var/max_rounds = 30
	/// Rounds in the exosuit's ammo bin for this gun.
	var/reserve = 0
	var/max_reserve = 90
	/// What exosuit ammo boxes have to say they are to fill this gun.
	var/ammo_kind
	/// What it fires.
	var/projectile_type = /obj/item/projectile/bullet/rifle/a556
	/// Reload from the reserve by itself when the belt runs dry.
	var/auto_reload = TRUE

/obj/item/gun/mech_ballistic/Initialize()
	. = ..()
	rounds = max_rounds

/obj/item/gun/mech_ballistic/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Loaded: [rounds]/[max_rounds]. Reserve: [reserve]/[max_reserve]."))
	if(ammo_kind)
		to_chat(user, SPAN_NOTICE("It takes [ammo_kind] exosuit ammo."))

/obj/item/gun/mech_ballistic/consume_next_projectile()
	if(rounds <= 0)
		return null
	rounds--
	return new projectile_type(src)

/obj/item/gun/mech_ballistic/handle_click_empty(mob/user)
	..()
	var/obj/item/mech_equipment/mount = loc
	var/exosuit_wants_it = !istype(mount) || !mount.owner || mount.owner.auto_reload
	if(auto_reload && exosuit_wants_it && reserve > 0)
		reload(user)

/obj/item/gun/mech_ballistic/attack_self(mob/user)
	if(length(firemodes) < 2)
		reload(user)
		return
	var/datum/firemode/current = firemodes[sel_mode]
	var/datum/firemode/next = firemodes[get_next_firemode()]
	var/switch_label = "switch to [next.name]"
	var/picked = input(user, "Fire mode: [current.name].", "[src]") as null|anything in list("reload", switch_label)
	if(!picked || QDELETED(src))
		return
	if(picked == "reload")
		reload(user)
		return
	var/datum/firemode/new_mode = switch_firemodes()
	if(new_mode)
		to_chat(user, SPAN_NOTICE("\The [src] is now set to [new_mode.name]."))

/// Refills the belt from the reserve. Returns TRUE if anything was loaded.
/obj/item/gun/mech_ballistic/proc/reload(mob/user)
	var/wanted = max_rounds - rounds
	if(wanted <= 0)
		tell_crew(user, SPAN_NOTICE("\The [src] is fully loaded."))
		return FALSE
	if(reserve <= 0)
		tell_crew(user, SPAN_WARNING("\The [src]'s reserve is empty."))
		return FALSE
	var/moved = min(wanted, reserve)
	reserve -= moved
	rounds += moved
	playsound(get_turf(src), 'sounds/weapons/guns/interaction/rifle_load.ogg', 40, TRUE)
	tell_crew(user, SPAN_NOTICE("\The [src] reloads. ([rounds]/[max_rounds], [reserve] in reserve)"))
	return TRUE

/// Tells `user` a message; when the exosuit itself is the user (automatic fire), its pilots.
/obj/item/gun/mech_ballistic/proc/tell_crew(mob/user, message)
	var/mob/living/exosuit/E = user
	if(istype(E))
		for(var/mob/pilot in E.pilots)
			to_chat(pilot, message)
		return
	if(user)
		to_chat(user, message)

/// Adds up to `amount` rounds to the reserve. Returns how many went in.
/obj/item/gun/mech_ballistic/proc/add_reserve(amount)
	. = min(amount, max_reserve - reserve)
	reserve += .

/obj/item/gun/mech_ballistic/get_hardpoint_maptext()
	return "[rounds]/[max_rounds] +[reserve]"

/obj/item/gun/mech_ballistic/get_hardpoint_status_value()
	return max_rounds ? rounds / max_rounds : null

/obj/item/gun/mech_ballistic/pdw
	name = "mounted 5.7mm PDW"
	desc = "A compact automatic weapon in 5.7x28mm, scaled up for an exosuit. Light, fast-firing and good against soft armour."
	fire_sound = 'sounds/weapons/gunshot/smg.ogg'
	projectile_type = /obj/item/projectile/bullet/a57
	ammo_kind = "5.7x28mm"
	max_rounds = 50
	max_reserve = 300
	burst_delay = 2
	autofire_enabled = TRUE
	firemodes = list(
		list(mode_name = "full auto", burst = 1, fire_delay = 0, burst_delay = 2, dispersion = list(0.4, 0.8, 1.2), autofire_enabled = 1),
		list(mode_name = "semiauto", burst = 1, fire_delay = 2, dispersion = list(0.2), autofire_enabled = 0),
	)

/obj/item/gun/mech_ballistic/pdw/Initialize()
	. = ..()
	reserve = 100

/obj/item/gun/mech_ballistic/rifle
	name = "mounted 5.56mm assault rifle"
	desc = "An automatic rifle in 5.56x45mm, rebuilt to bolt onto an exosuit."
	fire_sound = 'sounds/weapons/gunshot/gunshot2.ogg'
	projectile_type = /obj/item/projectile/bullet/rifle/a556
	ammo_kind = "5.56x45mm"
	max_rounds = 30
	max_reserve = 270
	burst_delay = 3
	autofire_enabled = TRUE
	firemodes = list(
		list(mode_name = "full auto", burst = 1, fire_delay = 0, burst_delay = 3, dispersion = list(0.3, 0.6, 1.0), autofire_enabled = 1),
		list(mode_name = "semiauto", burst = 1, fire_delay = 3, dispersion = list(0), autofire_enabled = 0),
	)

/obj/item/gun/mech_ballistic/rifle/Initialize()
	. = ..()
	reserve = 90

/obj/item/gun/mech_ballistic/machine_gun
	name = "mounted 7.62mm machine gun"
	desc = "A belt-fed general purpose machine gun in 7.62x51mm NATO. Too heavy to mount anywhere but an arm."
	icon_state = "mech_uac2"
	fire_sound = 'sounds/weapons/gunshot/gunshot3.ogg'
	projectile_type = /obj/item/projectile/bullet/rifle/a762nato
	ammo_kind = "7.62x51mm"
	max_rounds = 100
	max_reserve = 400
	burst_delay = 3
	autofire_enabled = TRUE
	firemodes = list(
		list(mode_name = "full auto", burst = 1, fire_delay = 0, burst_delay = 3, dispersion = list(0.6, 1.0, 1.4), autofire_enabled = 1),
		list(mode_name = "short bursts", burst = 3, fire_delay = 4, burst_delay = 2, dispersion = list(0.3, 0.6, 0.9), autofire_enabled = 0),
	)

/obj/item/gun/mech_ballistic/machine_gun/Initialize()
	. = ..()
	reserve = 100

/obj/item/gun/mech_ballistic/antimateriel
	name = "mounted anti-materiel rifle"
	desc = "A semi-automatic heavy rifle firing anti-materiel shells. Each shot punches through armour and wrecks machinery."
	icon_state = "railauto"
	fire_sound = 'sounds/weapons/gunshot/sniper.ogg'
	projectile_type = /obj/item/projectile/bullet/rifle/shell
	ammo_kind = "anti-materiel"
	max_rounds = 5
	max_reserve = 30
	fire_delay = 25

/obj/item/gun/mech_ballistic/antimateriel/Initialize()
	. = ..()
	reserve = 15

/**
 * Fires Foundation variable-payload 40mm grenades: an anomalous core in each round settles into
 * whatever the launcher tells it as it fires. One magazine, three payloads: high explosive,
 * fragmentation (anti-personnel) and HEAT (anti-armour: a soft hit that fires a short,
 * high-penetration jet into the target). Clicking the selected hardpoint again picks the payload
 * or reloads.
 */
/obj/item/gun/mech_ballistic/grenade_launcher
	name = "mounted 40mm grenade launcher"
	desc = "A launcher for Foundation variable-payload 40mm grenades, for an exosuit's arm or shoulder. The payload is chosen as each round is fired. Don't fire it at anything close."
	icon_state = "mech_grenadelnchr"
	fire_sound = 'sounds/weapons/empty.ogg'
	projectile_type = /obj/item/projectile/bullet/mech_40mm
	ammo_kind = "40mm grenade"
	max_rounds = 6
	max_reserve = 24
	fire_delay = 20
	/// Payload name -> projectile.
	var/static/list/payloads = list(
		"HE" = /obj/item/projectile/bullet/mech_40mm,
		"frag" = /obj/item/projectile/bullet/mech_40mm/frag,
		"HEAT" = /obj/item/projectile/bullet/mech_40mm/heat,
	)
	var/payload = "HE"

/obj/item/gun/mech_ballistic/grenade_launcher/Initialize()
	. = ..()
	reserve = 12

/obj/item/gun/mech_ballistic/grenade_launcher/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("Payload: [payload]."))

/obj/item/gun/mech_ballistic/grenade_launcher/attack_self(mob/user)
	var/list/choices = list()
	for(var/name in payloads)
		choices += name
	choices += "reload"
	var/picked = input(user, "Payload: [payload]. Pick a payload, or reload.", "[src]") as null|anything in choices
	if(!picked || QDELETED(src))
		return
	if(picked == "reload")
		reload(user)
		return
	payload = picked
	projectile_type = payloads[picked]
	playsound(get_turf(src), 'sounds/weapons/guns/interaction/rifle_boltforward.ogg', 30, TRUE)
	to_chat(user, SPAN_NOTICE("\The [src] is set to [payload]."))

/obj/item/gun/mech_ballistic/grenade_launcher/get_hardpoint_maptext()
	return "[payload] [rounds]/[max_rounds] +[reserve]"

/*
 * 40mm grenades.
 */

/obj/item/projectile/bullet/mech_40mm
	name = "40mm grenade"
	icon_state = "bolter"
	damage = 20
	armor_penetration = 10
	embed = FALSE
	sharp = FALSE

/obj/item/projectile/bullet/mech_40mm/on_hit(atom/target, blocked = 0, def_zone = null)
	. = ..()
	detonate(target)

/obj/item/projectile/bullet/mech_40mm/on_impact(atom/A)
	. = ..()
	if(!QDELETED(src))
		detonate(A)

/// Bursts on this side of a wall, not inside it.
/obj/item/projectile/bullet/mech_40mm/proc/get_burst_turf(atom/target)
	var/turf/T = get_turf(target)
	if(!T || T.density)
		T = get_turf(src)
	return T

/obj/item/projectile/bullet/mech_40mm/proc/detonate(atom/target)
	var/turf/T = get_burst_turf(target)
	if(T)
		explosion(T, -1, 0, 2, 3)

/// Fragmentation: a small blast and a ring of shrapnel. Shreds people, barely scratches armour.
/obj/item/projectile/bullet/mech_40mm/frag
	name = "40mm fragmentation grenade"
	damage = 15

/obj/item/projectile/bullet/mech_40mm/frag/detonate(atom/target)
	var/turf/T = get_burst_turf(target)
	if(!T)
		return
	explosion(T, -1, -1, 1, 2)
	fragmentate(T, 40, 4)

/**
 * HEAT: a shaped charge. The grenade itself hits softly; on impact it fires a short penetrating
 * jet onward along its flight, straight into whatever it struck. The jet is what gets through armour.
 */
/obj/item/projectile/bullet/mech_40mm/heat
	name = "40mm HEAT grenade"
	damage = 15
	armor_penetration = 0

/obj/item/projectile/bullet/mech_40mm/heat/detonate(atom/target)
	var/turf/start = get_turf(src)
	if(!start)
		return
	explosion(start, -1, -1, 0, 1)
	if(QDELETED(target))
		return
	var/obj/item/projectile/bullet/mech_heat_jet/jet = new(start)
	jet.shot_from = shot_from
	jet.launch(target, def_zone, firer)

/// The jet from a HEAT round: little raw damage, but almost nothing stops it. It punches through
/// walls, doors, machines and people in its path, hitting each, for a few tiles.
/obj/item/projectile/bullet/mech_heat_jet
	name = "shaped-charge jet"
	icon_state = "gauss"
	damage = 50
	armor_penetration = 90
	penetrating = 5
	range = 3
	embed = FALSE

/*
 * The mounts.
 */

/obj/item/mech_equipment/mounted_system/ballistic
	name = "mounted firearm"
	icon = 'icons/mecha/mech_equipment_extra.dmi'
	icon_state = "mech_ballistic"
	holding_type = /obj/item/gun/mech_ballistic/rifle
	overlay_icon = 'icons/mecha/mech_weapon_overlays_extra.dmi'
	restricted_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND, HARDPOINT_LEFT_SHOULDER, HARDPOINT_RIGHT_SHOULDER)
	restricted_software = list(MECH_SOFTWARE_WEAPONS)
	equipment_flags = ME_ENGINE_POWERED | ME_BYPASS_INTERFACE | ME_CELL_POWERED
	active_power_use = 0
	matter = list(MATERIAL_STEEL = 15000, MATERIAL_PLASTIC = 2000)

/obj/item/mech_equipment/mounted_system/ballistic/Initialize()
	. = ..()
	// The mount keeps its own sprite: the gun's is drawn from the same file.
	icon = initial(icon)
	icon_state = holding?.icon_state || icon_state

/obj/item/mech_equipment/mounted_system/ballistic/examine(mob/user)
	. = ..()
	holding?.examine(user)

/obj/item/mech_equipment/mounted_system/ballistic/proc/get_gun()
	return holding

/obj/item/mech_equipment/mounted_system/ballistic/pdw
	name = "mounted 5.7mm PDW"
	holding_type = /obj/item/gun/mech_ballistic/pdw

/obj/item/mech_equipment/mounted_system/ballistic/rifle
	name = "mounted 5.56mm assault rifle"
	holding_type = /obj/item/gun/mech_ballistic/rifle

/obj/item/mech_equipment/mounted_system/ballistic/machine_gun
	name = "mounted 7.62mm machine gun"
	icon_state = "mech_uac2"
	overlay_state = "mech_ballistic2"
	holding_type = /obj/item/gun/mech_ballistic/machine_gun
	restricted_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	matter = list(MATERIAL_STEEL = 25000, MATERIAL_PLASTIC = 3000)

/obj/item/mech_equipment/mounted_system/ballistic/antimateriel
	name = "mounted anti-materiel rifle"
	icon_state = "railauto"
	overlay_state = "railauto"
	holding_type = /obj/item/gun/mech_ballistic/antimateriel
	matter = list(MATERIAL_STEEL = 25000, MATERIAL_PLASTEEL = 5000)

/obj/item/mech_equipment/mounted_system/ballistic/grenade_launcher
	name = "mounted 40mm grenade launcher"
	icon_state = "mech_grenadelnchr"
	overlay_state = "mech_launcher"
	// The launcher sprite only comes in shoulder versions.
	overlay_fallback = "mech_ballistic"
	holding_type = /obj/item/gun/mech_ballistic/grenade_launcher
	matter = list(MATERIAL_STEEL = 20000, MATERIAL_PLASTEEL = 5000)

/obj/item/mech_equipment
	/// State the exosuit overlay is drawn from, if it isn't icon_state.
	var/overlay_state

/obj/item/mech_equipment/get_overlay_state()
	return overlay_state || icon_state

/*
 * Ammo boxes. Hit an exosuit with one to top up the reserve of a gun that takes it.
 */

/obj/item/mech_ammo_box
	name = "exosuit ammo box"
	desc = "A box of linked rounds for an exosuit's mounted gun."
	icon = 'icons/obj/ammo.dmi'
	icon_state = "ammobox"
	w_class = ITEM_SIZE_LARGE
	var/rounds = 100
	/// Matches /obj/item/gun/mech_ballistic/var/ammo_kind.
	var/ammo_kind

/obj/item/mech_ammo_box/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("It holds [rounds] [ammo_kind] round\s."))

/obj/item/mech_ammo_box/a57
	name = "5.7mm exosuit ammo box"
	desc = "A box of linked 5.7x28mm rounds for an exosuit PDW."
	rounds = 150
	ammo_kind = "5.7x28mm"
	matter = list(MATERIAL_STEEL = 6000)

/obj/item/mech_ammo_box/a556
	name = "5.56mm exosuit ammo box"
	desc = "A box of linked 5.56x45mm rounds for an exosuit rifle."
	rounds = 120
	ammo_kind = "5.56x45mm"
	matter = list(MATERIAL_STEEL = 6000)

/obj/item/mech_ammo_box/a762
	name = "7.62mm exosuit ammo box"
	desc = "A box of linked 7.62x51mm NATO rounds for an exosuit machine gun."
	rounds = 200
	ammo_kind = "7.62x51mm"
	matter = list(MATERIAL_STEEL = 10000)

/obj/item/mech_ammo_box/antimateriel
	name = "anti-materiel exosuit ammo box"
	desc = "A box of anti-materiel shells for an exosuit rifle."
	rounds = 15
	ammo_kind = "anti-materiel"
	matter = list(MATERIAL_STEEL = 8000)

/obj/item/mech_ammo_box/grenade_40mm
	name = "40mm grenade crate"
	desc = "A crate of Foundation variable-payload 40mm grenades for an exosuit grenade launcher. The launcher sets each round to HE, fragmentation or HEAT as it fires."
	rounds = 12
	ammo_kind = "40mm grenade"
	matter = list(MATERIAL_STEEL = 8000, MATERIAL_PLASTIC = 2000)

/// Loads an ammo box into the guns that take it, emptiest first. Returns TRUE if it was handled.
/mob/living/exosuit/proc/try_load_ammo(obj/item/mech_ammo_box/box, mob/user)
	var/list/guns = list()
	for(var/hardpoint in hardpoints)
		var/obj/item/mech_equipment/mounted_system/ballistic/mount = hardpoints[hardpoint]
		if(!istype(mount))
			continue
		var/obj/item/gun/mech_ballistic/gun = mount.get_gun()
		if(istype(gun) && gun.ammo_kind == box.ammo_kind && gun.reserve < gun.max_reserve)
			guns += gun
	if(!length(guns))
		to_chat(user, SPAN_WARNING("\The [src] has no gun with room for [box.ammo_kind] rounds."))
		return TRUE
	user.visible_message(SPAN_NOTICE("\The [user] starts loading \the [box] into \the [src]."), SPAN_NOTICE("You start loading \the [box] into \the [src]."))
	if(!do_after(user, 2 SECONDS, src) || QDELETED(box))
		return TRUE
	for(var/obj/item/gun/mech_ballistic/gun in guns)
		if(box.rounds <= 0)
			break
		box.rounds -= gun.add_reserve(box.rounds)
	playsound(src, 'sounds/weapons/guns/interaction/rifle_load.ogg', 50, TRUE)
	if(box.rounds <= 0)
		to_chat(user, SPAN_NOTICE("You empty \the [box] into \the [src]."))
		qdel(box)
	else
		to_chat(user, SPAN_NOTICE("You load what fits from \the [box] into \the [src]. [box.rounds] round\s left."))
	return TRUE

/*
 * CEV-Eris exosuit weapons (sprites CC BY-SA 3.0): the mounted crossbow and the "Compliance" stun
 * baton. Hand hardpoints only.
 */

#define MECH_CROSSBOW_MAX_BOLTS 7
/// Sheets per bolt. Rods take two.
#define MECH_CROSSBOW_PER_BOLT 5

/**
 * What a material stack makes as bolts: list(name, units per bolt, damage, armour penetration), or
 * null if it can't be made into bolts. Harder, heavier materials hit harder and pierce more.
 */
/proc/get_mech_bolt_material(obj/item/stack/material/stack)
	if(!istype(stack) || !stack.material)
		return null
	var/material/M = stack.material
	var/heft = clamp(M.weight / 22, 0.3, 1.5)
	var/damage = clamp(round(30 * (M.hardness / 60) * (0.5 + 0.5 * heft)), 5, 60)
	var/penetration = clamp(round(M.hardness - 40), 0, 70)
	var/per_bolt = istype(stack, /obj/item/stack/material/rods) ? 2 : MECH_CROSSBOW_PER_BOLT
	var/bolt_name = istype(stack, /obj/item/stack/material/rods) ? "[M.display_name] rod" : M.display_name
	return list(bolt_name, per_bolt, damage, penetration)

/**
 * CEV-Eris's mounted crossbow. Fires heavy bolts made from whatever it's fed: hit the exosuit with
 * sheets of almost anything, or rods, to load it.
 */
/obj/item/gun/mech_ballistic/crossbow
	name = "exosuit crossbow"
	desc = "A heavy, hand-mounted crossbow that fires bolts made from whatever it's fed. Stronger, harder materials hit harder and punch through more armour. Load it with sheets of almost anything, or rods."
	icon = 'icons/mecha/eris_equipment.dmi'
	icon_state = "mech_crossbow"
	fire_sound = 'sounds/weapons/punchmiss.ogg'
	projectile_type = /obj/item/projectile/bullet/mech_bolt
	max_rounds = MECH_CROSSBOW_MAX_BOLTS
	max_reserve = 0
	fire_delay = 10
	auto_reload = FALSE
	/// Loaded bolts, last loaded first out. Each is list(name, damage, armour penetration).
	var/list/bolts = list()

/obj/item/gun/mech_ballistic/crossbow/Initialize()
	. = ..()
	rounds = 0

/obj/item/gun/mech_ballistic/crossbow/examine(mob/user)
	. = ..()
	to_chat(user, SPAN_NOTICE("It takes [MECH_CROSSBOW_PER_BOLT] sheets of almost anything (or 2 rods) per bolt."))

/obj/item/gun/mech_ballistic/crossbow/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("\The [src] has [length(bolts)]/[max_rounds] bolts loaded."))

/obj/item/gun/mech_ballistic/crossbow/consume_next_projectile()
	if(!length(bolts))
		return null
	var/list/bolt = bolts[length(bolts)]
	bolts.len--
	rounds = length(bolts)
	var/obj/item/projectile/bullet/mech_bolt/P = new projectile_type(src)
	P.name = "[bolt[1]] bolt"
	P.damage = bolt[2]
	P.armor_penetration = bolt[3]
	return P

/obj/item/gun/mech_ballistic/crossbow/get_hardpoint_maptext()
	return "[length(bolts)]/[max_rounds]"

/**
 * Makes as many bolts from `stack` as fit and the stack allows. Returns TRUE if `stack` is bolt
 * material at all (handled, even if nothing was loaded).
 */
/obj/item/gun/mech_ballistic/crossbow/proc/load_bolts(obj/item/stack/material/stack, mob/user)
	var/list/material = get_mech_bolt_material(stack)
	if(!material)
		return FALSE
	var/room = max_rounds - length(bolts)
	if(room <= 0)
		to_chat(user, SPAN_WARNING("\The [src] is full."))
		return TRUE
	var/per_bolt = material[2]
	var/made = min(room, round(stack.get_amount() / per_bolt))
	if(!made)
		to_chat(user, SPAN_WARNING("You need at least [per_bolt] [stack.singular_name || stack.name]\s to make a bolt."))
		return TRUE
	if(!stack.use(made * per_bolt))
		return TRUE
	for(var/i in 1 to made)
		bolts += list(list(material[1], material[3], material[4]))
	rounds = length(bolts)
	playsound(get_turf(src), 'sounds/weapons/guns/interaction/rifle_load.ogg', 40, TRUE)
	to_chat(user, SPAN_NOTICE("You load [made] [material[1]] bolt\s into \the [src]. ([length(bolts)]/[max_rounds])"))
	return TRUE

/obj/item/gun/mech_ballistic/crossbow/loaded/Initialize()
	. = ..()
	for(var/i in 1 to max_rounds)
		bolts += list(list("steel", 30, 20))
	rounds = length(bolts)

/obj/item/projectile/bullet/mech_bolt
	name = "bolt"
	icon_state = "cbbolt"
	damage = 30
	armor_penetration = 20
	embed = FALSE

/obj/item/mech_equipment/mounted_system/ballistic/crossbow
	name = "exosuit crossbow"
	icon = 'icons/mecha/eris_equipment.dmi'
	icon_state = "mech_crossbow"
	overlay_icon = 'icons/mecha/eris_weapon_overlays.dmi'
	holding_type = /obj/item/gun/mech_ballistic/crossbow
	restricted_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	matter = list(MATERIAL_STEEL = 15000, MATERIAL_PLASTIC = 2000)

/obj/item/mech_equipment/mounted_system/ballistic/crossbow/loaded
	holding_type = /obj/item/gun/mech_ballistic/crossbow/loaded

/// Feeds a material stack into a mounted crossbow with room for it. Returns TRUE if it was handled.
/mob/living/exosuit/proc/try_load_bolts(obj/item/stack/material/stack, mob/user)
	if(!get_mech_bolt_material(stack))
		return FALSE
	var/obj/item/gun/mech_ballistic/crossbow/loading
	for(var/hardpoint in hardpoints)
		var/obj/item/mech_equipment/mounted_system/ballistic/crossbow/mount = hardpoints[hardpoint]
		if(!istype(mount))
			continue
		loading = mount.get_gun()
		if(length(loading.bolts) < loading.max_rounds)
			break
	if(!loading)
		return FALSE
	loading.load_bolts(stack, user)
	return TRUE

#undef MECH_CROSSBOW_PER_BOLT

/**
 * # "Compliance" exosuit stun baton
 *
 * An exosuit-sized stun baton: double the zap for three times the size. Clicking it while it's
 * selected switches it on or off; it needs power and goes out when the exosuit powers down. Swing
 * it at someone next to the exosuit. Each zap costs power.
 */
/obj/item/mech_equipment/stun_baton
	name = "\improper \"Compliance\" exosuit stun baton"
	desc = "An exosuit-mounted stun baton. Double the zap for three times the size."
	icon = 'icons/mecha/eris_equipment.dmi'
	icon_state = "mech_baton_off"
	overlay_icon = 'icons/mecha/eris_weapon_overlays.dmi'
	restricted_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	restricted_software = list(MECH_SOFTWARE_WEAPONS)
	equipment_delay = 15
	active_power_use = 1 KILOWATTS
	matter = list(MATERIAL_STEEL = 10000, MATERIAL_PLASTIC = 2000, MATERIAL_GOLD = 500)
	/// Pain per zap: twice a security baton's.
	var/agony_amount = 120
	/// How long a zap knocks someone down.
	var/knockdown_time = 6

/obj/item/mech_equipment/stun_baton/attack_self(mob/user)
	. = ..()
	if(.)
		set_active(!active, user)

/obj/item/mech_equipment/stun_baton/deactivate()
	set_active(FALSE)
	. = ..()

/// Switches the baton. Switching on needs power. Returns TRUE if it changed.
/obj/item/mech_equipment/stun_baton/proc/set_active(new_active, mob/user)
	if(active == new_active)
		return FALSE
	if(new_active && (!owner || owner.power != MECH_POWER_ON || !get_cell()))
		if(user)
			to_chat(user, SPAN_WARNING("No power!"))
		return FALSE
	active = new_active
	passive_power_use = active ? 50 : 0
	icon_state = active ? "mech_baton" : "mech_baton_off"
	if(owner)
		playsound(owner, active ? 'sounds/weapons/flash.ogg' : 'sounds/machines/click.ogg', 40, TRUE)
		if(user)
			to_chat(user, SPAN_NOTICE("\The [src] is [active ? "on" : "off"]."))
		owner.queue_icon_update()
	return TRUE

/obj/item/mech_equipment/stun_baton/get_hardpoint_maptext()
	return active ? "ON" : "OFF"

/obj/item/mech_equipment/stun_baton/afterattack(atom/target, mob/living/user, inrange, params)
	. = ..()
	if(!.)
		return
	if(!active)
		to_chat(user, SPAN_WARNING("\The [src] is off."))
		return
	// Clicking the floor under someone still gets them.
	if(isturf(target))
		target = locate(/mob/living) in target
	var/mob/living/victim = target
	if(!istype(victim) || victim == owner || (victim in owner.pilots) || !owner.Adjacent(victim))
		return
	var/obj/item/cell/C = get_cell()
	if(!C?.checked_use(active_power_use * CELLRATE))
		to_chat(user, SPAN_WARNING("No power!"))
		return
	owner.do_attack_animation(victim)
	playsound(owner, 'sounds/weapons/Egloves.ogg', 60, TRUE)
	owner.visible_message(SPAN_DANGER("\The [owner] jams \the [src] into \the [victim]!"), SPAN_WARNING("You hear a loud electrical crack."))
	var/zone = user.zone_sel?.selecting || BP_CHEST
	victim.stun_effect_act(0, agony_amount, zone, src)
	victim.Weaken(knockdown_time)
	admin_attack_log(user, victim, "Stunned with an exosuit stun baton ([owner])", "Was stunned by an exosuit stun baton ([owner])", "stunned with an exosuit stun baton")
