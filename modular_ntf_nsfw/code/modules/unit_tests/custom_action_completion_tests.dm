// Checks for the completed custom-action systems: climax messages/locations
// wired into fluid routing, and the module mouth-lock/gag enforcement.

/datum/unit_test/ntf_custom_climax_wiring
	focus = FALSE

/datum/unit_test/ntf_custom_climax_wiring/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.testicles = "pair"
	actor.vagina = null
	target.gender = FEMALE
	target.vagina = "human"
	target.cock = null
	target.testicles = null
	actor.sexcon.set_target(target)

	// --- Active INTO: custom message + into-target routing ---
	var/datum/nsfw_custom_action_data/into_data = new
	into_data.name = "Test Climax Inside"
	into_data.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	into_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	into_data.required_target_part = NSFW_CUSTOM_PART_VAGINA
	into_data.user_arousal = 10
	into_data.user_orgasm = 10
	into_data.target_arousal = 0
	into_data.target_orgasm = 0
	into_data.stamina_cost = 0
	into_data.sound_kind = "none"
	into_data.active_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_INTO
	into_data.message_climax_active = "{user} finishes inside {target} with a custom line!"
	var/datum/sex_action/nsfw_custom/into_action = new(into_data)
	var/target_cum_before = target.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum)
	actor.sexcon.set_arousal(PASSIVE_EJAC_THRESHOLD + 5)
	into_action.on_perform(actor, target)
	if(!actor.sexcon.just_ejaculated())
		return Fail("Custom INTO climax did not trigger the actor's climax.")
	if(target.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum) <= target_cum_before)
		return Fail("Custom INTO climax did not route cum into the target.")

	// --- Active ONTO: spills onto the partner and still triggers aftermath ---
	var/datum/nsfw_custom_action_data/onto_data = new
	onto_data.name = "Test Climax Onto"
	onto_data.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	onto_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	onto_data.required_target_part = NSFW_CUSTOM_PART_VAGINA
	onto_data.user_arousal = 10
	onto_data.user_orgasm = 10
	onto_data.stamina_cost = 0
	onto_data.sound_kind = "none"
	onto_data.active_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_ONTO
	onto_data.message_climax_active = "Custom onto line for {target}."
	var/datum/sex_action/nsfw_custom/onto_action = new(onto_data)
	target.reagents.clear_reagents()
	actor.sexcon.last_ejaculation_time = 0
	target.sexcon.last_ejaculation_time = 0
	actor.sexcon.set_arousal(PASSIVE_EJAC_THRESHOLD + 5)
	onto_action.on_perform(actor, target)
	if(!actor.sexcon.just_ejaculated())
		return Fail("Custom ONTO climax did not trigger the actor's climax.")
	if(target.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum) <= 0)
		return Fail("Custom ONTO climax did not spill cum onto the target.")

	// --- Passive ORAL: the target's climax goes into the actor's mouth ---
	var/datum/nsfw_custom_action_data/passive_data = new
	passive_data.name = "Test Climax Passive"
	passive_data.action_scope = NSFW_CUSTOM_SCOPE_PARTNER
	passive_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	passive_data.required_target_part = NSFW_CUSTOM_PART_VAGINA
	passive_data.user_arousal = 0
	passive_data.user_orgasm = 0
	passive_data.target_arousal = 10
	passive_data.target_orgasm = 10
	passive_data.stamina_cost = 0
	passive_data.sound_kind = "none"
	passive_data.passive_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_ORAL
	passive_data.message_climax_passive = "Custom passive line for {target}."
	var/datum/sex_action/nsfw_custom/passive_action = new(passive_data)
	actor.reagents.clear_reagents()
	actor.sexcon.last_ejaculation_time = 0
	target.sexcon.last_ejaculation_time = 0
	target.sexcon.set_arousal(PASSIVE_EJAC_THRESHOLD + 5)
	passive_action.on_perform(actor, target)
	if(!target.sexcon.just_ejaculated())
		return Fail("Custom passive climax did not trigger the target's climax.")
	if(actor.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum) <= 0)
		return Fail("Custom passive ORAL climax did not route cum into the actor's mouth.")
	actor.sexcon.set_target(target)

	// --- Self SELF: a solo custom climax can fire and resets cleanly ---
	var/datum/nsfw_custom_action_data/self_data = new
	self_data.name = "Test Solo Climax"
	self_data.action_scope = NSFW_CUSTOM_SCOPE_SELF
	self_data.required_user_part = NSFW_CUSTOM_PART_HANDS
	self_data.required_target_part = NSFW_CUSTOM_PART_BODY
	self_data.user_arousal = 10
	self_data.user_orgasm = 10
	self_data.target_arousal = 0
	self_data.target_orgasm = 0
	self_data.stamina_cost = 0
	self_data.sound_kind = "none"
	self_data.active_climax_location = NSFW_CUSTOM_CLIMAX_LOCATION_SELF
	self_data.message_climax_active = "Custom solo line."
	var/datum/sex_action/nsfw_custom/self_action = new(self_data)
	actor.sexcon.last_ejaculation_time = 0
	actor.sexcon.set_arousal(PASSIVE_EJAC_THRESHOLD + 5)
	self_action.on_perform(actor, actor)
	if(!actor.sexcon.just_ejaculated())
		return Fail("Custom SELF climax did not trigger the actor's climax.")

