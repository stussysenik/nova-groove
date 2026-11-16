#!/usr/bin/env python3
"""Local dashboard for NOVA GROOVE project state."""
import http.server
import json
import os
import subprocess
import sys

PORT = 8080
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def run_cmd(cmd, cwd=ROOT):
    try:
        r = subprocess.run(cmd, shell=True, capture_output=True, text=True, cwd=cwd, timeout=10)
        return r.stdout.strip(), r.stderr.strip(), r.returncode
    except Exception as e:
        return "", str(e), 1

def get_git_log():
    out, _, _ = run_cmd("git log --oneline -10")
    return out.split("\n") if out else []

def get_file_tree():
    out, _, _ = run_cmd("find . -type f -not -path './.git/*' -not -path './__pycache__/*' | sort")
    return out.split("\n") if out else []

def get_test_results():
    game_out, game_err, game_rc = run_cmd("lua tests/test_game.lua 2>&1")
    arena_out, arena_err, arena_rc = run_cmd("lua tests/test_arena.lua 2>&1")
    return {
        "game": {"ok": game_rc == 0, "output": game_out or game_err},
        "arena": {"ok": arena_rc == 0, "output": arena_out or arena_err},
    }

def get_line_counts():
    files = {
        "game.fnl": "fnl/game.fnl",
        "arena.fnl": "fnl/arena.fnl",
        "upgrades.fnl": "fnl/upgrades.fnl",
        "meta.fnl": "fnl/meta.fnl",
        "main.script": "main/main.script",
        "hud.gui_script": "main/hud.gui_script",
        "test_game.lua": "tests/test_game.lua",
        "test_arena.lua": "tests/test_arena.lua",
    }
    result = {}
    for name, path in files.items():
        full = os.path.join(ROOT, path)
        if os.path.exists(full):
            with open(full) as f:
                result[name] = len(f.readlines())
        else:
            result[name] = 0
    return result

