/* ngeohash-lite */
var ngeohash = (function() {
    var BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
    var NEIGHBORS = {
        right: { even: 'bc01fg45238967dejkmpqrstuvwxyz', odd: 'p0r21436x8zb9dcefjgh5k7uqwvyts' },
        left: { even: '238967debc01fg45yzuvwxjkmprstq', odd: '14365k7pubqwhxjrnt0y8zdrfszcveg' },
        top: { even: 'bc01fg45238967dejkmpqrstuvwxyz', odd: '238967debc01fg45yzuvwxjkmprstq' },
        bottom: { even: '238967debc01fg45yzuvwxjkmprstq', odd: 'bc01fg45238967dejkmpqrstuvwxyz' }
    };
    var BORDERS = {
        right: { even: 'bcfguvyz', odd: 'prxz' },
        left: { even: '0145hjnp', odd: '028b' },
        top: { even: 'prxz', odd: 'bcfguvyz' },
        bottom: { even: '028b', odd: '0145hjnp' }
    };

    function encode(latitude, longitude, precision) {
        var idx = 0; var bit = 0; var evenBit = true; var geohash = '';
        var latMin = -90; var latMax = 90; var lonMin = -180; var lonMax = 180;

        while (geohash.length < precision) {
            if (evenBit) {
                var lonMid = (lonMin + lonMax) / 2;
                if (longitude > lonMid) { idx = idx * 2 + 1; lonMin = lonMid; } 
                else { idx = idx * 2 + 0; lonMax = lonMid; }
            } else {
                var latMid = (latMin + latMax) / 2;
                if (latitude > latMid) { idx = idx * 2 + 1; latMin = latMid; } 
                else { idx = idx * 2 + 0; latMax = latMid; }
            }
            evenBit = !evenBit;
            if (++bit === 5) { geohash += BASE32[idx]; bit = 0; idx = 0; }
        }
        return geohash;
    }

    function adjustHash(hash, direction) {
        var lastChar = hash[hash.length - 1];
        var parentHash = hash.substring(0, hash.length - 1);
        var evenOddKey = (hash.length % 2 === 0) ? 'even' : 'odd';
        if (BORDERS[direction][evenOddKey].indexOf(lastChar) !== -1) {
            parentHash = adjustHash(parentHash, direction);
        }
        return parentHash + BASE32[NEIGHBORS[direction][evenOddKey].indexOf(lastChar)];
    }

    function neighbors(hash) {
        var n = adjustHash(hash, 'top');
        var s = adjustHash(hash, 'bottom');
        var e = adjustHash(hash, 'right');
        var w = adjustHash(hash, 'left');
        return [n, adjustHash(n, 'right'), e, adjustHash(s, 'right'), s, adjustHash(s, 'left'), w, adjustHash(n, 'left')];
    }

    return { encode: encode, neighbors: neighbors };
})();