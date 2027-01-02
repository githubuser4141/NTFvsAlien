// Empty items out of body storage.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_vaginal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_anus.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_between_boobs.dm
//
// Behaviour lives in /datum/sex_action/ported/storage (_base.dm).
//   - Empty pussy/ass/cleavage require an empty active hand and fish one item
//     out of the inner layer per cycle (the hand then fills, so the action
//     stops naturally; reference behaves the same way).
//   - Deep-empty pussy/ass are SELF-ONLY, like the reference: the user braces
//     and pushes deep items out onto the floor, one per cycle, spending a
//     little stamina until the deep layer is empty. Deep items can be created
//     by forced stuffing or via the storage API (e.g. future toys/eggs).
//   - Cleavage uses the random item in the reference; this port uses the same
//     inner-layer removal path as the other holes (first stored item).

/datum/sex_action/ported/storage/empty_pussy
	name = "Empty pussy"
	storage_operation = NSFW_STORAGE_OP_EMPTY
	storage_slot = NSFW_SLOT_VAGINA
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "pussy"
	storage_placement = "in"
	storage_base_pain = 1
	do_time = 2.5 SECONDS
	menu_priority = 58

/datum/sex_action/ported/storage/empty_ass
	name = "Empty ass"
	storage_operation = NSFW_STORAGE_OP_EMPTY
	storage_slot = NSFW_SLOT_ANUS
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_base_pain = 2
	do_time = 2.5 SECONDS
	menu_priority = 58

/datum/sex_action/ported/storage/empty_cleavage
	name = "Empty cleavage"
	storage_operation = NSFW_STORAGE_OP_EMPTY
	storage_slot = NSFW_SLOT_BREASTS
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "cleavage"
	storage_placement = "between"
	storage_base_pain = 0
	do_time = 2.5 SECONDS
	menu_priority = 59
	scene_target_zone_mask = SEX_UI_ZONE_BODY

/datum/sex_action/ported/storage/deep_empty_pussy
	name = "Deep-empty pussy"
	storage_operation = NSFW_STORAGE_OP_DEEP_EMPTY
	storage_slot = NSFW_SLOT_VAGINA
	storage_layer = NSFW_STORAGE_LAYER_DEEP
	storage_label = "pussy"
	storage_placement = "in"
	storage_base_pain = 1
	do_time = 4 SECONDS
	menu_priority = 60

/datum/sex_action/ported/storage/deep_empty_ass
	name = "Deep-empty ass"
	storage_operation = NSFW_STORAGE_OP_DEEP_EMPTY
	storage_slot = NSFW_SLOT_ANUS
	storage_layer = NSFW_STORAGE_LAYER_DEEP
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_base_pain = 1
	do_time = 4 SECONDS
	menu_priority = 60
