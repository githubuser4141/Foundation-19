/*
 * Armed hands, mouse buttons, wind-up punches and hotkeys.
 *
 * Hands are armed or safe, each on its own (click a hand's HUD button, or its equipment icon). An
 * armed left hand is used by left clicks, an armed right hand by right clicks. A click with a safe
 * or empty hand punches with that hand's arm (see the melee arm setting). One other hardpoint (a
 * shoulder, the back or the head) can be selected as before: left clicks use it while the left
 * hand is safe. Right-clicking a hand's HUD button or equipment icon works its control instead:
 * reload or fire mode for guns, mode for the mender, on and off for the baton.
 *
 * While piloting, right-clicks go to the exosuit instead of opening the context menu.
 *
 * Punches are telegraphed: the exosuit draws its arm back and the blow lands after the arm's action
 * delay, if the target is still in reach. A target that steps away in time dodges it.
 *
 * Hotkeys are bound from the SETUP menu and stored on the exosuit.
 */

/mob/living/exosuit
	/// Hand hardpoint -> TRUE while armed. Armed hands fire with their own mouse button.
	var/list/armed_hands = list()
	/// Hand whose mouse button made the click being processed, or null.
	var/click_hand
	/// Clicks being routed right now. Equipment that works over time (the mender, sleeper, clamp)
	/// sleeps inside its click, so another click can start before the first one finishes.
	var/routed_clicks = 0
	/// The pilot's own selection, kept while routed clicks swap in the system they use.
	var/obj/item/mech_equipment/real_selected_system
	var/real_selected_hardpoint
	/// TRUE while a punch is winding up.
	var/punch_winding_up = FALSE
	/// Key -> hotkey action id (see GLOB.exosuit_hotkey_actions).
	var/list/hotkeys = list()
	/// Pilot -> hotkey action id, while waiting for that pilot to press the key to bind.
	var/list/hotkey_capture

/proc/is_hand_hardpoint(hardpoint)
	return hardpoint == HARDPOINT_LEFT_HAND || hardpoint == HARDPOINT_RIGHT_HAND

/*
 * Arming hands.
 */

/// Arms (`armed` TRUE) or safes a hand. Returns TRUE if it changed.
/mob/living/exosuit/proc/set_hand_armed(hardpoint, armed, mob/user)
	if(!is_hand_hardpoint(hardpoint) || !(hardpoint in hardpoints))
		return FALSE
	if(!!armed_hands[hardpoint] == !!armed)
		return FALSE
	if(armed)
		armed_hands[hardpoint] = TRUE
	else
		armed_hands -= hardpoint
	var/obj/item/mech_equipment/equip = hardpoints[hardpoint]
	equip?.on_hand_armed(armed, user)
	var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[hardpoint]
	if(H)
		H.icon_state = armed ? "[initial(H.icon_state)]_selected" : initial(H.icon_state)
	if(user)
		to_chat(user, SPAN_NOTICE("[capitalize(hardpoint)] [armed ? "armed" : "safe"][equip ? ": [equip]" : ""]."))
	playsound(src, armed ? 'sounds/weapons/guns/interaction/rifle_boltforward.ogg' : 'sounds/machines/click.ogg', 30, TRUE)
	return TRUE

/// Called when the hand this is mounted in is armed or made safe.
/obj/item/mech_equipment/proc/on_hand_armed(armed, mob/user)
	return

/obj/item/mech_equipment/stun_baton/on_hand_armed(armed, mob/user)
	set_active(armed, user)

/// A hand's control: what right-clicking its button or icon does.
/mob/living/exosuit/proc/use_hand_control(hardpoint, mob/user)
	var/obj/item/mech_equipment/equip = hardpoints[hardpoint]
	if(!equip)
		to_chat(user, SPAN_WARNING("Nothing is mounted on your [hardpoint]."))
		return
	if(!hatch_closed && !(equip.equipment_flags & ME_BYPASS_INTERFACE))
		to_chat(user, SPAN_WARNING("Error: Hardpoint interface disabled while [get_hatch_name()] is open."))
		return
	equip.attack_self(user)

/// The system a click with `right` (the right mouse button) uses, as list(system, hardpoint).
/// `chosen_system` and `chosen_hardpoint` are the pilot's own selection, if not the current one.
/mob/living/exosuit/proc/get_click_system(right, chosen_system = selected_system, chosen_hardpoint = selected_hardpoint)
	if(routed_clicks && chosen_system == selected_system)
		chosen_system = real_selected_system
		chosen_hardpoint = real_selected_hardpoint
	var/hand = right ? HARDPOINT_RIGHT_HAND : HARDPOINT_LEFT_HAND
	if(armed_hands[hand] && hardpoints[hand])
		return list(hardpoints[hand], hand)
	if(right || is_hand_hardpoint(chosen_hardpoint))
		return list(null, null)
	return list(chosen_system, chosen_hardpoint)

