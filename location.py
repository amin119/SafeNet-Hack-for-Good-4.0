import requests
from typing import Optional, Dict, Any

# This service is free and requires NO API KEY for basic IP geolocation lookup.
FREE_GEO_API = "https://ipapi.co/json/"

def get_approximate_coordinates() -> Optional[Dict[str, float]]:
    """
    Fetches approximate coordinates (latitude/Y and longitude/X) based on 
    the device's public IP address using a free, keyless service.
    """
    print("-> Attempting keyless IP geolocation lookup...")
    
    try:
        # Fetch the JSON data from the free service
        response = requests.get(FREE_GEO_API, timeout=5)
        response.raise_for_status() # Check for bad status codes
        data = response.json()
        
        # Extract the coordinates
        latitude = data.get('latitude')
        longitude = data.get('longitude')
        
        if latitude is not None and longitude is not None:
            return {
                "latitude_Y": float(latitude),
                "longitude_X": float(longitude),
                "city": data.get('city', 'N/A'),
                "region": data.get('region', 'N/A')
            }
        
        print(f"Error: Could not find coordinates in API response: {data}")
        return None

    except requests.exceptions.RequestException as e:
        print(f"Failed to connect to the geolocation service. Error: {e}")
        return None
    except ValueError:
        print("Failed to parse response as JSON.")
        return None

if __name__ == "__main__":
    # Ensure you have the 'requests' library: pip install requests
    
    location = get_approximate_coordinates()
    
    print("\n" + "="*50)
    if location:
        print("✅ Location Data Found (Approximate - Based on IP)")
        print("-" * 50)
        print(f"Latitude (Y): {location['latitude_Y']}")
        print(f"Longitude (X): {location['longitude_X']}")
        print(f"City/Region: {location['city']}, {location['region']}")
    else:
        print("❌ Location Data Not Found.")
    print("="*50)