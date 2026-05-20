# Start directly from the official Paperclip image
FROM ghcr.io/paperclipai/paperclip:latest AS production

# Install Python (for Headroom) and gosu (for UID/GID switching)
RUN apt-get update && apt-get install -y python3-venv python3-pip gosu && \
    rm -rf /var/lib/apt/lists/*

USER node

# Install Headroom (includes RTK auto-install + Headroom MCP + proxy)
# `headroom wrap claude` handles everything:
#   - Downloads and installs RTK binary automatically
#   - Registers RTK hooks in Claude Code settings
#   - Starts Headroom proxy on :8787
#   - Sets ANTHROPIC_BASE_URL
#   - Registers Headroom MCP (compress/retrieve/stats)
RUN python3 -m venv /home/node/.headroom-venv && \
    /home/node/.headroom-venv/bin/pip install headroom-ai && \
    mkdir -p /home/node/.local/bin && \
    ln -sf /home/node/.headroom-venv/bin/headroom /home/node/.local/bin/headroom

# Copy master CLAUDE.md
COPY --chown=node:node CLAUDE.md /home/node/.claude/CLAUDE.md

# Copy company templates
COPY --chown=node:node company/ /app/company/

# Copy setup and seed scripts
COPY --chown=node:node scripts/ /app/scripts/
COPY --chown=node:node setup.sh /app/setup.sh
RUN chmod +x /app/setup.sh /app/scripts/*.sh

# Patch the install-plugins script so the entrypoint doesn't crash trying to load missing plugins
RUN echo "#!/bin/sh\necho 'Skipped broken plugin installation.'" > /app/scripts/install-plugins.sh

# Ensure PATH includes local bin
ENV PATH="/home/node/.local/bin:/home/node/.headroom-venv/bin:$PATH"

# Entrypoint script handles two-phase provisioning
COPY --chown=node:node scripts/entrypoint.sh /usr/local/bin/stack-entrypoint.sh
RUN chmod +x /usr/local/bin/stack-entrypoint.sh

EXPOSE 9000

USER root
ENTRYPOINT ["/usr/local/bin/stack-entrypoint.sh"]