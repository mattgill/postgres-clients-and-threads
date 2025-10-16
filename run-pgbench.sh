#!/bin/bash
set -e

# Wait until Postgres is ready
#echo "User is $POSTGRES_USER, DB is $POSTGRES_DB"
until pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" > /dev/null; do
  #echo "Waiting for Postgres..."
  sleep 2
done

# Check if pgbench tables already exist
TABLE_COUNT=$(psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT count(*) FROM information_schema.tables WHERE table_name = 'pgbench_accounts';")

if [ "$TABLE_COUNT" -eq 0 ]; then
  #echo "No pgbench dataset found. Initializing with scale factor ${PGBENCH_SCALE:-50}..."
  pgbench -i -s ${PGBENCH_SCALE:-50} -U "$POSTGRES_USER" "$POSTGRES_DB" > /dev/null 2>&1
else
  echo "pgbench dataset already exists. Skipping initialization."
fi

# if we are going for over a minute, prime
if [[ ${PGBENCH_SCALE:-50} -ge 100 && ${PGBENCH_DURATION:-60} -ge 60 ]]; then
  echo "Priming the database with a short run..."
  pgbench -c ${PGBENCH_CLIENTS:-50} \
        -j ${PGBENCH_THREADS:-4} \
        -T 60 \
        -U "$POSTGRES_USER" \
        "$POSTGRES_DB" > /dev/null 2>&1
fi

# Run pgbench benchmark
echo "Running pgbench benchmark..."
pgbench -c ${PGBENCH_CLIENTS:-50} \
        -j ${PGBENCH_THREADS:-4} \
        -T ${PGBENCH_DURATION:-60} \
        -U "$POSTGRES_USER" \
        "$POSTGRES_DB" | grep -P '^tps ='