// Routes clicks by mouse button, then lets the normal exosuit click handling do the rest.
/mob/living/exosuit/ClickOn(atom/A, params, mob/user)
	if(!user)
		return handle_click(A, params, user)
	var/list/modifiers = params2list(params)
	var/right = !!modifiers["right"]

	// Clicking a mounted piece of equipment's icon on the HUD.
	var/hardpoint = istype(A, /obj/item/mech_equipment) ? get_inventory_slot(A) : null
	if(hardpoint && !modifiers["shift"] && !modifiers["ctrl"] && !modifiers["alt"] && (user in pilots))
		if(is_hand_hardpoint(hardpoint))
			if(right)
				use_hand_control(hardpoint, user)
			else
				set_hand_armed(hardpoint, !armed_hands[hardpoint], user)
			return
		if(right || selected_hardpoint == hardpoint)
			var/obj/item/mech_equipment/equip = A
			if(!(equip.equipment_flags & ME_NOT_SELECTABLE))
				equip.attack_self(user)
				return
		else if(!(A:equipment_flags & ME_NOT_SELECTABLE))
			var/atom/movable/screen/exosuit/hardpoint/H = hardpoint_hud_elements[hardpoint]
			if(set_hardpoint(hardpoint) && H)
				H.icon_state = "[initial(H.icon_state)]_selected"
			return

	// Only the outermost click remembers the pilot's own selection, and only it puts it back.
	if(!routed_clicks)
		real_selected_system = selected_system
		real_selected_hardpoint = selected_hardpoint
	var/list/use = get_click_system(right, real_selected_system, real_selected_hardpoint)
	selected_system = use[1]
	selected_hardpoint = use[2]
	click_hand = right ? HARDPOINT_RIGHT_HAND : HARDPOINT_LEFT_HAND
	if(right)
		modifiers -= "right"
		params = list2params(modifiers)
	routed_clicks++
	. = handle_click(A, params, user)
	routed_clicks--
	click_hand = null
	if(routed_clicks)
		return
	// Put the selection back, unless it went away during the click.
	if(real_selected_system && !(real_selected_system in hardpoints_list()))
		real_selected_system = null
		real_selected_hardpoint = null
	selected_system = real_selected_system
	selected_hardpoint = real_selected_hardpoint
	real_selected_system = null
	real_selected_hardpoint = null

/// Equipment currently mounted.
/mob/living/exosuit/proc/hardpoints_list()
	. = list()
	for(var/hardpoint in hardpoints)
		if(hardpoints[hardpoint])
			. += hardpoints[hardpoint]

/// While piloting, right-clicks reach the exosuit instead of opening the context menu.
/datum/click_handler/default/mech/Enter()
	. = ..()
	user?.client?.show_popup_menus = FALSE

/datum/click_handler/default/mech/Exit()
	. = ..()
	var/client/C = user?.client || user?.my_client
	if(C)
		C.show_popup_menus = TRUE

/// Called by eject() once `user` is out.
/mob/living/exosuit/proc/pilot_left(mob/user)
	if(user?.client)
		user.client.show_popup_menus = TRUE
	if(!LAZYLEN(pilots) && length(armed_hands))
		for(var/hand in armed_hands.Copy())
			set_hand_armed(hand, FALSE)

/*
 * Wind-up punches.
 */

/**
 * Draws back `arm` and, after the wind-up, hits `target` if it's still in reach.
 * Returns TRUE if the blow landed.
 */
/mob/living/exosuit/proc/wind_up_punch(mob/user, atom/target, obj/item/mech_component/manipulators/arm)
	if(punch_winding_up || !arm?.is_functional())
		return FALSE
	punch_winding_up = TRUE
	visible_message(SPAN_DANGER("\The [src] draws back its [arm.side ? "[arm.side] " : ""]arm, winding up a blow at \the [target]!"), SPAN_WARNING("You hear heavy hydraulics winding up."))
	playsound(src, 'sounds/mecha/hydraulic.ogg', 50, TRUE)
	setClickCooldown(arm.action_delay)
	var/ready = do_after(user, arm.action_delay, target, DO_SHOW_USER | DO_BOTH_CAN_TURN | DO_TARGET_CAN_MOVE | DO_USER_IGNORE_ITEM, extra_checks = CALLBACK(src, PROC_REF(can_finish_punch), user, target, arm))
	punch_winding_up = FALSE
	if(QDELETED(src) || QDELETED(target) || !(user in pilots))
		return FALSE
	if(!ready || !Adjacent(target))
		visible_message(SPAN_WARNING("\The [src]'s blow swings through empty air!"))
		playsound(src, 'sounds/weapons/punchmiss.ogg', 40, TRUE)
		return FALSE
	target.attack_generic(src, arm.melee_damage, "attacked")
	return TRUE

