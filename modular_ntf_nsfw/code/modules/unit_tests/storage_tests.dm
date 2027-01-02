#if defined(UNIT_TESTS)
// Unit tests for the Stage 3 NSFW body/hole storage and object/toy actions.
//
// Compiled only under UNIT_TESTS through the bridge include list. Manual Fail()
// checks are used because the bridge include list is processed after
// _unit_tests.dm undefines the TEST_ASSERT macros (same convention as
// body_adapter_tests.dm). Set focus = TRUE on one datum temporarily when
// debugging; committed state leaves focus = FALSE.
//
// Coverage:
//   ntf_nsfw_storage_layers  - fit/bulk/count/layer caps, force band, deep
//                              promotion, removal/empty/drop, item qdel cleanup
//   ntf_nsfw_storage_actions - action registry/menu/can_perform paths, stuff,
//                              empty, deep-empty, cleavage, toy self/other,
//                              drain (floor + container), collect, weapon and
//                              Allow Reach Under Armor gating
//   ntf_nsfw_storage_cleanup - owner death drop and owner qdel cleanup

// ---------------------------------------------------------------------------
// Storage core
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_storage_layers
	focus = FALSE

/datum/unit_test/ntf_nsfw_storage_layers/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	human.stat = CONSCIOUS
	human.gender = FEMALE
	human.cock = null
	human.testicles = null
	human.vagina = "human"
	human.boobs = "pair"
	human.boobs_size = 3
	human.ass = "pair"
	human.ass_size = 2

	var/datum/nsfw_body/body = human.get_nsfw_body()
	if(!body)
		return Fail("get_nsfw_body() returned null.")

	var/datum/nsfw_hole_storage/vagina = body.get_nsfw_storage(NSFW_SLOT_VAGINA)
	var/datum/nsfw_hole_storage/anus = body.get_nsfw_storage(NSFW_SLOT_ANUS)
	var/datum/nsfw_hole_storage/breasts = body.get_nsfw_storage(NSFW_SLOT_BREASTS)
	if(!vagina || !anus || !breasts)
		return Fail("Could not create storage for vagina/anus/breasts.")
	if(!vagina.supported || !anus.supported || !breasts.supported)
		return Fail("A supported slot reported supported = FALSE.")
	if(body.get_nsfw_storage("pussy") != vagina)
		return Fail("The 'pussy' alias did not return the same vagina storage.")
	if(body.get_nsfw_storage(NSFW_SLOT_PENIS))
		return Fail("An unsupported slot (penis) created storage.")
	if(body.get_nsfw_storage("not_a_slot"))
		return Fail("An unknown slot created storage.")
	if(!body.has_nsfw_storage(NSFW_SLOT_VAGINA) || body.has_nsfw_storage(NSFW_SLOT_PENIS))
		return Fail("has_nsfw_storage() disagreed with created storage.")
	if(length(body.nsfw_hole_storages) != 3)
		return Fail("Expected 3 created storages, got [length(body.nsfw_hole_storages)].")

	// Layer availability and size-scaled bulk caps.
	vagina.update_capacity()
	anus.update_capacity()
	breasts.update_capacity()
	if(!vagina.is_layer_available(NSFW_STORAGE_LAYER_OUTER) || !vagina.is_layer_available(NSFW_STORAGE_LAYER_INNER) || !vagina.is_layer_available(NSFW_STORAGE_LAYER_DEEP))
		return Fail("Vagina did not expose outer/inner/deep layers.")
	if(!anus.is_layer_available(NSFW_STORAGE_LAYER_DEEP))
		return Fail("Anus did not expose the deep layer.")
	if(!breasts.is_layer_available(NSFW_STORAGE_LAYER_INNER) || breasts.is_layer_available(NSFW_STORAGE_LAYER_DEEP))
		return Fail("Cleavage layer availability was wrong (inner should exist, deep should not).")
	if(vagina.layer_max_bulk[NSFW_STORAGE_LAYER_INNER] != 8)
		return Fail("Vagina inner bulk cap should be 8 (got [vagina.layer_max_bulk[NSFW_STORAGE_LAYER_INNER]]).")
	if(anus.layer_max_bulk[NSFW_STORAGE_LAYER_INNER] != 9)
		return Fail("Anus inner bulk cap should be 9 (base 8 + butt_size 2 - 1); got [anus.layer_max_bulk[NSFW_STORAGE_LAYER_INNER]].")
	if(breasts.layer_max_bulk[NSFW_STORAGE_LAYER_INNER] != 12)
		return Fail("Cleavage inner bulk cap should be 12 (base 10 + boobs_size 3 - 1); got [breasts.layer_max_bulk[NSFW_STORAGE_LAYER_INNER]].")
	if(vagina.layer_max_count[NSFW_STORAGE_LAYER_OUTER] != 1 || vagina.layer_max_count[NSFW_STORAGE_LAYER_INNER] != 6 || vagina.layer_max_count[NSFW_STORAGE_LAYER_DEEP] != 12)
		return Fail("Unexpected simple count caps.")

	// Item bulk: w_class plus reagent volume (1 bulk per 20u).
	var/obj/item/toy/dice/tiny = allocate(/obj/item/toy/dice, test_turf)
	tiny.w_class = WEIGHT_CLASS_TINY
	if(tiny.get_nsfw_storage_bulk() != 1)
		return Fail("A tiny item should have bulk 1 (got [tiny.get_nsfw_storage_bulk()]).")
	var/obj/item/toy/dice/normal = allocate(/obj/item/toy/dice, test_turf)
	normal.w_class = WEIGHT_CLASS_NORMAL
	if(normal.get_nsfw_storage_bulk() != 3)
		return Fail("A normal item should have bulk 3 (got [normal.get_nsfw_storage_bulk()]).")
	var/obj/item/reagent_containers/glass/beaker/beaker = allocate(/obj/item/reagent_containers/glass/beaker, test_turf)
	var/base_beaker_bulk = beaker.w_class
	beaker.reagents.add_reagent(/datum/reagent/water, 60)
	if(beaker.get_nsfw_storage_bulk() != base_beaker_bulk + 3)
		return Fail("A 60u beaker should add 3 reagent bulk (got [beaker.get_nsfw_storage_bulk()], base [base_beaker_bulk]).")

	// Count cap: cleavage inner holds six tiny items, seventh is STUFFED.
	var/list/breast_items = list()
	for(var/i in 1 to 6)
		var/obj/item/toy/dice/count_item = allocate(/obj/item/toy/dice, test_turf)
		count_item.w_class = WEIGHT_CLASS_TINY
		breast_items += count_item
		var/count_fit = breasts.try_insert(count_item, NSFW_STORAGE_LAYER_INNER)
		if(!(count_fit in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL)))
			return Fail("Cleavage insertion [i] failed with [count_fit].")
	var/obj/item/toy/dice/seventh = allocate(/obj/item/toy/dice, test_turf)
	seventh.w_class = WEIGHT_CLASS_TINY
	if(breasts.check_fit(seventh, NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_STUFFED)
		return Fail("The cleavage count cap did not reject the seventh tiny item.")
	if(breasts.try_insert(seventh, NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_STUFFED)
		return Fail("try_insert() exceeded the cleavage count cap.")
	if(breasts.get_layer_count(NSFW_STORAGE_LAYER_INNER) != 6 || breasts.get_layer_bulk(NSFW_STORAGE_LAYER_INNER) != 6)
		return Fail("Cleavage count/bulk after six tiny items was wrong.")
	if(seventh.loc != test_turf)
		return Fail("A rejected item was moved out of its turf.")

	// Deleting one stored item prunes the layer list.
	qdel(breast_items[1])
	if(breasts.get_layer_count(NSFW_STORAGE_LAYER_INNER) != 5)
		return Fail("Deleting a stored item did not remove it from the layer.")

	// Depth/cap force band: four normal items fit (last two with force), fifth
	// is STUFFED even with force.
	var/list/normal_items = list()
	for(var/i in 1 to 5)
		var/obj/item/toy/dice/bulk_item = allocate(/obj/item/toy/dice, test_turf)
		bulk_item.w_class = WEIGHT_CLASS_NORMAL
		normal_items += bulk_item
	if(vagina.try_insert(normal_items[1], NSFW_STORAGE_LAYER_INNER) != NSFW_STORAGE_FIT_OK)
		return Fail("First normal item did not fit the vagina inner layer.")
	if(vagina.try_insert(normal_items[2], NSFW_STORAGE_LAYER_INNER) != NSFW_STORAGE_FIT_OK)
		return Fail("Second normal item did not fit the vagina inner layer.")
	if(vagina.check_fit(normal_items[3], NSFW_STORAGE_LAYER_INNER, FALSE) != NSFW_STORAGE_FIT_TRY_FORCE)
		return Fail("Third normal item should need force (TRY_FORCE).")
	if(vagina.try_insert(normal_items[3], NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_OK_FORCE)
		return Fail("Third normal item did not insert with force.")
	if(vagina.check_fit(normal_items[4], NSFW_STORAGE_LAYER_INNER, FALSE) != NSFW_STORAGE_FIT_TRY_FORCE)
		return Fail("Fourth normal item should need force (TRY_FORCE).")
	if(vagina.try_insert(normal_items[4], NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_OK_FORCE)
		return Fail("Fourth normal item did not insert with force.")
	if(vagina.check_fit(normal_items[5], NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_STUFFED)
		return Fail("Fifth normal item should be STUFFED even with force.")
	if(vagina.try_insert(normal_items[5], NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_STUFFED)
		return Fail("try_insert() accepted a STUFFED item.")
	if(vagina.get_item_layer(normal_items[5]))
		return Fail("A rejected STUFFED item ended up stored.")
	if(vagina.get_layer_bulk(NSFW_STORAGE_LAYER_INNER) != 12)
		return Fail("Vagina inner bulk should be 12 after four normal items (got [vagina.get_layer_bulk(NSFW_STORAGE_LAYER_INNER)]).")

	// Deep promotion and removal/drop APIs.
	var/obj/item/promoted = vagina.promote_random_inner_to_deep()
	if(!promoted)
		return Fail("promote_random_inner_to_deep() returned null with inner items and room in deep.")
	if(vagina.get_item_layer(promoted) != NSFW_STORAGE_LAYER_DEEP)
		return Fail("The promoted item was not in the deep layer.")
	if(vagina.get_layer_count(NSFW_STORAGE_LAYER_INNER) != 3 || vagina.get_layer_count(NSFW_STORAGE_LAYER_DEEP) != 1)
		return Fail("Layer counts were wrong after promotion.")
	var/obj/item/popped = vagina.pop_item(NSFW_STORAGE_LAYER_INNER)
	if(!popped)
		return Fail("pop_item() returned null with inner items present.")
	if(vagina.get_item_layer(popped))
		return Fail("pop_item() left the item tracked.")
	if(vagina.remove_item(promoted) != promoted)
		return Fail("remove_item() did not return the deep item.")
	if(vagina.get_item_layer(promoted))
		return Fail("remove_item() left the deep item tracked.")
	var/list/dropped_items = vagina.empty_layer(NSFW_STORAGE_LAYER_INNER, test_turf)
	if(!length(dropped_items))
		return Fail("empty_layer() returned no items.")
	for(var/obj/item/dropped_item as anything in dropped_items)
		if(dropped_item.loc != test_turf)
			return Fail("empty_layer(drop_turf) did not drop an item onto the turf.")
	if(vagina.get_layer_count(NSFW_STORAGE_LAYER_INNER) != 0)
		return Fail("empty_layer() left items in the inner layer.")
	var/obj/item/extra = allocate(/obj/item/toy/dice, test_turf)
	extra.w_class = WEIGHT_CLASS_SMALL
	if(!vagina.force_insert(extra, NSFW_STORAGE_LAYER_DEEP))
		return Fail("force_insert() failed for an allowed small item in deep.")
	if(extra.loc != null)
		return Fail("A stored item was not moved to nullspace.")
	if(vagina.drop_all_to_turf(test_turf) != 1)
		return Fail("drop_all_to_turf() did not report one dropped item.")
	if(extra.loc != test_turf)
		return Fail("drop_all_to_turf() did not move the item to the turf.")

	// Forbidden/oversized items are rejected before insertion.
	var/obj/item/weapon/weapon = allocate(/obj/item/weapon, test_turf)
	weapon.w_class = WEIGHT_CLASS_TINY
	if(!weapon.is_nsfw_storage_forbidden() || weapon.can_enter_nsfw_storage_layer(NSFW_STORAGE_LAYER_INNER))
		return Fail("A weapon was not marked forbidden for body storage.")
	if(vagina.check_fit(weapon, NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_BLOCKED)
		return Fail("check_fit() did not block a weapon.")
	var/obj/item/toy/dice/bulky = allocate(/obj/item/toy/dice, test_turf)
	bulky.w_class = WEIGHT_CLASS_BULKY
	if(vagina.check_fit(bulky, NSFW_STORAGE_LAYER_INNER, TRUE) != NSFW_STORAGE_FIT_TOO_BIG)
		return Fail("check_fit() did not reject a bulky item as TOO_BIG.")
	if(breasts.check_fit(tiny, NSFW_STORAGE_LAYER_DEEP, TRUE) != NSFW_STORAGE_FIT_BLOCKED)
		return Fail("check_fit() allowed an unavailable deep cleavage layer.")

	// Fluid add/drain/wetness integration.
	var/fluid_added = vagina.add_fluid(/datum/reagent/consumable/nutriment/cum, 20)
	if(fluid_added != 20)
		return Fail("add_fluid() did not add 20u (got [fluid_added]).")
	if(vagina.get_fluid_volume() != 20)
		return Fail("get_fluid_volume() did not report 20u.")
	if(vagina.get_wetness() <= 0)
		return Fail("Adding fluid did not raise wetness.")
	if(!vagina.is_lubricated())
		return Fail("A fluid-filled vagina was not considered lubricated.")
	var/list/expelled = vagina.expel_fluids(8, null, test_turf)
	if(expelled["total"] != 8 || expelled["floor"] != 8)
		return Fail("expel_fluids() floor path returned [expelled["total"]] total / [expelled["floor"]] floor.")
	if(vagina.get_fluid_volume() != 12)
		return Fail("Vagina should retain 12u after expelling 8u (got [vagina.get_fluid_volume()]).")
	var/obj/item/reagent_containers/glass/beaker/collector = allocate(/obj/item/reagent_containers/glass/beaker, test_turf)
	expelled = vagina.expel_fluids(5, collector, test_turf)
	if(expelled["container"] != 5 || expelled["floor"] != 0)
		return Fail("expel_fluids() container path moved [expelled["container"]] to container and [expelled["floor"]] to floor.")
	if(collector.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum) != 5)
		return Fail("The collector beaker did not receive 5u of cum.")
	vagina.clear_fluid(/datum/reagent/consumable/nutriment/cum)
	if(vagina.get_fluid_volume() != 0 || vagina.get_wetness() != 0)
		return Fail("Draining all fluid did not clear fluid/wetness (fluid [vagina.get_fluid_volume()], wetness [vagina.get_wetness()]).")

// ---------------------------------------------------------------------------
// Actions
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_storage_actions
	focus = FALSE

/datum/unit_test/ntf_nsfw_storage_actions/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/turf/east_turf = get_step(test_turf, EAST)
	var/mob/living/carbon/human/actor = allocate(/mob/living/carbon/human, test_turf)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, east_turf)
	actor.stat = CONSCIOUS
	target.stat = CONSCIOUS
	actor.gender = MALE
	actor.cock = "human"
	actor.cock_size = 3
	actor.testicles = "pair"
	actor.testicles_size = 2
	target.gender = FEMALE
	target.cock = null
	target.testicles = null
	target.vagina = "human"
	target.boobs = "pair"
	target.boobs_size = 3
	target.ass = "pair"
	target.ass_size = 2

	var/datum/nsfw_body/target_body = target.get_nsfw_body()
	if(!target_body)
		return Fail("Target body adapter was null.")

	// All Stage 3 actions must be registered and the abstract bases excluded.
	var/list/storage_action_types = list(
		/datum/sex_action/ported/storage/stuff_pussy,
		/datum/sex_action/ported/storage/stuff_ass,
		/datum/sex_action/ported/storage/stuff_cleavage,
		/datum/sex_action/ported/storage/empty_pussy,
		/datum/sex_action/ported/storage/empty_ass,
		/datum/sex_action/ported/storage/empty_cleavage,
		/datum/sex_action/ported/storage/deep_empty_pussy,
		/datum/sex_action/ported/storage/deep_empty_ass,
		/datum/sex_action/ported/storage/expel_pussy,
		/datum/sex_action/ported/storage/expel_ass,
		/datum/sex_action/ported/storage/toy_fuck_pussy,
		/datum/sex_action/ported/storage/toy_fuck_ass,
		/datum/sex_action/ported/storage/toy_pussy,
		/datum/sex_action/ported/storage/toy_ass,
		/datum/sex_action/ported/storage/collect_fluids,
	)
	for(var/action_type in storage_action_types)
		if(!GLOB.sex_actions[action_type])
			return Fail("Stage 3 action [action_type] was not registered in GLOB.sex_actions.")
	if(GLOB.sex_actions[/datum/sex_action/ported/storage])
		return Fail("The abstract storage base was registered as a player action.")

	// ---- Stuff pussy (other) ----
	var/datum/sex_action/ported/storage/stuff_pussy/stuff = SEX_ACTION(/datum/sex_action/ported/storage/stuff_pussy)
	var/obj/item/toy/dice/toy = allocate(/obj/item/toy/dice, test_turf)
	toy.w_class = WEIGHT_CLASS_SMALL
	if(!actor.put_in_active_hand(toy))
		return Fail("Test setup: could not put the first toy in the actor's hand.")
	if(!stuff.shows_on_menu(actor, target))
		return Fail("Stuff pussy was not shown for a held item and a bare target.")
	if(!stuff.can_perform(actor, target))
		return Fail("Stuff pussy could not be performed for a bare adjacent target.")
	stuff.on_perform(actor, target)
	var/datum/nsfw_hole_storage/target_vagina = target_body.peek_nsfw_storage(NSFW_SLOT_VAGINA)
	if(!target_vagina || !target_vagina.has_items(NSFW_STORAGE_LAYER_INNER))
		return Fail("Stuff pussy did not store the held item in the target's inner layer.")
	if(actor.get_active_held_item())
		return Fail("Stuff pussy did not consume the actor's held item.")
	if(target.sexcon.arousal <= 0)
		return Fail("Stuff pussy did not apply any arousal to the target.")

	// ---- Empty pussy ----
	var/datum/sex_action/ported/storage/empty_pussy/empty = SEX_ACTION(/datum/sex_action/ported/storage/empty_pussy)
	if(!empty.shows_on_menu(actor, target))
		return Fail("Empty pussy was not shown while the inner layer had an item.")
	if(!empty.can_perform(actor, target))
		return Fail("Empty pussy could not be performed with an empty hand.")
	empty.on_perform(actor, target)
	if(actor.get_active_held_item() != toy)
		return Fail("Empty pussy did not place the removed item into the actor's active hand.")
	if(target_vagina.has_items(NSFW_STORAGE_LAYER_INNER))
		return Fail("Empty pussy left the item in the target's inner layer.")
	if(!empty.is_finished(actor, target))
		return Fail("Empty pussy reported not finished after the layer emptied.")

	// ---- Deep-empty pussy (self-only) ----
	if(!target_vagina.try_insert(toy, NSFW_STORAGE_LAYER_DEEP))
		return Fail("Test setup: could not move the toy into the deep layer.")
	var/datum/sex_action/ported/storage/deep_empty_pussy/deep_empty = SEX_ACTION(/datum/sex_action/ported/storage/deep_empty_pussy)
	if(deep_empty.shows_on_menu(actor, target))
		return Fail("Deep-empty pussy leaked into another player's menu.")
	if(deep_empty.can_perform(actor, target))
		return Fail("Deep-empty pussy was performable on another player.")
	if(!deep_empty.shows_on_menu(target, target))
		return Fail("Deep-empty pussy was not shown to the self target with a deep item.")
	if(!deep_empty.can_perform(target, target))
		return Fail("Deep-empty pussy could not be performed on self with an empty hand.")
	deep_empty.on_perform(target, target)
	if(target_vagina.has_items(NSFW_STORAGE_LAYER_DEEP))
		return Fail("Deep-empty pussy left the item in the deep layer.")
	if(!isturf(toy.loc))
		return Fail("Deep-empty pussy did not push the item out onto a turf.")
	if(target.get_active_held_item())
		return Fail("Deep-empty pussy put the pushed-out item into the hand.")

	// ---- Stuff/Empty cleavage ----
	var/datum/sex_action/ported/storage/stuff_cleavage/stuff_cleavage = SEX_ACTION(/datum/sex_action/ported/storage/stuff_cleavage)
	var/obj/item/toy/dice/toy2 = allocate(/obj/item/toy/dice, test_turf)
	toy2.w_class = WEIGHT_CLASS_SMALL
	if(!actor.put_in_active_hand(toy2))
		return Fail("Test setup: could not put the second toy in the actor's hand.")
	if(!stuff_cleavage.shows_on_menu(actor, target) || !stuff_cleavage.can_perform(actor, target))
		return Fail("Stuff cleavage was not available for a bare target with breasts.")
	stuff_cleavage.on_perform(actor, target)
	var/datum/nsfw_hole_storage/target_breasts = target_body.peek_nsfw_storage(NSFW_SLOT_BREASTS)
	if(!target_breasts || !target_breasts.has_items(NSFW_STORAGE_LAYER_INNER))
		return Fail("Stuff cleavage did not store the held item between the target's breasts.")
	var/datum/sex_action/ported/storage/empty_cleavage/empty_cleavage = SEX_ACTION(/datum/sex_action/ported/storage/empty_cleavage)
	if(!empty_cleavage.shows_on_menu(actor, target) || !empty_cleavage.can_perform(actor, target))
		return Fail("Empty cleavage was not available with an item between the breasts and an empty hand.")
	empty_cleavage.on_perform(actor, target)
	if(actor.get_active_held_item() != toy2)
		return Fail("Empty cleavage did not place the removed item in the actor's hand.")
	if(target_breasts.has_items(NSFW_STORAGE_LAYER_INNER))
		return Fail("Empty cleavage left the item in the cleavage storage.")

	// ---- Toy pussy (other) ----
	var/datum/sex_action/ported/storage/toy_pussy/toy_pussy = SEX_ACTION(/datum/sex_action/ported/storage/toy_pussy)
	if(!toy_pussy.shows_on_menu(actor, target) || !toy_pussy.can_perform(actor, target))
		return Fail("Toy pussy was not available for a bare target with a toy in hand.")
	var/target_arousal_before = target.sexcon.arousal
	toy_pussy.on_perform(actor, target)
	if(target.sexcon.arousal <= target_arousal_before)
		return Fail("Toy pussy did not arouse the target.")
	if(actor.get_active_held_item() != toy2)
		return Fail("Toy pussy consumed or moved the held toy.")

	// ---- Toy-fuck pussy (self) ----
	actor.gender = FEMALE
	actor.cock = null
	actor.testicles = null
	actor.vagina = "human"
	var/datum/sex_action/ported/storage/toy_fuck_pussy/toy_self = SEX_ACTION(/datum/sex_action/ported/storage/toy_fuck_pussy)
	if(!toy_self.shows_on_menu(actor, actor) || !toy_self.can_perform(actor, actor))
		return Fail("Toy-fuck pussy was not available to a self target with a toy in hand.")
	var/actor_arousal_before = actor.sexcon.arousal
	toy_self.on_perform(actor, actor)
	if(actor.sexcon.arousal <= actor_arousal_before)
		return Fail("Toy-fuck pussy did not arouse the actor.")

	// ---- Drain pussy: floor path then container path ----
	var/datum/nsfw_hole_storage/expel_storage = target_body.get_nsfw_storage(NSFW_SLOT_VAGINA)
	var/fluid_added = expel_storage.add_fluid(/datum/reagent/consumable/nutriment/cum, 20)
	if(fluid_added != 20)
		return Fail("Test setup: could not add fluid to the target's vagina (added [fluid_added]).")
	var/datum/sex_action/ported/storage/expel_pussy/expel = SEX_ACTION(/datum/sex_action/ported/storage/expel_pussy)
	if(!expel.shows_on_menu(actor, target) || !expel.can_perform(actor, target))
		return Fail("Drain pussy was not available with retained fluid and exposed anatomy.")
	var/fluid_before = expel_storage.get_fluid_volume()
	expel.on_perform(actor, target)
	if(expel_storage.get_fluid_volume() >= fluid_before)
		return Fail("Drain pussy floor path did not reduce retained fluid.")
	if(!actor.drop_held_item())
		return Fail("Test setup: could not drop the actor's held toy.")
	var/obj/item/reagent_containers/glass/beaker/collector = allocate(/obj/item/reagent_containers/glass/beaker, test_turf)
	if(!actor.put_in_active_hand(collector))
		return Fail("Test setup: could not put the collection beaker in the actor's hand.")
	var/fluid_before_container = expel_storage.get_fluid_volume()
	expel.on_perform(actor, target)
	if(expel_storage.get_fluid_volume() >= fluid_before_container)
		return Fail("Drain pussy container path did not reduce retained fluid.")
	if(collector.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum) <= 0)
		return Fail("Drain pussy did not transfer any fluid into the held beaker.")
	if(expel.is_finished(actor, target))
		return Fail("Drain pussy reported finished while fluid remained.")
	expel_storage.clear_fluid(/datum/reagent/consumable/nutriment/cum)
	if(!expel.is_finished(actor, target))
		return Fail("Drain pussy did not report finished once all fluid was gone.")

	// ---- Collect fluids (self, vagina -> girlcum) ----
	var/datum/sex_action/ported/storage/collect_fluids/collect = SEX_ACTION(/datum/sex_action/ported/storage/collect_fluids)
	if(collect.get_collect_reagent(NSFW_SLOT_PENIS) != /datum/reagent/consumable/nutriment/cum)
		return Fail("Collect fluids mapped penis to the wrong reagent.")
	if(collect.get_collect_reagent(NSFW_SLOT_VAGINA) != /datum/reagent/consumable/nutriment/cum/girl)
		return Fail("Collect fluids mapped vagina to the wrong reagent.")
	var/obj/item/reagent_containers/glass/beaker/collect_beaker = allocate(/obj/item/reagent_containers/glass/beaker, east_turf)
	if(!target.put_in_active_hand(collect_beaker))
		return Fail("Test setup: could not put a beaker in the target's hand.")
	if(!collect.shows_on_menu(target, target) || !collect.can_perform(target, target))
		return Fail("Collect fluids was not available to a self target with a container and exposed vagina.")
	target.sexcon.set_orgasm_progress(0)
	target.sexcon.set_arousal(PASSIVE_EJAC_THRESHOLD - 1)
	collect.on_perform(target, target)
	if(collect_beaker.reagents.get_reagent_amount(/datum/reagent/consumable/nutriment/cum/girl) <= 0)
		return Fail("Collect fluids did not fill the held container with girlcum.")
	if(!collect.is_finished(target, target))
		return Fail("Collect fluids did not finish after the collect release.")

	// ---- Weapon/menu gating and Allow Reach Under Armor ----
	if(actor.get_active_held_item() && !actor.drop_held_item())
		return Fail("Test setup: could not clear the actor's hand for gating checks.")
	var/obj/item/weapon/weapon = allocate(/obj/item/weapon, test_turf)
	weapon.w_class = WEIGHT_CLASS_SMALL
	if(!actor.put_in_active_hand(weapon))
		return Fail("Test setup: could not put a weapon in the actor's hand.")
	if(stuff.shows_on_menu(actor, target) || stuff.can_perform(actor, target))
		return Fail("Stuff pussy leaked a weapon into the menu or allowed it.")
	if(!actor.drop_held_item())
		return Fail("Test setup: could not drop the test weapon.")
	var/obj/item/toy/dice/toy3 = allocate(/obj/item/toy/dice, test_turf)
	toy3.w_class = WEIGHT_CLASS_SMALL
	if(!actor.put_in_active_hand(toy3))
		return Fail("Test setup: could not put the access-test toy in the actor's hand.")

	var/mob/living/carbon/human/suit_target = allocate(/mob/living/carbon/human, east_turf)
	suit_target.stat = CONSCIOUS
	suit_target.gender = FEMALE
	suit_target.cock = null
	suit_target.testicles = null
	suit_target.vagina = "human"
	suit_target.boobs = "pair"
	suit_target.boobs_size = 3
	suit_target.ass = "pair"
	suit_target.ass_size = 2
	var/obj/item/clothing/suit/armor/vest/vest = allocate(/obj/item/clothing/suit/armor/vest)
	suit_target.wear_suit = vest
	if(!stuff.shows_on_menu(actor, suit_target))
		return Fail("Stuff pussy was hidden even though the target has the anatomy.")
	if(stuff.can_perform(actor, suit_target))
		return Fail("Stuff pussy ignored a blocking outer suit.")
	var/datum/preferences/prefs = new
	prefs.set_erp_pref(/datum/erp_preference/boolean/allow_reach_under_armor, TRUE)
	suit_target.set_cached_erp_preferences(prefs.ensure_erp_preferences(), prefs.erp_preferences_revision)
	if(!stuff.can_perform(actor, suit_target))
		return Fail("Allow Reach Under Armor did not let Stuff pussy reach the suit-covered target.")

// ---------------------------------------------------------------------------
// Cleanup on qdel and owner death
// ---------------------------------------------------------------------------

/datum/unit_test/ntf_nsfw_storage_cleanup
	focus = FALSE

/datum/unit_test/ntf_nsfw_storage_cleanup/Run()
	var/turf/test_turf = run_loc_floor_bottom_left
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human, test_turf)
	human.stat = CONSCIOUS
	human.gender = FEMALE
	human.cock = null
	human.testicles = null
	human.vagina = "human"
	human.boobs = "pair"
	human.boobs_size = 3
	human.ass = "pair"
	human.ass_size = 2

	var/datum/nsfw_body/body = human.get_nsfw_body()
	var/datum/nsfw_hole_storage/storage = body.get_nsfw_storage(NSFW_SLOT_VAGINA)
	if(!body || !storage)
		return Fail("Cleanup test setup could not create the body adapter/storage.")

	var/obj/item/toy/dice/death_item = allocate(/obj/item/toy/dice, test_turf)
	death_item.w_class = WEIGHT_CLASS_SMALL
	var/obj/item/toy/dice/qdel_item = allocate(/obj/item/toy/dice, test_turf)
	qdel_item.w_class = WEIGHT_CLASS_SMALL
	var/insert_status = storage.try_insert(death_item, NSFW_STORAGE_LAYER_INNER)
	if(!(insert_status in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL)))
		return Fail("Cleanup test setup could not store death_item (status [insert_status]).")
	insert_status = storage.try_insert(qdel_item, NSFW_STORAGE_LAYER_DEEP)
	if(!(insert_status in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL)))
		return Fail("Cleanup test setup could not store qdel_item (status [insert_status]).")
	if(death_item.loc != null || qdel_item.loc != null)
		return Fail("Stored items were not moved to nullspace.")

	// Deleting a stored item prunes its layer entry.
	qdel(qdel_item)
	if(storage.get_layer_count(NSFW_STORAGE_LAYER_DEEP) != 0)
		return Fail("Deleting a stored item did not clear the deep layer.")

	// Owner death drops stored items to the owner's turf.
	SEND_SIGNAL(human, COMSIG_MOB_DEATH, FALSE)
	if(storage.get_total_item_count() != 0)
		return Fail("Owner death left stored items in the storage.")
	if(death_item.loc != test_turf)
		return Fail("Owner death did not drop the stored item onto the owner's turf.")
	if(!isturf(death_item.loc))
		return Fail("Owner death dropped the item somewhere other than a turf.")

	// Owner qdel drops remaining items and removes the storage datum.
	insert_status = storage.try_insert(death_item, NSFW_STORAGE_LAYER_INNER)
	if(!(insert_status in list(NSFW_STORAGE_FIT_OK, NSFW_STORAGE_FIT_ALMOST_FULL)))
		return Fail("Cleanup test setup could not re-store death_item (status [insert_status]).")
	qdel(human)
	if(!QDELETED(storage))
		return Fail("Deleting the owner did not delete the storage datum.")
	if(death_item.loc != test_turf)
		return Fail("Deleting the owner did not drop the stored item onto the owner's turf.")

#endif
