#if defined(UNIT_TESTS)

/// Normal facehuggers can use the mask, underwear and shirt slots, and several can
/// impregnate one host up to the round's larva limit. Latching huggers still hold on.
/datum/unit_test/ntf_facehugger_normal_embryos
	focus = FALSE

/datum/unit_test/ntf_facehugger_normal_embryos/Run()
	var/old_limit = GLOB.max_larva_count_per_mob
	GLOB.max_larva_count_per_mob = 2
	var/failure
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human)
	var/list/slots = list(SLOT_WEAR_MASK, SLOT_UNDERWEAR, SLOT_SHIRT)
	var/list/embryos_after = list()
	for(var/slot in slots)
		var/obj/item/clothing/mask/facehugger/hugger = allocate(/obj/item/clothing/mask/facehugger)
		host.equip_to_slot(hugger, slot)
		hugger.try_impregnate(host)
		var/embryos = 0
		for(var/obj/item/alien_embryo/embryo in host)
			embryos++
		embryos_after += embryos
	var/takes_more = host.can_be_facehugged(allocate(/obj/item/clothing/mask/facehugger), provoked = TRUE)
	GLOB.max_larva_count_per_mob = old_limit

	if(embryos_after[1] != 1)
		failure = "A normal hugger on the face left [embryos_after[1]] embryos instead of 1."
	else if(embryos_after[2] != 2)
		failure = "A normal hugger in the underwear slot left [embryos_after[2]] embryos instead of 2."
	else if(embryos_after[3] != 2)
		failure = "Huggers went past the two-larva limit with [embryos_after[3]] embryos."
	else if(takes_more)
		failure = "A full host could still be selected as a hugger target."
	if(failure)
		return Fail(failure)

/datum/unit_test/ntf_facehugger_latching_holds_on
	focus = FALSE

/datum/unit_test/ntf_facehugger_latching_holds_on/Run()
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/mask/facehugger/latching/latching = allocate(/obj/item/clothing/mask/facehugger/latching)
	host.equip_to_slot(latching, SLOT_WEAR_MASK)
	latching.try_impregnate(host)
	if(host.wear_mask != latching)
		return Fail("A latching hugger fell off like a normal one.")
	if(latching.wearer != host)
		return Fail("A latching hugger has no wearer after attaching.")
	latching.kill_hugger()
	if(latching.wearer)
		return Fail("A dead latching hugger still holds on to its wearer.")

/// A normal hugger whose chosen mouth is already occupied must fall back to the
/// underwear or shirt slot instead of failing or replacing the living hugger.
/datum/unit_test/ntf_facehugger_attach_fallback
	focus = FALSE

/datum/unit_test/ntf_facehugger_attach_fallback/Run()
	var/mob/living/carbon/human/host = allocate(/mob/living/carbon/human)
	var/obj/item/clothing/mask/facehugger/blocker = allocate(/obj/item/clothing/mask/facehugger)
	host.equip_to_slot(blocker, SLOT_WEAR_MASK)
	var/obj/item/clothing/mask/facehugger/hugger = allocate(/obj/item/clothing/mask/facehugger)
	if(!hugger.try_attach(host, null, TRUE))
		return Fail("A normal hugger did not attach when the face was occupied.")
	if(host.wear_mask != blocker)
		return Fail("A normal hugger displaced the living facehugger already on the face.")
	if(host.w_underwear != hugger && host.w_undershirt != hugger)
		return Fail("A normal hugger did not fall back to the underwear or shirt slot.")
	if(hugger.target_hole == HOLE_MOUTH)
		return Fail("A normal hugger chose the occupied mouth as its target hole.")

/// Every selectable hugger variant must have its latching and turret-ammo mappings,
/// and the medihugger crate must actually contain the medihugger.
/datum/unit_test/ntf_facehugger_variants
	focus = FALSE

/datum/unit_test/ntf_facehugger_variants/Run()
	for(var/obj/item/clothing/mask/facehugger/hugger_type AS in GLOB.hugger_type_list)
		if(!GLOB.hugger_to_latching[hugger_type])
			return Fail("Hugger variant [hugger_type] has no latching mapping.")
		if(!GLOB.hugger_to_ammo[hugger_type])
			return Fail("Hugger variant [hugger_type] has no turret ammo mapping.")
	if(!(/obj/item/clothing/mask/facehugger/combat/chem_injector/aphrotoxin in GLOB.hugger_type_list))
		return Fail("The aphrotoxin hugger was not restored to hugger_type_list.")
	var/datum/supply_packs/medical/medihugger/medihugger = new
	if(!(/obj/item/clothing/mask/facehugger/latching/chemical/medical in medihugger.contains))
		return Fail("The medihugger supply crate does not contain the medihugger.")

#endif
