/obj/item/mech_equipment/sleeper
	name = "\improper exosuit sleeper"
	desc = "An exosuit-mounted sleeper designed to mantain patients stabilized on their way to medical facilities."
	icon_state = "mech_sleeper"
	restricted_hardpoints = list(HARDPOINT_BACK)
	restricted_software = list(MECH_SOFTWARE_MEDICAL)
	equipment_delay = 30 //don't spam it on people pls
	active_power_use = 0 //Usage doesn't really require power. We don't want people stuck inside
	origin_tech = list(TECH_DATA = 2, TECH_BIO = 3)
	passive_power_use = 1.5 KILOWATTS
	var/obj/machinery/sleeper/mounted/sleeper = null

/obj/item/mech_equipment/sleeper/Initialize()
	. = ..()
	sleeper = new /obj/machinery/sleeper/mounted(src)
	sleeper.forceMove(src)

/obj/item/mech_equipment/sleeper/Destroy()
	sleeper.go_out() //If for any reason you weren't outside already.
	QDEL_NULL(sleeper)
	. = ..()

/obj/item/mech_equipment/sleeper/uninstalled()
	. = ..()
	sleeper.go_out()

/obj/item/mech_equipment/sleeper/attack_self(mob/user)
	. = ..()
	if(!.)
		return
	var/cpr_label = "mechanical CPR: [sleeper.cpr_enabled ? "on" : "off"]"
	var/temperature_label = "temperature regulation: [sleeper.temperature_regulation ? "on" : "off"]"
	var/picked = input(user, "Sleeper controls. Cryostasis is set from the sleeper panel.", "[src]") as null|anything in list("open sleeper panel", cpr_label, temperature_label)
	if(!picked || !owner || !(user in owner.pilots))
		return
	if(picked == cpr_label)
		sleeper.cpr_enabled = !sleeper.cpr_enabled
		to_chat(user, SPAN_NOTICE("Mechanical CPR [sleeper.cpr_enabled ? "enabled" : "disabled"]."))
	else if(picked == temperature_label)
		sleeper.temperature_regulation = !sleeper.temperature_regulation
		to_chat(user, SPAN_NOTICE("Temperature regulation [sleeper.temperature_regulation ? "enabled" : "disabled"]."))
	else
		sleeper.tgui_interact(user)

/obj/item/mech_equipment/sleeper/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/reagent_containers/glass))
		sleeper.attackby(I, user)
	else return ..()

/obj/item/mech_equipment/sleeper/afterattack(atom/target, mob/living/user, inrange, params)
	. = ..()
	if(.)
		if(ishuman(target) && !sleeper.occupant)
			owner.visible_message(SPAN_NOTICE("\The [src] is lowered down to load [target]"))
			sleeper.go_in(target, user)
		else to_chat(user, SPAN_WARNING("You cannot load that in!"))

/obj/item/mech_equipment/sleeper/get_hardpoint_maptext()
	if(sleeper && sleeper.occupant)
		return "[sleeper.occupant]"

/obj/machinery/sleeper/mounted
	name = "\improper mounted sleeper"
	density = FALSE
	anchored = FALSE
	idle_power_usage = 0
	active_power_usage = 0 //It'd be hard to handle, so for now all power is consumed by mech sleeper object
	synth_modifier = 0
	stasis_power = 0
	base_chemicals = list(
	"Inaprovaline" = /datum/reagent/medicine/inaprovaline,
	"Adrenaline" = /datum/reagent/medicine/adrenaline,
	"Paracetamol" = /datum/reagent/medicine/painkiller/paracetamol,
	"Tramadol" = /datum/reagent/medicine/painkiller/tramadol,
	"Dylovene" = /datum/reagent/medicine/dylovene,
	"Dexalin" = /datum/reagent/medicine/dexalin,
	"Dexalin Plus" = /datum/reagent/medicine/dexalin_plus,
	"Kelotane" = /datum/reagent/medicine/kelotane,
	"Dermaline" = /datum/reagent/medicine/dermaline,
	"Bicaridine" = /datum/reagent/medicine/bicaridine,
	"Tricordrazine" = /datum/reagent/medicine/tricordrazine,
	"Hyronalin" = /datum/reagent/medicine/hyronalin,
	"Arithrazine" = /datum/reagent/medicine/arithrazine,
	"Penicillin" = /datum/reagent/medicine/penicillin,
	"Alkysine" = /datum/reagent/medicine/alkysine,
	"Peridaxon" = /datum/reagent/medicine/peridaxon,
	"Imidazoline" = /datum/reagent/medicine/imidazoline,
	"Ryetalyn" = /datum/reagent/medicine/ryetalyn,
	"Leporazine" = /datum/reagent/medicine/leporazine
	)
	interact_offline = TRUE
	stat_immune = NOPOWER
	/// Mechanical chest compressions and ventilation while the patient's heart has stopped.
	var/cpr_enabled = TRUE
	/// Brings the patient's body temperature back towards normal.
	var/temperature_regulation = TRUE

