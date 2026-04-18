import { Controller } from "@hotwired/stimulus";
import maplibregl from "maplibre-gl";

// Store API key for reverse geocoding
let mapTilerApiKey = null;

/**
 * Map Form Controller
 *
 * This controller extends the base maplibre controller to add form-specific functionality:
 * - Interactive drag-and-drop marker for location selection
 * - Integration with existing latitude/longitude form fields
 * - Sync with geolocation controller functionality
 * - Visual feedback for coordinate updates
 *
 * Data attributes (inherits all from maplibre controller plus):
 * - data-map-form-initial-lat-value: initial latitude for marker
 * - data-map-form-initial-lng-value: initial longitude for marker
 */

// Connects to data-controller="maplibre map-form"
export default class extends Controller {
  static targets = [
    "latitude",
    "longitude",
    "coordinates",
    "status",
    "manualLatitude",
    "manualLongitude",
  ];
  static values = {
    initialLat: Number,
    initialLng: Number,
  };

  connect() {
    // Wait for the base maplibre controller to initialize
    this.element.addEventListener(
      "maplibre:loaded",
      this.handleMapLoaded.bind(this),
    );

    // If map is already loaded, initialize immediately
    if (this.element.mapInstance) {
      this.handleMapLoaded({ detail: { map: this.element.mapInstance } });
    }

    // Listen for geolocation events from geolocation controller
    this.element.addEventListener(
      "geolocation:located",
      this.handleGeolocationUpdate.bind(this),
    );
    this.element.addEventListener(
      "geolocation:cleared",
      this.handleGeolocationCleared.bind(this),
    );

    // Listen for address search events
    this.element.addEventListener(
      "address-search:addressSelected",
      this.handleAddressSelected.bind(this),
    );
    this.element.addEventListener(
      "address-search:addressCleared",
      this.handleAddressCleared.bind(this),
    );

    // Listen for geometry mode changes from geometry_draw_controller
    this.boundHandleGeometryModeChanged =
      this.handleGeometryModeChanged.bind(this);
    this.element.addEventListener(
      "geometry-draw:modeChanged",
      this.boundHandleGeometryModeChanged,
    );
  }

  disconnect() {
    // Clean up marker before disconnecting
    if (this.marker) {
      this.marker.remove();
      this.marker = null;
    }

    this.element.removeEventListener(
      "maplibre:loaded",
      this.handleMapLoaded.bind(this),
    );
    this.element.removeEventListener(
      "geolocation:located",
      this.handleGeolocationUpdate.bind(this),
    );
    this.element.removeEventListener(
      "geolocation:cleared",
      this.handleGeolocationCleared.bind(this),
    );
    this.element.removeEventListener(
      "address-search:addressSelected",
      this.handleAddressSelected.bind(this),
    );
    this.element.removeEventListener(
      "address-search:addressCleared",
      this.handleAddressCleared.bind(this),
    );
    this.element.removeEventListener(
      "geometry-draw:modeChanged",
      this.boundHandleGeometryModeChanged,
    );
  }

  handleGeometryModeChanged(event) {
    if (event.detail.mode === "point") {
      if (this.marker) {
        this.marker.addTo(this.map);
      } else if (this.map) {
        this.initializeMarker();
      }
    } else {
      if (this.marker) {
        this.marker.remove();
      }
    }
  }

  handleMapLoaded(event) {
    this.map = event.detail.map;
    // Only place the pin marker if we're in point mode; geometry_draw_controller
    // handles the other modes and will call handleGeometryModeChanged to add
    // the marker if the user later switches to point mode.
    const geometryTypeField = this.element.querySelector(
      '[data-geometry-draw-target="geometryType"]',
    );
    const inPointMode = !geometryTypeField || geometryTypeField.value === "point";
    if (inPointMode) this.initializeMarker();
    this.setupMapInteractions();
  }

