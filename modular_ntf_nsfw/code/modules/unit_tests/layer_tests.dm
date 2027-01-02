#if defined(UNIT_TESTS)

/// Underwear, bras and undershirts must refresh the genital layer when they change,
/// direction changes must rebuild it, and a character with only a penis must still
/// render that genital layer.
/datum/unit_test/ntf_genital_overlay_refresh
	focus = FALSE

/datum/unit_test/ntf_genital_overlay_refresh/Run()
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human)
	host.boobs = null
	host.belly = null
	host.ass = "pair"
	host.vagina = "human"
	host.testicles = null
	host.cock = null
	host.update_genitals(FALSE)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Baseline genital overlays did not render for a character with vagina and ass.")

	var/obj/item/clothing/underwear/undies/male_briefs/undies = allocate(/obj/item/clothing/underwear/undies/male_briefs)
	host.equip_to_slot(undies, SLOT_UNDERWEAR)
	if(host.w_underwear != undies)
		return Fail("Underwear did not equip to the underwear slot.")
	if(length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Genital overlays remained visible while covered by underwear.")
	host.dropItemToGround(undies)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Genital overlays did not return after removing underwear.")

	host.ass = null
	host.vagina = null
	host.boobs = "pair"
	host.boobs_size = 3
	host.update_genitals(FALSE)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Breast overlays did not render before equipping a bra.")
	var/obj/item/clothing/underwear/bra/bra/bra_item = allocate(/obj/item/clothing/underwear/bra/bra)
	host.equip_to_slot(bra_item, SLOT_BRA)
	if(host.bra != bra_item)
		return Fail("Bra did not equip to the bra slot.")
	if(length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Breast overlays remained visible while covered by a bra.")
	host.dropItemToGround(bra_item)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Breast overlays did not return after removing the bra.")

	var/obj/item/clothing/underwear/shirt/tank_top/tank_top = allocate(/obj/item/clothing/underwear/shirt/tank_top)
	host.equip_to_slot(tank_top, SLOT_SHIRT)
	if(host.w_undershirt != tank_top)
		return Fail("Shirt did not equip to the shirt slot.")
	if(length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Breast overlays remained visible while covered by an undershirt.")
	host.dropItemToGround(tank_top)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("Breast overlays did not return after removing the undershirt.")

	// A front-facing genital layer must move behind the body when facing north.
	host.boobs = null
	host.vagina = "human"
	host.setDir(SOUTH)
	host.update_genitals(FALSE)
	var/list/south_layers = host.overlays_standing[GENITAL_LAYER]
	if(!length(south_layers) || south_layers[1].layer <= -BODYPARTS_LAYER)
		return Fail("Front genital overlay did not use the front draw layer while facing south.")
	host.setDir(NORTH)
	var/list/north_layers = host.overlays_standing[GENITAL_LAYER]
	if(!length(north_layers) || north_layers[1].layer >= -BODYPARTS_LAYER)
		return Fail("Front genital overlay did not move behind the body after turning north.")

	// A facehugger worn in the underwear slot uses its own FACEHUGGER_LAYER and
	// must keep that layer in every direction instead of the north clothing shift.
	host.vagina = null
	host.setDir(SOUTH)
	var/obj/item/clothing/mask/facehugger/hugger = allocate(/obj/item/clothing/mask/facehugger)
	host.w_underwear = hugger
	host.update_inv_underwear()
	if(!host.overlays_standing[UNDERWEAR_LAYER] || abs(host.overlays_standing[UNDERWEAR_LAYER].layer + FACEHUGGER_LAYER) > 0.001)
		return Fail("A facehugger in the underwear slot did not keep FACEHUGGER_LAYER while facing south.")
	host.setDir(NORTH)
	if(!host.overlays_standing[UNDERWEAR_LAYER] || abs(host.overlays_standing[UNDERWEAR_LAYER].layer + FACEHUGGER_LAYER) > 0.001)
		return Fail("A facehugger in the underwear slot lost FACEHUGGER_LAYER after turning north.")
	host.w_underwear = null

	host.boobs = null
	host.cock = "human"
	host.update_genitals(FALSE)
	if(!length(host.overlays_standing[GENITAL_LAYER]))
		return Fail("A character with only a penis rendered no genital overlays.")

#endif
