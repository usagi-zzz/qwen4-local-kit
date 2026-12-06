# Sandbox for an unattended Qwen Code agent: Node 22 + Playwright (Python & Node) + headless Chromium.
FROM mcr.microsoft.com/playwright/python:v1.49.1-noble
RUN apt-get update && apt-get install -y --no-install-recommends curl xz-utils ca-certificates && \
    curl -fsSL https://nodejs.org/dist/v22.21.1/node-v22.21.1-linux-x64.tar.xz | tar -xJ -C /opt && \
    for b in node npm npx; do ln -s /opt/node-v22.21.1-linux-x64/bin/$b /usr/local/bin/$b; done && \
    npm install -g @qwen-code/qwen-code playwright@1.49.1 http-server@14 && \
    ln -sf /opt/node-v22.21.1-linux-x64/bin/qwen /usr/local/bin/qwen && \
    useradd -m -s /bin/bash agent && rm -rf /var/lib/apt/lists/*
ENV NODE_PATH=/opt/node-v22.21.1-linux-x64/lib/node_modules PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
USER agent
