// Stuff items into body storage.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_vaginal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_anus.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\hole_storage\storage_between_boobs.dm
//
// Behaviour lives in /datum/sex_action/ported/storage (_base.dm).
//   - Pussy/ass: ONE insertion per successful cycle. A dry/tight fit that is
//     over the inner-layer cap by <= 1.5x can be forced with force >= ROUGH;
//     with the STUFFED result, rough force may push an existing inner item to
//     the deep layer to make room. At the current force the action stays
//     listed while the fit is only "try force", so the player can raise force.
//   - Cleavage: inner layer only, no force override, and the action is only
//     available when the item fits normally. It uses the actor's active hand.
//   - Works on self or another adjacent human, subject to NTF exposure rules
//     (including Allow Reach Under Armor).

/datum/sex_action/ported/storage/stuff_pussy
	name = "Stuff pussy"
	storage_operation = NSFW_STORAGE_OP_STUFF
	storage_slot = NSFW_SLOT_VAGINA
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "pussy"
	storage_placement = "in"
	storage_force_allowed = TRUE
	storage_base_pain = 2
	do_time = 3 SECONDS
	menu_priority = 56

/datum/sex_action/ported/storage/stuff_ass
	name = "Stuff ass"
	storage_operation = NSFW_STORAGE_OP_STUFF
	storage_slot = NSFW_SLOT_ANUS
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_force_allowed = TRUE
	storage_base_pain = 4
	do_time = 3 SECONDS
	menu_priority = 56

/datum/sex_action/ported/storage/stuff_cleavage
	name = "Stuff cleavage"
	storage_operation = NSFW_STORAGE_OP_STUFF
	storage_slot = NSFW_SLOT_BREASTS
	storage_layer = NSFW_STORAGE_LAYER_INNER
	storage_label = "cleavage"
	storage_placement = "between"
	storage_force_allowed = FALSE
	storage_base_pain = 0
	do_time = 3 SECONDS
	menu_priority = 57
	scene_target_zone_mask = SEX_UI_ZONE_BODY
