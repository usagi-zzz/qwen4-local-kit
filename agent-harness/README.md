# Unattended agent harness

Let a local model (Qwen4-35B-A3B via llama-server) work on a project **for hours with nobody watching**, safely inside Docker.

The container reaches the host's llama-server at `http://172.17.0.1:11434/v1` (Docker bridge gateway). `qwen4_start.sh` binds to 127.0.0.1, so either start llama-server with `--host 172.17.0.1` (or 0.0.0.0 behind a firewall), or forward the port, and set `LLM_BASE_URL` accordingly.

| File | Purpose |
|---|---|
| `Dockerfile` | Node 22, Qwen Code, Playwright (Node + Python), headless Chromium; runs as a non-root user |
| `run_task.sh` | The loop: start Qwen Code with a "read AGENTS/TASK/PROGRESS and continue" prompt; when it exits, snapshot the project and start a new segment until the time budget is used |
| `AGENTS.template.md` | Rules file the agent reads every segment (no questions, small steps, verify with scripts, progress log) |

Put three files in the project: `AGENTS.md` (from the template), `TASK.md` (prioritized list: P0, P1, ...) and an empty `PROGRESS.md`.
Use the Qwen Code settings from `../qwen-code/settings.example.json` (`contextWindowSize` = server `-c`).

```bash
docker build -t agent-img .
docker run -d --name agent \
  -v "$PWD/run_task.sh:/run_task.sh:ro" -v "$PROJECT:/w" -v "$SNAP:/snap" -v "$QWEN_HOME:/home/agent/.qwen" \
  agent-img bash /run_task.sh 360
tail -f "$SNAP/run.log"
```

## Steering it while it runs

- **Edit TASK.md** to add or reprioritize work. The agent only re-reads it at the start of a segment, so to apply a change now, kill the `qwen` process inside the container (`docker exec agent pkill -f "node .*qwen"`); `run_task.sh` snapshots and starts a fresh segment.
- Put a "supervisor notes" block at the top of TASK.md for concrete corrections ("you read renderer.js 20 times without writing code; grep for the function and write the change in a new module").
- Reference images: drop them in the project (e.g. `tools/ref/`) and tell the agent in TASK.md to open each **once** and write the differences down — images eat context fast.
- Stop: `docker stop agent`. Every segment leaves `snap_HHMM_N.tgz` to roll back to.

## What we learned (6+ hour runs, Qwen4-35B-A3B UD-IQ3_XXS, 64–96K context)

- **It finishes big task lists** when every item has a verification script. In one run it built menus, save/load, inventory & crafting, passive/hostile mobs, a mod API with examples, then shaders (AO, shadow map, sky, water, HDR + bloom, options) — 30 regression scripts passing.
- **Give exact conventions.** It repeatedly inverted controls (left/right, up/down) until the camera math was written into AGENTS.md as formulas plus a test.
- **Compaction loops are the main failure mode.** After the history is compressed it forgets what it read and re-reads the same large file. Fixes: small modules, "max 3 reads then write", progress notes after every step, larger context (96K).
- **"Compression failed" errors were a server template bug,** not a context problem — see the main README.
- **Ask it to research first** for open-ended goals ("look up how shader packs do X, write a plan with sources, then implement in ROI order") — the plan file also survives compaction.
- With vision enabled it can critique its own screenshots ("the water is too opaque"), which helps on visual tasks — but limit how many images it opens.
- On a private 19-check agentic game-building exam (2 h, unattended): Qwen4-35B-A3B IQ3_XXS scored **18/19**, vs 16/19 for a dense 27B model run the same way.
