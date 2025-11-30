#!/bin/bash

# Convert GeoTIFF to terrainRGB tiles (mbtiles and pmtiles)
# Usage: ./create-terrainrgb-tiles.sh [DATE] [START_HOUR] [END_HOUR]
# Example: ./create-terrainrgb-tiles.sh 2025-11-29 0 23

# Check if arguments are provided
if [ $# -lt 3 ]; then
    echo "Usage: $0 DATE START_HOUR END_HOUR"
    echo "Example: $0 2025-11-29 0 23"
    exit 1
fi

DATE="$1"
START_HOUR="$2"
END_HOUR="$3"

# Format date for filename (YYYYMMDD)
DATE_FILENAME=$(echo "$DATE" | sed 's/-//g')

# Create output directories
mkdir -p tif_3857
mkdir -p tif_3857_terrainrgb
mkdir -p terrainrgb

echo "Creating terrainRGB tiles..."
echo "Date: $DATE"
echo "Hour range: $START_HOUR - $END_HOUR"
echo ""

# Loop through each hour
for hour in $(seq $START_HOUR $END_HOUR); do
    # Format hour as 2-digit string
    HOUR_STR=$(printf "%02d" $hour)
    
    # Base filename
    BASE_NAME="pm2p5_${DATE_FILENAME}_t${HOUR_STR}"
    INPUT_FILE="tif_3857/${BASE_NAME}_ugm3_3857.tif"
    
    # Check if input file exists
    if [ ! -f "$INPUT_FILE" ]; then
        echo "Warning: Input file not found: $INPUT_FILE (skipping)"
        continue
    fi
    
    echo "Processing hour $HOUR_STR..."
    
    # Copy to working directory
    cp "$INPUT_FILE" "tif_3857/${BASE_NAME}_3857.tif"
    
    # Step 1: Remove NoData value
    echo "  Removing NoData value..."
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdal_edit.py -unsetnodata "tif_3857/${BASE_NAME}_3857.tif"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to unset NoData for hour $HOUR_STR"
        continue
    fi
    
    # Step 2: Create terrainRGB
    echo "  Creating terrainRGB..."
    docker run --rm -u "$(id -u)":"$(id -g)" -v $(pwd):/data helmi03/rio-rgbify -j 1 -b -10000 -i 0.1 \
        "tif_3857/${BASE_NAME}_3857.tif" "tif_3857_terrainrgb/${BASE_NAME}_3857_terrainrgb.tif"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to create terrainRGB for hour $HOUR_STR"
        continue
    fi
    
    # Step 3: Create raster tiles
    echo "  Creating raster tiles..."
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdal2tiles.py "tif_3857_terrainrgb/${BASE_NAME}_3857_terrainrgb.tif" "tif_3857_terrainrgb/${BASE_NAME}_3857_terrainrgb" -z 0-4 --resampling=near --xyz
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to create raster tiles for hour $HOUR_STR"
        continue
    fi
    
    # Step 4: Create mbtiles
    echo "  Creating mbtiles..."
    mb-util --image_format=png "tif_3857_terrainrgb/${BASE_NAME}_3857_terrainrgb/" "terrainrgb/${BASE_NAME}_3857_terrainrgb.mbtiles"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to create mbtiles for hour $HOUR_STR"
        continue
    fi
    
    # Clean up tile directory
    rm -rf "tif_3857_terrainrgb/${BASE_NAME}_3857_terrainrgb/"
    
    # Step 5: Convert to pmtiles
    echo "  Converting to pmtiles..."
    pmtiles convert "terrainrgb/${BASE_NAME}_3857_terrainrgb.mbtiles" "terrainrgb/${BASE_NAME}_3857_terrainrgb.pmtiles"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to convert to pmtiles for hour $HOUR_STR"
        continue
    fi
    
    # Clean up mbtiles
    rm -f "terrainrgb/${BASE_NAME}_3857_terrainrgb.mbtiles"
    
    echo "  Created: terrainrgb/${BASE_NAME}_3857_terrainrgb.pmtiles"
done

echo ""
echo "Tile creation completed!"
echo "Output files: terrainrgb/pm2p5_${DATE_FILENAME}_t*_3857_terrainrgb.pmtiles"