/obj/machinery/sleeper/mounted/Process()
	. = ..()
	if(!ishuman(occupant))
		return
	var/mob/living/carbon/human/H = occupant
	// Cryostasis holds everything as it is.
	if(stasis > 1)
		return
	if(temperature_regulation)
		var/normal = H.species ? H.species.body_temperature : 310
		var/difference = normal - H.bodytemperature
		if(abs(difference) > 0.5)
			H.bodytemperature += clamp(difference, -5, 5)
	if(cpr_enabled && H.is_asystole())
		// Perfect compressions and ventilation keep oxygen moving; now and then the heart restarts.
		H.adjustOxyLoss(-3)
		if(prob(5) && H.resuscitate())
			visible_message(SPAN_NOTICE("\The [src]'s compression rig shocks \the [H]'s heart back into rhythm."))

/obj/machinery/sleeper/mounted/tgui_interact(mob/user, datum/tgui/ui)
	. = ..()

/obj/machinery/sleeper/mounted/tgui_host()
	var/obj/item/mech_equipment/sleeper/S = loc
	if(istype(S))
		return S.owner
	return null

//You cannot modify these, it'd probably end with something in nullspace. In any case basic meds are plenty for an ambulance
/obj/machinery/sleeper/mounted/attackby(obj/item/I, mob/user)
	if(istype(I, /obj/item/reagent_containers/glass))
		if(!user.unEquip(I, src))
			return

		if(beaker)
			beaker.forceMove(get_turf(src))
			user.visible_message(SPAN_NOTICE("\The [user] removes \the [beaker] from \the [src]."), SPAN_NOTICE("You remove \the [beaker] from \the [src]."))
		beaker = I
		user.visible_message(SPAN_NOTICE("\The [user] adds \a [I] to \the [src]."), SPAN_NOTICE("You add \a [I] to \the [src]."))

#define MENDER_MODE_TREAT "treat"
#define MENDER_MODE_SPLINT "splint"
#define MENDER_MODE_ANTIBIOTICS "antibiotics"
#define MENDER_MODE_PAINKILLER "painkiller"
#define MENDER_MODE_SCAN "analyze"
#define MENDER_PRIORITY_BLEEDING "bleeding"
#define MENDER_PRIORITY_DAMAGE "damage"
/// Most topical anaesthetic (tramadol) painkiller mode lets into the blood.
#define MENDER_TOPICAL_ANAESTHETIC_MAX 5

/**
 * # Exosuit mender
 *
 * A medical arm for field stabilisation. Click someone next to the exosuit with its hand to work on
 * them, once a second while they're held still. What it does depends on its mode (right-click its
 * hand's HUD button, or click it while selected, to change mode or priority):
 * - Treat: covers the worst wounds in medigel (stops bleeding, disinfects, salves) and knits brute
 *   and burn damage, one limb at a time. Which limb first follows the priority: bleeding (default)
 *   or the most damaged. The limb aimed at goes first if it needs it.
 * - Splint: sets fractured limbs in printed splints, one per second.
 * - Antibiotics: an antiseptic wash that clears germs from wounds and limbs (not organ infections
 *   inside; that's the sleeper's penicillin).
 * - Painkiller: eases the pain of every painful limb, and lets a little anaesthetic through the skin
 *   (capped well below the sleeper's doses).
 * - Analyze: a full health scan, read out to the pilot.
 * Mounted, it also gives the pilots a medical HUD.
 */
