import { Controller } from "@hotwired/stimulus";
import maplibregl from "maplibre-gl";

/**
 * MapLibre GL JS Base Controller
 *
 * This controller creates a basic interactive map using MapLibre GL JS with:
 * - MapTiler Positron style tiles (or fallback demo tiles)
 * - Arroios freguesia boundary display
 * - Navigation and scale controls
 * - Public methods for extending functionality
 *
 * Data attributes:
 * - data-maplibre-center-value: [lng, lat] array for map center
 * - data-maplibre-zoom-value: initial zoom level
 * - data-maplibre-pitch-value: initial pitch
 * - data-maplibre-bearing-value: initial bearing
 * - data-maplibre-style-value: custom map style URL
 * - data-maplibre-map-tiler-key-value: MapTiler API key
 * - data-maplibre-geojson-url-value: custom GeoJSON URL for boundary
 */

// Connects to data-controller="maplibre"
export default class extends Controller {
  static targets = ["map"];
  static values = {
    apiKey: String,
    style: String,
    center: Array,
    zoom: Number,
    pitch: Number,
    bearing: Number,
    geojsonUrl: String,
    mapTilerKey: String,
  };

  connect() {
    this.initializeMap();
  }

  disconnect() {
    if (this.map) {
      this.map.remove();
    }
  }

  initializeMap() {
    // Set default values if not provided
    let style;
    if (this.hasStyleValue) {
      style = this.styleValue;
    } else if (this.hasMapTilerKeyValue) {
      style = `https://api.maptiler.com/maps/positron/style.json?key=${this.mapTilerKeyValue}`;
    } else {
      // Fallback to free demo tiles
      style = "https://demotiles.maplibre.org/style.json";
    }
    const center = this.hasCenterValue ? this.centerValue : [-9.133, 38.724];
    const zoom = this.hasZoomValue ? this.zoomValue : 13;
    const pitch = this.hasPitchValue ? this.pitchValue : 0;
    const bearing = this.hasBearingValue ? this.bearingValue : 0;

    this.map = new maplibregl.Map({
      container: this.mapTarget,
      style: style,
      center: center,
      zoom: zoom,
      pitch: pitch,
      bearing: bearing,
    });

    // Add navigation controls
    this.map.addControl(new maplibregl.NavigationControl());

    // Add scale control
    this.map.addControl(new maplibregl.ScaleControl());

    // Load GeoJSON data when map is loaded
    this.map.on("load", () => {
      this.loadArroiosBoundary();
      this.hideLoading();
      this.dispatch("loaded", { detail: { map: this.map } });
    });

    // Store reference to map instance for external access
    this.element.mapInstance = this.map;
  }

  // Load Arroios boundary GeoJSON
  async loadArroiosBoundary() {
    try {
      const geojsonUrl = this.hasGeojsonUrlValue
        ? this.geojsonUrlValue
        : "/geojson/arroios.geojson";
      const response = await fetch(geojsonUrl);
      const geojsonData = await response.json();

      // Add the GeoJSON source
      this.map.addSource("arroios-boundary", {
        type: "geojson",
        data: geojsonData,
      });

      // Add a layer for the boundary outline only
      this.map.addLayer({
        id: "arroios-boundary-line",
        type: "line",
        source: "arroios-boundary",
        paint: {
          "line-color": "#1E40AF",
          "line-width": 2,
          "line-opacity": 0.8,
        },
      });

      // Fit the map to the boundary
      if (geojsonData.features && geojsonData.features.length > 0) {
        const coordinates = geojsonData.features[0].geometry.coordinates[0];
        const bounds = coordinates.reduce(
          (bounds, coord) => {
            return bounds.extend(coord);
          },
          new maplibregl.LngLatBounds(coordinates[0], coordinates[0]),
        );

        this.map.fitBounds(bounds, { padding: 50 });
      }
    } catch (error) {
      console.error("Error loading Arroios boundary:", error);
    }
  }

  // Hide loading indicator
  hideLoading() {
    const loading = document.getElementById("map-loading");
    if (loading) {
      loading.style.display = "none";
    }
  }

  // Public method to get map instance
  getMap() {
    return this.map;
  }

  // Public method to fly to a location
  flyTo(longitude, latitude, zoom = 12) {
    if (this.map) {
      this.map.flyTo({
        center: [longitude, latitude],
        zoom: zoom,
        essential: true,
      });
    }
  }

  // Public method to add a marker
  addMarker(longitude, latitude, options = {}) {
    if (this.map) {
      const marker = new maplibregl.Marker(options)
        .setLngLat([longitude, latitude])
        .addTo(this.map);

      return marker;
    }
    return null;
  }

  // Public method to add a popup
  addPopup(longitude, latitude, content, options = {}) {
    if (this.map) {
      const popup = new maplibregl.Popup(options)
        .setLngLat([longitude, latitude])
        .setHTML(content)
        .addTo(this.map);

      return popup;
    }
    return null;
  }

  // Public method to fit bounds to given coordinates
  fitBounds(bounds, options = {}) {
    if (this.map && bounds) {
      this.map.fitBounds(bounds, {
        padding: 20,
        ...options,
      });
    }
  }
}
