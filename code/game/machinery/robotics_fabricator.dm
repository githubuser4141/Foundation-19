/// Most designs that can wait in the exosuit fabricator queue.
#define EXOFAB_MAX_QUEUE 30

/obj/machinery/robotics_fabricator
	name = "Exosuit Fabricator"
	desc = "A machine used for construction of robotics and mechs."
	icon = 'icons/obj/robotics.dmi'
	icon_state = "fab-idle"
	density = TRUE
	anchored = TRUE
	idle_power_usage = 20
	active_power_usage = 5000
	req_access = list(ACCESS_ROBOTICS)
	base_type = /obj/machinery/robotics_fabricator
	construct_state = /decl/machine_construction/default/panel_closed
	uncreated_component_parts = null
	stat_immune = 0

	machine_name = "exosuit fabricator"
	machine_desc = "A heavy-duty fabricator that can produce parts for exosuits and robots."

	var/speed = 1
	var/mat_efficiency = 1
	var/list/materials = list(MATERIAL_STEEL = 0, MATERIAL_ALUMINIUM = 0, MATERIAL_PLASTIC = 0, MATERIAL_GLASS = 0, MATERIAL_GOLD = 0, MATERIAL_SILVER = 0, MATERIAL_PLASTEEL = 0, MATERIAL_TITANIUM = 0, MATERIAL_PHORON = 0, MATERIAL_URANIUM = 0, MATERIAL_DIAMOND = 0)
	var/res_max_amount = 200000

	var/datum/research/files
	var/list/datum/design/queue = list()
	var/progress = 0
	var/busy = 0
	/// While paused the queue is kept but nothing is built.
	var/paused = FALSE

	var/list/categories = list()
	var/category = null
	var/manufacturer = null
	var/sync_message = ""

/obj/machinery/robotics_fabricator/Initialize()
	files = new /datum/research(src) //Setup the research data holder.
	manufacturer = basic_robolimb.company
	update_categories()
	. = ..()

/obj/machinery/robotics_fabricator/Process()
	if(stat)
		return
	if(busy)
		update_use_power(POWER_USE_ACTIVE)
		progress += speed
		check_build()
	else
		update_use_power(POWER_USE_IDLE)
	update_icon()

/obj/machinery/robotics_fabricator/on_update_icon()
	cut_overlays()
	if(panel_open)
		icon_state = "fab-o"
	else
		icon_state = "fab-idle"
	if(busy)
		add_overlay("fab-active")

/obj/machinery/robotics_fabricator/dismantle()
	for(var/f in materials)
		eject_materials(f, -1)
	..()

/obj/machinery/robotics_fabricator/RefreshParts()
	res_max_amount = 100000 * total_component_rating_of_type(/obj/item/stock_parts/matter_bin)

	var/T = Clamp(total_component_rating_of_type(/obj/item/stock_parts/manipulator), 0, 4)
	mat_efficiency = 1 - (T - 1) / 4 // 1 -> 0.5

	T += total_component_rating_of_type(/obj/item/stock_parts/micro_laser)// Not resetting T is intended; speed is affected by both
	speed = T / 2 // 1 -> 3
	// Costs and build times shown in the design list depend on the parts.
	update_static_data_for_all_viewers()

/obj/machinery/robotics_fabricator/interface_interact(mob/user)
	tgui_interact(user)
	return TRUE

/obj/machinery/robotics_fabricator/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "RoboticsFabricator", "Exosuit Fabricator UI", 900, 680)
		ui.open()

/obj/machinery/robotics_fabricator/tgui_data(mob/user)
	var/list/data = list()

	var/datum/design/current = queue.len ? queue[1] : null
	if(current)
		data["current"] = current.name
	data["queue"] = get_queue_names()
	data["max_queue"] = EXOFAB_MAX_QUEUE
	data["category"] = category
	data["manufacturer"] = manufacturer
	data["materials"] = get_materials()
	data["maxres"] = res_max_amount
	data["sync"] = sync_message
	data["paused"] = paused
	if(current)
		data["builtperc"] = round((progress / max(1, current.time)) * 100)

	return data

// The design and manufacturer lists only change on a sync or a parts upgrade,
// so they are sent once instead of every update.
/obj/machinery/robotics_fabricator/tgui_static_data(mob/user)
	var/list/data = list()
	data["buildable"] = get_build_options()
	data["categories"] = categories
	if(all_robolimbs)
		var/list/T = list()
		for(var/A in all_robolimbs)
			var/datum/robolimb/R = all_robolimbs[A]
			if(R.unavailable_at_fab || R.applies_to_part.len)
				continue
			T += list(list("id" = A, "company" = R.company))
		data["manufacturers"] = T
	return data