HTML = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>NOVA GROOVE — Project Dashboard</title>
<style>
  :root {
    --bg: #0d0b1a;
    --panel: #1a1530;
    --border: #2a2050;
    --text: #e0e0f0;
    --dim: #8888aa;
    --accent: #ff2a8a;
    --cyan: #2ae0ff;
    --yellow: #ffd442;
    --green: #3aff8a;
    --red: #ff3a4a;
    --orange: #ff8a2a;
    --purple: #aa66ff;
  }
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body {
    background: var(--bg);
    color: var(--text);
    font-family: 'SF Mono', 'Fira Code', 'Cascadia Code', monospace;
    font-size: 14px;
    line-height: 1.6;
    min-height: 100vh;
  }
  .header {
    background: linear-gradient(135deg, #1a0a2e 0%, #0d0b1a 100%);
    border-bottom: 2px solid var(--accent);
    padding: 24px 32px;
    display: flex;
    align-items: center;
    justify-content: space-between;
  }
  .header h1 {
    font-size: 28px;
    background: linear-gradient(90deg, var(--accent), var(--cyan));
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    background-clip: text;
    letter-spacing: 2px;
  }
  .header .subtitle {
    color: var(--dim);
    font-size: 13px;
    margin-top: 4px;
  }
  .header .status {
    display: flex;
    gap: 12px;
  }
  .status-badge {
    padding: 6px 14px;
    border-radius: 20px;
    font-size: 12px;
    font-weight: 600;
    letter-spacing: 1px;
  }
  .status-badge.ok { background: #1a3a2a; color: var(--green); border: 1px solid var(--green); }
  .status-badge.fail { background: #3a1a1a; color: var(--red); border: 1px solid var(--red); }

  .container { max-width: 1200px; margin: 0 auto; padding: 24px; }

  .grid {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
    margin-bottom: 24px;
  }
  .grid-full { grid-column: 1 / -1; }

  .panel {
    background: var(--panel);
    border: 1px solid var(--border);
    border-radius: 12px;
    padding: 20px;
  }
  .panel h2 {
    font-size: 14px;
    text-transform: uppercase;
    letter-spacing: 2px;
    color: var(--cyan);
    margin-bottom: 16px;
    padding-bottom: 8px;
    border-bottom: 1px solid var(--border);
  }

  .stat-row {
    display: flex;
    justify-content: space-between;
    padding: 6px 0;
    border-bottom: 1px solid rgba(255,255,255,0.05);
  }
  .stat-row .label { color: var(--dim); }
  .stat-row .value { color: var(--text); font-weight: 600; }
  .stat-row .value.green { color: var(--green); }
  .stat-row .value.red { color: var(--red); }
  .stat-row .value.cyan { color: var(--cyan); }
  .stat-row .value.yellow { color: var(--yellow); }
  .stat-row .value.purple { color: var(--purple); }

  .file-list {
    max-height: 400px;
    overflow-y: auto;
  }
  .file-item {
    display: flex;
    justify-content: space-between;
    padding: 4px 8px;
    border-radius: 4px;
    font-size: 12px;
  }
  .file-item:hover { background: rgba(255,255,255,0.05); }
  .file-item .name { color: var(--text); }
  .file-item .size { color: var(--dim); }
  .file-item.dir .name { color: var(--cyan); font-weight: 600; }

  .git-log {
    max-height: 300px;
    overflow-y: auto;
  }
  .git-entry {
    display: flex;
    gap: 12px;
    padding: 6px 8px;
    border-bottom: 1px solid rgba(255,255,255,0.05);
    font-size: 12px;
  }
  .git-entry .hash { color: var(--yellow); min-width: 70px; }
  .git-entry .msg { color: var(--text); }

  .test-output {
    background: #0a0818;
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 12px;
    font-size: 12px;
    max-height: 120px;
    overflow-y: auto;
    white-space: pre-wrap;
    color: var(--dim);
  }
  .test-output.ok { border-color: var(--green); color: var(--green); }
  .test-output.fail { border-color: var(--red); color: var(--red); }

  .arch-diagram {
    background: #0a0818;
    border: 1px solid var(--border);
    border-radius: 8px;
    padding: 16px;
    font-size: 12px;
    line-height: 1.8;
    white-space: pre;
    overflow-x: auto;
    color: var(--cyan);
  }

  .refresh-btn {
    background: var(--accent);
    color: white;
    border: none;
    padding: 8px 20px;
    border-radius: 8px;
    cursor: pointer;
    font-family: inherit;
    font-size: 13px;
    font-weight: 600;
    letter-spacing: 1px;
  }
  .refresh-btn:hover { opacity: 0.9; }

  .footer {
    text-align: center;
    padding: 20px;
    color: var(--dim);
    font-size: 11px;
  }

  @media (max-width: 800px) {
    .grid { grid-template-columns: 1fr; }
    .header { flex-direction: column; gap: 12px; }
  }
</style>
</head>
<body>
<div class="header">
  <div>
    <h1>NOVA GROOVE</h1>
    <div class="subtitle">A Dancer's Journey — 16-bit Retro Rogue-lite Rhythm Survivor</div>
  </div>
  <div style="display:flex;gap:12px;align-items:center;">
    <div class="status" id="status-badges"></div>
    <button class="refresh-btn" onclick="location.reload()">REFRESH</button>
  </div>
</div>

<div class="container">
  <div class="grid">
    <!-- Test Results -->
    <div class="panel">
      <h2>Test Results</h2>
      <div id="test-results"></div>
    </div>

    <!-- Project Stats -->
    <div class="panel">
      <h2>Project Stats</h2>
      <div id="project-stats"></div>
    </div>

    <!-- Architecture -->
    <div class="panel grid-full">
      <h2>Architecture (UI = f(state))</h2>
      <div class="arch-diagram">
┌─────────────────────────────────────────────────────────────────────┐
│                        NOVA GROOVE                                  │
│                                                                     │
│  fnl/game.fnl ──────┐                                               │
│  (pure sim)         │    main/main.script                           │
│                     ├─── (bridge: state → game objects) ──────────┐ │
│  fnl/arena.fnl ─────┤    main/hud.gui_script                       │ │
│  (arena sim)        └─── (100% dynamic UI) ──────────────────────┘ │
│                                                                     │
│  fnl/upgrades.fnl ─── 18 upgrades, draft pool                       │
│  fnl/meta.fnl ─────── Style Points (sys.save)                       │
│                                                                     │
│  Data flow: input → step(state) → events → fx/sfx                  │
│  Sim never touches Defold | Bridge never decides | HUD never computes│
└─────────────────────────────────────────────────────────────────────┘
      </div>
    </div>

    <!-- Git Log -->
    <div class="panel">
      <h2>Git History</h2>
      <div class="git-log" id="git-log"></div>
    </div>

    <!-- File Tree -->
    <div class="panel">
      <h2>File Tree</h2>
      <div class="file-list" id="file-tree"></div>
    </div>

    <!-- Game Content -->
    <div class="panel grid-full">
      <h2>Game Content</h2>
      <div class="grid" style="margin-top:12px;margin-bottom:0;">
        <div>
          <h3 style="color:var(--accent);font-size:13px;margin-bottom:8px;">Roguelite Mode</h3>
          <div class="stat-row"><span class="label">Enemy Types</span><span class="value cyan">7</span></div>
          <div class="stat-row"><span class="label">Bosses</span><span class="value cyan">4</span></div>
          <div class="stat-row"><span class="label">Biomes</span><span class="value cyan">4</span></div>
          <div class="stat-row"><span class="label">Classes</span><span class="value cyan">4</span></div>
          <div class="stat-row"><span class="label">Upgrades</span><span class="value cyan">18</span></div>
          <div class="stat-row"><span class="label">Achievements</span><span class="value cyan">24</span></div>
          <div class="stat-row"><span class="label">BPM</span><span class="value yellow">132</span></div>
        </div>
        <div>
          <h3 style="color:var(--orange);font-size:13px;margin-bottom:8px;">Arena Mode</h3>
          <div class="stat-row"><span class="label">Cards</span><span class="value orange">10</span></div>
          <div class="stat-row"><span class="label">Deck Size</span><span class="value orange">8</span></div>
          <div class="stat-row"><span class="label">Grid</span><span class="value orange">32×18</span></div>
          <div class="stat-row"><span class="label">Towers</span><span class="value orange">6</span></div>
          <div class="stat-row"><span class="label">Bridges</span><span class="value orange">2</span></div>
          <div class="stat-row"><span class="label">Elixir Start</span><span class="value orange">5</span></div>
          <div class="stat-row"><span class="label">Elixir Cap</span><span class="value orange">10</span></div>
        </div>
        <div>
          <h3 style="color:var(--green);font-size:13px;margin-bottom:8px;">Technical</h3>
          <div class="stat-row"><span class="label">Resolution</span><span class="value green">960×540</span></div>
          <div class="stat-row"><span class="label">Scale</span><span class="value green">4×</span></div>
          <div class="stat-row"><span class="label">Filter</span><span class="value green">Nearest</span></div>
          <div class="stat-row"><span class="label">Canvas</span><span class="value green">World=Screen</span></div>
          <div class="stat-row"><span class="label">No Camera</span><span class="value green">✓</span></div>
          <div class="stat-row"><span class="label">Procedural Art</span><span class="value green">✓</span></div>
          <div class="stat-row"><span class="label">Procedural Audio</span><span class="value green">✓</span></div>
        </div>
        <div>
          <h3 style="color:var(--purple);font-size:13px;margin-bottom:8px;">Audio</h3>
          <div class="stat-row"><span class="label">SFX</span><span class="value purple">7</span></div>
          <div class="stat-row"><span class="label">Music</span><span class="value purple">1</span></div>
          <div class="stat-row"><span class="label">Format</span><span class="value purple">WAV</span></div>
          <div class="stat-row"><span class="label">Synth</span><span class="value purple">Chiptune</span></div>
          <div class="stat-row"><span class="label">Source</span><span class="value purple">stdlib</span></div>
          <div class="stat-row"><span class="label">Palette</span><span class="value purple">1 dict</span></div>
          <div class="stat-row"><span class="label">Binary Assets</span><span class="value purple">0</span></div>
        </div>
      </div>
    </div>
  </div>
</div>

<div class="footer">
  NOVA GROOVE — Built with Defold + Fennel | Dashboard served at localhost:PORT
</div>

<script>
const DATA = __DATA__;

// Status badges
const badges = document.getElementById('status-badges');
const gameOk = DATA.tests.game.ok;
const arenaOk = DATA.tests.arena.ok;
badges.innerHTML = `
  <span class="status-badge ${gameOk ? 'ok' : 'fail'}">GAME ${gameOk ? 'PASS' : 'FAIL'}</span>
  <span class="status-badge ${arenaOk ? 'ok' : 'fail'}">ARENA ${arenaOk ? 'PASS' : 'FAIL'}</span>
`;

// Test results
const tr = document.getElementById('test-results');
tr.innerHTML = `
  <div class="stat-row">
    <span class="label">test_game.lua</span>
    <span class="value ${DATA.tests.game.ok ? 'green' : 'red'}">${DATA.tests.game.ok ? 'PASS' : 'FAIL'}</span>
  </div>
  <div class="test-output ${DATA.tests.game.ok ? 'ok' : 'fail'}" style="margin-top:8px;">${DATA.tests.game.output}</div>
  <div class="stat-row" style="margin-top:12px;">
    <span class="label">test_arena.lua</span>
    <span class="value ${DATA.tests.arena.ok ? 'green' : 'red'}">${DATA.tests.arena.ok ? 'PASS' : 'FAIL'}</span>
  </div>
  <div class="test-output ${DATA.tests.arena.ok ? 'ok' : 'fail'}" style="margin-top:8px;">${DATA.tests.arena.output}</div>
`;

// Project stats
const ps = document.getElementById('project-stats');
const lc = DATA.lineCounts;
ps.innerHTML = `
  <div class="stat-row"><span class="label">game.fnl (pure sim)</span><span class="value cyan">${lc['game.fnl']} lines</span></div>
  <div class="stat-row"><span class="label">arena.fnl (arena sim)</span><span class="value cyan">${lc['arena.fnl']} lines</span></div>
  <div class="stat-row"><span class="label">upgrades.fnl</span><span class="value">${lc['upgrades.fnl']} lines</span></div>
  <div class="stat-row"><span class="label">meta.fnl</span><span class="value">${lc['meta.fnl']} lines</span></div>
  <div class="stat-row"><span class="label">main.script (bridge)</span><span class="value yellow">${lc['main.script']} lines</span></div>
  <div class="stat-row"><span class="label">hud.gui_script</span><span class="value yellow">${lc['hud.gui_script']} lines</span></div>
  <div class="stat-row"><span class="label">test_game.lua</span><span class="value green">${lc['test_game.lua']} lines</span></div>
  <div class="stat-row"><span class="label">test_arena.lua</span><span class="value green">${lc['test_arena.lua']} lines</span></div>
  <div class="stat-row" style="margin-top:8px;border-top:1px solid var(--border);padding-top:8px;">
    <span class="label">Total Source</span>
    <span class="value purple">${Object.values(lc).reduce((a,b)=>a+b, 0)} lines</span>
  </div>
  <div class="stat-row"><span class="label">Git Commits</span><span class="value">${DATA.gitLog.length}</span></div>
  <div class="stat-row"><span class="label">Project Files</span><span class="value">${DATA.fileTree.length}</span></div>
`;

// Git log
const gl = document.getElementById('git-log');
gl.innerHTML = DATA.gitLog.map(line => {
  const [hash, ...rest] = line.split(' ');
  return `<div class="git-entry"><span class="hash">${hash}</span><span class="msg">${rest.join(' ')}</span></div>`;
}).join('');

// File tree
const ft = document.getElementById('file-tree');
ft.innerHTML = DATA.fileTree.map(f => {
  if (!f) return '';
  const fullPath = ROOT + '/' + f.replace(/^\.\//, '');
  const isDir = os.path.existsSync ? false : false;
  let size = '';
  try {
    const bytes = os.path.existsSync(fullPath) ? require('fs').statSync(fullPath).size : 0;
    size = bytes < 1024 ? bytes + 'B' : Math.round(bytes/1024) + 'KB';
  } catch(e) { size = ''; }
  const depth = (f.match(/\//g) || []).length;
  const name = f.split('/').pop();
  return `<div class="file-item" style="padding-left:${8 + depth * 12}px;">
    <span class="name">${name}</span>
    <span class="size">${size}</span>
  </div>`;
}).join('');

</script>
</body>
</html>
"""

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/' or self.path == '/index.html':
            data = {
                "tests": get_test_results(),
                "gitLog": get_git_log(),
                "fileTree": get_file_tree(),
                "lineCounts": get_line_counts(),
            }
            html = HTML.replace("__DATA__", json.dumps(data))
            html = html.replace("localhost:PORT", f"localhost:{PORT}")
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(html.encode())
        elif self.path == '/api/status':
            data = {
                "tests": get_test_results(),
                "gitLog": get_git_log(),
                "fileTree": get_file_tree(),
                "lineCounts": get_line_counts(),
            }
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(json.dumps(data, indent=2).encode())
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        pass  # Suppress request logs

if __name__ == "__main__":
    os.chdir(ROOT)
    server = http.server.HTTPServer(("127.0.0.1", PORT), Handler)
    print(f"NOVA GROOVE Dashboard → http://localhost:{PORT}")
    print("Press Ctrl+C to stop")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nDashboard stopped.")
        server.server_close()