/datum/unit_test/ntf_custom_action_import_export
	focus = FALSE

/datum/unit_test/ntf_custom_action_import_export/Run()
	var/datum/preferences/source_prefs = new
	if(!source_prefs.select_custom_action_template("penetration"))
		return Fail("Could not select the penetration template for export.")
	source_prefs.set_custom_action_field("name", "Export Test Action")
	source_prefs.set_custom_action_field("message_climax_active", "Exported climax line for {target}.")
	source_prefs.set_custom_action_field("gags_user", TRUE)
	source_prefs.set_custom_action_field("gags_target", TRUE)
	if(!source_prefs.save_custom_action_draft())
		return Fail("Could not save the source custom action for export.")
	var/list/source_saved = source_prefs.get_saved_custom_action_data()
	if(length(source_saved) != 1)
		return Fail("Source preferences did not hold one action.")
	var/source_id
	for(var/id in source_saved)
		source_id = id
	var/export_text = source_prefs.get_custom_actions_export_text()
	if(!length(export_text) || !findtext(export_text, "Export Test Action"))
		return Fail("Export text did not contain the saved action.")

	var/datum/preferences/import_prefs = new
	if(!import_prefs.import_custom_actions(export_text))
		return Fail("Importing exported custom-action text failed.")
	var/list/imported = import_prefs.get_saved_custom_action_data()
	if(length(imported) != 1)
		return Fail("Import produced [length(imported)] actions instead of 1.")
	var/imported_id
	for(var/id in imported)
		imported_id = id
	if(imported_id == source_id)
		return Fail("Import reused the source action ID instead of assigning a fresh one.")
	var/datum/nsfw_custom_action_data/imported_data = imported[imported_id]
	if(imported_data.name != "Export Test Action")
		return Fail("Imported action lost its name.")
	if(imported_data.message_climax_active != "Exported climax line for {target}.")
		return Fail("Imported action lost its climax message.")
	if(!imported_data.gags_user || !imported_data.gags_target)
		return Fail("Imported action lost its gag flags.")
	if(imported_data.active_climax_location != NSFW_CUSTOM_CLIMAX_LOCATION_INTO)
		return Fail("Imported action lost its climax location.")

	// Importing the same text again adds a second copy with another fresh ID.
	if(!import_prefs.import_custom_actions(export_text))
		return Fail("Second import failed.")
	if(length(import_prefs.get_saved_custom_action_data()) != 2)
		return Fail("Second import did not add a second action.")
	if(import_prefs.import_custom_actions("this is not json"))
		return Fail("Malformed import text was accepted.")
	if(import_prefs.import_custom_actions(""))
		return Fail("Empty import text was accepted.")
	var/empty_name_export = json_encode(list("actions" = list(list("name" = "  "))))
	if(import_prefs.import_custom_actions(empty_name_export))
		return Fail("An import action with an empty name was accepted.")

/datum/unit_test/ntf_mouth_gags
	focus = FALSE