/obj/machinery/robotics_fabricator/tgui_act(action, list/params, datum/tgui/ui, datum/tgui_state/state)
	if(..())
		return TRUE

	if(action == "build")
		var/count = clamp(round(text2num(params["amount"]) || 1), 1, 5)
		for(var/i in 1 to count)
			add_to_queue(text2num(params["build"]))

	if(action == "build_group")
		queue_group(params["category"], params["group"])

	if(action == "remove")
		remove_from_queue(text2num(params["remove"]))

	if(action == "category")
		if(params["category"] in categories)
			category = params["category"]

	if(action == "manufacturer")
		if(params["manufacturer"] in all_robolimbs)
			manufacturer = params["manufacturer"]

	if(action == "eject")
		eject_materials(params["eject"], text2num(params["amount"]))

	if(action == "pause")
		paused = !paused
		update_busy()

	if(action == "sync")
		sync()
	else
		sync_message = ""

	return TRUE

/obj/machinery/robotics_fabricator/components_are_accessible(path)
	return !busy && ..()

/obj/machinery/robotics_fabricator/cannot_transition_to(state_path)
	if(busy)
		return SPAN_NOTICE("\The [src] is busy. Please wait for completion of previous operation.")
	return ..()

/obj/machinery/robotics_fabricator/attackby(obj/item/I, mob/user)
	if(busy)
		to_chat(user, SPAN_NOTICE("\The [src] is busy. Please wait for completion of previous operation."))
		return 1
	if(!istype(I, /obj/item/stack/material))
		return ..()

	var/obj/item/stack/material/stack = I
	var/material = stack.material.name
	var/stack_singular = "[stack.material.use_name] [stack.material.sheet_singular_name]" // eg "steel sheet", "wood plank"
	var/stack_plural = "[stack.material.use_name] [stack.material.sheet_plural_name]" // eg "steel sheets", "wood planks"
	var/amnt = stack.perunit

	if(stack.uses_charge)
		return

	if(!(material in materials))
		to_chat(user, "<span class=warning>\The [src] does not accept [stack_plural]!</span>")
		return

	if(materials[material] + amnt <= res_max_amount)
		if(stack && stack.can_use(1))
			var/count = 0
			add_overlay("fab-load-metal")
			spawn(10)
				cut_overlay("fab-load-metal")
			while(materials[material] + amnt <= res_max_amount && stack.amount >= 1)
				materials[material] += amnt
				stack.use(1)
				count++
			to_chat(user, "You insert [count] [count==1 ? stack_singular : stack_plural] into the fabricator.")// 0 steel sheets, 1 steel sheet, 2 steel sheets, etc

			update_busy()
	else
		to_chat(user, "The fabricator cannot hold more [stack_plural].")// use the plural form even if the given sheet is singular


/obj/machinery/robotics_fabricator/emag_act(remaining_charges, mob/user)
	if (emagged)
		to_chat(user, SPAN_WARNING("No records in user DB."))
		return
	emagged = TRUE
	req_access.Cut()
	to_chat(user, SPAN_NOTICE("User DB truncated; defaulting to open access."))
	return 1

/obj/machinery/robotics_fabricator/proc/update_busy()
	if(paused)
		busy = 0
	else if(queue.len)
		if(can_build(queue[1]))
			busy = 1
		else
			busy = 0
	else
		busy = 0

/obj/machinery/robotics_fabricator/proc/add_to_queue(index)
	// The index comes from the client: only accept buildable exosuit designs.
	if(!is_valid_index(index, files.known_designs) || length(queue) >= EXOFAB_MAX_QUEUE)
		return
	var/datum/design/D = files.known_designs[index]
	if(!D.build_path || !(D.build_type & MECHFAB))
		return
	queue += D
	update_busy()

/// Queues every buildable design in a category (and optional group), up to the queue limit.
/obj/machinery/robotics_fabricator/proc/queue_group(category_name, group)
	if(!(category_name in categories))
		return
	for(var/i = 1 to length(files.known_designs))
		if(length(queue) >= EXOFAB_MAX_QUEUE)
			break
		var/datum/design/D = files.known_designs[i]
		if(D.category != category_name || !D.build_path || !(D.build_type & MECHFAB))
			continue
		if(group && get_design_group(D) != group)
			continue
		add_to_queue(i)

