/*
 * Integrity doll on the wearer's HUD, under the health and stamina indicators. Head, torso, arms
 * and legs are coloured by module integrity, with the cell charge printed beneath. Click it for
 * a diagnostics readout.
 *
 * It's part of the wearer's HUD info display (like the health indicator), so it survives the HUD
 * being rebuilt (F12, reviving, relogging) and hides with the rest of the HUD in F12's no-HUD mode.
 */
/atom/movable/screen/power_armor_doll
	name = "power armor integrity"
	icon = 'ntf_modular/icons/obj/power_armor/power_armor_hud.dmi'
	icon_state = "frame"
	screen_loc = "EAST-1:28,CENTER-3:11"
	maptext_width = 64
	maptext_height = 16
	maptext_x = -32 // Right-aligned with the doll, so the text doesn't run off the edge of the screen.
	maptext_y = -12
	var/obj/item/clothing/suit/power_armor/frame

/atom/movable/screen/power_armor_doll/Initialize(mapload, datum/hud/hud_owner, obj/item/clothing/suit/power_armor/new_frame)
	. = ..()
	frame = new_frame

/atom/movable/screen/power_armor_doll/Destroy()
	frame = null
	return ..()

/// Colour for a module at `fraction` integrity; null fraction means the module is missing.
/atom/movable/screen/power_armor_doll/proc/integrity_color(fraction)
	if(isnull(fraction))
		return "#444444"
	if(fraction <= 0)
		return "#660000"
	if(fraction < 0.25)
		return "#ff0000"
	if(fraction < POWER_ARMOR_MODULE_DAMAGED)
		return "#ff8800"
	if(fraction < 0.75)
		return "#ffff00"
	return "#00ff00"

/atom/movable/screen/power_armor_doll/update_overlays()
	. = ..()
	if(!frame)
		return
	var/dim = !frame.is_powered() || frame.is_emped()
	for(var/slot in POWER_ARMOR_SLOTS)
		var/obj/item/power_armor_module/module = frame.modules[slot]
		var/mutable_appearance/part = mutable_appearance(icon, slot)
		part.color = integrity_color(module?.integrity_fraction())
		if(dim)
			part.alpha = 110
		. += part

/atom/movable/screen/power_armor_doll/proc/refresh()
	if(!frame)
		return
	update_appearance(UPDATE_OVERLAYS)
	var/text
	var/colour = "#ffffff"
	if(!frame.cell)
		text = "NO CELL"
		colour = "#ff4444"
	else if(frame.is_emped())
		text = "EMP"
		colour = "#66ccff"
	else
		var/percent = round(frame.cell.percent())
		text = "PWR [percent]%"
		if(percent < POWER_ARMOR_LOW_POWER * 100)
			colour = "#ff4444"
	maptext = MAPTEXT("<span style='text-align:right;color:[colour]'>[text]</span>")

/atom/movable/screen/power_armor_doll/Click(location, control, params)
	if(!frame || usr != frame.wearer)
		return
	to_chat(usr, boxed_message("<b>[frame] diagnostics</b>\n[jointext(frame.get_diagnostics(), "\n")]"))

/obj/item/clothing/suit/power_armor/proc/get_diagnostics()
	. = list()
	. += cell ? "Power: [round(cell.percent())]%[is_powered() ? "" : " (DEAD)"]" : "Power: NO CELL"
	if(is_emped())
		. += span_warning("EMP interference: [round((emp_until - world.time) / (1 SECONDS))] seconds")
	for(var/slot in POWER_ARMOR_SLOTS)
		var/obj/item/power_armor_module/module = modules[slot]
		if(!module)
			. += span_warning("[capitalize(slot)]: MISSING")
		else if(module.is_broken())
			. += span_danger("[capitalize(slot)]: WRECKED")
		else
			var/line = "[capitalize(slot)]: [round(module.integrity_fraction() * 100)]%"
			. += module.is_damaged() ? span_warning(line) : line

/// Puts the doll on the wearer's HUD. Also runs on login, in case the mob got a new HUD.
/obj/item/clothing/suit/power_armor/proc/show_hud(datum/source)
	SIGNAL_HANDLER
	if(!wearer)
		return
	var/datum/hud/wearer_hud = wearer.hud_used
	if(!hud_doll)
		hud_doll = new(null, wearer_hud, src)
	else if(hud_doll.hud != wearer_hud)
		if(hud_doll.hud)
			hud_doll.hud.infodisplay -= hud_doll
		hud_doll.set_new_hud(wearer_hud)
	hud_doll.refresh()
	// In the HUD's info display, show_hud() puts it back whenever the HUD is rebuilt.
	if(wearer_hud)
		wearer_hud.infodisplay |= hud_doll
		if(wearer_hud.hud_version == HUD_STYLE_NOHUD)
			return
	wearer.client?.screen |= hud_doll

/obj/item/clothing/suit/power_armor/proc/hide_hud(mob/user)
	if(hud_doll)
		if(hud_doll.hud)
			hud_doll.hud.infodisplay -= hud_doll
		user?.client?.screen -= hud_doll
	QDEL_NULL(hud_doll)