  // Initialize the draggable marker
  initializeMarker() {
    if (!this.map) return;

    // Remove existing marker if it exists (prevents duplicates)
    if (this.marker) {
      this.marker.remove();
      this.marker = null;
    }

    // Create marker element with custom styling
    const markerEl = document.createElement("div");
    markerEl.className = "map-form-marker";
    markerEl.style.cssText = `
      width: 30px;
      height: 30px;
      border-radius: 50%;
      background-color: #EF4444;
      border: 3px solid white;
      box-shadow: 0 2px 8px rgba(0,0,0,0.3);
      cursor: grab;
      position: relative;
    `;

    // Add center dot
    const centerDot = document.createElement("div");
    centerDot.style.cssText = `
      width: 6px;
      height: 6px;
      background-color: white;
      border-radius: 50%;
      position: absolute;
      top: 50%;
      left: 50%;
      transform: translate(-50%, -50%);
    `;
    markerEl.appendChild(centerDot);

    // Determine initial position
    let initialLngLat;
    if (this.hasInitialCoordinates()) {
      initialLngLat = [this.initialLngValue, this.initialLatValue];
    } else if (this.hasExistingCoordinates()) {
      const lat = parseFloat(this.latitudeTarget.value);
      const lng = parseFloat(this.longitudeTarget.value);
      initialLngLat = [lng, lat];
    } else {
      initialLngLat = this.map.getCenter().toArray();
    }

    // Create draggable marker
    this.marker = new maplibregl.Marker({
      element: markerEl,
      draggable: true,
    })
      .setLngLat(initialLngLat)
      .addTo(this.map);

    // Update coordinates when marker is dragged
    this.marker.on("dragend", () => {
      const lngLat = this.marker.getLngLat();
      this.updateCoordinates(lngLat.lat, lngLat.lng);
    });

    // Center map on marker if we have initial coordinates
    if (this.hasInitialCoordinates() || this.hasExistingCoordinates()) {
      this.map.setCenter(initialLngLat);
      // Zoom to a reasonable level for editing
      if (this.map.getZoom() < 15) {
        this.map.setZoom(15);
      }
    }

    // Update form fields with initial coordinates
    if (this.hasInitialCoordinates()) {
      this.updateCoordinates(this.initialLatValue, this.initialLngValue);
    } else if (this.hasExistingCoordinates()) {
      const lat = parseFloat(this.latitudeTarget.value);
      const lng = parseFloat(this.longitudeTarget.value);
      this.updateCoordinatesDisplay(lat, lng);
    }
  }

  // Set up map click interactions
  setupMapInteractions() {
    if (!this.map) return;

    // Allow clicking on map to move marker
    this.map.on("click", (e) => {
      // Don't move marker if clicking on controls
      if (e.originalEvent.target.closest(".maplibregl-ctrl")) {
        return;
      }

      const { lng, lat } = e.lngLat;
      if (this.marker) {
        this.marker.setLngLat([lng, lat]);
        this.updateCoordinates(lat, lng);
        this.animateMarker();
      }
    });

    // Change cursor when hovering over map
    this.map.on("mouseenter", () => {
      this.map.getCanvas().style.cursor = "crosshair";
    });

    this.map.on("mouseleave", () => {
      this.map.getCanvas().style.cursor = "";
    });
  }

  // Handle geolocation updates from geolocation controller
  handleGeolocationUpdate(event) {
    const { latitude, longitude } = event.detail;

    if (this.marker && latitude && longitude) {
      const newLngLat = [longitude, latitude];
      this.marker.setLngLat(newLngLat);

      // Use the base controller's flyTo method
      const maplibreController =
        this.application.getControllerForElementAndIdentifier(
          this.element,
          "maplibre",
        );
      if (maplibreController) {
        maplibreController.flyTo(
          longitude,
          latitude,
          Math.max(this.map.getZoom(), 15),
        );
      } else {
        // Fallback if base controller not available
        this.map.flyTo({
          center: newLngLat,
          zoom: Math.max(this.map.getZoom(), 15),
          essential: true,
        });
      }

      this.animateMarker();
      this.updateCoordinatesDisplay(latitude, longitude);

      // Trigger reverse geocoding to look up the address
      this.performReverseGeocoding(latitude, longitude);
    }
  }

  // Handle geolocation cleared
  handleGeolocationCleared() {
    if (this.marker) {
      // Move marker to map center
      const center = this.map.getCenter();
      this.marker.setLngLat(center);
      this.updateCoordinates(center.lat, center.lng);
    }
  }

