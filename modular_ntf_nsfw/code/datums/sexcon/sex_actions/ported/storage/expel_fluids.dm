// Expel retained body fluids.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\expel_foreign_fluids.dm
//
// Simplified NTF port:
//   - Each cycle pushes out a portion (40% of what is held, at least 5u) of the
//     organ's fluid map: first into the actor's held refillable reagent
//     container, then into a bucket on the target's turf, then onto the floor
//     as a cum/girlcum decal when the fluid has one.
//   - Self or other use is allowed, subject to NTF exposure rules.
//   - Stamina is spent per push; the action ends once the organ is empty.
//   - The reference "holding fluids in" toggle does not exist in NTF, so
//     expelling simply starts immediately.

/datum/sex_action/ported/storage/expel_pussy
	name = "Drain pussy"
	storage_operation = NSFW_STORAGE_OP_EXPEL
	storage_slot = NSFW_SLOT_VAGINA
	storage_label = "pussy"
	storage_placement = "in"
	storage_cavity_name = "vaginal cavity"
	storage_base_pain = 0
	do_time = 3 SECONDS
	menu_priority = 64

/datum/sex_action/ported/storage/expel_ass
	name = "Drain ass"
	storage_operation = NSFW_STORAGE_OP_EXPEL
	storage_slot = NSFW_SLOT_ANUS
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_base_pain = 0
	do_time = 3 SECONDS
	menu_priority = 64
