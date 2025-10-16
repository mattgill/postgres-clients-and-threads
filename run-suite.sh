#!/bin/bash

# because I want to mess with docker volumes over an extended period of time
if [ "$EUID" -ne 0 ]; then
  echo "Re-running script with sudo..."
  exec sudo "$0" "$@"
fi

# Stop all running containers
#docker stop $(docker ps -aq --filter "name=pgbench")
docker ps -aq --filter "name=pgbench" | xargs -r docker stop
# Remove all containers
#docker rm $(docker ps -aq --filter "name=pgbench")
docker ps -aq --filter "name=pgbench" | xargs -r docker rm
# volumes with pgdata in the name
#docker volume rm $(docker volume ls -q)
docker volume ls -q | grep "pgdata" | xargs -r docker volume rm

# reset results directory
rm -rf results
mkdir -p results

shopt -s nullglob  # so unmatched globs expand to nothing

dockerfiles=($(ls -1v *.Dockerfile | sort -r))
names=()
postgresVersions=()
for f in "${dockerfiles[@]}"; do
  base="${f%%.Dockerfile}"   # strip the ".Dockerfile" extension
  # Filter by regex: only include if base matches your regex (example: only versions 1[3-5])
  if [[ $base =~ ^postgres1(4|8)$ ]]; then
    names+=("$base")
    num="${base//[!0-9]/}"   # extract digits only
    postgresVersions+=( "$num" )
  fi
  # just to one verison
  break
done

# using new array because during development may short out of above
for (( v=0; v<${#postgresVersions[@]}; v++)); do
    ver=${postgresVersions[$v]}
    dockerfile=${dockerfiles[$v]}

    echo "Building Docker image for Postgres $ver via $dockerfile"
    docker build -t "pg${ver}-bench-test" -f "$dockerfile" .
done

# million rows
# 10 million rows
# 20 million rows
SCALE_SIZES=(10 100 200)
# enough to get numbers, will prime based on scale
DURATIONS=(300)
CLIENTS=(4 8 16 32 64 96 128)
# dev VM has only five CPUs, leave one for the host!
THREADS=(1 2 4)

# 203 min

# testing I got the bash exec right below
#SCALE_SIZES=(10)
#DURATIONS=(5)
# 128 is too many for 10 scale, even at 4 threads so test handling the explosion with no result
#CLIENTS=(32 64 96 128)
#THREADS=(4)

HEADERS_SET=0
lastTpsVal=0

# run version by version
for ver in "${postgresVersions[@]}"; do
  for SCALE in "${SCALE_SIZES[@]}"; do
    # because scale can change, rebuild the volume so the set gets remade
    docker volume rm -f pg${ver}_data > /dev/null 2>&1 || true

    # since we run as root, have fun
    rm -rf pgdata/pg$ver
    
    mkdir -p pgdata/pg$ver
    docker volume create \
      --driver local \
      --opt type=none \
      --opt device=$(pwd)/pgdata/pg$ver \
      --opt o=bind \
      pg${ver}_data

    for DURATION in "${DURATIONS[@]}"; do
      for THREAD in "${THREADS[@]}"; do
        # find the clients for each limit
        for CLIENT in "${CLIENTS[@]}"; do
      
          echo "Running pgbench with scale=${SCALE}, duration=${DURATION}, clients=${CLIENT}, threads=${THREAD}"
        
          echo "Postgres version: $ver"    
          outputFile="results/pgbench-pg${ver}-s${SCALE}-d${DURATION}-c${CLIENT}-t${THREAD}.txt"

          container_name="pg${ver}-bench-ct"
          echo "Starting Postgres container ($container_name)"
          # Start container detached so the image's entrypoint can initialize and run Postgres
          #POSTGRES_HOST_AUTH_METHOD=trust won't fly in .env for postgres15
          docker run -d \
            --name "$container_name" \
            --env-file .env \
            -v pg${ver}_data:/var/lib/postgresql/data \
            -e PGBENCH_SCALE="$SCALE" \
            -e PGBENCH_CLIENTS="$CLIENT" \
            -e PGBENCH_THREADS=$THREAD \
            -e PGBENCH_DURATION=$DURATION \
            -e POSTGRES_HOST_AUTH_METHOD=trust \
            pg${ver}-bench-test > /dev/null

          # Run the benchmark inside the running container; the container's entrypoint will have
          # started Postgres. Use docker exec to wait for readiness and then run the runner.
          # Load POSTGRES_USER and POSTGRES_DB from .env if not already set
          #docker exec "$container_name" bash -lc "until pg_isready; do echo 'Waiting for Postgres...'; sleep 1; done; /opt/run-pgbench.sh" | tee $outputFile
          docker exec "$container_name" /opt/run-pgbench.sh 2> /dev/null | tee $outputFile

          # Tear down the container after the run
          docker rm -f "$container_name" > /dev/null

          # before we go, save to tps.
          tpsVal=$(grep -P "^tps =" $outputFile | sed -e 's/tps = //' |grep -oE '^[0-9]+\.?([0-9]{2})')
          echo "TPS: $tpsVal"
          
          # a couple records isn't a reason for panic, but if we drop 30% from last run, call it saturated
          minThresh=$(echo "$lastTpsVal * 0.7" | bc -l)
          if [[ -z "$tpsVal" ]] || (( $(echo "$tpsVal < $minThresh" | bc -l) )); then
              # stop trying clients, found peak
              echo "${CLIENT} is too many clients, TPS dropped from ${lastTpsVal} to ${tpsVal}, stopping further tests for this configuration."
              lastTpsVal=0
              # break seems to get weird with the loops, but only at enough scale options (more than two?)
              break
          fi
          
          
          # if we made it, update last for next run
          lastTpsVal=$tpsVal
          #echo $tpsVal > results/pgbench-pg${ver}-s${SCALE}-d${DURATION}-c${CLIENT}-t${THREAD}-tps.txt

          # just to keep headers close
          if [ $HEADERS_SET -eq 0 ]; then
              echo "Version,Scale,Duration,Client,Threads,TPS" > results/results.csv
              HEADERS_SET=1
          fi
          echo "$ver,$SCALE,$DURATION,$CLIENT,$THREAD,$tpsVal" >> results/results.csv
          #fi

          echo "----------------------------------------"

        # for each CLIENT
        done

      # for each THREAD
      done

    # for each DURATION
    done

  # for each SCALE  
  done

# for each Postgres version
done