/// Wind-up check: the arm still works and the pilot is still at the controls.
/mob/living/exosuit/proc/can_finish_punch(mob/user, atom/target, obj/item/mech_component/manipulators/arm)
	return !QDELETED(target) && (arm in get_arm_parts()) && arm.is_functional() && (user in pilots) && power == MECH_POWER_ON && !flipped

/*
 * Hotkeys.
 */

/// Hotkey actions: id -> name shown in the menu.
GLOBAL_LIST_INIT(exosuit_hotkey_actions, list(
	"reload_left" = "reload left hand",
	"reload_right" = "reload right hand",
	"arm_left" = "arm/safe left hand",
	"arm_right" = "arm/safe right hand",
	"spotlight" = "spotlights",
	"shield" = "shields",
	"power" = "power",
	"hatch" = "hatch",
	"hatch_lock" = "hatch lock",
	"hardpoint_lock" = "hardpoint lock",
	"hands" = "own hands",
	"sensors" = "sensors",
	"air" = "airtank",
	"eject" = "eject",
))

/mob/living/key_down(key, client/user)
	var/mob/living/exosuit/E = loc
	if(istype(E) && (src in E.pilots))
		INVOKE_ASYNC(E, TYPE_PROC_REF(/mob/living/exosuit, handle_hotkey), src, key)
	return ..()

/// Key names as BYOND sends them, with single letters upper-cased so "r" and "R" match.
/proc/normalize_exosuit_hotkey(key)
	return length(key) == 1 ? uppertext(key) : key

/**
 * A pilot pressed `key`. While binding a hotkey, the key gets bound; otherwise it runs whatever
 * action is bound to it. Returns TRUE if the key did something.
 */
/mob/living/exosuit/proc/handle_hotkey(mob/living/pilot, key)
	if(!(pilot in pilots))
		return FALSE
	var/capturing = LAZYACCESS(hotkey_capture, pilot)
	if(capturing)
		return capture_hotkey(pilot, key, capturing)
	var/action = hotkeys[normalize_exosuit_hotkey(key)]
	if(!action || pilot.incapacitated())
		return FALSE
	run_hotkey_action(action, pilot)
	return TRUE

/// Starts waiting for `pilot` to press the key for `action`.
/mob/living/exosuit/proc/start_hotkey_capture(mob/living/pilot, action)
	LAZYSET(hotkey_capture, pilot, action)
	to_chat(pilot, SPAN_NOTICE("Press the key for <b>[GLOB.exosuit_hotkey_actions[action]]</b>. Escape cancels, Backspace clears it."))
	addtimer(CALLBACK(src, PROC_REF(end_hotkey_capture), pilot, action), 10 SECONDS)

/mob/living/exosuit/proc/end_hotkey_capture(mob/living/pilot, action)
	if(LAZYACCESS(hotkey_capture, pilot) != action)
		return
	LAZYREMOVE(hotkey_capture, pilot)
	to_chat(pilot, SPAN_WARNING("No key pressed. Hotkey not changed."))

/// Binds `key` to `action`, replacing whatever it was bound to. Returns TRUE if it was bound.
/mob/living/exosuit/proc/capture_hotkey(mob/living/pilot, key, action)
	if(key in list("Shift", "Ctrl", "Alt", "AltCtrl", "AltShift", "CtrlShift", "AltCtrlShift"))
		return FALSE // Wait for a real key.
	LAZYREMOVE(hotkey_capture, pilot)
	var/action_name = GLOB.exosuit_hotkey_actions[action]
	if(key == "Escape")
		to_chat(pilot, SPAN_NOTICE("Hotkey not changed."))
		return FALSE
	if(key == "Back" || key == "Delete")
		clear_hotkey(action)
		to_chat(pilot, SPAN_NOTICE("Cleared the hotkey for [action_name]."))
		return TRUE
	return bind_hotkey(key, action, pilot)

