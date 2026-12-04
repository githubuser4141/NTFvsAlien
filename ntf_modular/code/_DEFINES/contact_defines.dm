///when received any contact action start
#define COMSIG_STARTED_CONTACT_UPON "comsig_started_contact"
///when came into someone
#define COMSIG_CAME_INTO "comsig_came_into"
///when made to fluid into someone
#define COMSIG_CAME_INTO_BY "comsig_came_into_by"
///when came onto someone
#define COMSIG_CAME_ONTO "comsig_came_onto"
///when made to fluid onto someone
#define COMSIG_CAME_ONTO_BY "comsig_came_onto_by"
///every time we receive contact action
#define COMSIG_RECEIVED_CONTACT "comsig_received_contact"

/// Runtime bodyplan visibility modes used by the mob interaction panel.
#define CONTACT_BODYPLAN_VISIBILITY_NEVER "never"
#define CONTACT_BODYPLAN_VISIBILITY_CLOTHED "clothed"
#define CONTACT_BODYPLAN_VISIBILITY_ALWAYS "always"

GLOBAL_LIST_INIT(contact_actions, build_contact_actions())

/// Returns whether a type is an abstract type.
/proc/is_abstract(datum/datumussy)
	var/datum/contact_action/datum_type = datumussy
	return (initial(datum_type.abstract_type) == datum_type)

/proc/build_contact_actions()
	. = list()
	for(var/path in typesof(/datum/contact_action))
		if(is_abstract(path))
			continue
		.[path] = new path()
	return .
