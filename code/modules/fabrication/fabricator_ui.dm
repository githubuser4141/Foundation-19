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

		// What can be afforded is worked out client-side from these stored amounts and the
		// static recipe list, so the recipes don't have to be rebuilt every update.
		var/list/stored = list()
		for(var/material in stored_material)
			stored["[material]"] = stored_material[material]
		data["stored"] = stored
		data["hacked"] = !!(fab_status_flags & FAB_HACKED)

	return data

// Recipes only change when the parts (material efficiency) change, so they are sent once.
// Hidden recipes are included and filtered by the UI; try_queue_build() still enforces it.
/obj/machinery/fabricator/tgui_static_data(mob/user)
	var/list/data = list()
	var/list/categories = list("All")
	var/list/fab_categories = SSfabrication.get_categories(fabricator_class)
	if(length(fab_categories))
		categories |= fab_categories
	data["categories"] = categories

	var/list/recipes = list()
	for(var/datum/fabricator_recipe/R in SSfabrication.get_recipes(fabricator_class))
		var/list/recipe = list()
		recipe["name"] =      R.name
		recipe["category"] =  R.category
		recipe["reference"] = "\ref[R]"
		recipe["illegal"] =   !!R.hidden
		var/stack_max = 0
		if(ispath(R.path, /obj/item/stack))
			var/obj/item/stack/R_stack = R.path
			stack_max = initial(R_stack.max_amount)
		recipe["stack_max"] = stack_max
		var/list/resources = list()
		var/list/cost = get_recipe_cost(R)
		for(var/material in cost)
			resources += list(list("key" = "[material]", "name" = stored_substances_to_names[material], "amount" = cost[material]))
		recipe["resources"] = resources
		recipes += list(recipe)
	data["recipes"] = recipes
	return data

/obj/machinery/fabricator/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE
