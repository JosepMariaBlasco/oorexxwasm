/* DateTime's locale start of week on Windows (native, or a host such as
   Node): what StartOf('Week',,,'Locale') answers, against the registry's
   iFirstDayOfWeek read here through REG.EXE (0 = Monday ... 6 = Sunday). */
parse source os .
out = .array~new
address system 'reg query "HKCU\Control Panel\International" /v iFirstDayOfWeek' -
  with output using (out) error using (.array~new)
reg = '?'
do line over out
  if line~word(1)~caselessEquals('iFirstDayOfWeek') then reg = line~word(line~words)
end
expected = '?'
if reg~datatype('W') then expected = reg + 1
got = .DateTime~new~startOf('Week',,,'Locale')~weekDay
say 'startofweek:' os 'registry' reg 'expected' expected 'got' got -
    (got == expected)~?('OK', 'DIFFERENT')
