"""Add the site's top bar to Unreal's web page: a way back, and a sound switch.

The page itself is Epic's, so it stays out of this repository. This writes the
changed copy to Build/Wasm/Template, where Unreal looks for a project's own.
"""
import pathlib
import sys

engine, project = map(pathlib.Path, sys.argv[1:3])
page = (engine / "Platforms/Wasm/Build/Template/index.html").read_text()

STYLE = """
:root{--bar:56px}
#site{position:fixed;inset:0 0 auto;height:var(--bar);z-index:6;display:flex;justify-content:space-between;align-items:center;padding:0 12px;box-sizing:border-box;background:#0d4721}
#site>*{font:600 15px/1 system-ui,sans-serif;color:#f5f5eb;text-decoration:none;padding:11px 14px;border:1px solid #f5f5eb55;border-radius:6px;background:#08301a;cursor:pointer}
#site>:hover{border-color:#f2d966}
#site>:focus-visible{outline:3px solid #f2d966;outline-offset:2px}
body{background:#0d4721}
canvas{position:fixed;left:0;top:var(--bar);height:calc(100dvh - var(--bar))}
#cover{top:var(--bar)}
#corner{top:calc(var(--bar) + 16px)}
#steps{display:none}
.bar>div{background:#f2d966}
"""

SOUND = """<script>
// The game has no volume control, so this page switches its sound off by never letting its audio start.
const site = { sound: true, contexts: [] };
try { site.sound = localStorage.getItem('horse-sound') !== 'off'; } catch (e) { /* no storage */ }
const startAudio = AudioContext.prototype.resume;
AudioContext.prototype.resume = function () { return site.sound ? startAudio.call(this) : Promise.resolve(); };
window.AudioContext = class extends AudioContext {
  constructor(...options) { super(...options); site.contexts.push(this); if (!site.sound) this.suspend(); }
};
</script>
"""

BAR = """<nav id="site"><a href="../">All versions</a><button id="sound" type="button"></button></nav>
<script>
(() => {
  const button = document.getElementById('sound');
  const label = () => { button.textContent = site.sound ? 'Sound on' : 'Sound off'; button.setAttribute('aria-pressed', site.sound); };
  button.onclick = () => {
    site.sound = !site.sound;
    try { localStorage.setItem('horse-sound', site.sound ? 'on' : 'off'); } catch (e) { /* no storage */ }
    for (const context of site.contexts) site.sound ? context.resume() : context.suspend();
    label();
    document.getElementById('canvas').focus();
  };
  label();
})();
</script>
"""


def replace(old, new):
    """Change something that has to be in Unreal's page exactly once."""
    global page
    if page.count(old) != 1:
        sys.exit(f"Unreal's web page has changed: it has {old!r} {page.count(old)} times")
    page = page.replace(old, new)


replace("</style>", STYLE + "</style>")
replace('<body><canvas id="canvas"', "<body>" + BAR + '<canvas id="canvas"')
# The table fits a phone held upright, so the page shouldn't ask the player to turn it.
replace("<!--UE_HEAD_INJECT-->\n", '<meta name="ue-orientation" content="any">\n' + SOUND + "<!--UE_HEAD_INJECT-->\n")

target = project / "Build/Wasm/Template/index.html"
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(page)
