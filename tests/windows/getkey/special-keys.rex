/* special-keys.rex -- what SysGetKey gives for the keys that are no letter
 * (special.py and special.rex, oorexxjava's; modified.py), in a pseudo-console of Windows,
 * with the Rexx that runs this.  For a CI runner: it installs pywinpty.
 * Native ooRexx's answers: results/getkey-windows-r14183/native-r14134.out in
 * oorexxjava.
 */
address system "python -m pip install -q pywinpty"
address system 'python special.py "'.RexxInfo~executable'"'
address system 'python modified.py "'.RexxInfo~executable'"'
