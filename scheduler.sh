#!/usr/bin/env bash

set -euo pipefail

#Example input arrays (member1 job)

PIDs=("P1" "P2" "P3")
ATS=(0 1 2) #Arrival time
BTS=(5 3 4) #Brust time
PRIOS=(2 1 1) #Priority value

COUNT=${#PIDs[@]} #process count
REM_BTS=("${BTS[@]}") #Remaining brust time for eash process

completed=0
current_time=0
TIMELINE=()   # Stores slices as "start end PID"




while (( completed < COUNT )); do
  ready_indices=()

  #find all processes that have arrived and still have work left
  for (( i = 0; i < COUNT; i++ )); do
    if (( ATS[i] <= current_time && REM_BTS[i] > 0 ));then
      ready_indices+=("$i")
    fi
  done


  # CPU idle time
  if (( ${#ready_indices[@]} == 0 )); then
    next_arrival=-1ذ

    for (( i = 0; i < COUNT; i++ )); do

      if (( REM_BTS[i] > 0 )); then

        if (( next_arrival == -1 || ATS[i] < next_arrival )); then

          next_arrival=${ATS[i]}
        fi
      fi
    done

    TIMELINE+=("$current_time $next_arrival IDLE")
    current_time=$next_arrival
    continue
  fi


  selected=-1

  for idx in "${ready_indices[@]}";do

    if (( selected == -1 )); then
      selected=$idx
      continue
    fi

    # 1. Higher priority wins (smaller PRIO number = higher priority)
    if (( PRIOS[idx] < PRIOS[selected] )); then
      selected=$idx
    elif (( PRIOS[idx] == PRIOS[selected] )); then

      #2. Tie-breaker: SRTF (smaller remaining brust time wins)
      if (( REM_BTS[idx] < REM_BTS[selected] )); then
        selected=$idx

      elif (( REM_BTS[idx] == REM_BTS[selected] )); then

        # Optional deterministic tie-breaker: earlier arrival time, then index
        if (( ATS[idx] < ATS[selected] )); then
          selected=$idx
        fi
      fi
    fi
  done
  
  next_time=$(( current_time + 1 ))
  TIMELINE+=("$current_time $next_time ${PIDs[selected]}")

  REM_BTS[selected]=$(( REM_BTS[selected] - 1 ))
  current_time=$next_time

  if (( REM_BTS[selected] == 0 )); then
    completed=$(( completed + 1 ))
  fi

done


printf '%s\n' "${TIMELINE[@]}"