  // Handle manual coordinate changes from input fields
  manualCoordinateChange() {
    if (this.hasManualLatitudeTarget && this.hasManualLongitudeTarget) {
      const lat = parseFloat(this.manualLatitudeTarget.value);
      const lng = parseFloat(this.manualLongitudeTarget.value);

      if (
        !isNaN(lat) &&
        !isNaN(lng) &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180
      ) {
        // Update marker position and center map
        if (this.marker) {
          const newLngLat = [lng, lat];
          this.marker.setLngLat(newLngLat);

          // Use the base controller's flyTo method
          const maplibreController =
            this.application.getControllerForElementAndIdentifier(
              this.element,
              "maplibre",
            );
          if (maplibreController) {
            maplibreController.flyTo(
              lng,
              lat,
              Math.max(this.map.getZoom(), 15),
            );
          } else {
            this.map.flyTo({
              center: newLngLat,
              zoom: Math.max(this.map.getZoom(), 15),
              essential: true,
            });
          }

          this.animateMarker();
        }

        // Update form fields and display
        this.updateCoordinates(lat, lng);

        this.showStatus(
          `Coordenadas definidas manualmente: ${lat.toFixed(6)}, ${lng.toFixed(6)}`,
          "success",
        );
      } else if (
        this.manualLatitudeTarget.value !== "" ||
        this.manualLongitudeTarget.value !== ""
      ) {
        // Show error for invalid coordinates
        this.showStatus(
          "Coordenadas inválidas (Lat: -90 a 90, Lng: -180 a 180)",
          "error",
        );
      }
    }
  }

  // Update form coordinates and display
  updateCoordinates(lat, lng) {
    // Update hidden form fields
    if (this.hasLatitudeTarget) {
      this.latitudeTarget.value = lat.toFixed(6);
    }
    if (this.hasLongitudeTarget) {
      this.longitudeTarget.value = lng.toFixed(6);
    }

    // Update manual coordinate inputs
    if (this.hasManualLatitudeTarget) {
      this.manualLatitudeTarget.value = lat.toFixed(6);
    }
    if (this.hasManualLongitudeTarget) {
      this.manualLongitudeTarget.value = lng.toFixed(6);
    }

    this.updateCoordinatesDisplay(lat, lng);

    // Status message removed - coordinates updated silently

    // Dispatch event for other controllers
    this.dispatch("coordinatesUpdated", {
      detail: { latitude: lat, longitude: lng, source: "map" },
    });

    // Perform reverse geocoding to look up address
    this.performReverseGeocoding(lat, lng);
  }

  // Perform reverse geocoding to look up address from coordinates
  performReverseGeocoding(lat, lng) {
    // Get API key from element data attributes
    const apiKey =
      this.element.dataset.addressSearchApiKeyValue ||
      this.element.dataset.maplibreMapTilerKeyValue;

    if (!apiKey) {
      return;
    }

    // Set the global API key if not already set
    if (!mapTilerApiKey) {
      mapTilerApiKey = apiKey;
    }

    this.reverseGeocodeCoordinates(lat, lng, apiKey);
  }

  // Perform reverse geocoding using MapTiler API
  async reverseGeocodeCoordinates(lat, lng, apiKey) {
    try {
      const params = new URLSearchParams({
        key: apiKey,
        language: "pt",
      });

      const url = `https://api.maptiler.com/geocoding/${lng},${lat}.json?${params}`;

      const response = await fetch(url);

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const data = await response.json();

      if (data.features && data.features.length > 0) {
        const address = data.features[0].place_name || "";
        this.updateAddressField(address);
      }
    } catch (error) {
      // Silently handle reverse geocoding errors
    }
  }

  // Update the address input field with the looked-up address
  updateAddressField(address) {
    // Find the address search input field
    const addressInput = this.element.querySelector(
      '[data-address-search-target="input"]',
    );

    if (addressInput) {
      addressInput.value = address;

      // Update selected address display if it exists
      const selectedDisplay = this.element.querySelector(
        '[data-address-search-target="selected"]',
      );
      if (selectedDisplay) {
        selectedDisplay.textContent = address;
        selectedDisplay.classList.remove("hidden");
      }

      // Hide suggestions if they exist
      const suggestionsDropdown = this.element.querySelector(
        '[data-address-search-target="suggestions"]',
      );
      if (suggestionsDropdown) {
        suggestionsDropdown.classList.add("hidden");
        suggestionsDropdown.classList.remove("scale-y-100", "opacity-100");
        suggestionsDropdown.classList.add("scale-y-0", "opacity-0");
      }

      // Update hidden address field for form submission
      const hiddenAddressField = this.element.querySelector(
        '[data-map-form-target="address"]',
      );
      if (hiddenAddressField) {
        hiddenAddressField.value = address;
      }
    }
  }

  // Update coordinates display only
  updateCoordinatesDisplay(lat, lng) {
    if (this.hasCoordinatesTarget) {
      this.coordinatesTarget.textContent = `${lat.toFixed(6)}, ${lng.toFixed(6)}`;
    }
  }

