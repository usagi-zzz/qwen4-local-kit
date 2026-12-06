# qwen4-local-kit

Run **Qwen4-35B-A3B** locally on a single 20 GB consumer GPU with llama.cpp, use it as a coding agent with **Qwen Code**, and check downloaded GGUF files before you trust them.

Everything here was tested on an old box on purpose: **RTX 3080 20GB · i7-2600 (no AVX2) · 32 GB DDR3 · PCIe Gen2**.

## What's inside

| Path | What it is |
|---|---|
| `template/qwen4_chat_template_patched.jinja` | Chat template fix for the **"Conflicting thinking settings" / history-compression failure** (see below) |
| `template/qwen4_chat_template.patch` | The same fix as a diff against the template embedded in the official GGUF |
| `scripts/qwen4_start.sh`, `qwen4_stop.sh` | llama-server launcher: full GPU offload, MTP speculative decoding, q8 KV cache, per-layer embeddings kept off VRAM, optional vision |
| `qwen-code/settings.example.json` | Qwen Code settings that survive long unattended sessions |
| `agent-harness/` | Docker sandbox + loop that lets Qwen Code work unattended for hours, rules template, lessons learned |
| `tools/gguf_tmpl_scan.py` | Scans GGUF metadata (header only) for suspicious strings in the chat template — shell/PowerShell commands, URLs, base64, miners |
| `tools/gguf_tmpl_dump.py` | Dumps the embedded chat template so you can read or diff it |
| `tools/hf_download_verify.sh` | Resumable Hugging Face download + SHA256 verification |

## Results on the 3080 20GB

| Setting | VRAM | Notes |
|---|---|---|
| UD-IQ3_XXS, 96K ctx, q8 KV | ~18.7 GB | fine for agents |
| + vision (mmproj F16) at 64K | ~19.3 GB | image input works |
| + vision at 96K | ~19.8 GB | **crashes on the first image** (encoder runs out of VRAM) |
| + vision at 96K with `QW_MMPROJ_CPU=1` | ~18.8 GB | works; image encoding is slower |

- Speed: **~100–135 tok/s** generation with MTP (`--spec-type draft-mtp --spec-draft-n-max 2`, ~0.6–0.75 draft acceptance), ~2,800 tok/s prompt processing.
- KV cache is tiny because only 10 of the 40 layers use full attention (the rest are linear attention): ~11 KB/token at q8.
- UD-IQ4_XS does not fit fully; `--n-cpu-moe 8` works but is much slower on old CPUs/PCIe.
- On a 6-hour unattended Qwen Code run, it implemented a full browser voxel game feature set (menus, saves, inventory/crafting, mobs, shadow map, water shader, HDR bloom, mod API) with 30 passing regression scripts. It does better with explicit, concrete instructions.

## The thinking-settings bug (why the template patch exists)

**Symptom:** in long Qwen Code sessions you get
`Context is too large to send safely after automatic compression ... COMPRESSION_FAILED_API_ERROR`,
even though the context is nowhere near full. Changing `contextWindowSize` / `autoCompactThreshold` does not help.

**Root cause:** if the server is started with `--reasoning-effort low` (or any non-`off` effort), and the client sends `enable_thinking=false` — which **Qwen Code does when it summarizes history** — the official template does
`raise_exception('Conflicting thinking settings ...')`. llama-server returns HTTP 500 (`got exception` in its log), and Qwen Code reports it as a compression failure. Unknown effort names such as `medium` also raise.

**Fix** (`--chat-template-file template/qwen4_chat_template_patched.jinja`):
- `enable_thinking=false` → thinking off, always (the request wins over the server default)
- `enable_thinking=true` with effort `off` → `low` instead of an error
- unknown effort values → `low` instead of an error

After the patch: zero compression failures in multi-hour runs.

**Lesson:** whenever you change server-side defaults (effort, budget, template), test every kwarg combination your client actually sends.

## Quick start

```bash
# 1. Download (example: unsloth/Qwen4-35B-A3B-GGUF, UD-IQ3_XXS 2 parts + mmproj-F16)
#    put a SHA256SUMS file in the target folder, then:
tools/hf_download_verify.sh /models/qwen4 unsloth/Qwen4-35B-A3B-GGUF
tools/gguf_tmpl_scan.py /models/qwen4/*.gguf          # check before loading

# 2. Start (llama.cpp build that has Qwen4 + MTP support; CPUs without AVX2 need the non-AVX2 build)
LLAMA_DIR=/opt/llama.cpp MODEL_DIR=/models/qwen4 scripts/qwen4_start.sh iq3 98304
#   with images:  QW_VISION=1 QW_MMPROJ_CPU=1 ... scripts/qwen4_start.sh iq3 98304

# 3. Qwen Code
export OPENAI_BASE_URL=http://127.0.0.1:11434/v1 OPENAI_API_KEY=none OPENAI_MODEL=qwen4
cp qwen-code/settings.example.json ~/.qwen/settings.json
qwen
```

Tips for unattended agent runs:
- Keep `contextWindowSize` equal to the server `-c`; `autoCompactThreshold` 0.55 leaves room for the summary request.
- `--reasoning-budget` (6000) stops the model from thinking forever and cutting its own output.
- If the agent re-reads the same big file again and again after compaction, tell it to grep for the function, read only ~100 lines, and write progress notes to a file after each small step.

## Why scan GGUF templates?

Chat templates are Jinja code shipped inside the model file and executed by your inference server on every request. A malicious template can inject instructions such as "run this command" into the prompt that agents with shell access may obey. `gguf_tmpl_scan.py` reads only the metadata, prints suspicious matches with context and unusual keys. A hit is a reason to read the template (`gguf_tmpl_dump.py`), not automatic proof of malware — e.g. `general.repo_url` contains a URL in every unsloth file.

## License

MIT for the scripts and tools. The template patch modifies the chat template distributed with Qwen4 (Apache-2.0, © Qwen team).
