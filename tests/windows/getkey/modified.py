# Keys with Shift, Ctrl and Alt, and keys typed ahead, in a pseudo-console (see special.py).
# pip install pywinpty.  Usage: python modified.py REXX
import re, sys, threading, time
from winpty import PtyProcess

ansi = re.compile(r"\x1b\][^\x07]*(\x07|\x1b\\)|\x1b\[[0-9;?]*[ -/]*[@-~]|\x1b.")
letters = [("Up", "A"), ("Down", "B"), ("Right", "C"), ("Left", "D"), ("Home", "H"), ("End", "F"),
           ("F1", "P"), ("F2", "Q"), ("F3", "R"), ("F4", "S")]
tildes = [("Insert", 2), ("Delete", 3), ("PgUp", 5), ("PgDn", 6), ("F5", 15), ("F6", 17), ("F7", 18), ("F8", 19),
          ("F9", 20), ("F10", 21), ("F11", 23), ("F12", 24)]
modifiers = [("", 0), ("Shift+", 2), ("Alt+", 3), ("Ctrl+", 5)]
keys = []
for m, n in modifiers:
    for k, c in letters:
        keys.append((m + k, "\x1b[1;%d%s" % (n, c) if n else ("\x1bO" if k[0] == "F" else "\x1b[") + c))
    for k, c in tildes:
        keys.append((m + k, "\x1b[%d;%d~" % (c, n) if n else "\x1b[%d~" % c))
keys += [("Shift+Tab", "\x1b[Z"), ("Backspace", "\x7f"), ("Ctrl+H or Ctrl+Backspace", "\x08"), ("Ctrl+@", "\x00"), ("Alt+x", "\x1bx"),
         ("Alt+1", "\x1b1"), ("Esc", "\x1b"), ("Ctrl+Enter", "\n")]

def start(program, *args):
    p = PtyProcess.spawn(["cmd.exe", "/c", sys.argv[1], program, *args], dimensions=(50, 120))
    out = []
    def reader():
        try:
            while True: out.append(p.read(1024))
        except Exception: pass
    threading.Thread(target=reader, daemon=True).start()
    text = lambda: ansi.sub("", "".join(out))
    def upto(word, seconds):
        end = time.time() + seconds
        while word not in text() and time.time() < end: time.sleep(.02)
        return word in text()
    return p, text, upto

# one program for all the keys: each is followed by "z", which says where it ends
p, text, upto = start("modified.rex")
if not upto("READY", 60): print("NOT READY")
for n, (name, key) in enumerate(keys, 1):
    before = len(text())
    time.sleep(.1); p.write(key); time.sleep(.25); p.write("z")
    upto("<%d>" % n, 5)
    found = re.search(r"\[([0-9A-F ]*)\]<%d>" % n, text())
    print("%-26s %s" % (name, found.group(1) if found else "no answer " + ascii(text()[before:])), flush=True)
p.write("q"); time.sleep(.5)
p.terminate(force=True)
# typed ahead, while the program sleeps: two keys, then a line
for name, keys in (("two keys", "ab"), ("a letter, Up, Esc", "a\x1b[A\x1b"), ("a key and a line", "ahola\r"), ("a key, a line corrected", "aholx\x7fa\r"),
                   ("a key and part of a line", "aho")):
    p, text, upto = start("ahead.rex", "keys" if "line" not in name else "line")
    if not upto("SLEEPING", 60): print("NOT READY")
    time.sleep(.3); p.write(keys)
    if "part" in name: upto("LINE", 5); time.sleep(.5); p.write("la\r")
    upto("DONE", 8); time.sleep(.2)
    t = text(); print("ahead, %-26s %s" % (name, ascii(t[t.find("SLEEPING"):])), flush=True)
    p.terminate(force=True)
