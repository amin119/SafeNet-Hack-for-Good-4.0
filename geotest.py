import pygeohash as pgh

# Base32 characters used in geohash (note: excludes a, i, l, o)
BASE32 = "0123456789bcdefghjkmnpqrstuvwxyz"

def get_9_subscription_topics_by_pattern(current_geohash):
    """
    Get the 3x3 grid using the pattern of geohash neighbors.
    The key insight: neighbors share the same prefix and only differ in the last few characters.
    """
    
    # For precision 6, we can think of it as a grid system
    # The pattern is more predictable than calculating each neighbor individually
    
    # Let's break down the current geohash
    print(f"Analyzing geohash pattern: {current_geohash}")
    
    # Get the fundamental neighbors using the library (we'll still use this as reference)
    left = pgh.get_adjacent(current_geohash, 'left')
    right = pgh.get_adjacent(current_geohash, 'right')
    top = pgh.get_adjacent(current_geohash, 'top')
    bottom = pgh.get_adjacent(current_geohash, 'bottom')
    
    # Now build the 3x3 grid using these fundamental directions
    grid = [
        pgh.get_adjacent(left, 'top'),    # top-left
        pgh.get_adjacent(current_geohash, 'top'),     # top-center
        pgh.get_adjacent(right, 'top'),   # top-right
        left,                             # left
        current_geohash,                  # center
        right,                            # right
        pgh.get_adjacent(left, 'bottom'), # bottom-left
        pgh.get_adjacent(current_geohash, 'bottom'),  # bottom-center
        pgh.get_adjacent(right, 'bottom') # bottom-right
    ]
    
    return [f"/events/{h}" for h in grid]

def analyze_geohash_pattern(geohash):
    """Analyze the pattern of a geohash to understand its structure"""
    print(f"\nAnalyzing: {geohash}")
    
    # Get neighbors in all directions
    directions = {
        'left': pgh.get_adjacent(geohash, 'left'),
        'right': pgh.get_adjacent(geohash, 'right'),
        'top': pgh.get_adjacent(geohash, 'top'),
        'bottom': pgh.get_adjacent(geohash, 'bottom'),
        'top-left': pgh.get_adjacent(pgh.get_adjacent(geohash, 'left'), 'top'),
        'top-right': pgh.get_adjacent(pgh.get_adjacent(geohash, 'right'), 'top'),
        'bottom-left': pgh.get_adjacent(pgh.get_adjacent(geohash, 'left'), 'bottom'),
        'bottom-right': pgh.get_adjacent(pgh.get_adjacent(geohash, 'right'), 'bottom')
    }
    
    print("Neighbors:")
    for direction, neighbor in directions.items():
        # Find where they differ
        diff_index = -1
        for i, (c1, c2) in enumerate(zip(geohash, neighbor)):
            if c1 != c2:
                diff_index = i
                break
        
        if diff_index >= 0:
            prefix = geohash[:diff_index]
            changed_from = geohash[diff_index]
            changed_to = neighbor[diff_index]
            suffix = geohash[diff_index+1:]
            
            print(f"  {direction:12}: {neighbor} (diff at pos {diff_index+1}: '{changed_from}'→'{changed_to}', prefix: '{prefix}')")
        else:
            print(f"  {direction:12}: {neighbor} (identical)")
    
    return directions

# --- Even smarter: understand that geohashes form a predictable grid ---
def get_geohash_grid_center(geohash):
    """Get the 3x3 grid around a geohash using minimal calculations"""
    # Only need 4 fundamental directions, then combine them
    left = pgh.get_adjacent(geohash, 'left')
    right = pgh.get_adjacent(geohash, 'right')
    
    grid = [
        pgh.get_adjacent(left, 'top'), pgh.get_adjacent(geohash, 'top'), pgh.get_adjacent(right, 'top'),
        left, geohash, right,
        pgh.get_adjacent(left, 'bottom'), pgh.get_adjacent(geohash, 'bottom'), pgh.get_adjacent(right, 'bottom')
    ]
    
    return grid

# --- Execution ---
TUNIS_LAT = 36.8015
TUNIS_LON = 10.1795

current_hash = pgh.encode(TUNIS_LAT, TUNIS_LON, precision=6)

print(f"Current Geohash: {current_hash}")
print("=" * 50)

# First, let's understand the pattern
neighbors = analyze_geohash_pattern(current_hash)

print("\n" + "=" * 50)
print("BUILDING THE 3x3 GRID:")
print("=" * 50)

# Build the grid using the pattern understanding
grid = get_geohash_grid_center(current_hash)

print("\nFinal 3x3 Grid:")
positions = ["Top-Left", "Top-Center", "Top-Right", 
             "Left", "Center", "Right", 
             "Bottom-Left", "Bottom-Center", "Bottom-Right"]

for i, (pos, gh) in enumerate(zip(positions, grid)):
    marker = " ← YOU" if pos == "Center" else ""
    print(f"  {pos:12}: {gh}{marker}")

print(f"\nMQTT Topics to Subscribe:")
for i, gh in enumerate(grid):
    print(f"  /events/{gh}")

print(f"\nTotal topics: {len(grid)}")