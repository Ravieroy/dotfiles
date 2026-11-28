#!/bin/bash

# Colors
NC="\033[0m"            # No Color / Reset
BOLD="\033[1m"
CYAN="\033[0;36m"
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
WHITE="\033[1;37m"

if [ $# -ne 1 ]; then
  echo -e "${RED}Usage:${NC} sudo $0 /dev/sdX"
  exit 1
fi

DEVICE="$1"

# Root check
if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}⚠️  Error:${NC} This script must be run as root."
  exit 1
fi

# Check dependencies
if ! command -v smartctl &> /dev/null; then
  echo -e "${RED}Error:${NC} smartctl not found. Please install smartmontools."
  exit 1
fi

# Check device
if [ ! -b "$DEVICE" ]; then
  echo -e "${RED}Error:${NC} Device $DEVICE does not exist."
  exit 1
fi

# Run smartctl
SMART_OUT=$(smartctl -a "$DEVICE")

# Parse info
DEVICE_MODEL=$(echo "$SMART_OUT" | grep 'Device Model' | cut -d: -f2- | xargs)
SERIAL=$(echo "$SMART_OUT" | grep 'Serial Number' | cut -d: -f2- | xargs)
CAPACITY=$(echo "$SMART_OUT" | grep 'User Capacity' | cut -d: -f2- | sed 's/\[//;s/\]//' | xargs)
ROTATION=$(echo "$SMART_OUT" | grep 'Rotation Rate' | cut -d: -f2- | xargs)
FORMFACTOR=$(echo "$SMART_OUT" | grep 'Form Factor' | cut -d: -f2- | xargs)
SATAVERSION=$(echo "$SMART_OUT" | grep 'SATA Version is' | cut -d: -f2- | xargs)

OVERALL_HEALTH=$(echo "$SMART_OUT" | grep -m1 'SMART overall-health' | awk -F: '{print $2}' | xargs)
REALLOCATED=$(echo "$SMART_OUT" | awk '/Reallocated_Sector_Ct/ {print $10}')
PENDING=$(echo "$SMART_OUT" | awk '/Current_Pending_Sector/ {print $10}')
UNCORRECTABLE=$(echo "$SMART_OUT" | awk '/Offline_Uncorrectable/ {print $10}')
POH=$(echo "$SMART_OUT" | awk '/Power_On_Hours/ {print $10}')
TEMP=$(echo "$SMART_OUT" | awk '/Temperature_Celsius/ {print $10}')

echo -e "${WHITE}=== SMART Summary for $DEVICE ===${NC}"
echo
echo -e "${CYAN}Device Model:${NC} ${BOLD}${DEVICE_MODEL:-Unknown}${NC}"
echo -e "${CYAN}Serial Number:${NC} ${DEVICE_MODEL:-Unknown}"
echo -e "${CYAN}Capacity:${NC} ${CAPACITY:-Unknown}"
echo -e "${CYAN}Rotation Rate:${NC} ${ROTATION:-Unknown}"
echo -e "${CYAN}Form Factor:${NC} ${FORMFACTOR:-Unknown}"
echo -e "${CYAN}SATA Version:${NC} ${SATAVERSION:-Unknown}"
echo

# Health color: green if PASSED, red otherwise
if [[ "$OVERALL_HEALTH" == *"PASSED"* ]]; then
  HEALTH_COLOR=$GREEN
else
  HEALTH_COLOR=$RED
fi

echo -e "${CYAN}SMART Overall Health:${NC} ${HEALTH_COLOR}${OVERALL_HEALTH:-Unavailable}${NC}"
echo -e "${CYAN}Power On Hours:${NC} ${POH:-N/A}"
echo -e "${CYAN}Temperature:${NC} ${TEMP:-N/A} °C"

# Colorize reallocated, pending, uncorrectable
[[ "$REALLOCATED" -eq 0 ]] && R_COLOR=$GREEN || R_COLOR=$RED
[[ "$PENDING" -eq 0 ]] && P_COLOR=$GREEN || P_COLOR=$YELLOW
[[ "$UNCORRECTABLE" -eq 0 ]] && U_COLOR=$GREEN || U_COLOR=$RED

echo -e "${CYAN}Reallocated Sectors:${NC} ${R_COLOR}${REALLOCATED:-N/A}${NC}"
echo -e "${CYAN}Current Pending Sectors:${NC} ${P_COLOR}${PENDING:-N/A}${NC}"
echo -e "${CYAN}Offline Uncorrectable:${NC} ${U_COLOR}${UNCORRECTABLE:-N/A}${NC}"
