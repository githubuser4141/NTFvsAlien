// Leech supply packs for the NTF adult module.
//
// Reference: .rivermist-ref/modular_rmh/modular/playthings/lewd_goods_trade.dm
//   (/datum/supply_pack/luxury/intimate/velvet_leech)
//
// NTF supply packs are registered automatically from subtypesof(/datum/supply_packs)
// by SSpoints; these inherit the "Medical" group from /datum/supply_packs/medical.
// Item typepaths match modular_ntf_nsfw/code/game/objects/items/erotic_leeches.dm.

/datum/supply_packs/medical/leech_medical
	name = "Medicinal Leech Kit"
	notes = "Two plain bloodletting leeches and one domesticated parasite that can be squeezed to infuse blood. Non-sexual; no ERP preferences required."
	contains = list(
		/obj/item/natural/worms/leech,
		/obj/item/natural/worms/leech,
		/obj/item/natural/worms/leech/parasite,
	)
	cost = 30

/datum/supply_packs/medical/leech_rose
	name = "Rose Leech"
	notes = "A basic erotic leech. Latches onto exposed nipples or the groin. Requires the target's 'Horny Leeches' preference."
	contains = list(/obj/item/natural/worms/leech/erotic/basic)
	cost = 15

/datum/supply_packs/medical/leech_velvet
	name = "Velvet Leech"
	notes = "A harmless pleasure leech. It never drinks blood or produces eggs and stays until pulled off."
	contains = list(/obj/item/natural/worms/leech/erotic/velvet)
	cost = 20

/datum/supply_packs/medical/leech_aphrodisiac
	name = "Aphrodisiac Leech"
	notes = "An erotic leech that tops the host up with a mild aphrodisiac while latched on, staying well below the overdose threshold."
	contains = list(/obj/item/natural/worms/leech/erotic/aphrodisiac)
	cost = 30

/datum/supply_packs/medical/leech_milky
	name = "Milky Leech"
	notes = "An erotic leech that latches onto a nipple and produces milk into itself. Requires the target's 'Forced Lactation' preference."
	contains = list(/obj/item/natural/worms/leech/erotic/milky)
	cost = 25

/datum/supply_packs/medical/leech_burrowing
	name = "Burrowing Leech"
	notes = "An erotic leech that burrows into the groin and may lay a timed leech egg when the target allows oviposition and breeding."
	contains = list(/obj/item/natural/worms/leech/erotic/burrowing)
	cost = 35

/datum/supply_packs/medical/leech_condom
	name = "Condom Leech"
	notes = "An erotic leech that sheathes a penis and absorbs climax fluids. Detaches when full."
	contains = list(/obj/item/natural/worms/leech/erotic/condom)
	cost = 25

/datum/supply_packs/medical/leech_erotic_assortment
	name = "Erotic Leech Assortment"
	notes = "One of each erotic leech variant: rose, velvet, aphrodisiac, milky, burrowing and condom. Check the target's ERP preferences before use."
	contains = list(
		/obj/item/natural/worms/leech/erotic/basic,
		/obj/item/natural/worms/leech/erotic/velvet,
		/obj/item/natural/worms/leech/erotic/aphrodisiac,
		/obj/item/natural/worms/leech/erotic/milky,
		/obj/item/natural/worms/leech/erotic/burrowing,
		/obj/item/natural/worms/leech/erotic/condom,
	)
	cost = 120
