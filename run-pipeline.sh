#!/bin/bash

# PM2.5 Data Pipeline - Download, Convert, and Create Tiles
# Usage: ./run-pipeline.sh [DATE] [START_HOUR] [END_HOUR]
# Example: ./run-pipeline.sh 2025-11-29 0 23

set -e  # Exit on error

# Default values
DATE="${1:-$(date -d 'yesterday' +%Y-%m-%d)}"
START_HOUR="${2:-0}"
END_HOUR="${3:-23}"

echo "=========================================="
echo "PM2.5 Data Processing Pipeline"
echo "=========================================="
echo "Date: $DATE"
echo "Hour range: $START_HOUR - $END_HOUR"
echo ""

# Step 1: Download NetCDF data
echo "=========================================="
echo "Step 1/3: Downloading PM2.5 data..."
echo "=========================================="
./01_download.sh "$DATE" "$START_HOUR" "$END_HOUR"

if [ $? -ne 0 ]; then
    echo "Error: Download failed!"
    exit 1
fi

echo ""

# Step 2: Convert to GeoTIFF
echo "=========================================="
echo "Step 2/3: Converting to GeoTIFF..."
echo "=========================================="
./02_convert-to-geotiff.sh "$DATE" "$START_HOUR" "$END_HOUR"

if [ $? -ne 0 ]; then
    echo "Error: GeoTIFF conversion failed!"
    exit 1
fi

echo ""

# Step 3: Create terrainRGB tiles
echo "=========================================="
echo "Step 3/3: Creating terrainRGB tiles..."
echo "=========================================="
./03_create-terrainrgb-tiles.sh "$DATE" "$START_HOUR" "$END_HOUR"

if [ $? -ne 0 ]; then
    echo "Error: Tile creation failed!"
    exit 1
fi

echo ""
echo "=========================================="
echo "Pipeline completed successfully!"
echo "=========================================="
echo "Output files:"
echo "  - NetCDF: cams_forecast_$(echo $DATE | sed 's/-//g').nc"
echo "  - GeoTIFF: tif_3857/pm2p5_$(echo $DATE | sed 's/-//g')_t*_ugm3_3857.tif"
echo "  - Tiles: terrainrgb/pm2p5_$(echo $DATE | sed 's/-//g')_t*_3857_terrainrgb.pmtiles"
echo "=========================================="
