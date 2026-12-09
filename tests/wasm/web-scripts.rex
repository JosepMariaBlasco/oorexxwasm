/* web-scripts.rex: a <script type="text/rexx" src=...> of web-scripts.html */
/* (tests/wasm/web-api.py): it sees what the scripts before it defined.     */
o = .js~page~document~getElementById("out")
o~textContent = o~textContent"|from src" 1 + 2