  // Show status message
  showStatus(message, type = "info") {
    if (!this.hasStatusTarget) return;

    let iconSvg = "";
    let colorClass = "";

    switch (type) {
      case "success":
        colorClass = "text-green-600";
        iconSvg = `
          <svg class="mr-2 h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
            <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd" />
          </svg>
        `;
        break;
      case "error":
        colorClass = "text-red-600";
        iconSvg = `
          <svg class="mr-2 h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
            <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd" />
          </svg>
        `;
        break;
      default:
        colorClass = "text-blue-600";
        iconSvg = `
          <svg class="mr-2 h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
            <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7-4a1 1 0 11-2 0 1 1 0 012 0zM9 9a1 1 0 000 2v3a1 1 0 001 1h1a1 1 0 100-2v-3a1 1 0 00-1-1H9z" clip-rule="evenodd" />
          </svg>
        `;
    }

    this.statusTarget.innerHTML = `
      <div class="flex items-center ${colorClass} text-sm">
        ${iconSvg}
        ${message}
      </div>
    `;
    this.statusTarget.className = "mt-2";

    // Clear status after 5 seconds
    setTimeout(() => {
      if (this.hasStatusTarget) {
        this.statusTarget.innerHTML = "";
        this.statusTarget.className = "";
      }
    }, 5000);
  }

  // Animate marker with a subtle bounce effect
  animateMarker() {
    if (!this.marker) return;

    const markerEl = this.marker.getElement();
    markerEl.style.transform += " scale(1.2)";
    markerEl.style.transition = "transform 0.2s ease-out";

    setTimeout(() => {
      markerEl.style.transform = markerEl.style.transform.replace(
        " scale(1.2)",
        "",
      );
      setTimeout(() => {
        markerEl.style.transition = "";
      }, 200);
    }, 200);
  }

  // Check if we have initial coordinates from values
  hasInitialCoordinates() {
    return (
      this.hasInitialLatValue &&
      this.hasInitialLngValue &&
      !isNaN(this.initialLatValue) &&
      !isNaN(this.initialLngValue)
    );
  }

  // Check if we have existing coordinates in form fields
  hasExistingCoordinates() {
    return (
      this.hasLatitudeTarget &&
      this.hasLongitudeTarget &&
      this.latitudeTarget.value !== "" &&
      this.longitudeTarget.value !== "" &&
      !isNaN(parseFloat(this.latitudeTarget.value)) &&
      !isNaN(parseFloat(this.longitudeTarget.value))
    );
  }

  // Public method to fly to a specific location
  flyToLocation(lng, lat, zoom = 15) {
    const maplibreController =
      this.application.getControllerForElementAndIdentifier(
        this.element,
        "maplibre",
      );
    if (maplibreController) {
      maplibreController.flyTo(lng, lat, zoom);
    }

    if (this.marker) {
      this.marker.setLngLat([lng, lat]);
      this.updateCoordinates(lat, lng);
      this.animateMarker();
    }
  }

  // Public method to get current map instance
  getMap() {
    return this.map;
  }

  // Public method to get current marker position
  getCurrentPosition() {
    if (this.marker) {
      const lngLat = this.marker.getLngLat();
      return {
        latitude: lngLat.lat,
        longitude: lngLat.lng,
      };
    }
    return null;
  }

  // Handle address selection from address search controller
  handleAddressSelected(event) {
    const { coordinates, address, source } = event.detail;

    if (coordinates && coordinates.length === 2) {
      const [lng, lat] = coordinates;

      // Update coordinates using existing method
      this.updateCoordinates(lat, lng, `Endereço selecionado: ${address}`);

      // Update marker position and fly to location
      if (this.map) {
        // Create marker if it doesn't exist
        if (!this.marker) {
          this.initializeMarker();
        }

        // Move marker to new position
        this.marker.setLngLat([lng, lat]);

        // Fly to the selected location with a nice animation
        this.map.flyTo({
          center: [lng, lat],
          zoom: Math.max(this.map.getZoom(), 16), // Ensure good zoom level
          essential: true, // This animation is considered essential with respect to prefers-reduced-motion
        });

        // Add visual feedback
        this.animateMarker();
      }

      // Update proximity for address search controller if available
      const addressSearchController =
        this.application.getControllerForElementAndIdentifier(
          this.element,
          "address-search",
        );
      if (
        addressSearchController &&
        typeof addressSearchController.updateProximity === "function"
      ) {
        addressSearchController.updateProximity(coordinates);
      }
    }
  }

  // Handle address search clear
  handleAddressCleared(event) {
    // Could optionally clear coordinates or show a message
    this.showStatus("Endereço removido", "info");
  }
}
