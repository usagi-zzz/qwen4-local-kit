#!/usr/bin/env python3
"""Scan GGUF metadata (header only, weights are NOT loaded) for suspicious strings,
e.g. a chat template that tries to make the model emit shell/PowerShell commands or URLs.
Usage: gguf_tmpl_scan.py file1.gguf [file2.gguf ...]
A hit is not proof of malware (templates may legitimately mention tools) - read the context it prints."""
import struct, sys, re, os
SUS = re.compile(r"(powershell|iex\b|invoke-|curl |wget |http[s]?://|base64|frombase64|cmd\.exe|/bin/sh|bash -c|\bexec\(|subprocess|os\.system|download|\.exe\b|\.ps1|\.sh\b|monero|xmrig|eval\(|run this command|execute the following)", re.I)
def rd_str(f):
    n = struct.unpack("<Q", f.read(8))[0]; return f.read(n).decode("utf-8", "replace")
def skip(f, t):
    size = {0:1,1:1,2:2,3:2,4:4,5:4,6:4,7:1,10:8,11:8,12:8}
    if t in size: f.read(size[t]); return None
    if t == 8: return rd_str(f)
    if t == 9:
        at = struct.unpack("<I", f.read(4))[0]; n = struct.unpack("<Q", f.read(8))[0]
        if at == 8: return [rd_str(f) for _ in range(n)] if n < 300000 else [rd_str(f) for _ in range(n)][:0]
        for _ in range(n): skip(f, at)
        return None
def scan(path):
    with open(path, "rb") as f:
        if f.read(4) != b"GGUF": return "not a GGUF file"
        ver = struct.unpack("<I", f.read(4))[0]; nt = struct.unpack("<Q", f.read(8))[0]; nkv = struct.unpack("<Q", f.read(8))[0]
        hits = []; tmpl_len = 0; keys = []
        for _ in range(nkv):
            k = rd_str(f); t = struct.unpack("<I", f.read(4))[0]; v = skip(f, t); keys.append(k)
            if isinstance(v, str):
                if "chat_template" in k: tmpl_len += len(v)
                if k.startswith("tokenizer.ggml.") : continue
                for m in SUS.finditer(v):
                    hits.append(f"{k}: ...{v[max(0,m.start()-50):m.end()+50]!r}...")
        odd = [k for k in keys if not re.match(r"^(general|tokenizer|quantize|split|[a-z0-9_]+\.(block_count|context_length|embedding_length|feed_forward_length|attention|rope|expert|ssm|vocab_size|full_attention_interval|nextn|n_|leading|swa|loop|shortconv|linear|norm|interleave|vision|clip|mm|projector)|clip\.|adapter\.)", k)]
        return f"{nkv} metadata keys, chat template {tmpl_len} chars, suspicious hits: {len(hits)}" + ("".join("\n    ⚠ " + h for h in hits[:6]) if hits else "") + (f"\n    unusual keys: {odd[:8]}" if odd else "")
for p in sys.argv[1:]:
    try: print(os.path.basename(p), "->", scan(p))
    except Exception as e: print(os.path.basename(p), "-> read error", e)
