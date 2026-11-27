//All devices that link into the R&D console fall into thise type for easy identification and some shared procs.

var/list/default_material_composition = list(MATERIAL_STEEL = 0, MATERIAL_ALUMINIUM = 0, MATERIAL_PLASTIC = 0, MATERIAL_GLASS = 0, MATERIAL_GOLD = 0, MATERIAL_SILVER = 0, MATERIAL_PHORON = 0, MATERIAL_URANIUM = 0, MATERIAL_DIAMOND = 0)
/obj/machinery/r_n_d
	name = "R&D Device"
	icon = 'icons/obj/machines/research.dmi'
	density = TRUE
	anchored = TRUE
	uncreated_component_parts = null
	stat_immune = 0
	var/busy = 0
	var/obj/machinery/computer/rdconsole/linked_console
	/// Maximum number of designs that can be queued (protolathe / circuit imprinter).
	var/max_queue = 30

	var/list/materials = list()

/obj/machinery/r_n_d/Destroy()
	if(linked_console)
		if(linked_console.linked_destroy == src)
			linked_console.linked_destroy = null
		if(linked_console.linked_lathe == src)
			linked_console.linked_lathe = null
		if(linked_console.linked_imprinter == src)
			linked_console.linked_imprinter = null
		linked_console = null
	return ..()

/obj/machinery/r_n_d/dismantle()
	for(var/obj/I in src)
		if(istype(I, /obj/item/reagent_containers/glass/beaker))
			reagents.trans_to_obj(I, reagents.total_volume)
	for(var/f in materials)
		if(materials[f] >= SHEET_MATERIAL_AMOUNT)
			new /obj/item/stack/material(loc, round(materials[f] / SHEET_MATERIAL_AMOUNT), f)
	return ..()


/// Ejects up to `amount` sheets of a material. A negative amount ejects everything.
/obj/machinery/r_n_d/proc/eject(material, amount)
	if(!(material in materials))
		return
	var/material/mat = SSmaterials.get_material_by_name(material)
	if(!mat)
		return
	var/available = round(materials[material] / mat.units_per_sheet)
	var/eject = amount < 0 ? available : Clamp(amount, 0, available)
	if(eject > 0)
		mat.place_sheet_stacks(loc, eject)
		materials[material] -= eject * mat.units_per_sheet

/obj/machinery/r_n_d/proc/TotalMaterials()
	for(var/f in materials)
		. += materials[f]

/// Lists what is short for a design. `efficiency` is the machine's material discount.
/obj/machinery/r_n_d/proc/getLackingMaterials(datum/design/D, efficiency = 1)
	var/list/ret = list()
	for(var/M in D.materials)
		var/needed = D.materials[M] * efficiency
		if(materials[M] < needed)
			ret += "[round(needed - materials[M], 0.1)] [M]"
	for(var/C in D.chemicals)
		if(!reagents.has_reagent(C, D.chemicals[C] * efficiency))
			ret += C
	return english_list(ret)

/obj/machinery/r_n_d/interface_interact(mob/user)
	if(!linked_console)
		to_chat(user, SPAN_NOTICE("\The [src] must be linked to an R&D console to be operated."))
		return TRUE
	linked_console.interact(user)
	return TRUE
