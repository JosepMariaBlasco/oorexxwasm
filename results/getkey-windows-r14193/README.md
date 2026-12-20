# SysGetKey on Windows: native ooRexx and Node, r14193

`tests/windows/getkey/special-keys.rex` on `windows-latest`, in a
pseudo-console. `native.out`: native ooRexx (run 50638145998).
`node.out`: Node 22 with `windows-keys.patch` (run 50638909732).

They give the same for all the keys but one: Ctrl+Backspace is `'7F'x`
natively and `'08'x` under Node, which cannot tell it from Ctrl+H. And a key
that is no character (an arrow) pressed while no `SysGetKey` waits for it is
lost under Node. With `ECHO`, native also shows Ctrl+C and the two bytes of
an extended key.
