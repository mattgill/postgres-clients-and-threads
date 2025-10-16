# Copilot gets the credit for scaffolding this Dockerfile

FROM postgres:14

# Install pgbench (comes with postgresql-contrib package in Debian-based images)
RUN apt-get update && \
    apt-get install -y postgresql-contrib && \
    rm -rf /var/lib/apt/lists/*

# Copilot put it in entrypoint which gave us a hanging session, we don't care
# Copy our benchmark runner
COPY run-pgbench.sh /opt/run-pgbench.sh

# Ensure the runner script is executable
RUN chmod +x /opt/run-pgbench.sh

# Expose Postgres port
EXPOSE 5432

# Default environment variables
ENV POSTGRES_USER=pguser
ENV POSTGRES_DB=throughput_test

VOLUME ["/var/lib/postgresql/data"]