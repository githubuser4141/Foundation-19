GLOBAL_DATUM_INIT(default_hardpoint_background, /image, null)
GLOBAL_DATUM_INIT(hardpoint_error_icon, /image, null)
GLOBAL_DATUM_INIT(hardpoint_bar_empty, /image, null)

GLOBAL_LIST_INIT(hardpoint_bar_cache, new)
GLOBAL_LIST_INIT(mech_damage_overlay_cache, new)
GLOBAL_LIST_INIT(mech_image_cache, new)
GLOBAL_LIST_INIT(mech_icon_cache, new)
GLOBAL_LIST_INIT(mech_weapon_overlays, icon_states('icons/mecha/mech_weapon_overlays.dmi'))

#define HARDPOINT_BACK "back"
#define HARDPOINT_LEFT_HAND "left hand"
#define HARDPOINT_RIGHT_HAND "right hand"
#define HARDPOINT_LEFT_SHOULDER "left shoulder"
#define HARDPOINT_RIGHT_SHOULDER "right shoulder"
#define HARDPOINT_HEAD "head"
#define HARDPOINT_POWER "power"
#define HARDPOINT_BACKUP_POWER "power backup"

// No software required: taser. light, radio.
#define MECH_SOFTWARE_UTILITY "utility equipment"                // Plasma torch, clamp, drill.
#define MECH_SOFTWARE_MEDICAL "medical support systems"          // Sleeper.
#define MECH_SOFTWARE_WEAPONS "standard weapon systems"          // Ballistics and energy weapons.
#define MECH_SOFTWARE_ENGINEERING "advanced engineering systems" // RCD.

// EMP damage points before various effects occur.
#define EMP_GUI_DISRUPT 5     // 1 ion rifle shot == 8.
#define EMP_MOVE_DISRUPT 10   // 2 shots.
#define EMP_ATTACK_DISRUPT 20 // 3 shots.

//About components
#define MECH_COMPONENT_DAMAGE_UNDAMAGED 1
#define MECH_COMPONENT_DAMAGE_DAMAGED 2
#define MECH_COMPONENT_DAMAGE_DAMAGED_BAD 3
#define MECH_COMPONENT_DAMAGE_DAMAGED_TOTAL 4

//Construction
#define FRAME_REINFORCED 1
#define FRAME_REINFORCED_SECURE 2
#define FRAME_REINFORCED_WELDED 3

#define FRAME_WIRED 1
#define FRAME_WIRED_ADJUSTED 2

//POWER!
#define MECH_POWER_OFF 0
#define MECH_POWER_TRANSITION 1
#define MECH_POWER_ON 2

// Sides of an exosuit, for single arms and legs.
#define MECH_SIDE_LEFT "left"
#define MECH_SIDE_RIGHT "right"

/// Extra part sprites: single arms, wrecked parts, Eris chassis, pilot masks.
#define MECH_PARTS_EXTRA_ICON 'icons/mecha/mech_parts_extra.dmi'

/// Hits on a wrecked arm, leg or head add up; at this fraction of its max damage it's blown off.
#define MECH_LIMB_SEVER_FRACTION 0.5

// Sides an exosuit can topple onto, relative to the way it faces.
#define MECH_FLIP_FRONT "front"
#define MECH_FLIP_BACK "back"
#define MECH_FLIP_LEFT "left side"
#define MECH_FLIP_RIGHT "right side"

/// Highest chance (percent) that an exosuit's stability stops it toppling.
#define MECH_MAX_STABILITY 95
/// Stability gained or lost per point of difference between leg footprint and chassis width.
#define MECH_STABILITY_PER_WIDTH 15

/// Every combat-relevant hardpoint, in HUD display order.
#define ALL_MECH_HARDPOINTS list(HARDPOINT_LEFT_HAND, HARDPOINT_RIGHT_HAND, HARDPOINT_LEFT_SHOULDER, HARDPOINT_RIGHT_SHOULDER, HARDPOINT_BACK, HARDPOINT_HEAD)
