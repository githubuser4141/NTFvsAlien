/*
 * Power armor on NTF's modular (jaeger) armor system.
 *
 * Shoulder lamp: the standard suit light (action button and suit-light keybind). It needs power,
 * draws a little charge while on, and cuts out when the power or an EMP does.
 *
 * Attachments: the frame takes jaeger chest, arm and leg plates, an armor module (autodoc, energy
 * shield, Tyr, Mimir, Hlin, lamp and so on), a storage module and a badge. The helmet takes helmet
 * modules (night vision, welding visor, binoculars, antenna...), helmet storage and a badge.
 * As on jaeger armor, plates add to the suit's single armor value, which covers every limb the
 * suit covers, and their slowdown adds to the frame's. That comes on top of the power armor
 * modules' own per-limb armor.
 *
 * The helmet lives inside the frame, so everything is fitted through the frame. With the frame off
 * (held or on the floor), click it with a module and it goes on whichever piece takes it. Alt-click
 * the frame while holding it for one menu with every removable attachment of both, plus the cell.
 * Attachments can't be changed while someone is wearing it, as with the rest of its maintenance.
 */

/obj/item/clothing/suit/power_armor
	/// Charge used per second while the lamp is on.
	var/light_drain = 1

// Shoulder lamp.

/// The standard suit-light button (and keybind), with a name that says what it does.
/datum/action/item_action/toggle/suit_toggle/light/power_armor

/datum/action/item_action/toggle/suit_toggle/light/power_armor/New(Target)
	. = ..()
	name = "Toggle shoulder lamp"
	button.name = name

/obj/item/clothing/suit/power_armor/turn_light(mob/user, toggle_on)
	if(toggle_on && (!is_powered() || is_emped()))
		return NO_LIGHT_STATE_CHANGE
	. = ..()
	if(. != CHECKS_PASSED)
		return
	wearer?.update_inv_wear_suit()
	update_light_action()

/obj/item/clothing/suit/power_armor/proc/toggle_light(mob/user)
	if(user != wearer)
		return
	if(!light_on && !is_powered())
		balloon_alert(user, "no power")
		return
	if(!light_on && is_emped())
		balloon_alert(user, "lamp scrambled")
		return
	turn_light(user, !light_on)

/// Turns the lamp off right away, skipping the toggle cooldown (power loss, EMP, unsealing).
/obj/item/clothing/suit/power_armor/proc/force_light_off()
	if(!light_on)
		return
	set_light_on(FALSE)
	armor_features_flags &= ~ARMOR_LAMP_ON
	update_icon()
	wearer?.update_inv_wear_suit()
	update_light_action()

/obj/item/clothing/suit/power_armor/proc/update_light_action()
	var/datum/action/item_action/toggle/suit_toggle/light/light_action = locate() in actions
	light_action?.set_toggle(light_on)

// Attachments.

/// TRUE if `piece` (the frame or its helmet) has a slot for `module` and allows it.
/obj/item/clothing/suit/power_armor/proc/takes_attachment(obj/item/clothing/piece, obj/item/armor_module/module)
	return piece && (module.slot in piece.attachments_by_slot) && (module.type in piece.attachments_allowed)

/// Fits `module` to the frame or the helmet, whichever takes it.
/obj/item/clothing/suit/power_armor/proc/fit_attachment(obj/item/armor_module/module, mob/user)
	if(wearer)
		return FALSE
	var/obj/item/clothing/target
	if(takes_attachment(src, module))
		target = src
	else if(takes_attachment(helmet, module))
		target = helmet
	else
		balloon_alert(user, "doesn't fit")
		return FALSE
	var/obj/item/occupant = target.attachments_by_slot[module.slot]
	if(occupant)
		balloon_alert(user, "remove [occupant.name] first")
		return FALSE
	if(!do_after(user, 1.5 SECONDS, NONE, src, BUSY_ICON_GENERIC))
		return FALSE
	if(wearer || module.loc != user || target.attachments_by_slot[module.slot])
		return FALSE
	var/datum/component/attachment_handler/handler = target.GetComponent(/datum/component/attachment_handler)
	if(!handler)
		return FALSE
	handler.handle_attachment(module, user, TRUE)
	if(module.loc != target)
		return FALSE
	user.visible_message(span_notice("[user] fits [module] to [target == helmet ? "[src]'s helmet" : src]."), span_notice("You fit [module] to [target == helmet ? "[src]'s helmet" : src]."))
	playsound(src, 'sound/machines/click.ogg', 25, TRUE)
	return TRUE

/// Every removable attachment on the frame and helmet: "name (frame)" -> list(handler, attachment, data).
/obj/item/clothing/suit/power_armor/proc/get_removable_attachments()
	. = list()
	for(var/obj/item/clothing/piece in list(src, helmet))
		var/datum/component/attachment_handler/handler = piece.GetComponent(/datum/component/attachment_handler)
		if(!handler)
			continue
		for(var/key in handler.slots)
			var/obj/item/attachment = handler.slots[key]
			if(!attachment)
				continue
			var/list/data = handler.attachment_data_by_slot[key]
			if(!CHECK_BITFIELD(data[FLAGS_ATTACH_FEATURES], ATTACH_REMOVABLE))
				continue
			.["[attachment.name] ([piece == helmet ? "helmet" : "frame"])"] = list(handler, attachment, data)

/// Alt-click on a held frame: take off an attachment, or the cell.
/obj/item/clothing/suit/power_armor/proc/strip_attachments(mob/user)
	var/list/choices = get_removable_attachments()
	if(cell)
		choices["[cell.name] (power cell)"] = cell
	if(!length(choices))
		balloon_alert(user, "nothing to remove")
		return
	var/choice = length(choices) == 1 ? choices[1] : tgui_input_list(user, "Remove what?", name, choices)
	if(!choice || wearer || loc != user)
		return
	var/picked = choices[choice]
	if(picked == cell)
		eject_cell(user)
		return
	var/list/entry = picked
	var/datum/component/attachment_handler/handler = entry[1]
	var/obj/item/attachment = entry[2]
	var/list/data = entry[3]
	if(!do_after(user, data[DETACH_DELAY], NONE, src, BUSY_ICON_GENERIC))
		return
	if(wearer || handler.slots[data[SLOT]] != attachment)
		return
	handler.finish_detach(attachment, data, user)
	user.visible_message(span_notice("[user] takes [attachment] off [src]."), span_notice("You take [attachment] off [src]."))
	playsound(src, 'sound/machines/click.ogg', 25, TRUE)

/obj/item/clothing/suit/power_armor/proc/eject_cell(mob/user)
	if(!cell)
		balloon_alert(user, "no cell")
		return FALSE
	user.put_in_hands(cell)
	to_chat(user, span_notice("You pull [cell] out of [src]."))
	cell = null
	check_power_state()
	return TRUE
