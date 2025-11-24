import React, { useState, useEffect } from 'react';
import { useAuth } from '../context/AuthContext';
import '../styles.css';

export default function Events() {
  const auth = useAuth();
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  // Filter states
  const [filters, setFilters] = useState({
    device_id: '',
    category: '',
    sub_category: '',
    limit: 50,
    offset: 0,
  });

  const [pagination, setPagination] = useState({
    total: 0,
    count: 0,
    offset: 0,
    limit: 50,
  });

  // Fetch events from API
  const fetchEvents = async (appliedFilters) => {
    setLoading(true);
    setError(null);
    try {
      const params = new URLSearchParams();
      
      if (appliedFilters.device_id) params.append('device_id', appliedFilters.device_id);
      if (appliedFilters.category) params.append('category', appliedFilters.category);
      if (appliedFilters.sub_category) params.append('sub_category', appliedFilters.sub_category);
      params.append('limit', appliedFilters.limit);
      params.append('offset', appliedFilters.offset);

      const response = await auth.fetchWithAuth(`http://localhost:8000/api/v1/dashboard/events?${params}`);

      if (!response.ok) {
        const errorData = await response.json().catch(() => ({}));
        throw new Error(errorData.detail || `API error: ${response.status}`);
      }

      const data = await response.json();
      setEvents(data.events || []);
      setPagination({
        total: data.total,
        count: data.count,
        offset: data.offset,
        limit: data.limit,
      });
    } catch (err) {
      setError(err.message);
      console.error('Error fetching events:', err);
    } finally {
      setLoading(false);
    }
  };

  // Initial load
  useEffect(() => {
    fetchEvents(filters);
  }, []);

  // Handle filter changes
  const handleFilterChange = (e) => {
    const { name, value } = e.target;
    setFilters(prev => ({
      ...prev,
      [name]: value,
      offset: 0, // Reset pagination on filter change
    }));
  };

  // Apply filters
  const handleApplyFilters = () => {
    fetchEvents(filters);
  };

  // Clear filters
  const handleClearFilters = () => {
    const clearedFilters = {
      device_id: '',
      category: '',
      sub_category: '',
      limit: 50,
      offset: 0,
    };
    setFilters(clearedFilters);
    fetchEvents(clearedFilters);
  };

  // Pagination handlers
  const handleNextPage = () => {
    const newOffset = filters.offset + filters.limit;
    if (newOffset < pagination.total) {
      const newFilters = { ...filters, offset: newOffset };
      setFilters(newFilters);
      fetchEvents(newFilters);
    }
  };

  const handlePrevPage = () => {
    const newOffset = Math.max(0, filters.offset - filters.limit);
    const newFilters = { ...filters, offset: newOffset };
    setFilters(newFilters);
    fetchEvents(newFilters);
  };

  // Get badge color based on category
  const getCategoryBadgeColor = (category) => {
    return category === 'driver' ? '#FF6B6B' : '#4ECDC4';
  };

  // Get sub_category display name
  const getSubCategoryLabel = (category, subCategory) => {
    const labels = {
      drowsiness: '😴 Drowsiness',
      emotions: '😢 Emotions',
      distraction: '📱 Distraction',
      driving: '🚗 Driving',
      accident: '💥 Accident',
      vehicles: '🚙 Vehicles',
    };
    return labels[subCategory] || subCategory;
  };

  const subCategoryOptions = {
    driver: ['drowsiness', 'emotions', 'distraction', 'driving'],
    environment: ['accident', 'vehicles'],
  };

  return (
    <div style={{ padding: '20px' }}>
      <h1 style={{ color: '#1e90ff', marginBottom: '20px' }}>📊 Events</h1>

      {/* Filters Section */}
      <div
        style={{
          backgroundColor: '#f5f5f5',
          padding: '20px',
          borderRadius: '8px',
          marginBottom: '20px',
          border: '1px solid #ddd',
        }}
      >
        <h3 style={{ marginTop: 0, color: '#333' }}>🔍 Filters</h3>

        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
            gap: '15px',
            marginBottom: '15px',
          }}
        >
          {/* Device ID Filter */}
          <div>
            <label style={{ display: 'block', marginBottom: '5px', fontWeight: 'bold' }}>
              Device ID
            </label>
            <input
              type="text"
              name="device_id"
              value={filters.device_id}
              onChange={handleFilterChange}
              placeholder="e.g., device_001"
              style={{
                width: '100%',
                padding: '8px',
                border: '1px solid #ccc',
                borderRadius: '4px',
                boxSizing: 'border-box',
              }}
            />
          </div>

          {/* Category Filter */}
          <div>
            <label style={{ display: 'block', marginBottom: '5px', fontWeight: 'bold' }}>
              Category
            </label>
            <select
              name="category"
              value={filters.category}
              onChange={handleFilterChange}
              style={{
                width: '100%',
                padding: '8px',
                border: '1px solid #ccc',
                borderRadius: '4px',
                boxSizing: 'border-box',
              }}
            >
              <option value="">All Categories</option>
              <option value="driver">Driver</option>
              <option value="environment">Environment</option>
            </select>
          </div>

          {/* Sub Category Filter */}
          <div>
            <label style={{ display: 'block', marginBottom: '5px', fontWeight: 'bold' }}>
              Sub Category
            </label>
            <select
              name="sub_category"
              value={filters.sub_category}
              onChange={handleFilterChange}
              disabled={!filters.category}
              style={{
                width: '100%',
                padding: '8px',
                border: '1px solid #ccc',
                borderRadius: '4px',
                boxSizing: 'border-box',
                opacity: filters.category ? 1 : 0.5,
              }}
            >
              <option value="">All Sub Categories</option>
              {filters.category &&
                subCategoryOptions[filters.category]?.map(sc => (
                  <option key={sc} value={sc}>
                    {getSubCategoryLabel(filters.category, sc)}
                  </option>
                ))}
            </select>
          </div>

          {/* Limit Filter */}
          <div>
            <label style={{ display: 'block', marginBottom: '5px', fontWeight: 'bold' }}>
              Results per page
            </label>
            <select
              name="limit"
              value={filters.limit}
              onChange={handleFilterChange}
              style={{
                width: '100%',
                padding: '8px',
                border: '1px solid #ccc',
                borderRadius: '4px',
                boxSizing: 'border-box',
              }}
            >
              <option value="10">10</option>
              <option value="25">25</option>
              <option value="50">50</option>
              <option value="100">100</option>
            </select>
          </div>
        </div>

        {/* Filter Buttons */}
        <div style={{ display: 'flex', gap: '10px' }}>
          <button
            onClick={handleApplyFilters}
            style={{
              padding: '10px 20px',
              backgroundColor: '#1e90ff',
              color: 'white',
              border: 'none',
              borderRadius: '4px',
              cursor: 'pointer',
              fontWeight: 'bold',
            }}
          >
            🔍 Apply Filters
          </button>
          <button
            onClick={handleClearFilters}
            style={{
              padding: '10px 20px',
              backgroundColor: '#999',
              color: 'white',
              border: 'none',
              borderRadius: '4px',
              cursor: 'pointer',
              fontWeight: 'bold',
            }}
          >
            ✕ Clear Filters
          </button>
        </div>
      </div>

      {/* Error Message */}
      {error && (
        <div
          style={{
            backgroundColor: '#fee',
            color: '#c33',
            padding: '15px',
            borderRadius: '4px',
            marginBottom: '20px',
            border: '1px solid #fcc',
          }}
        >
          ❌ Error: {error}
        </div>
      )}

      {/* Loading Indicator */}
      {loading && (
        <div style={{ textAlign: 'center', padding: '40px' }}>
          <p>⏳ Loading events...</p>
        </div>
      )}

      {/* Events Table */}
      {!loading && events.length > 0 && (
        <div style={{ overflowX: 'auto', marginBottom: '20px' }}>
          <table
            style={{
              width: '100%',
              borderCollapse: 'collapse',
              backgroundColor: 'white',
              boxShadow: '0 2px 8px rgba(0,0,0,0.1)',
            }}
          >
            <thead>
              <tr style={{ backgroundColor: '#f0f0f0', borderBottom: '2px solid #ddd' }}>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Timestamp
                </th>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Category
                </th>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Sub Category
                </th>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Device ID
                </th>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Location
                </th>
                <th style={{ padding: '12px', textAlign: 'left', fontWeight: 'bold' }}>
                  Geohash
                </th>
              </tr>
            </thead>
            <tbody>
              {events.map((event, idx) => (
                <tr
                  key={event.id}
                  style={{
                    borderBottom: '1px solid #eee',
                    backgroundColor: idx % 2 === 0 ? '#fafafa' : 'white',
                  }}
                >
                  <td style={{ padding: '12px', fontSize: '14px' }}>
                    {new Date(event.timestamp).toLocaleString()}
                  </td>
                  <td style={{ padding: '12px' }}>
                    <span
                      style={{
                        display: 'inline-block',
                        padding: '4px 12px',
                        backgroundColor: getCategoryBadgeColor(event.category),
                        color: 'white',
                        borderRadius: '12px',
                        fontWeight: 'bold',
                        fontSize: '13px',
                      }}
                    >
                      {event.category}
                    </span>
                  </td>
                  <td style={{ padding: '12px', fontSize: '14px' }}>
                    {getSubCategoryLabel(event.category, event.sub_category)}
                  </td>
                  <td style={{ padding: '12px', fontSize: '14px', fontFamily: 'monospace' }}>
                    {event.device_id}
                  </td>
                  <td style={{ padding: '12px', fontSize: '13px' }}>
                    📍 {event.latitude?.toFixed(4)}, {event.longitude?.toFixed(4)}
                  </td>
                  <td style={{ padding: '12px', fontSize: '12px', fontFamily: 'monospace' }}>
                    {event.geohash}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {/* No Events Message */}
      {!loading && events.length === 0 && !error && (
        <div
          style={{
            backgroundColor: '#f0f0f0',
            padding: '40px',
            textAlign: 'center',
            borderRadius: '8px',
            color: '#999',
          }}
        >
          <p style={{ fontSize: '16px' }}>📭 No events found matching the selected filters.</p>
        </div>
      )}

      {/* Pagination Info and Controls */}
      {!loading && events.length > 0 && (
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            padding: '15px',
            backgroundColor: '#f5f5f5',
            borderRadius: '4px',
            border: '1px solid #ddd',
          }}
        >
          <span style={{ fontSize: '14px', color: '#666' }}>
            Showing {filters.offset + 1}-{Math.min(filters.offset + pagination.count, pagination.total)} of{' '}
            {pagination.total} events
          </span>

          <div style={{ display: 'flex', gap: '10px' }}>
            <button
              onClick={handlePrevPage}
              disabled={filters.offset === 0}
              style={{
                padding: '8px 16px',
                backgroundColor: filters.offset === 0 ? '#ccc' : '#1e90ff',
                color: 'white',
                border: 'none',
                borderRadius: '4px',
                cursor: filters.offset === 0 ? 'not-allowed' : 'pointer',
                fontWeight: 'bold',
              }}
            >
              ← Previous
            </button>
            <button
              onClick={handleNextPage}
              disabled={filters.offset + filters.limit >= pagination.total}
              style={{
                padding: '8px 16px',
                backgroundColor:
                  filters.offset + filters.limit >= pagination.total ? '#ccc' : '#1e90ff',
                color: 'white',
                border: 'none',
                borderRadius: '4px',
                cursor: filters.offset + filters.limit >= pagination.total ? 'not-allowed' : 'pointer',
                fontWeight: 'bold',
              }}
            >
              Next →
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
