/datum/unit_test/area_apc_sanity

/datum/unit_test/area_apc_sanity/Run()
	// Large legacy target-map areas that intentionally have more than one APC.
	var/static/list/multiple_apc_areas = list(
		/area/mainship/groundhq/ntf/hallways/aft_hallway,
		/area/mainship/groundhq/ntf/medical/medical_science,
		/area/mainship/living/bridgebunks,
		/area/mainship/shipboard/starboard_point_defense,
		/area/mainship/hallways/hangar/droppod,
		/area/mainship/hull/upper_hull,
		/area/mainship/living/tankerbunks,
		/area/mainship/living/cryo_cells,
		/area/mainship/hallways/port_umbilical,
		/area/mainship/hull/lower_hull,
		/area/mainship/medical/surgery_hallway,
		/area/vietzhuo8/indoors/v8west/city/precinct/holdingcell,
		/area/vietzhuo8/indoors/v8west/city/hospital/operatingroom,
		/area/vietzhuo8/indoors/v8west/city/border/security/central,
		/area/vietzhuo8/indoors/v8sentafsec/checkpoint_north,
		/area/antag_ship/vsd/hall,
		/area/gleichseitig16/indoors/northeast/security/checkpoint,
		/area/canora_desert/surface/building/som_prison,
	)
	var/list/relevant_z_levels = SSmapping.levels_by_trait(ZTRAIT_GROUND) + SSmapping.levels_by_trait(ZTRAIT_MARINE_MAIN_SHIP) + SSmapping.levels_by_trait(ZTRAIT_ANTAG_MAIN_SHIP)
	for(var/relevant_z_level in relevant_z_levels)
		for(var/area/tested_area in SSmapping.areas_in_z["[relevant_z_level]"])
			var/list/cached_apc_list = tested_area.get_apc_list()
			if(!length(cached_apc_list) && tested_area.requires_power && !tested_area.always_unpowered)
				Fail("[tested_area.type] doesn't have an APC while it needs one.")
			if(length(cached_apc_list) && (!tested_area.requires_power || tested_area.always_unpowered))
				Fail("[tested_area] has APC(s) while not needing power.")
				for(var/obj/machinery/power/apc/found_apc in cached_apc_list)
					Fail("Unneeded APC at [found_apc.x], [found_apc.y], [found_apc.z]")
			if(length(cached_apc_list) > 1 && !is_type_in_list(tested_area, multiple_apc_areas))
				Fail("[tested_area] has multiple APCs.")
				for(var/obj/machinery/power/apc/found_apc in cached_apc_list)
					Fail("Duplicate APC at [found_apc.x], [found_apc.y], [found_apc.z]")
