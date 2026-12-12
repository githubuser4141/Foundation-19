/*
 * Exosuit settings, from the SETTINGS button on the pilot HUD. They're stored on the exosuit, so
 * they stay with it from pilot to pilot.
 *
 * - Melee arm: which arm punches (the strongest, left only, right only, or taking turns).
 * - Auto-reload: guns reload from their reserve as soon as they run dry.
 * - Auto hatch: the hatch shuts shortly after a pilot climbs in, once there's power.
 * - Low-power alarm and smashing through obstacles by walking into them.
 * - Spotlight: colour, hue (turned in steps) and brightness (also sets reach).
 *
 * Also here: reaching out of the cockpit (the HANDS button). With the hatch open and HANDS on, the
 * pilot's clicks go to their own hands instead of the exosuit: they can open doors, pick things up,
 * use consoles and hand things over next to the exosuit. The crawler's open seat faces into its
 * armour: its pilot can't reach anything in front.
 */

#define MECH_MELEE_BUTTON "by mouse button"
#define MECH_MELEE_STRONGEST "strongest arm"
#define MECH_MELEE_LEFT "left arm only"
#define MECH_MELEE_RIGHT "right arm only"
#define MECH_MELEE_ALTERNATE "take turns"

/// Low-power alarm thresholds to cycle through, in percent. 0 is off.
#define MECH_LOW_POWER_STEPS list(0, 10, 25, 50)
/// Spotlight brightness levels to cycle through, in percent.
#define MECH_SPOTLIGHT_BRIGHTNESS_STEPS list(50, 75, 100, 150, 200)
/// How far one hue step turns the spotlight's colour, in degrees.
#define MECH_SPOTLIGHT_HUE_STEP 30

/mob/living/exosuit
	/// Which arm punches.
	var/melee_arm_mode = MECH_MELEE_BUTTON
	/// Hand that threw the last punch, for MECH_MELEE_ALTERNATE.
	var/last_punch_hand = HARDPOINT_RIGHT_HAND
	/// Guns reload from their reserve as soon as they run empty.
	var/auto_reload = TRUE
	/// Shut the hatch shortly after a pilot climbs in. Needs power.
	var/auto_close_hatch = FALSE
	/// Warn the pilot when the cell drops below this percentage. 0 is off.
	var/low_power_alarm = 25
	/// TRUE once the low-power alarm has gone off, until the cell is back above the threshold.
	var/low_power_warned = FALSE
	/// Walking into an obstacle punches it.
	var/smash_obstacles = FALSE
	/// Spotlight colour, before the hue shift.
	var/spotlight_color = "#ffffff"
	/// Degrees the spotlight colour's hue is turned (-180 to 180).
	var/spotlight_hue = 0
	/// Spotlight brightness in percent. Brighter reaches further and drains more power.
	var/spotlight_brightness = 100
	/// The pilot is using their own hands (HANDS). Only works with the hatch open.
	var/reaching_out = FALSE

/*
 * Melee arm.
 */

/// The hand whose arm punches, following melee_arm_mode.
/mob/living/exosuit/proc/get_punching_hand()
	switch(melee_arm_mode)
		if(MECH_MELEE_BUTTON)
			if(click_hand)
				return click_hand
		if(MECH_MELEE_LEFT)
			return HARDPOINT_LEFT_HAND
		if(MECH_MELEE_RIGHT)
			return HARDPOINT_RIGHT_HAND
		if(MECH_MELEE_ALTERNATE)
			var/next_hand = last_punch_hand == HARDPOINT_LEFT_HAND ? HARDPOINT_RIGHT_HAND : HARDPOINT_LEFT_HAND
			var/obj/item/mech_component/manipulators/next_arm = get_arm_for_hand(next_hand)
			if(!next_arm?.is_functional())
				next_hand = last_punch_hand
			return next_hand
	var/best_hand
	var/best_damage = -1
	for(var/hand in list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND))
		var/obj/item/mech_component/manipulators/arm = get_arm_for_hand(hand)
		if(arm?.is_functional() && arm.melee_damage > best_damage)
			best_hand = hand
			best_damage = arm.melee_damage
	return best_hand

/// The arm that punches next, or null if it doesn't work.
/mob/living/exosuit/proc/get_punching_arm()
	var/hand = get_punching_hand()
	var/obj/item/mech_component/manipulators/arm = get_arm_for_hand(hand)
	if(!arm?.is_functional())
		return null
	last_punch_hand = hand
	return arm