/obj/item/mech_equipment/mender
	name = "exosuit medigel-scanner matrix"
	desc = "An exosuit-mounted medical arm with medigel nozzles and radiation emitters, a splint printer, antiseptic and anaesthetic sprayers and a health scanner. Stabilises someone held still in front of it."
	icon_state = "mech_mender"
	restricted_hardpoints = list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND)
	restricted_software = list(MECH_SOFTWARE_MEDICAL)
	active_power_use = 0 //Power is used per second of work
	origin_tech = list(TECH_DATA = 2, TECH_BIO = 3)
	var/list/apply_sounds = list('sounds/effects/spray.ogg', 'sounds/effects/spray2.ogg', 'sounds/effects/spray3.ogg')
	var/mode = MENDER_MODE_TREAT
	/// Which limb treatment goes for first: MENDER_PRIORITY_BLEEDING or MENDER_PRIORITY_DAMAGE.
	var/priority = MENDER_PRIORITY_BLEEDING
	/// Brute and burn knitted per second in treat mode.
	var/heal_rate = 7
	/// Germ level scrubbed per second from each limb and wound in antibiotics mode.
	var/germ_scrub = 100
	/// Pain eased per second in painkiller mode.
	var/pain_relief = 20
	/// Power per second of work.
	var/work_power = 0.05 KILOWATTS
	/// Power to print a splint.
	var/splint_power = 0.5 KILOWATTS
	/// TRUE while working on someone.
	var/working = FALSE
	var/obj/item/device/scanner/health/scanner = null

/obj/item/mech_equipment/mender/attack_self(mob/user)
	. = ..()
	if(!.)
		return
	var/list/choices = list(
		"treat" = MENDER_MODE_TREAT,
		"splint" = MENDER_MODE_SPLINT,
		"antibiotics" = MENDER_MODE_ANTIBIOTICS,
		"painkiller" = MENDER_MODE_PAINKILLER,
		"analyze" = MENDER_MODE_SCAN,
		"first: [priority]" = "priority",
	)
	var/picked = input(user, "Mode: [mode]. Treating [priority] first.", "[src]") as null|anything in choices
	if(!picked || !owner || !(user in owner.pilots))
		return
	if(choices[picked] == "priority")
		priority = priority == MENDER_PRIORITY_BLEEDING ? MENDER_PRIORITY_DAMAGE : MENDER_PRIORITY_BLEEDING
		to_chat(user, SPAN_NOTICE("\The [src] will treat the worst [priority == MENDER_PRIORITY_BLEEDING ? "bleeding" : "damage"] first."))
		return
	mode = choices[picked]
	to_chat(user, SPAN_NOTICE("\The [src] is set to [mode]."))

/obj/item/mech_equipment/mender/get_hardpoint_maptext()
	switch(mode)
		if(MENDER_MODE_TREAT)
			return priority == MENDER_PRIORITY_BLEEDING ? "TREAT-B" : "TREAT-D"
		if(MENDER_MODE_SPLINT)
			return "SPLINT"
		if(MENDER_MODE_ANTIBIOTICS)
			return "GERMS"
		if(MENDER_MODE_PAINKILLER)
			return "PAIN"
	return "SCAN"

/obj/item/mech_equipment/mender/afterattack(atom/target, mob/living/user, inrange, params)
	. = ..()
	if (!.)
		return
	if(isturf(target))
		target = locate(/mob/living) in target
	if(!isliving(target))
		return
	var/mob/living/patient = target
	if(mode == MENDER_MODE_SCAN)
		if(ishuman(patient))
			medical_scan_action(patient, user, scanner)
		return
	if(working)
		return
	var/zone = user.zone_sel ? user.zone_sel.selecting : BP_CHEST
	if(!needs_work(patient, zone))
		to_chat(user, SPAN_NOTICE("\The [patient] needs nothing \the [src] can do in [mode] mode."))
		return
	owner.visible_message(SPAN_NOTICE("\The [owner] starts working on \the [patient] ([mode])."))
	working = TRUE
	while(do_after(user, 1 SECOND, patient, DO_SHOW_USER | DO_BOTH_CAN_TURN | DO_USER_IGNORE_ITEM))
		if(QDELETED(src) || !owner || !owner.Adjacent(patient))
			break
		var/obj/item/cell/C = get_cell()
		if(!C?.checked_use(work_power * CELLRATE))
			to_chat(user, SPAN_WARNING("Not enough power to keep going."))
			break
		if(!work_on(patient, user, zone) || !needs_work(patient, zone))
			to_chat(user, SPAN_NOTICE("Done: nothing more to [mode == MENDER_MODE_TREAT ? "treat" : "do"] on \the [patient]."))
			break
	working = FALSE

