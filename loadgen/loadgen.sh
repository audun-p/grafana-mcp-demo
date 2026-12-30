#!/bin/sh
# Traffic generator for PetClinic that looks a bit more like real users:
#  - Weighted random choice of endpoint (no fixed order).
#  - Smooth load variation: long wave (~30 min) + short wave (~7 min) + noise.
#  - Errors come in periodic "incidents" (2–4 min, every 10–20 min); otherwise they are rare.
BASE=http://petclinic:8080

until curl -sf -o /dev/null "$BASE/actuator/health"; do
  echo "waiting for petclinic..."; sleep 3
done
echo "petclinic is up, starting traffic"

hit() { curl -s -o /dev/null "$BASE$1"; }
rnd() { od -An -N2 -tu2 /dev/urandom | tr -d ' '; }   # 0-65535

# One random request, weighted roughly like typical user traffic (per mille).
# Outside incidents, 500s are rare (~0.1 %), so the error rate is mostly green.
# /oups (always throws -> 500) is only called during incidents, see the main loop.
request() {
  r=$(( $(rnd) % 1000 ))
  owner=$(( $(rnd) % 10 + 1 ))
  if   [ "$r" -lt 180 ]; then hit "/"
  elif [ "$r" -lt 300 ]; then hit "/vets.html"
  elif [ "$r" -lt 420 ]; then hit "/owners/find"
  elif [ "$r" -lt 560 ]; then hit "/owners?lastName="
  elif [ "$r" -lt 620 ]; then hit "/owners?lastName=Davis"
  elif [ "$r" -lt 840 ]; then hit "/owners/$owner"
  elif [ "$r" -lt 967 ]; then hit "/owners/$owner/pets/new"
  elif [ "$r" -lt 999 ]; then hit "/does-not-exist"      # 404
  else                        hit "/owners/9999"      # unknown owner -> 500 (rare background error)
  fi
}

# Pause between requests (seconds) based on the target req/s at time t.
# Target rate varies roughly 2–20 req/s.
pause() {
  awk -v t="$1" -v seed="$(rnd)" 'BEGIN {
    srand(seed); pi = atan2(0, -1)
    rate = 9 * (1 + 0.6 * sin(2 * pi * t / 1800)) * (1 + 0.3 * sin(2 * pi * t / 420 + 1.3))
    rate *= 0.75 + 0.5 * rand()
    if (rate < 1.5) rate = 1.5
    printf "%.3f", 1 / rate
  }'
}

start=$(date +%s)
next_incident=$(( start + 300 + $(rnd) % 300 ))   # first incident after 5–10 min
incident_until=0

while true; do
  now=$(date +%s)

  if [ "$now" -ge "$next_incident" ]; then
    incident_until=$(( now + 120 + $(rnd) % 120 ))           # lasts 2–4 min
    next_incident=$(( incident_until + 600 + $(rnd) % 600 )) # next one in 10–20 min
    echo "incident: elevated error rate until $(date -d @"$incident_until" +%T 2>/dev/null || echo "$incident_until")"
  fi

  request
  # During an incident: extra failing request (/oups) in ~35% of iterations.
  if [ "$now" -lt "$incident_until" ] && [ $(( $(rnd) % 100 )) -lt 35 ]; then
    hit "/oups"
  fi

  p=$(pause $(( now - start )))
  sleep "${p:-0.2}"   # fallback if awk fails, so we don't spin in a tight loop
done
