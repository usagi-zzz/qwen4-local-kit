#!/usr/bin/env python3
"""Dump the embedded chat template of a GGUF file (reads only the header, no weights).
Usage: gguf_tmpl_dump.py model.gguf > template.jinja"""
import struct, sys
def rs(f):
    n = struct.unpack("<Q", f.read(8))[0]; return f.read(n).decode("utf-8", "replace")
def val(f, t):
    size = {0:1,1:1,2:2,3:2,4:4,5:4,6:4,7:1,10:8,11:8,12:8}
    if t in size: f.read(size[t]); return None
    if t == 8: return rs(f)
    if t == 9:
        at = struct.unpack("<I", f.read(4))[0]; n = struct.unpack("<Q", f.read(8))[0]
        for _ in range(n): val(f, at)
        return None
with open(sys.argv[1], "rb") as f:
    assert f.read(4) == b"GGUF", "not a GGUF file"
    f.read(4); f.read(8); nkv = struct.unpack("<Q", f.read(8))[0]
    for _ in range(nkv):
        k = rs(f); t = struct.unpack("<I", f.read(4))[0]; v = val(f, t)
        if k == "tokenizer.chat_template": sys.stdout.write(v); break
    else: sys.exit("no tokenizer.chat_template in this file")
