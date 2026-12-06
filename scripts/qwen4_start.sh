#!/bin/bash
# Start Qwen4-35B-A3B with llama.cpp (llama-server) on a single 20 GB GPU (tested: RTX 3080 20GB).
# Usage: qwen4_start.sh [iq3|iq4] [ctx]        defaults: iq3 65536
# Env:   LLAMA_DIR   folder containing llama-server (+ CUDA runtime libs)
#        MODEL_DIR   folder with the unsloth Qwen4-35B-A3B GGUF files
#        TEMPLATE    patched chat template (see ../template)
#        QW_VISION=1 load mmproj (image input)   QW_MMPROJ_CPU=1 keep the vision encoder on CPU
#        QW_EFFORT   reasoning effort xhigh|high|low|off (default low)   QW_BUDGET thinking token budget (default 6000)
#        PORT        default 11434
LLAMA_DIR=${LLAMA_DIR:?set LLAMA_DIR}; MODEL_DIR=${MODEL_DIR:?set MODEL_DIR}
TEMPLATE=${TEMPLATE:-$(dirname "$0")/../template/qwen4_chat_template_patched.jinja}
export LD_LIBRARY_PATH=$LLAMA_DIR:$LD_LIBRARY_PATH
Q=${1:-iq3}; C=${2:-65536}; PORT=${PORT:-11434}
M=$MODEL_DIR/Qwen4-35B-A3B-UD-IQ3_XXS-00001-of-00002.gguf; EXTRA=""
[ "$Q" = iq4 ] && { M=$MODEL_DIR/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf; EXTRA="--n-cpu-moe 8"; }
[ "${QW_VISION:-0}" = 1 ] && EXTRA="$EXTRA --mmproj $MODEL_DIR/mmproj-F16.gguf"
[ "${QW_MMPROJ_CPU:-0}" = 1 ] && EXTRA="$EXTRA --no-mmproj-offload"
pkill -f "[l]lama-server.*--port $PORT"; sleep 2
# -ot per_layer_token_embd=CPU + mmap/lazy: the large per-layer embedding table stays on disk/RAM, not VRAM
# --spec-type draft-mtp: built-in MTP head speculative decoding (~+30-60% tok/s)
nohup "$LLAMA_DIR/llama-server" -m "$M" --host 127.0.0.1 --port $PORT -a qwen4 -c $C -ngl 99 $EXTRA \
  -fa on -ctk q8_0 -ctv q8_0 --parallel 1 --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
  --spec-type draft-mtp --spec-draft-n-max 2 --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 --jinja \
  --reasoning-effort ${QW_EFFORT:-low} --reasoning-budget ${QW_BUDGET:-6000} \
  --reasoning-budget-message "(Thinking budget reached. Start answering now.)" --no-reasoning-preserve \
  --chat-template-file "$TEMPLATE" > qwen4.log 2>&1 < /dev/null &
echo "started $Q ctx=$C port=$PORT (log: qwen4.log)"