/// Sub-group a design is listed under in the catalogue tree, or null for none.
/obj/machinery/robotics_fabricator/proc/get_design_group(datum/design/D)
	var/path = D.build_path
	if(ispath(path, /obj/item/mech_component/sensors))
		return "Sensors"
	if(ispath(path, /obj/item/mech_component/chassis))
		return "Chassis"
	if(ispath(path, /obj/item/mech_component/manipulators))
		return "Manipulators"
	if(ispath(path, /obj/item/mech_component/propulsion))
		return "Motivators"
	if(ispath(path, /obj/item/robot_parts/robot_component/armour/exosuit))
		return "Armour"
	if(D.category == "Exosuits")
		return "Systems"
	if(D.category == "Robot")
		return ispath(path, /obj/item/robot_parts/robot_component) ? "Components" : "Frames and limbs"
	return null

/obj/machinery/robotics_fabricator/proc/remove_from_queue(index)
	if(!is_valid_index(index, queue))
		return
	if(index == 1)
		progress = 0
	queue.Cut(index, index + 1)
	update_busy()

/obj/machinery/robotics_fabricator/proc/can_build(datum/design/D)
	for(var/M in D.materials)
		if(materials[M] < D.materials[M] * mat_efficiency)
			return 0
	return 1

/obj/machinery/robotics_fabricator/proc/check_build()
	if(!queue.len)
		progress = 0
		return
	var/datum/design/D = queue[1]
	if(!can_build(D))
		progress = 0
		return
	if(D.time > progress)
		return
	for(var/M in D.materials)
		materials[M] = max(0, materials[M] - D.materials[M] * mat_efficiency)
	if(D.build_path)
		var/obj/new_item = D.Fabricate(loc, src)
		visible_message("\The [src] pings, indicating that \the [D] is complete.", "You hear a ping.")
		if(mat_efficiency != 1)
			if(new_item.matter && new_item.matter.len > 0)
				for(var/i in new_item.matter)
					new_item.matter[i] = new_item.matter[i] * mat_efficiency
	remove_from_queue(1)

/obj/machinery/robotics_fabricator/proc/get_queue_names()
	. = list()
	for(var/i = 2 to queue.len)
		var/datum/design/D = queue[i]
		. += D.name

/obj/machinery/robotics_fabricator/proc/get_build_options()
	. = list()
	for(var/i = 1 to files.known_designs.len)
		var/datum/design/D = files.known_designs[i]
		if(!D.build_path || !(D.build_type & MECHFAB))
			continue
		. += list(list("name" = D.name, "id" = i, "category" = D.category, "group" = get_design_group(D), "resourses" = get_design_resourses(D), "time" = get_design_time(D)))

/obj/machinery/robotics_fabricator/proc/get_design_resourses(datum/design/D)
	var/list/F = list()
	for(var/T in D.materials)
		F += "[capitalize(T)]: [D.materials[T] * mat_efficiency]"
	return english_list(F, and_text = ", ")

/obj/machinery/robotics_fabricator/proc/get_design_time(datum/design/D)
	if (speed == 0)
		return "INFINITE"

	return time2text(round(10 * D.time / speed), "mm:ss")

/obj/machinery/robotics_fabricator/proc/update_categories()
	categories = list()
	for(var/datum/design/D in files.known_designs)
		if(!D.build_path || !(D.build_type & MECHFAB))
			continue
		categories |= D.category
	if(!category || !(category in categories))
		category = length(categories) ? categories[1] : null

/obj/machinery/robotics_fabricator/proc/get_materials()
	. = list()
	for(var/T in materials)
		var/material/M = SSmaterials.get_material_by_name(T)
		. += list(list("mat" = capitalize(T), "key" = T, "amt" = materials[T], "sheets" = M ? round(materials[T] / M.units_per_sheet) : 0))

/// Ejects up to `amount` sheets of a material; -1 (or any negative amount) ejects everything.
/obj/machinery/robotics_fabricator/proc/eject_materials(material, amount)
	material = lowertext(material)
	if(!(material in materials))
		return
	var/material/M = SSmaterials.get_material_by_name(material)
	if(!M || !M.stack_type)
		return
	var/available = round(materials[material] / M.units_per_sheet)
	var/count = (isnull(amount) || amount < 0) ? available : min(available, round(amount))
	if(count <= 0)
		return
	materials[material] -= count * M.units_per_sheet
	M.place_sheet_stacks(loc, count)
	update_busy()

/obj/machinery/robotics_fabricator/proc/sync()
	sync_message = "Error: no console found."
	for(var/obj/machinery/computer/rdconsole/RDC in get_area_all_atoms(get_area(src)))
		if(!RDC.sync)
			continue
		for(var/datum/tech/T in RDC.files.known_tech)
			files.AddTech2Known(T)
		for(var/datum/design/D in RDC.files.known_designs)
			files.AddDesign2Known(D)
		files.RefreshResearch()
		sync_message = "Sync complete."
	update_categories()
	update_static_data_for_all_viewers()

#undef EXOFAB_MAX_QUEUE
