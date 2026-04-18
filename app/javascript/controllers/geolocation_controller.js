import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="geolocation"
export default class extends Controller {
  static targets = [
    "latitude",
    "longitude",
    "status",
    "button",
    "coordinates",
    "manualLatitude",
    "manualLongitude",
  ];
  static values = {
    auto: { type: Boolean, default: false },
    timeout: { type: Number, default: 10000 },
    maximumAge: { type: Number, default: 300000 },
  };

  connect() {
    this.checkGeolocationSupport();
    if (this.autoValue && this.isSupported) {
      this.getCurrentLocation();
    }
  }

  checkGeolocationSupport() {
    this.isSupported = "geolocation" in navigator;

    if (!this.isSupported) {
      this.showError("Geolocalização não é suportada pelo seu navegador");
      this.disableButton();
    }
  }

  getCurrentLocation() {
    if (!this.isSupported) return;

    this.showLoading();
    this.disableButton();

    const options = {
      enableHighAccuracy: true,
      timeout: this.timeoutValue,
      maximumAge: this.maximumAgeValue,
    };

    navigator.geolocation.getCurrentPosition(
      (position) => this.onLocationSuccess(position),
      (error) => this.onLocationError(error),
      options,
    );
  }

  onLocationSuccess(position) {
    const { latitude, longitude } = position.coords;
    const accuracy = position.coords.accuracy;

    // Update hidden form fields
    this.latitudeTarget.value = latitude.toFixed(6);
    this.longitudeTarget.value = longitude.toFixed(6);

    // Update display if coordinates target exists
    if (this.hasCoordinatesTarget) {
      this.coordinatesTarget.textContent = `${latitude.toFixed(6)}, ${longitude.toFixed(6)}`;
    }

    // Show success message
    // this.showSuccess(`Localização obtida (precisão: ${Math.round(accuracy)}m)`);
    this.showSuccess("");
    this.enableButton();

    // Dispatch custom event for other controllers to listen to
    this.dispatch("located", {
      detail: {
        latitude,
        longitude,
        accuracy,
        timestamp: position.timestamp,
      },
    });
  }

  onLocationError(error) {
    let message = "Erro ao obter localização";

    switch (error.code) {
      case error.PERMISSION_DENIED:
        message = "Permissão para acessar localização foi negada";
        break;
      case error.POSITION_UNAVAILABLE:
        message = "Informações de localização não estão disponíveis";
        break;
      case error.TIMEOUT:
        message = "Tempo limite para obter localização foi excedido";
        break;
    }

    this.showError(message);
    this.enableButton();

    // Dispatch error event
    this.dispatch("error", {
      detail: {
        error: error.code,
        message: message,
      },
    });
  }

  // Action to manually trigger location request
  requestLocation() {
    this.getCurrentLocation();
  }

  // Clear the current location
  clearLocation() {
    if (this.hasLatitudeTarget) this.latitudeTarget.value = "";
    if (this.hasLongitudeTarget) this.longitudeTarget.value = "";
    if (this.hasCoordinatesTarget) this.coordinatesTarget.textContent = "";

    this.clearStatus();
    this.enableButton();

    // Dispatch cleared event
    this.dispatch("cleared");
  }

  // Handle manual coordinate input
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
        // Update hidden form fields
        this.latitudeTarget.value = lat.toFixed(6);
        this.longitudeTarget.value = lng.toFixed(6);

        // Update display
        if (this.hasCoordinatesTarget) {
          this.coordinatesTarget.textContent = `${lat.toFixed(6)}, ${lng.toFixed(6)}`;
        }

        this.showSuccess("Coordenadas definidas manualmente");

        // Dispatch manual location event
        this.dispatch("located", {
          detail: {
            latitude: lat,
            longitude: lng,
            accuracy: null,
            manual: true,
            timestamp: Date.now(),
          },
        });
      } else if (
        this.manualLatitudeTarget.value !== "" ||
        this.manualLongitudeTarget.value !== ""
      ) {
        // Show error for invalid coordinates
        this.showError(
          "Coordenadas inválidas (Lat: -90 a 90, Lng: -180 a 180)",
        );
      } else {
        // Clear if both fields are empty
        this.clearLocation();
      }
    }
  }

  showLoading() {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div class="flex items-center text-blue-600 text-sm">
          <svg class="animate-spin -ml-1 mr-2 h-4 w-4" fill="none" viewBox="0 0 24 24">
            <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
            <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
          </svg>
        </div>
      `;
      this.statusTarget.className = "ml-2";
    }
  }

  showSuccess(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div class="flex items-center text-green-600 text-sm">
          <svg class="mr-2 h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
            <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd" />
          </svg>
          ${message}
        </div>
      `;
      this.statusTarget.className = "ml-2";
    }
  }

  showError(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div class="flex items-center text-red-600 text-sm">
          <svg class="mr-2 h-4 w-4" fill="currentColor" viewBox="0 0 20 20">
            <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7 4a1 1 0 11-2 0 1 1 0 012 0zm-1-9a1 1 0 00-1 1v4a1 1 0 102 0V6a1 1 0 00-1-1z" clip-rule="evenodd" />
          </svg>
          ${message}
        </div>
      `;
      this.statusTarget.className = "mt-2";
    }
  }

  clearStatus() {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = "";
      this.statusTarget.className = "";
    }
  }

  enableButton() {
    if (this.hasButtonTarget) {
      this.buttonTarget.disabled = false;
      this.buttonTarget.classList.remove("opacity-50", "cursor-not-allowed");
    }
  }

  disableButton() {
    if (this.hasButtonTarget) {
      this.buttonTarget.disabled = true;
      this.buttonTarget.classList.add("opacity-50", "cursor-not-allowed");
    }
  }

  // Utility method to check if location is already set
  get hasLocation() {
    return (
      this.hasLatitudeTarget &&
      this.hasLongitudeTarget &&
      this.latitudeTarget.value !== "" &&
      this.longitudeTarget.value !== ""
    );
  }

  // Get current coordinates as object
  get currentCoordinates() {
    if (!this.hasLocation) return null;

    return {
      latitude: parseFloat(this.latitudeTarget.value),
      longitude: parseFloat(this.longitudeTarget.value),
    };
  }
}
