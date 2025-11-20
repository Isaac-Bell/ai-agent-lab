FROM python:3.12-slim

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Basic tooling
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    nano \
    git \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -ms /bin/bash agentuser

WORKDIR /workspace

# Install Python deps here or via requirements.txt
# COPY requirements.txt .
# RUN pip install --no-cache-dir -r requirements.txt

# Example: core AI / agent libs (comment in/out as needed)
# RUN pip install --no-cache-dir \
#     openai \
#     langchain \
#     autogen-agentchat

# Ensure workspace owned by non-root user
RUN chown -R agentuser:agentuser /workspace

USER agentuser

# Default command: just sleep, you exec in manually
CMD ["bash", "-lc", "echo 'Agent container ready. Attach with: docker exec -it ai-agent /bin/bash'; tail -f /dev/null"]
