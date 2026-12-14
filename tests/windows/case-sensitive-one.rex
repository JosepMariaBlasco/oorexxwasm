/* For tests/windows/case-sensitive.rex: File~isCaseSensitive of one name,
   in a process of its own (where ORX_CASE_DEBUG may be set). */
parse arg name
say "-- in a child:" .File~new(name)~isCaseSensitive
