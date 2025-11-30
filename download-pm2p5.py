#!/usr/bin/env python3
import cdsapi
import argparse
from datetime import datetime

def main():
    parser = argparse.ArgumentParser(description='Download PM2.5 data from CAMS')
    parser.add_argument('--date', type=str, required=True,
                        help='Date in YYYY-MM-DD format (e.g., 2025-11-29)')
    parser.add_argument('--start-hour', type=int, default=0,
                        help='Start hour for leadtime (0-23, default: 0)')
    parser.add_argument('--end-hour', type=int, default=23,
                        help='End hour for leadtime (0-23, default: 23)')
    args = parser.parse_args()

    # Validate date format
    try:
        date_obj = datetime.strptime(args.date, '%Y-%m-%d')
        date_str = date_obj.strftime('%Y-%m-%d')
        date_filename = date_obj.strftime('%Y%m%d')
    except ValueError:
        print("Error: Invalid date format. Use YYYY-MM-DD (e.g., 2025-11-29)")
        return

    # Validate hour range
    if not (0 <= args.start_hour <= 23) or not (0 <= args.end_hour <= 23):
        print("Error: Hours must be between 0 and 23")
        return
    if args.start_hour > args.end_hour:
        print("Error: Start hour must be less than or equal to end hour")
        return

    c = cdsapi.Client()

    dataset = "cams-global-atmospheric-composition-forecasts"

    # Generate leadtime_hour list based on start and end hour
    leadtime_hours = [str(h) for h in range(args.start_hour, args.end_hour + 1)]

    req = {
        "date": f"{date_str}/{date_str}",
        "time": "00:00",
        "type": "forecast",
        "leadtime_hour": leadtime_hours,
        "variable": [
            "particulate_matter_2.5um",
        ],
        "format": "netcdf",
    }

    out_fname = f"cams_forecast_{date_filename}.nc"
    c.retrieve(dataset, req, out_fname)
    print("Downloaded:", out_fname)

if __name__ == "__main__":
    main()