/// Binds `key` to `action` (one key per action). Movement keys are refused.
/mob/living/exosuit/proc/bind_hotkey(key, action, mob/living/pilot)
	key = normalize_exosuit_hotkey(key)
	if(!(action in GLOB.exosuit_hotkey_actions) || !key)
		return FALSE
	if(pilot?.client?.movement_keys[key])
		to_chat(pilot, SPAN_WARNING("[key] moves the exosuit. Pick another key."))
		return FALSE
	clear_hotkey(action)
	hotkeys[key] = action
	if(pilot)
		to_chat(pilot, SPAN_NOTICE("[key] now works the [GLOB.exosuit_hotkey_actions[action]]."))
		var/list/also_bound = pilot.client?.prefs?.key_bindings[key]
		if(length(also_bound))
			to_chat(pilot, SPAN_WARNING("[key] is also bound to [english_list(also_bound)] in your keybindings, which will still happen too."))
	return TRUE

/mob/living/exosuit/proc/clear_hotkey(action)
	for(var/key in hotkeys.Copy())
		if(hotkeys[key] == action)
			hotkeys -= key

/// The key bound to `action`, or null.
/mob/living/exosuit/proc/get_hotkey(action)
	for(var/key in hotkeys)
		if(hotkeys[key] == action)
			return key
	return null

/// Hotkey part of the SETUP menu: pick an action, then press its key.
/mob/living/exosuit/proc/open_hotkey_menu(mob/user)
	var/list/choices = list()
	for(var/action in GLOB.exosuit_hotkey_actions)
		var/key = get_hotkey(action)
		choices["[GLOB.exosuit_hotkey_actions[action]]: [key || "none"]"] = action
	var/picked = input(user, "Pick an action, then press its key.", "[src] hotkeys") as null|anything in choices
	if(!picked || !(user in pilots))
		return
	start_hotkey_capture(user, choices[picked])

/// Clicks the HUD toggle of `type` as `pilot`.
/mob/living/exosuit/proc/press_hud_toggle(type, mob/living/pilot)
	var/atom/movable/screen/exosuit/toggle/T = locate(type) in hud_elements
	if(!T)
		return FALSE
	var/old_usr = usr
	usr = pilot
	T.toggled()
	usr = old_usr
	return TRUE

/// Does a hotkey action.
/mob/living/exosuit/proc/run_hotkey_action(action, mob/living/pilot)
	switch(action)
		if("reload_left", "reload_right")
			var/hand = action == "reload_left" ? HARDPOINT_LEFT_HAND : HARDPOINT_RIGHT_HAND
			var/obj/item/mech_equipment/mounted_system/ballistic/mount = hardpoints[hand]
			if(!istype(mount))
				to_chat(pilot, SPAN_WARNING("Nothing to reload on your [hand]."))
				return
			var/obj/item/gun/mech_ballistic/gun = mount.get_gun()
			gun?.reload(pilot)
		if("arm_left")
			set_hand_armed(HARDPOINT_LEFT_HAND, !armed_hands[HARDPOINT_LEFT_HAND], pilot)
		if("arm_right")
			set_hand_armed(HARDPOINT_RIGHT_HAND, !armed_hands[HARDPOINT_RIGHT_HAND], pilot)
		if("spotlight")
			var/found = FALSE
			for(var/hardpoint in hardpoints)
				var/obj/item/mech_equipment/light/L = hardpoints[hardpoint]
				if(istype(L))
					found = TRUE
					L.attack_self(pilot)
			if(!found)
				to_chat(pilot, SPAN_WARNING("No spotlight mounted."))
		if("shield")
			var/found = FALSE
			for(var/hardpoint in hardpoints)
				var/obj/item/mech_equipment/equip = hardpoints[hardpoint]
				if(istype(equip, /obj/item/mech_equipment/shields) || istype(equip, /obj/item/mech_equipment/ballistic_shield))
					found = TRUE
					equip.attack_self(pilot)
			if(!found)
				to_chat(pilot, SPAN_WARNING("No shield mounted."))
		if("power")
			toggle_power(pilot)
		if("hatch")
			press_hud_toggle(/atom/movable/screen/exosuit/toggle/hatch_open, pilot)
		if("hatch_lock")
			press_hud_toggle(/atom/movable/screen/exosuit/toggle/hatch, pilot)
		if("hardpoint_lock")
			press_hud_toggle(/atom/movable/screen/exosuit/toggle/hardpoint, pilot)
		if("hands")
			press_hud_toggle(/atom/movable/screen/exosuit/toggle/hands, pilot)
		if("sensors")
			press_hud_toggle(/atom/movable/screen/exosuit/toggle/camera, pilot)
		if("air")
			if(!press_hud_toggle(/atom/movable/screen/exosuit/toggle/air, pilot))
				to_chat(pilot, SPAN_WARNING("This cockpit has no airtank."))
		if("eject")
			eject(pilot)
