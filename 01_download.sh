#!/bin/bash

# Download PM2.5 data from CAMS
# Usage: ./download.sh [DATE] [START_HOUR] [END_HOUR]
# Example: ./download.sh 2025-11-29 0 23

# Default values
DATE="${1:-$(date -d 'yesterday' +%Y-%m-%d)}"
START_HOUR="${2:-0}"
END_HOUR="${3:-23}"

echo "Downloading PM2.5 data..."
echo "Date: $DATE"
echo "Hour range: $START_HOUR - $END_HOUR"
echo ""

# Run the Python script
python3 download-pm2p5.py --date "$DATE" --start-hour "$START_HOUR" --end-hour "$END_HOUR"

# Check if download was successful
if [ $? -eq 0 ]; then
    echo ""
    echo "Download completed successfully!"
else
    echo ""
    echo "Error: Download failed!"
    exit 1
fi
