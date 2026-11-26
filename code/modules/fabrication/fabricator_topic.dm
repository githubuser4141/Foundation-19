/obj/machinery/fabricator/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("category")
			var/choice = params["category"]
			if(choice == "All" || (choice in SSfabrication.get_categories(fabricator_class)))
				show_category = choice
			return TRUE
		if("build")
			try_queue_build(locate(params["reference"]), text2num(params["multiplier"]))
			return TRUE
		if("cancel")
			try_cancel_build(locate(params["reference"]))
			return TRUE
		if("clear_queue")
			for(var/datum/fabricator_build_order/order in queued_orders.Copy())
				try_cancel_build(order)
			return TRUE
		if("eject")
			try_dump_material(params["eject_key"], text2num(params["amount"]))
			return TRUE
		if("pause")
			set_paused(!paused)
			return TRUE
	return FALSE

// Queued orders hold no materials (they are only spent when the order starts),
// so cancelling a queued order needs no refund.
/obj/machinery/fabricator/proc/try_cancel_build(datum/fabricator_build_order/order)
	if(!istype(order) || currently_building == order || !(order in queued_orders))
		return
	queued_orders -= order
	qdel(order)

/// Ejects up to `amount` sheets of a stored material (all of it if amount is null or negative).
/obj/machinery/fabricator/proc/try_dump_material(mat_name, amount)
	for(var/mat_path in stored_substances_to_names)
		if(stored_substances_to_names[mat_path] == mat_name)
			if(ispath(mat_path, /material))
				var/material/mat = mat_path
				mat = SSmaterials.get_material_by_name(initial(mat.name))
				if(mat && stored_material[mat_path] >= mat.units_per_sheet && mat.stack_type)
					var/sheet_count = Floor(stored_material[mat_path]/mat.units_per_sheet)
					if(!isnull(amount) && amount >= 0)
						sheet_count = min(sheet_count, round(amount))
					if(sheet_count <= 0)
						return
					stored_material[mat_path] -= sheet_count * mat.units_per_sheet
					mat.place_sheet_stacks(get_turf(src), sheet_count)
			else if(!isnull(stored_material[mat_path]))
				stored_material[mat_path] = 0
