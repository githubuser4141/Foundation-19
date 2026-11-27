/obj/machinery/cell_charger
	name = "heavy-duty cell charger"
	desc = "A much more powerful version of the standard recharger that is specially designed for charging power cells."
	icon = 'icons/obj/power.dmi'
	icon_state = "ccharger0"
	anchored = TRUE
	idle_power_usage = 5
	active_power_usage = 75 KILOWATTS	//This is the power drawn when charging; set from capacitors in RefreshParts()
	power_channel = EQUIP
	construct_state = /decl/machine_construction/default/panel_closed
	uncreated_component_parts = null
	stat_immune = 0
	machine_name = "heavy-duty cell charger"
	machine_desc = "Charges power cells. Better capacitors charge cells faster."
	/// Charging power with the two basic capacitors it starts with. Scales with total capacitor rating.
	var/base_charge_power = 75 KILOWATTS
	var/obj/item/cell/charging = null
	var/chargelevel = -1

/obj/machinery/cell_charger/on_update_icon()
	icon_state = "ccharger[charging ? 1 : 0]"
	if(charging && !(stat & (BROKEN|NOPOWER)) )
		var/newlevel = 	round(charging.percent() * 4.0 / 99)
		if(chargelevel != newlevel)
			cut_overlays()
			add_overlay("ccharger-o[newlevel]")
			chargelevel = newlevel
	else
		cut_overlays()

/obj/machinery/cell_charger/RefreshParts()
	..()
	// Two basic capacitors (rating 1 each) give the base rate; each rating point above that adds half again.
	var/rating = Clamp(total_component_rating_of_type(/obj/item/stock_parts/capacitor), 1, 10)
	active_power_usage = base_charge_power * rating / 2

/obj/machinery/cell_charger/examine(mob/user, distance)
	. = ..()
	if(distance <= 1)
		to_chat(user, "It charges at [round(active_power_usage / 1000)] kW.")
	if(distance <= 5)
		to_chat(user, "There's [charging ? "a" : "no"] cell in the charger.")
		if(charging)
			to_chat(user, "Current charge: [charging.charge]")

/obj/machinery/cell_charger/attackby(obj/item/W, mob/user)
	if(stat & BROKEN)
		return

	if(istype(W, /obj/item/cell) && anchored)
		if(charging)
			to_chat(user, SPAN_WARNING("There is already a cell in the charger."))
			return
		else
			var/area/a = get_area(loc)
			if(a.power_equip == 0) // There's no APC in this area, don't try to cheat power!
				to_chat(user, SPAN_WARNING("The [name] blinks red as you try to insert the cell!"))
				return
			if(!user.unEquip(W, src))
				return
			charging = W
			set_power()
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
			user.visible_message("[user] inserts a cell into the charger.", "You insert a cell into the charger.")
			chargelevel = -1
		queue_icon_update()
	else if(isWrench(W))
		if(charging)
			to_chat(user, SPAN_WARNING("Remove the cell first!"))
			return

		anchored = !anchored
		set_power()
		to_chat(user, "You [anchored ? "attach" : "detach"] the cell charger [anchored ? "to" : "from"] the ground")
		playsound(src.loc, 'sounds/items/Ratchet.ogg', 75, 1)
	else
		return ..()

/obj/machinery/cell_charger/components_are_accessible(path)
	return !charging && ..()

/obj/machinery/cell_charger/cannot_transition_to(state_path)
	if(charging)
		return SPAN_NOTICE("Remove the cell from \the [src] first.")
	return ..()

/obj/machinery/cell_charger/dismantle()
	if(charging)
		charging.dropInto(loc)
		charging = null
	return ..()

/obj/machinery/cell_charger/physical_attack_hand(mob/user)
	if(charging)
		user.put_in_hands(charging)
		charging.add_fingerprint(user)
		charging.update_icon()

		charging = null
		user.visible_message("[user] removes the cell from the charger.", "You remove the cell from the charger.")
		chargelevel = -1
		set_power()
		STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		return TRUE

/obj/machinery/cell_charger/emp_act(severity)
	if(stat & (BROKEN|NOPOWER))
		return
	if(charging)
		charging.emp_act(severity)
	..(severity)

/obj/machinery/cell_charger/proc/set_power()
	queue_icon_update()
	if((stat & (BROKEN|NOPOWER)) || !anchored)
		update_use_power(POWER_USE_OFF)
		return
	if (charging && !charging.fully_charged())
		update_use_power(POWER_USE_ACTIVE)
	else
		update_use_power(POWER_USE_IDLE)

/obj/machinery/cell_charger/Process()
	. = ..()
	if(!charging)
		return
	. = 0
	charging.give(active_power_usage*CELLRATE)
	set_power()
