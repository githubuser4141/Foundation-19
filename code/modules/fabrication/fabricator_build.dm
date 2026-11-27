/obj/machinery/fabricator/proc/update_current_build(spend_time)

	if(!istype(currently_building) || !is_functioning())
		return

	// Decrement our current build timer.
	currently_building.remaining_time -= max(1, max(1, spend_time * build_time_multiplier))
	if(currently_building.remaining_time > 0)
		return

	// Print the item.
	if(ispath(currently_building.target_recipe.path, /obj/item/stack))
		new currently_building.target_recipe.path(get_turf(src), amount = currently_building.multiplier)
	else
		new currently_building.target_recipe.path(get_turf(src))
	QDEL_NULL(currently_building)
	get_next_build()
	update_icon()

/obj/machinery/fabricator/proc/start_building()
	if(!paused && !(fab_status_flags & FAB_BUSY) && is_functioning())
		fab_status_flags |= FAB_BUSY
		update_use_power(POWER_USE_ACTIVE)
		update_icon()

/obj/machinery/fabricator/proc/stop_building()
	if(fab_status_flags & FAB_BUSY)
		fab_status_flags &= ~FAB_BUSY
		update_use_power(POWER_USE_IDLE)
		update_icon()

/// Returns the amount of each material an order will consume, or null if the recipe is gone.
/obj/machinery/fabricator/proc/get_order_cost(datum/fabricator_build_order/order)
	if(!istype(order) || !istype(order.target_recipe))
		return null
	. = get_recipe_cost(order.target_recipe)
	for(var/material in .)
		.[material] *= order.multiplier

/// Material cost of one unit of a recipe with the current parts. The UI shows these same numbers.
/obj/machinery/fabricator/proc/get_recipe_cost(datum/fabricator_recipe/recipe)
	. = list()
	for(var/material in recipe.resources)
		.[material] = max(1, round(recipe.resources[material] * mat_efficiency))

/obj/machinery/fabricator/proc/can_afford_order(datum/fabricator_build_order/order)
	var/list/cost = get_order_cost(order)
	if(isnull(cost))
		return FALSE
	for(var/material in cost)
		if(stored_material[material] < cost[material])
			return FALSE
	return TRUE

/// Starts the first queued order if its materials are available.
/// Orders build in the order they were queued; the head of the queue waits for materials.
/obj/machinery/fabricator/proc/get_next_build()
	currently_building = null
	while(length(queued_orders))
		var/datum/fabricator_build_order/order = queued_orders[1]
		if(isnull(get_order_cost(order)))
			// Broken order (recipe gone), drop it.
			queued_orders -= order
			qdel(order)
			continue
		if(paused || !is_functioning() || !can_afford_order(order))
			break
		var/list/cost = get_order_cost(order)
		for(var/material in cost)
			stored_material[material] = max(0, stored_material[material] - cost[material])
		order.earmarked_materials = cost
		queued_orders -= order
		currently_building = order
		break
	if(currently_building)
		start_building()
	else
		stop_building()
	SStgui.update_uis(src)

/obj/machinery/fabricator/proc/set_paused(new_paused)
	paused = !!new_paused
	if(paused)
		stop_building()
	else if(currently_building)
		start_building()
	else
		get_next_build()
	SStgui.update_uis(src)

/obj/machinery/fabricator/proc/try_queue_build(datum/fabricator_recipe/recipe, multiplier)

	// Do some basic sanity checking.
	if(!is_functioning() || !istype(recipe) || !(recipe in SSfabrication.get_recipes(fabricator_class)))
		return
	if(recipe.hidden && !(fab_status_flags & FAB_HACKED))
		return
	if(length(queued_orders) >= FABRICATOR_MAX_QUEUE)
		return
	if(ispath(recipe.path, /obj/item/stack))
		var/obj/item/stack/stack_path = recipe.path
		multiplier = sanitize_integer(multiplier, 1, max(1, initial(stack_path.max_amount)), 1)
	else
		multiplier = 1

	// Generate and track a new order. Materials are spent when the order starts.
	var/datum/fabricator_build_order/order = new
	order.remaining_time = recipe.build_time
	order.target_recipe =  recipe
	order.multiplier =     multiplier
	queued_orders +=       order

	if(!currently_building)
		get_next_build()
	else
		SStgui.update_uis(src)
