#!/bin/bash

# Colors
NC="\033[0m"
BOLD="\033[1m"
CYAN="\033[0;36m"
GREEN="\033[0;32m"
YELLOW="\033[1;33m"
RED="\033[0;31m"
WHITE="\033[1;37m"

if [ $# -ne 1 ]; then
  echo -e "${RED}Usage:${NC} sudo $0 /dev/nvmeXn1"
  exit 1
fi

DEVICE="$1"

# Root check
if [[ $EUID -ne 0 ]]; then
  echo -e "${RED}⚠️  Error:${NC} This script must be run as root."
  exit 1
fi

# Check smartctl
if ! command -v smartctl &> /dev/null; then
  echo -e "${RED}Error:${NC} smartctl not found. Please install smartmontools."
  exit 1
fi

# Check device
if [ ! -b "$DEVICE" ]; then
  echo -e "${RED}Error:${NC} Device $DEVICE does not exist."
  exit 1
fi

# Run smartctl and capture output
SMART_OUT=$(smartctl -a "$DEVICE")

# Parse general info
MODEL=$(echo "$SMART_OUT" | grep 'Model Number' | cut -d: -f2- | xargs)
SERIAL=$(echo "$SMART_OUT" | grep 'Serial Number' | cut -d: -f2- | xargs)
CAPACITY=$(echo "$SMART_OUT" | grep 'Total NVM Capacity' | cut -d: -f2- | sed 's/\[//;s/\]//' | xargs)

OVERALL_HEALTH=$(echo "$SMART_OUT" | grep -m1 'SMART overall-health' | awk -F: '{print $2}' | xargs)
TEMP1=$(echo "$SMART_OUT" | grep 'Temperature Sensor 1' | awk -F: '{print $2}' | xargs)
TEMP2=$(echo "$SMART_OUT" | grep 'Temperature Sensor 2' | awk -F: '{print $2}' | xargs)
PERCENT_USED=$(echo "$SMART_OUT" | grep 'Percentage Used' | awk -F: '{print $2}' | xargs)
POH=$(echo "$SMART_OUT" | grep 'Power On Hours' | awk -F: '{print $2}' | xargs)
POWER_CYCLES=$(echo "$SMART_OUT" | grep 'Power Cycles' | awk -F: '{print $2}' | xargs)
UNSAFE_SHUTDOWNS=$(echo "$SMART_OUT" | grep 'Unsafe Shutdowns' | awk -F: '{print $2}' | xargs)
MEDIA_ERRORS=$(echo "$SMART_OUT" | grep 'Media and Data Integrity Errors' | awk -F: '{print $2}' | xargs)
DATA_READ=$(echo "$SMART_OUT" | grep 'Data Units Read' | cut -d: -f2- | xargs)
DATA_WRITTEN=$(echo "$SMART_OUT" | grep 'Data Units Written' | cut -d: -f2- | xargs)

echo -e "${WHITE}=== NVMe SMART Summary for $DEVICE ===${NC}"
echo
echo -e "${CYAN}Model:${NC} ${BOLD}${MODEL:-Unknown}${NC}"
echo -e "${CYAN}Serial Number:${NC} ${SERIAL:-Unknown}"
echo -e "${CYAN}Capacity:${NC} ${CAPACITY:-Unknown}"
echo

if [[ "$OVERALL_HEALTH" == *"PASSED"* ]]; then
  HEALTH_COLOR=$GREEN
else
  HEALTH_COLOR=$RED
fi

echo -e "${CYAN}SMART Overall Health:${NC} ${HEALTH_COLOR}${OVERALL_HEALTH:-Unavailable}${NC}"
echo -e "${CYAN}Temperature Sensors:${NC} Sensor 1: ${TEMP1:-N/A}  |  Sensor 2: ${TEMP2:-N/A}"
echo -e "${CYAN}Percentage Used:${NC} ${PERCENT_USED:-N/A}"

# Colorize warnings on wear
if [[ "$PERCENT_USED" =~ ^[0-9]+$ ]]; then
  if [ "$PERCENT_USED" -ge 90 ]; then
    echo -e "${RED}⚠️  WARNING: SSD wear at ${PERCENT_USED}% - replacement recommended soon!${NC}"
  elif [ "$PERCENT_USED" -ge 50 ]; then
    echo -e "${YELLOW}⚠️  NOTICE: SSD wear at ${PERCENT_USED}% - consider planning replacement.${NC}"
  else
    echo -e "${GREEN}SSD wear is within healthy range.${NC}"
  fi
fi

echo
echo -e "${CYAN}Power On Hours:${NC} ${POH:-N/A} hours"
echo -e "${CYAN}Power Cycles:${NC} ${POWER_CYCLES:-N/A}"
echo -e "${CYAN}Unsafe Shutdowns:${NC} ${UNSAFE_SHUTDOWNS:-N/A}"
echo -e "${CYAN}Media/Data Errors:${NC} ${MEDIA_ERRORS:-N/A}"
echo
echo -e "${CYAN}Data Read:${NC} ${DATA_READ:-N/A}"
echo -e "${CYAN}Data Written:${NC} ${DATA_WRITTEN:-N/A}"

