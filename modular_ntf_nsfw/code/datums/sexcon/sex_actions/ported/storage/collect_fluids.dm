// Collect fluids into a held reagent container (self-only).
//
// Reference:
//   J:\Gaming\SS13\rivermist-ref\code\datums\sex\actions\object\collect_fluid.dm
//
// NTF adaptation:
//   - Uses the actor's active held open/refillable reagent container with room.
//   - Chooses an exposed penis first, otherwise an exposed vagina. The release
//     is filled directly: semen (/datum/reagent/consumable/nutriment/cum) for a
//     penis, girlcum (/datum/reagent/consumable/nutriment/cum/girl) for a
//     vagina, using the controller's normal reagent_amount() and then the
//     normal after_ejaculation() reset/sound.
//   - "Collect fluids (other)" / "Milk genitals" is intentionally not ported
//     here; the existing Forcibly milk cock/tits actions cover partner
//     collection into a container. Breast-milk self-collection is also out of
//     scope for this stage.
//   - The reference ORGASM_LOCATION_CONTAINER climax-message hook does not
//     exist in NTF, so this action prints its own release line before reset.

/datum/sex_action/ported/storage/collect_fluids
	name = "Collect fluids"
	storage_operation = NSFW_STORAGE_OP_COLLECT
	storage_label = "crotch"
	storage_base_pain = 0
	do_time = 4 SECONDS
	menu_priority = 65
