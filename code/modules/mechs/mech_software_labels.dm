/*
 * Software board labels. Equipment says which exosuit software board it needs, and exosuit
 * diagnostics (a handheld robot analyzer, or the cockpit's integrity readout) list the software
 * boards fitted, and where.
 */

GLOBAL_LIST_EMPTY(exosystem_board_names)

/// The name of the software board that provides `software_class` (a MECH_SOFTWARE_* define).
/proc/get_exosystem_board_name(software_class)
	if(!length(GLOB.exosystem_board_names))
		for(var/board_type in subtypesof(/obj/item/circuitboard/exosystem))
			var/obj/item/circuitboard/exosystem/board = new board_type
			for(var/provided in board.contains_software)
				if(!GLOB.exosystem_board_names[provided])
					GLOB.exosystem_board_names[provided] = board.name
			qdel(board)
	return GLOB.exosystem_board_names[software_class] || "exosuit software ([software_class])"

/// "the basic weapon systems board": the board names for `software_classes`, joined with "or".
/proc/get_exosystem_board_list(list/software_classes)
	var/list/names = list()
	for(var/software_class in software_classes)
		names |= get_exosystem_board_name(software_class)
	return english_list(names, and_text = " or ")

/**
 * Lines describing the software boards in `module`: each board by name, plus any software the
 * module came loaded with that no fitted board provides.
 */
/proc/describe_exosuit_control_module(obj/item/mech_component/control_module/module)
	. = list()
	var/list/covered = list()
	for(var/obj/item/circuitboard/exosystem/board in module.contents)
		. += "[board.name]"
		covered |= board.contains_software
	for(var/software_class in module.installed_software)
		if(!(software_class in covered))
			. += "[get_exosystem_board_name(software_class)] (factory-installed)"

/// Tells `user` the exosuit's software boards: where they're fitted, and what's free to run.
/mob/living/exosuit/proc/report_software_boards(mob/user)
	to_chat(user, SPAN_NOTICE("Software Boards:"))
	var/any = FALSE
	var/list/sources = list()
	if(head)
		sources["sensors"] = head.software
	if(body)
		sources["chassis"] = body.software
	for(var/where in sources)
		var/obj/item/mech_component/control_module/module = sources[where]
		if(!module)
			continue
		var/obj/item/mech_component/owner_part = (where == "sensors") ? head : body
		var/list/lines = describe_exosuit_control_module(module)
		var/state = owner_part.is_wrecked() ? " [SPAN_DANGER("(offline: [where] wrecked)")]" : ""
		to_chat(user, SPAN_NOTICE(" [capitalize(where)] control module ([length(module.contents)]/[module.max_installed_software] slots)[state]:"))
		if(!length(lines))
			to_chat(user, SPAN_NOTICE("  - <i>empty</i>"))
		for(var/line in lines)
			to_chat(user, SPAN_NOTICE("  - <b>[line]</b>"))
		any = TRUE
	if(body && length(body.integrated_software))
		for(var/software_class in body.integrated_software)
			to_chat(user, SPAN_NOTICE(" Built into the chassis: <b>[get_exosystem_board_name(software_class)]</b>"))
		any = TRUE
	if(!any)
		to_chat(user, SPAN_WARNING(" No control module fitted: no software boards can be installed."))
	var/list/running = get_software()
	if(length(running))
		to_chat(user, SPAN_NOTICE(" Equipment classes unlocked: <b>[english_list(running)]</b>"))
	else
		to_chat(user, SPAN_WARNING(" No equipment software running: only gear that needs no board will work."))
