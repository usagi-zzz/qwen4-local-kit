#!/bin/bash
pkill -f "[l]lama-server.*--port ${PORT:-11434}"; echo stopped
