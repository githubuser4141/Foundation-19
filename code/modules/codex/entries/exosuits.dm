/datum/codex_entry/exosuits
	associated_paths = list(/mob/living/exosuit)
	entry_text = "An exosuit is a type of vehicle that can mount a variety of tools and equipment. The chassis is the core; arms, legs and sensors are optional, and arms and legs go on a left and a right side one at a time (quadlegs and tracks fill both). With maintenance protocols on, arms, legs and sensors can be fitted by hand (aim at the side you want) or taken off with a crowbar. Hits aimed at an arm, leg or the sensors damage only that part; a wrecked part drops its equipment, and enough further hits blow it off. Shots at a missing part go straight through. Exosuits can topple: damaged legs stumble, wet floors and stairs trip them, and explosions knock them over. A working arm stops a fall to its side. Lever a toppled exosuit upright with a crowbar, or haul it up with another exosuit's clamp."

/datum/codex_entry/exosuit_equipment
	associated_paths = list(/obj/item/mech_equipment)
	entry_text = "Exosuit equipment is mounted onto specific exosuit hardpoints. In order to correctly attach itself, it will also need the exosuit to have the right software. \
	You can find out more about this if you have at least basic complex devices skill."

/datum/codex_entry/exosuit_flash
	associated_paths = list(/obj/item/mech_equipment/flash)
	entry_text = "An exosuit flash. Use it on someone to blind them or on itself to perform a weaker area blind."

/datum/codex_entry/exosuit_camera
	associated_paths = list(/obj/item/mech_equipment/camera)
	entry_text = "A camera! Similar to helmet cameras it will work in connected levels regardless of network status. Use a screwdriver to change the output camera network."

/datum/codex_entry/exosuit_flamethrower
	associated_paths = list(/obj/item/mech_equipment/mounted_system/flamethrower)
	entry_text = "A flamethrower. It throws flames consuming chemicals. In order to change the tanks you will need to dismount it and use a crowbar on it."

/datum/codex_entry/exosuit_firearms
	associated_paths = list(/obj/item/mech_equipment/mounted_system/ballistic, /obj/item/mech_ammo_box)
	entry_text = "Exosuit firearms keep a loaded belt and a reserve. Click the selected hardpoint again to reload or change fire mode, and hit the exosuit with a matching ammo box to refill the reserve. Automatic guns keep firing while the mouse button is held down. On a shoulder they fire along the hardpoint's set aim instead of at the cursor: set it with the AIM button. The 40mm launcher picks HE, fragmentation or HEAT as it fires. The crossbow fires bolts made from sheets of almost any material, or rods: hit the exosuit with them to load it."

/datum/codex_entry/exosuit_controls
	associated_paths = list(/atom/movable/screen/exosuit/hardpoint)
	entry_text = "Exosuit hands are armed or safe. Click a hand's button (or its equipment icon) to arm it: an armed left hand is used by left clicks, an armed right hand by right clicks. Right-click a hand's button to work its control: reload or fire mode for guns, mode for the mender, on and off for the stun baton. A click with a safe or empty hand punches with that hand's arm, after a wind-up a quick target can dodge. Shoulders, back and head are selected as usual and take left clicks while the left hand is safe. Hotkeys for reloading, arming hands, lights, shields, power, the hatch and more are bound from the SETUP button."