/// TRUE if the current mode has anything to do on `patient`.
/obj/item/mech_equipment/mender/proc/needs_work(mob/living/patient, zone)
	var/mob/living/carbon/human/H = patient
	switch(mode)
		if(MENDER_MODE_TREAT)
			if(!ishuman(H))
				return patient.getBruteLoss() || patient.getFireLoss()
			return !!get_treatment_limb(H, zone)
		if(MENDER_MODE_SPLINT)
			return ishuman(H) && !!get_unsplinted_fracture(H, zone)
		if(MENDER_MODE_ANTIBIOTICS)
			return ishuman(H) && get_germ_level(H) > 0
		if(MENDER_MODE_PAINKILLER)
			return ishuman(H) && get_pain_level(H) > 5
	return FALSE

/// One second's work. Returns FALSE if there was nothing to do.
/obj/item/mech_equipment/mender/proc/work_on(mob/living/patient, mob/living/user, zone)
	if(!ishuman(patient))
		if(mode != MENDER_MODE_TREAT)
			return FALSE
		patient.heal_overall_damage(heal_rate, heal_rate)
		playsound(owner, pick(apply_sounds), 25, TRUE)
		return TRUE
	var/mob/living/carbon/human/H = patient
	switch(mode)
		if(MENDER_MODE_TREAT)
			return treat(H, zone)
		if(MENDER_MODE_SPLINT)
			return splint(H, zone)
		if(MENDER_MODE_ANTIBIOTICS)
			return disinfect(H)
		if(MENDER_MODE_PAINKILLER)
			return ease_pain(H)
	return FALSE

/// TRUE if `limb` has untreated wounds or damage to knit.
/obj/item/mech_equipment/mender/proc/limb_needs_treatment(obj/item/organ/external/limb)
	if(!limb || BP_IS_ROBOTIC(limb))
		return FALSE
	if(limb.brute_dam || limb.burn_dam)
		return TRUE
	for(var/datum/wound/W as anything in limb.wounds)
		if(!(W.bandaged && W.disinfected && W.salved))
			return TRUE
	return FALSE

/// The limb treatment works on next: the one aimed at if it needs it, otherwise by priority.
/obj/item/mech_equipment/mender/proc/get_treatment_limb(mob/living/carbon/human/H, zone)
	var/obj/item/organ/external/aimed = H.get_organ(zone)
	if(limb_needs_treatment(aimed))
		return aimed
	var/obj/item/organ/external/best
	var/best_score = 0
	for(var/obj/item/organ/external/limb in H.organs)
		if(!limb_needs_treatment(limb))
			continue
		var/bleed = (limb.status & ORGAN_BLEEDING) ? 1 : 0
		var/damage = limb.brute_dam + limb.burn_dam
		// Bleeding first by default: any bleeding outranks any amount of plain damage.
		var/score = 1 + (priority == MENDER_PRIORITY_BLEEDING ? (bleed * 1000 + damage) : (damage * 1000 + bleed))
		if(score > best_score)
			best = limb
			best_score = score
	return best

/// Covers the limb's untreated wounds in medigel and knits some of its damage.
/obj/item/mech_equipment/mender/proc/treat(mob/living/carbon/human/H, zone)
	var/obj/item/organ/external/limb = get_treatment_limb(H, zone)
	if(!limb)
		return FALSE
	var/covered = FALSE
	for(var/datum/wound/W as anything in limb.wounds)
		if(W.bandaged && W.disinfected && W.salved)
			continue
		if(W.current_stage <= W.max_bleeding_stage)
			owner.visible_message(SPAN_NOTICE("\The [owner] covers \a [W.desc] on \the [H]'s [limb.name] with large globs of medigel."))
		else
			owner.visible_message(SPAN_NOTICE("\The [owner] sprays \a [W.desc] on \the [H]'s [limb.name] with a fine layer of medigel."))
		W.bandage()
		W.disinfect()
		W.salve()
		covered = TRUE
		break // One wound a second.
	if(limb.brute_dam || limb.burn_dam)
		limb.heal_damage(heal_rate, heal_rate, robo_repair = FALSE)
	playsound(owner, pick(apply_sounds), 25, TRUE)
	if(covered && H.stat == UNCONSCIOUS && prob(25))
		to_chat(H, SPAN_NOTICE(SPAN_BOLD("... [pick("feels better", "hurts less")] ...")))
	limb.update_damages()
	H.update_bandages(TRUE)
	return TRUE