/datum/unit_test/ntf_mouth_gags/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(test_turf, EAST))
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.testicles = "pair"
	target.gender = FEMALE
	target.vagina = "human"

	// Explicit custom gag flags occupy both mouths and apply the mute/alert state.
	var/datum/nsfw_custom_action_data/gag_data = new
	gag_data.name = "Test Gag Action"
	gag_data.required_user_part = NSFW_CUSTOM_PART_HANDS
	gag_data.required_target_part = NSFW_CUSTOM_PART_BODY
	gag_data.gags_user = TRUE
	gag_data.gags_target = TRUE
	gag_data.stamina_cost = 0
	gag_data.sound_kind = "none"
	var/datum/sex_action/nsfw_custom/gag_action = new(gag_data)
	var/list/added = nsfw_apply_action_gags(gag_action, actor, target, actor.sexcon)
	if(length(added) != 2)
		return Fail("Custom gag flags did not occupy both mouths (got [length(added)]).")
	if(!actor.nsfw_is_mouth_gagged() || !target.nsfw_is_mouth_gagged())
		return Fail("Gag flags did not mark both mobs as gagged.")
	if(actor.nsfw_mouth_is_free(target) || target.nsfw_mouth_is_free(actor))
		return Fail("Gagged mobs still reported a free mouth.")
	if(!HAS_TRAIT(actor, TRAIT_MUTE) || !HAS_TRAIT(target, TRAIT_MUTE))
		return Fail("Gag flags did not apply the mute trait.")
	if(!actor.has_status_effect(/datum/status_effect/nsfw_gagged) || !target.has_status_effect(/datum/status_effect/nsfw_gagged))
		return Fail("Gag flags did not apply the gagged alert status.")
	// The active action's own controller is ignored by its own loop checks.
	if(!actor.nsfw_mouth_is_free(target, FALSE, actor.sexcon))
		return Fail("Own-controller gag was not ignored by the loop-safe mouth check.")
	nsfw_release_action_gags(actor.sexcon)
	if(actor.nsfw_is_mouth_gagged() || target.nsfw_is_mouth_gagged())
		return Fail("Releasing action gags did not clear mouth occupation.")
	if(HAS_TRAIT(actor, TRAIT_MUTE) || HAS_TRAIT(target, TRAIT_MUTE))
		return Fail("Releasing action gags did not remove the mute trait.")
	if(actor.has_status_effect(/datum/status_effect/nsfw_gagged) || target.has_status_effect(/datum/status_effect/nsfw_gagged))
		return Fail("Releasing action gags did not clear the gagged status.")

	// Metadata mouth occupation: an oral action gags the mouth-using participant.
	var/datum/sex_action/head_oral/blowjob/head_bj = GLOB.sex_actions[/datum/sex_action/head_oral/blowjob]
	if(!head_bj)
		return Fail("Head blowjob action is missing for gag metadata test.")
	var/list/oral_added = nsfw_apply_action_gags(head_bj, actor, target, actor.sexcon)
	if(!target.nsfw_is_mouth_gagged())
		return Fail("An action whose target slot is the mouth did not gag the target.")
	if(actor.nsfw_is_mouth_gagged())
		return Fail("Head blowjob gagged the receiver instead of the giver.")
	nsfw_release_action_gags(actor.sexcon)
	if(target.nsfw_is_mouth_gagged() || length(oral_added) != 1)
		return Fail("Oral metadata gag did not release cleanly.")

	// Mouth coverage from NTF masks blocks use and reports a preflight reason.
	var/datum/sex_action/head_oral/blowjob/blowjob_action = GLOB.sex_actions[/datum/sex_action/head_oral/blowjob]
	var/obj/item/clothing/mask/breath/mask = allocate(/obj/item/clothing/mask/breath)
	target.equip_to_slot(mask, SLOT_WEAR_MASK)
	if(target.nsfw_mouth_is_free(actor))
		return Fail("A COVERMOUTH breath mask did not block mouth use.")
	if(!nsfw_mouth_block_reason(blowjob_action, actor, target, actor.sexcon))
		return Fail("Mask-covered mouth produced no preflight reason for an oral action.")
	if(!actor.nsfw_mouth_is_free(target, FALSE, actor.sexcon))
		return Fail("Mask coverage wrongly marked the actor's mouth as blocked.")
	target.dropItemToGround(mask)
	if(!target.nsfw_mouth_is_free(actor))
		return Fail("Removing the mask did not restore mouth use.")

	// A custom action requiring a mouth respects existing mouth occupation.
	var/datum/nsfw_custom_action_data/mouth_data = new
	mouth_data.name = "Test Mouth Custom"
	mouth_data.required_user_part = NSFW_CUSTOM_PART_PENIS
	mouth_data.required_target_part = NSFW_CUSTOM_PART_MOUTH
	mouth_data.stamina_cost = 0
	mouth_data.sound_kind = "none"
	var/datum/sex_action/nsfw_custom/mouth_action = new(mouth_data)
	if(!mouth_action.can_perform(actor, target))
		return Fail("A free-mouthed target was rejected by a custom mouth action.")
	// A gag from another controller blocks a custom mouth action.
	target.nsfw_add_mouth_gag(target.sexcon)
	if(mouth_action.can_perform(actor, target))
		return Fail("A gagged target was accepted by a custom mouth action.")
	if(target.nsfw_mouth_is_free(actor, FALSE, actor.sexcon))
		return Fail("Another controller's gag was ignored by the mouth check.")
	target.nsfw_remove_mouth_gag(target.sexcon)
	if(!mouth_action.can_perform(actor, target))
		return Fail("Clearing the other controller's gag did not restore custom mouth action use.")
	// The controller that owns the gag is ignored, so an active custom mouth
	// action does not reject its own loop.
	target.nsfw_add_mouth_gag(actor.sexcon)
	if(!target.nsfw_mouth_is_free(actor, FALSE, actor.sexcon))
		return Fail("Own-controller gag was not ignored by custom part checks.")
	if(!mouth_action.can_perform(actor, target))
		return Fail("Own-controller gag blocked the custom action's own loop check.")
	target.nsfw_remove_mouth_gag(actor.sexcon)
	if(!mouth_action.can_perform(actor, target))
		return Fail("Clearing the own-controller gag did not restore custom mouth action use.")
