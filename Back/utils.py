"""
Geohash utility for location-based event routing.
"""

def geohash(latitude: float, longitude: float, precision: int = 6) -> str:
    """
    Calculate geohash for a given latitude and longitude.
    
    Args:
        latitude: GPS latitude (-90 to 90)
        longitude: GPS longitude (-180 to 180)
        precision: Geohash length (default 6, ~1.2 km accuracy)
    
    Returns:
        Geohash string
    """
    base32 = "0123456789bcdefghjkmnpqrstuvwxyz"
    
    lat_range = [-90.0, 90.0]
    lon_range = [-180.0, 180.0]
    
    geohash_str = ""
    bits = 0
    bit = 0
    ch = 0
    
    while len(geohash_str) < precision:
        if bits % 2 == 0:
            # Longitude
            mid = (lon_range[0] + lon_range[1]) / 2
            if longitude >= mid:
                ch |= (1 << (4 - bit))
                lon_range[0] = mid
            else:
                lon_range[1] = mid
        else:
            # Latitude
            mid = (lat_range[0] + lat_range[1]) / 2
            if latitude >= mid:
                ch |= (1 << (4 - bit))
                lat_range[0] = mid
            else:
                lat_range[1] = mid
        
        bits += 1
        bit += 1
        
        if bit == 5:
            geohash_str += base32[ch]
            bit = 0
            ch = 0
    
    return geohash_str
