class_name PlaytestFlags
extends RefCounted
## Merges a runner's `--flag name=true|false` arguments into a playtest's flag overrides.
##
## A capture has to be able to A/B a staged feature - the parallax stage, a settings page - without
## editing Tools/PlaytestRunner.gd, so the flag travels on the command line beside the scenario.
## Nothing is read from disk here: the argument is parsed and a runner's own default set is only
## filtered against the definitions its caller hands in, so the tool cannot disagree with the run it
## describes. A forced default never resurrects a feature whose kill switch in `features.json` is
## off - a parked feature is a decision, not a canary bucket, so Gate 13 has to see what players do.
## The name is checked against the shape `Data/json/features.json` accepts and the value has to be
## one of the words below. A name no entry declares is accepted and stays off, which is the
## registry's own rule - a typo can never switch something on - and the manifest carries the
## resolved flag list, so the miss is visible there.

#region Constants
## The runner argument these values follow.
const ARG: String = "--flag"
## Words a value may use, so `--flag x=yes` and `--flag x=true` mean one thing.
const TRUE_WORDS: PackedStringArray = ["true", "1", "on", "yes"]
const FALSE_WORDS: PackedStringArray = ["false", "0", "off", "no"]
const ASSIGNMENT: String = "="
#endregion

#region Public Methods
## Reads every `--flag` in `args` into `overrides`, answering the problems it found.
##
## One value per argument, spelled `name=true|false`. A malformed one is reported and skipped, so
## the rest of the command line still applies and the caller decides what a bad argument costs the
## run - a playtest fails rather than silently recording a board nobody asked for.
static func apply(overrides: Dictionary, args: PackedStringArray) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for index: int in range(args.size()):
		if args[index] != ARG:
			continue
		var problem: String = _apply_one(overrides, args, index)
		if not problem.is_empty():
			problems.append(problem)
	return problems


## Drops the overrides that would force on a flag the registry switches off for every run: a
## parked feature is a decision, and forcing one back on makes a capture report on a board no
## player can reach. Only a `true` is dropped, and empty `definitions` keeps every override, so
## a caller that cannot judge the switch never silently drops one.
## @param overrides - a runner's own defaults, name -> bool
## @param definitions - the registry entries, name -> {enabled, rollout_percent, description}
## @return the overrides that may stand, as a new dictionary
static func defer_to_kill_switch(overrides: Dictionary, definitions: Dictionary) -> Dictionary:
	var kept: Dictionary = {}
	for key: Variant in overrides.keys():
		if _forces_on(overrides[key]) and FeatureFlags.is_switched_off(definitions, str(key)):
			continue
		kept[key] = overrides[key]
	return kept
#endregion

#region Private Methods
static func _apply_one(overrides: Dictionary, args: PackedStringArray, index: int) -> String:
	var text: String = args[index + 1].strip_edges() if index + 1 < args.size() else ""
	var parts: PackedStringArray = text.split(ASSIGNMENT, true, 1)
	if parts.size() != 2:
		return "%s wants name=true|false, got '%s'" % [ARG, text]
	var flag_name: String = parts[0].strip_edges()
	if not _is_flag_name(flag_name):
		return "%s name '%s' is not a lower-case snake_case flag name" % [ARG, flag_name]
	var word: String = parts[1].strip_edges().to_lower()
	if not (word in TRUE_WORDS) and not (word in FALSE_WORDS):
		return "%s value '%s' is not true or false" % [ARG, parts[1].strip_edges()]
	overrides[flag_name] = word in TRUE_WORDS
	return ""

static func _forces_on(value: Variant) -> bool:
	if not (value is bool):
		return false
	var on: bool = value
	return on


static func _is_flag_name(flag_name: String) -> bool:
	if flag_name.is_empty():
		return false
	for index: int in range(flag_name.length()):
		var code: int = flag_name.unicode_at(index)
		var lower: bool = code >= 0x61 and code <= 0x7A
		var digit: bool = code >= 0x30 and code <= 0x39
		if index == 0:
			if not lower:
				return false
			continue
		if not (lower or digit or code == 0x5F):
			return false
	return true
#endregion
