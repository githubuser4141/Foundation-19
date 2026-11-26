#define PRINT_MULTIPLIER_DIVISOR 5

/obj/machinery/fabricator/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if (!ui)
		ui = new(user, src, "Fabricator", "[capitalize(name)]", 560, 640)
		ui.open()

/obj/machinery/fabricator/tgui_data(mob/user)
	var/list/data = list()

	data["category"] =   show_category
	data["functional"] = is_functioning()
	data["max_queue"] = FABRICATOR_MAX_QUEUE
	data["paused"] = paused

	if(is_functioning())

		data["material_storage"] = list()
		for(var/material in stored_material)
			var/list/material_data = list()
			var/mat_name = capitalize(stored_substances_to_names[material])
			material_data["name"] =        mat_name
			material_data["stored"] =      stored_material[material]
			if(ispath(material, /material))
				var/material/mat_type = material
				var/material/mat_datum = SSmaterials.get_material_by_name(initial(mat_type.name))
				material_data["sheets"] = mat_datum ? Floor(stored_material[material] / mat_datum.units_per_sheet) : 0
			material_data["max"] =         storage_capacity[material]
			material_data["eject_key"] = stored_substances_to_names[material]
			material_data["eject_label"] =   ispath(material, /material) ? "Eject" : "Flush"
			data["material_storage"] += list(material_data)

		var/list/current_build = null
		if(currently_building)
			current_build = list()
			current_build["name"] =       currently_building.target_recipe.name
			current_build["multiplier"] = currently_building.multiplier
			current_build["progress"] =   Clamp(1 - (currently_building.remaining_time / max(1, currently_building.target_recipe.build_time)), 0, 1)
		data["current_build"] = current_build

		data["build_queue"] = list()
		var/first = TRUE
		for(var/datum/fabricator_build_order/order in queued_orders)
			var/list/order_data = list()
			order_data["name"] = order.target_recipe.name
			order_data["multiplier"] = order.multiplier
			order_data["reference"] = "\ref[order]"
			// Only the head of the queue can be "waiting"; the rest are just queued.
			order_data["waiting"] = (first && !currently_building && !can_afford_order(order))
			first = FALSE
			data["build_queue"] += list(order_data)

		var/list/categories = list("All")
		var/list/fab_categories = SSfabrication.get_categories(fabricator_class)
		if(length(fab_categories))
			categories |= fab_categories
		data["categories"] = categories

		data["build_options"] = list()
		for(var/datum/fabricator_recipe/R in SSfabrication.get_recipes(fabricator_class))
			if(R.hidden && !(fab_status_flags & FAB_HACKED))
				continue
			var/list/build_option = list()
			var/max_sheets = null
			build_option["name"] =      R.name
			build_option["category"] =  R.category
			build_option["reference"] = "\ref[R]"
			build_option["illegal"] =   R.hidden
			if(!length(R.resources))
				build_option["cost"] = list(list("text" = "No resources required", "missing" = FALSE))
				max_sheets = 100
			else
				//Make sure it's buildable and list required resources.
				var/list/material_components = list()
				for(var/material in R.resources)
					var/cost = max(1, round(R.resources[material]*mat_efficiency))
					var/sheets = round(stored_material[material]/cost)
					if(isnull(max_sheets) || max_sheets > sheets)
						max_sheets = sheets
					var/missing = stored_material[material] < cost
					if(missing)
						build_option["unavailable"] = 1
					material_components += list(list("text" = "[cost] [stored_substances_to_names[material]]", "missing" = missing))
				build_option["cost"] = material_components
			if(ispath(R.path, /obj/item/stack) && max_sheets >= PRINT_MULTIPLIER_DIVISOR)
				var/obj/item/stack/R_stack = R.path
				build_option["multipliers"] = list()
				for(var/i = 1 to Floor(min(initial(R_stack.max_amount), max_sheets)/PRINT_MULTIPLIER_DIVISOR))
					var/mult = i * PRINT_MULTIPLIER_DIVISOR
					build_option["multipliers"] += list(list("label" = "x[mult]", "multiplier" = mult))
			data["build_options"] += list(build_option)

	return data

/obj/machinery/fabricator/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

#undef PRINT_MULTIPLIER_DIVISOR
