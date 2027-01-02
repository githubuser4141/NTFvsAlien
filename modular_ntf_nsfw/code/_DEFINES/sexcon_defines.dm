///when received any sex action start
#define COMSIG_STARTED_SEX_UPON "comsig_started_sex"
///when came into someone
#define COMSIG_CAME_INTO "comsig_came_into"
///when made to cum into someone
#define COMSIG_CAME_INTO_BY "comsig_came_into_by"
///when came onto someone
#define COMSIG_CAME_ONTO "comsig_came_onto"
///when made to cum onto someone
#define COMSIG_CAME_ONTO_BY "comsig_came_onto_by"
///every time we receive sex action
#define COMSIG_RECEIVED_SEX "comsig_received_sex"

/// Runtime genital visibility modes used by the mob interaction panel.
#define SEXCON_GENITAL_VISIBILITY_NEVER "never"
#define SEXCON_GENITAL_VISIBILITY_CLOTHED "clothed"
#define SEXCON_GENITAL_VISIBILITY_ALWAYS "always"

/// TGUI action names for the Adult Preferences area. These must match the
/// actions sent by modular_ntf_nsfw/tgui/interfaces/SexPrefs.tsx and handled by
/// /datum/preferences/handle_erp_preference_ui_action().
#define SEXPREF_ACTION_TOGGLE_ERP_PREFERENCE "toggleErpPreference"
#define SEXPREF_ACTION_TOGGLE_ERP_FLAG "toggleErpFlag"
/// Kink-preference actions sent by the Kinks tab of SexPrefs.tsx and handled by
/// /datum/preferences/handle_erp_kink_ui_action(). Each takes a "kink" parameter
/// (canonical name or reference alias) plus "intensity" or "notes" as needed.
#define SEXPREF_ACTION_TOGGLE_KINK "toggleKink"
#define SEXPREF_ACTION_SET_KINK_INTENSITY "setKinkIntensity"
#define SEXPREF_ACTION_SET_KINK_NOTES "setKinkNotes"

GLOBAL_LIST_INIT(sex_actions, build_sex_actions())

/// Returns whether a type is an abstract type.
/proc/is_abstract(datum/datumussy)
	var/datum/sex_action/datum_type = datumussy
	return (initial(datum_type.abstract_type) == datum_type)

/proc/build_sex_actions()
	. = list()
	for(var/path in typesof(/datum/sex_action))
		if(is_abstract(path))
			continue
		.[path] = new path()
	return .
