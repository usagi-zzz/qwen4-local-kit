#!/bin/bash
# Resumable download of a Hugging Face repo's files listed in SHA256SUMS, then verify every hash.
# Usage: hf_download_verify.sh <target_dir> <hf_user/repo>
# Put a SHA256SUMS file ("<sha256>  <path>" per line, from the repo's file page / API) in target_dir first.
# Result goes to target_dir/verify.txt ; run gguf_tmpl_scan.py on the .gguf files afterwards.
cd "$1" || exit 1; R="$2"
while read -r sha f; do
  mkdir -p "$(dirname "$f")"
  for t in 1 2 3 4 5; do
    curl -sL -C - --retry 5 --retry-delay 10 -o "$f" "https://huggingface.co/$R/resolve/main/$f" && break; sleep 30
  done
  echo "$(date '+%F %T') downloaded $f" >> dl.log
done < SHA256SUMS
sha256sum -c SHA256SUMS > verify.txt 2>&1; echo "done $(date '+%F %T')" >> verify.txt