/// A fractured limb without a splint: the one aimed at, or else the most damaged.
/obj/item/mech_equipment/mender/proc/get_unsplinted_fracture(mob/living/carbon/human/H, zone)
	var/obj/item/organ/external/aimed = H.get_organ(zone)
	if(aimed && !aimed.splinted && (aimed.status & ORGAN_BROKEN) && (aimed.limb_flags & ORGAN_FLAG_CAN_BREAK))
		return aimed
	var/obj/item/organ/external/worst
	for(var/obj/item/organ/external/limb in H.organs)
		if(limb.splinted || !(limb.status & ORGAN_BROKEN) || !(limb.limb_flags & ORGAN_FLAG_CAN_BREAK))
			continue
		if(!worst || limb.brute_dam > worst.brute_dam)
			worst = limb
	return worst

/// Prints a splint and sets a fractured limb in it.
/obj/item/mech_equipment/mender/proc/splint(mob/living/carbon/human/H, zone)
	var/obj/item/organ/external/limb = get_unsplinted_fracture(H, zone)
	if(!limb)
		return FALSE
	var/obj/item/cell/C = get_cell()
	if(!C?.checked_use(splint_power * CELLRATE))
		return FALSE
	var/obj/item/stack/medical/splint/S = new(limb, 1)
	if(!limb.apply_splint(S))
		qdel(S)
		return FALSE
	add_verb(H, /mob/living/carbon/human/proc/remove_splints)
	owner.visible_message(SPAN_NOTICE("\The [owner] sets \the [H]'s [limb.name] in a splint."))
	playsound(owner, 'sounds/effects/rustle1.ogg', 30, TRUE)
	return TRUE

/// Total germ level on the patient's limbs and wounds.
/obj/item/mech_equipment/mender/proc/get_germ_level(mob/living/carbon/human/H)
	. = 0
	for(var/obj/item/organ/external/limb in H.organs)
		. += limb.germ_level
		for(var/datum/wound/W as anything in limb.wounds)
			. += W.germ_level
			if(!W.disinfected)
				. += 1

/obj/item/mech_equipment/mender/proc/disinfect(mob/living/carbon/human/H)
	var/worked = FALSE
	for(var/obj/item/organ/external/limb in H.organs)
		if(limb.germ_level > 0)
			limb.germ_level = max(0, limb.germ_level - germ_scrub)
			worked = TRUE
		for(var/datum/wound/W as anything in limb.wounds)
			if(W.germ_level > 0 || !W.disinfected)
				W.germ_level = max(0, W.germ_level - germ_scrub)
				W.disinfect()
				worked = TRUE
	if(worked)
		owner.visible_message(SPAN_NOTICE("\The [owner] washes \the [H]'s wounds with antiseptic."))
		playsound(owner, pick(apply_sounds), 25, TRUE)
	return worked

/// Total pain on the patient's limbs.
/obj/item/mech_equipment/mender/proc/get_pain_level(mob/living/carbon/human/H)
	. = 0
	for(var/obj/item/organ/external/limb in H.organs)
		. += limb.pain

/// Eases the pain of every painful limb, and lets a little anaesthetic through the skin.
/obj/item/mech_equipment/mender/proc/ease_pain(mob/living/carbon/human/H)
	var/worked = FALSE
	for(var/obj/item/organ/external/limb in H.organs)
		if(limb.pain > 0)
			limb.pain = max(0, limb.pain - pain_relief)
			worked = TRUE
	if(worked && H.reagents && H.reagents.get_reagent_amount(/datum/reagent/medicine/painkiller/tramadol) < MENDER_TOPICAL_ANAESTHETIC_MAX)
		H.reagents.add_reagent(/datum/reagent/medicine/painkiller/tramadol, 1)
	if(worked)
		playsound(owner, pick(apply_sounds), 20, TRUE)
	return worked

/// Pilots of an exosuit with a mender see a medical HUD. Called from the pilot's own Life.
/mob/living/exosuit/proc/process_pilot_huds(mob/living/pilot)
	for(var/hardpoint in hardpoints)
		if(istype(hardpoints[hardpoint], /obj/item/mech_equipment/mender))
			process_med_hud(pilot, TRUE)
			return

/mob/living/handle_hud_glasses()
	. = ..()
	var/mob/living/exosuit/E = loc
	if(istype(E) && (src in E.pilots))
		E.process_pilot_huds(src)

/obj/item/device/scanner/health/mech
	name = "exosuit health analyzer"

#undef MENDER_MODE_TREAT
#undef MENDER_MODE_SPLINT
#undef MENDER_MODE_ANTIBIOTICS
#undef MENDER_MODE_PAINKILLER
#undef MENDER_MODE_SCAN
#undef MENDER_PRIORITY_BLEEDING
#undef MENDER_PRIORITY_DAMAGE
#undef MENDER_TOPICAL_ANAESTHETIC_MAX