/*
 * Settings menu.
 */

/mob/living/exosuit/proc/open_settings_menu(mob/user)
	while(TRUE)
		if(!(user in pilots) || user.incapacitated())
			return
		var/list/choices = list(
			"melee arm: [melee_arm_mode]" = "melee",
			"hotkeys..." = "hotkeys",
			"auto-reload: [auto_reload ? "on" : "off"]" = "reload",
			"auto hatch on entry: [auto_close_hatch ? "on" : "off"]" = "hatch",
			"low-power alarm: [low_power_alarm ? "[low_power_alarm]%" : "off"]" = "alarm",
			"smash obstacles: [smash_obstacles ? "on" : "off"]" = "smash",
			"spotlight colour" = "colour",
			"spotlight hue: [spotlight_hue]°" = "hue",
			"spotlight brightness: [spotlight_brightness]%" = "brightness",
		)
		var/picked = input(user, "Exosuit settings. They stay with the exosuit.", "[src] settings") as null|anything in choices
		if(!picked || !(user in pilots))
			return
		switch(choices[picked])
			if("melee")
				var/list/modes = list(MECH_MELEE_BUTTON, MECH_MELEE_STRONGEST, MECH_MELEE_LEFT, MECH_MELEE_RIGHT, MECH_MELEE_ALTERNATE)
				melee_arm_mode = modes[(modes.Find(melee_arm_mode) % length(modes)) + 1]
			if("hotkeys")
				open_hotkey_menu(user)
				return
			if("reload")
				auto_reload = !auto_reload
			if("hatch")
				auto_close_hatch = !auto_close_hatch
			if("alarm")
				var/list/steps = MECH_LOW_POWER_STEPS
				low_power_alarm = steps[(steps.Find(low_power_alarm) % length(steps)) + 1]
				low_power_warned = FALSE
			if("smash")
				smash_obstacles = !smash_obstacles
			if("colour")
				var/new_colour = input(user, "Spotlight colour", "[src]", spotlight_color) as color|null
				if(new_colour && (user in pilots))
					spotlight_color = new_colour
					update_spotlights()
			if("hue")
				var/new_hue = spotlight_hue + MECH_SPOTLIGHT_HUE_STEP
				if(new_hue > 180)
					new_hue -= 360
				spotlight_hue = new_hue
				update_spotlights()
			if("brightness")
				var/list/steps = MECH_SPOTLIGHT_BRIGHTNESS_STEPS
				spotlight_brightness = steps[(steps.Find(spotlight_brightness) % length(steps)) + 1]
				update_spotlights()
		playsound(src, 'sounds/machines/twobeep.ogg', 30, TRUE)

/// The spotlight colour after the hue shift.
/mob/living/exosuit/proc/get_spotlight_colour()
	if(!spotlight_hue)
		return spotlight_color
	var/list/hsv = rgb2num(spotlight_color, COLORSPACE_HSV)
	// Pale colours have no hue to turn: give them a light tint instead.
	var/saturation = max(hsv[2], 35)
	return rgb((hsv[1] + spotlight_hue + 360) % 360, saturation, hsv[3], space = COLORSPACE_HSV)

/// Reapplies colour and brightness to every mounted light.
/mob/living/exosuit/proc/update_spotlights()
	for(var/hardpoint in hardpoints)
		var/obj/item/mech_equipment/light/L = hardpoints[hardpoint]
		if(istype(L))
			L.apply_spotlight_settings()

/*
 * Low power, auto hatch, smashing.
 */

/// Called from Life(): beeps once when the cell drops below the alarm threshold.
/mob/living/exosuit/proc/check_low_power_alarm()
	if(!low_power_alarm || !LAZYLEN(pilots))
		return
	var/obj/item/cell/C = get_cell(TRUE, ME_ANY_POWER)
	if(!C || !C.maxcharge)
		return
	var/percent = 100 * C.charge / C.maxcharge
	if(percent >= low_power_alarm)
		low_power_warned = FALSE
		return
	if(low_power_warned)
		return
	low_power_warned = TRUE
	for(var/mob/pilot in pilots)
		to_chat(pilot, SPAN_WARNING("<b>Low power: [round(percent)]% remaining.</b>"))
		sound_to(pilot, sound('sounds/mecha/lowpower.ogg', volume = 50))

