#!/bin/bash

# Convert NetCDF PM2.5 data to Web Mercator GeoTIFF
# Usage: ./convert-to-geotiff.sh [DATE] [START_HOUR] [END_HOUR]
# Example: ./convert-to-geotiff.sh 2025-11-29 0 23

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

# Input NetCDF file
NC_FILE="cams_forecast_${DATE_FILENAME}.nc"

# Check if NetCDF file exists
if [ ! -f "$NC_FILE" ]; then
    echo "Error: NetCDF file not found: $NC_FILE"
    exit 1
fi

# Create output directories
mkdir -p tif
mkdir -p tif_3857

echo "Converting PM2.5 data to GeoTIFF..."
echo "Date: $DATE"
echo "Hour range: $START_HOUR - $END_HOUR"
echo "Input file: $NC_FILE"
echo ""

# Loop through each hour
for hour in $(seq $START_HOUR $END_HOUR); do
    # Format hour as 2-digit string
    HOUR_STR=$(printf "%02d" $hour)
    
    # Calculate band number (1-indexed)
    BAND=$((hour - START_HOUR + 1))
    
    echo "Processing hour $HOUR_STR (band $BAND)..."
    
    # Base filename
    BASE_FILE="tif/pm2p5_${DATE_FILENAME}_t${HOUR_STR}"
    
    # Step 1: Extract band from NetCDF to GeoTIFF
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdal_translate \
            "NETCDF:${NC_FILE}:pm2p5" \
            -b $BAND \
            -of GTiff \
            "${BASE_FILE}.tif"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to extract band $BAND for hour $HOUR_STR"
        continue
    fi
    
    # Step 2: Convert to μg/m³ (multiply by 1e9)
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdal_calc.py \
            -A "${BASE_FILE}.tif" \
            --A_band=1 \
            --calc="A*1e9" \
            --NoDataValue=-9999 \
            --type=Float32 \
            --outfile="${BASE_FILE}_ugm3.tif" \
            --quiet
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to convert to μg/m³ for hour $HOUR_STR"
        continue
    fi
    
    # Step 3: Recenter to -180..180 longitude range
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdalwarp -overwrite -s_srs EPSG:4326 -t_srs EPSG:4326 \
            -te -180 -90 180 90 -r bilinear -dstnodata -9999 \
            -multi -wo SOURCE_EXTRA=1 \
            "${BASE_FILE}_ugm3.tif" "${BASE_FILE}_ugm3_lon180.tif"
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to recenter to -180..180 for hour $HOUR_STR"
        continue
    fi
    
    # Step 4: Reproject to Web Mercator (EPSG:3857)
    docker run --rm -u "$(id -u)":"$(id -g)" -v "$PWD":/work -w /work ghcr.io/osgeo/gdal:alpine-normal-latest \
        gdalwarp \
            -t_srs EPSG:3857 \
            -s_srs EPSG:4326 \
            -r bilinear \
            -of GTiff \
            "${BASE_FILE}_ugm3_lon180.tif" \
            "tif_3857/pm2p5_${DATE_FILENAME}_t${HOUR_STR}_ugm3_3857.tif" \
            -q
    
    if [ $? -ne 0 ]; then
        echo "Error: Failed to reproject to Web Mercator for hour $HOUR_STR"
        continue
    fi
    
    echo "  Created: tif_3857/pm2p5_${DATE_FILENAME}_t${HOUR_STR}_ugm3_3857.tif"
done

echo ""
echo "Conversion completed!"
echo "Output files: tif_3857/pm2p5_${DATE_FILENAME}_t*_ugm3_3857.tif"
