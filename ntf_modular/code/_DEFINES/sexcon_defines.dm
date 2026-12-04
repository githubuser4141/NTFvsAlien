///when received any moocow action start
#define COMSIG_STARTED_MOO_UPON "comsig_started_sex"
///when came into someone
#define COMSIG_CAME_INTO "comsig_came_into"
///when made to cum into someone
#define COMSIG_CAME_INTO_BY "comsig_came_into_by"
///when came onto someone
#define COMSIG_CAME_ONTO "comsig_came_onto"
///when made to cum onto someone
#define COMSIG_CAME_ONTO_BY "comsig_came_onto_by"
///every time we receive moocow action
#define COMSIG_RECEIVED_MOO "comsig_received_sex"

/// Runtime genital visibility modes used by the mob interaction panel.
#define MOOCON_GENITAL_VISIBILITY_NEVER "never"
#define MOOCON_GENITAL_VISIBILITY_CLOTHED "clothed"
#define MOOCON_GENITAL_VISIBILITY_ALWAYS "always"

GLOBAL_LIST_INIT(censoringforaiactions, build_censoringforaiactions())

/// Returns whether a type is an abstract type.
/proc/is_abstract(datum/datumussy)
	var/datum/censoringforaiaction/datum_type = datumussy
	return (initial(datum_type.abstract_type) == datum_type)

/proc/build_censoringforaiactions()
	. = list()
	for(var/path in typesof(/datum/censoringforaiaction))
		if(is_abstract(path))
			continue
		.[path] = new path()
	return .