/// With auto hatch on, shuts the hatch on a new pilot after a short delay, once there's power.
/mob/living/exosuit/proc/schedule_auto_close(mob/pilot)
	if(!auto_close_hatch || hatch_closed || !body?.has_hatch)
		return
	addtimer(CALLBACK(src, PROC_REF(auto_close_on_entry), pilot), 1.5 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/mob/living/exosuit/proc/auto_close_on_entry(mob/pilot)
	if(QDELETED(src) || !(pilot in pilots) || hatch_closed || !auto_close_hatch || power != MECH_POWER_ON || reaching_out)
		return
	hud_open?.toggled()

/mob/living/exosuit/enter(mob/user)
	. = ..()
	if(.)
		schedule_auto_close(user)

/mob/living/exosuit/Bump(atom/obstacle)
	. = ..()
	if(!smash_obstacles || QDELETED(obstacle) || !LAZYLEN(pilots) || flipped || power != MECH_POWER_ON || !canClick())
		return
	if(!obstacle.density || ismob(obstacle))
		return
	// Doors that are opening, or that will let the exosuit through, aren't in the way.
	if(istype(obstacle, /obj/machinery/door))
		var/obj/machinery/door/D = obstacle
		if(D.operating || D.allowed(src))
			return
	var/obj/item/mech_component/manipulators/arm = get_punching_arm()
	if(!arm)
		return
	if(!get_cell(FALSE, ME_ANY_POWER)?.checked_use(arm.power_use * CELLRATE))
		return
	var/mob/pilot = pilots[1]
	INVOKE_ASYNC(src, PROC_REF(wind_up_punch), pilot, obstacle, arm)

/*
 * Reaching out of the cockpit.
 */

/// TRUE if the pilot can use their own hands right now: HANDS is on and the cockpit's open.
/mob/living/exosuit/proc/can_reach_out()
	return reaching_out && !hatch_closed

/// TRUE if `spot` is in front of an exosuit whose pilot can't reach forwards (no hatch: the crawler).
/mob/living/exosuit/proc/is_in_front_blind_spot(turf/spot)
	if(!body || body.has_hatch || spot == get_turf(src))
		return FALSE
	var/towards = get_dir(src, spot)
	return towards && (towards & dir)

/// Switches HANDS. Returns TRUE if it changed.
/mob/living/exosuit/proc/set_reaching_out(new_reaching, mob/user)
	if(reaching_out == new_reaching)
		return FALSE
	reaching_out = new_reaching
	if(user)
		if(reaching_out && hatch_closed)
			to_chat(user, SPAN_NOTICE("Open the [get_hatch_name()] to reach out."))
		else
			to_chat(user, SPAN_NOTICE(reaching_out ? "You reach out of \the [src] with your own hands." : "You keep your hands on the controls."))
	return TRUE

/datum/click_handler/default/mech/OnClick(atom/A, params)
	var/mob/living/exosuit/E = user.loc
	if(istype(E) && E.can_reach_out() && A != E && !(A in E))
		var/list/modifiers = params2list(params)
		if(!modifiers["shift"])
			var/turf/spot = get_turf(A)
			if(spot && E.is_in_front_blind_spot(spot) && get_dist(E, spot) <= 1)
				to_chat(user, SPAN_WARNING("You can't reach past the front armour!"))
				return
		return user.ClickOn(A, params)
	return ..()

/atom/movable/screen/exosuit/toggle/hands
	name = "reach out with your own hands"
	maptext = "<span style=\"font-family: 'Small Fonts'; -dm-text-outline: 1 black; font-size: 5px;\">HANDS</span>"
	maptext_x = 3
	maptext_y = 12

/atom/movable/screen/exosuit/toggle/hands/toggled()
	. = ..()
	owner.set_reaching_out(., usr)

/atom/movable/screen/exosuit/settings
	name = "exosuit settings"
	icon_state = "small"
	maptext = "<span style=\"font-family: 'Small Fonts'; -dm-text-outline: 1 black; font-size: 5px;\">SETUP</span>"
	maptext_x = 5
	maptext_y = 13
	height = 12

/atom/movable/screen/exosuit/settings/Click()
	if(..())
		owner.open_settings_menu(usr)

#undef MECH_MELEE_BUTTON
#undef MECH_MELEE_STRONGEST
#undef MECH_MELEE_LEFT
#undef MECH_MELEE_RIGHT
#undef MECH_MELEE_ALTERNATE
#undef MECH_LOW_POWER_STEPS
#undef MECH_SPOTLIGHT_BRIGHTNESS_STEPS
#undef MECH_SPOTLIGHT_HUE_STEP
