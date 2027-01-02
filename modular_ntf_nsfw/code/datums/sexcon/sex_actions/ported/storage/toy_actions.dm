// Object/toy penetration actions.
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\base.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\object_vaginal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\object_vaginal_other.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\object_anal.dm
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\object_anal_other.dm
//
// NTF adaptation:
//   - Uses the actor's active held item as the toy: anything up to
//     WEIGHT_CLASS_NORMAL except weapons/ammunition/explosives. NTF ships no
//     dedicated dildo item, so any suitable small item can be used (the same
//     "any item" joke the reference object actions already make).
//   - "Toy-fuck X" is self-only; "Toy X" targets another adjacent human.
//   - Reagent-container toys can spill their contents into the hole using the
//     same 15*speed chance (clamped 10-75%) as the reference.
//   - No knife/grip/climax-location system: arousal/pain/orgasm go through
//     perform_sex_action and handle_passive_ejaculation, and the action ends
//     when the relevant controller finishes or the toy leaves the hand.
//   - Scene metadata: toy penetration marks the target's hole as a RECEIVER
//     role so double-penetration/spitroast/airtight patterns can include a toy
//     (the toy user is a GIVER with no body slot of their own). Self actions
//     produce no roles because the scene layer ignores self actions.
//   - These entries live here rather than in scene/scene_action_metadata.dm.
//     The lead may merge them into that file or keep them; the type blocks are
//     idempotent as long as they are not given conflicting values.

/datum/sex_action/ported/storage/toy_fuck_pussy
	name = "Toy-fuck pussy"
	storage_operation = NSFW_STORAGE_OP_TOY_SELF
	storage_slot = NSFW_SLOT_VAGINA
	storage_label = "pussy"
	storage_placement = "in"
	storage_base_pain = 3
	do_time = 4 SECONDS
	menu_priority = 62
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/ported/storage/toy_fuck_ass
	name = "Toy-fuck ass"
	storage_operation = NSFW_STORAGE_OP_TOY_SELF
	storage_slot = NSFW_SLOT_ANUS
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_base_pain = 3
	do_time = 5 SECONDS
	menu_priority = 62
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS

/datum/sex_action/ported/storage/toy_pussy
	name = "Toy pussy"
	storage_operation = NSFW_STORAGE_OP_TOY_OTHER
	storage_slot = NSFW_SLOT_VAGINA
	storage_label = "pussy"
	storage_placement = "in"
	storage_base_pain = 3
	do_time = 4 SECONDS
	menu_priority = 63
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_VAGINA

/datum/sex_action/ported/storage/toy_ass
	name = "Toy ass"
	storage_operation = NSFW_STORAGE_OP_TOY_OTHER
	storage_slot = NSFW_SLOT_ANUS
	storage_label = "ass"
	storage_placement = "in"
	storage_cavity_name = "anal cavity"
	storage_base_pain = 3
	do_time = 5 SECONDS
	menu_priority = 63
	scene_interaction = SEX_SCENE_INTERACTION_PENETRATION
	scene_user_role = SEX_SCENE_ROLE_GIVER
	scene_target_role = SEX_SCENE_ROLE_RECEIVER
	scene_target_slot = SEX_SCENE_SLOT_ANUS
