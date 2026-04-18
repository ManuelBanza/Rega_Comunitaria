import { Controller } from "@hotwired/stimulus";

/**
 * Address Search Controller
 *
 * Provides address search functionality using MapTiler Geocoding API with:
 * - Real-time autocomplete suggestions as user types
 * - Integration with existing map and geolocation controllers
 * - Automatic coordinate synchronization when address is selected
 * - Debounced API calls to avoid excessive requests
 * - Portuguese language preference for better local results
 * - Pure Tailwind CSS styling (no custom CSS)
 */

// Connects to data-controller="address-search"
export default class extends Controller {
  static targets = ["input", "suggestions", "selected"];
  static values = {
    apiKey: String,
    language: { type: String, default: "pt" },
    country: { type: String, default: "pt" },
    proximity: Array,
  };

  connect() {
    this.searchTimeout = null;
    this.currentQuery = "";
    this.isSelecting = false;
    this.selectedIndex = -1;
    this.suggestions = [];
    this.isUpdatingFromReverseGeocode = false;

    // Bind keyboard navigation
    this.boundHandleKeydown = this.handleKeydown.bind(this);
    this.inputTarget.addEventListener("keydown", this.boundHandleKeydown);

    // Hide suggestions when clicking outside
    this.boundHandleClickOutside = this.handleClickOutside.bind(this);
    document.addEventListener("click", this.boundHandleClickOutside);

    // Initialize proximity if not provided
    if (!this.hasProximityValue) {
      this.proximityValue = [-9.133, 38.724]; // Default to Lisbon center
    }

    // Initialize suggestions dropdown state with Tailwind classes
    if (this.hasSuggestionsTarget) {
      this.suggestionsTarget.classList.add("hidden", "scale-y-0", "opacity-0");
    }
  }

  disconnect() {
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }

    this.inputTarget.removeEventListener("keydown", this.boundHandleKeydown);
    document.removeEventListener("click", this.boundHandleClickOutside);
  }

  // Handle input changes with debouncing
  search(event) {
    // Skip search if we're updating from reverse geocoding
    if (this.isUpdatingFromReverseGeocode) {
      return;
    }

    const query = event.target.value.trim();
    this.currentQuery = query;

    // Clear existing timeout
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }

    // Hide suggestions if query is too short
    if (query.length < 2) {
      this.hideSuggestions();
      return;
    }

    // Debounce API calls
    this.searchTimeout = setTimeout(() => {
      // Double-check flag in case it was set during debounce
      if (
        query === this.currentQuery &&
        !this.isSelecting &&
        !this.isUpdatingFromReverseGeocode
      ) {
        this.performSearch(query);
      }
    }, 300);
  }

  // Perform geocoding search
  async performSearch(query) {
    if (!this.hasApiKeyValue) {
      return;
    }

    try {
      const url = this.buildSearchUrl(query);
      const response = await fetch(url);

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const data = await response.json();
      this.displaySuggestions(data.features || []);
    } catch (error) {
      this.hideSuggestions();
    }
  }

  // Build search URL with parameters
  buildSearchUrl(query) {
    const params = new URLSearchParams({
      key: this.apiKeyValue,
      language: this.languageValue,
      country: this.countryValue,
      limit: "5",
      types: "address,poi,locality",
    });

    // Add proximity bias if available
    if (this.hasProximityValue && this.proximityValue.length === 2) {
      params.append("proximity", this.proximityValue.join(","));
    }

    return `https://api.maptiler.com/geocoding/${encodeURIComponent(query)}.json?${params}`;
  }

  // Display autocomplete suggestions with Tailwind classes
  displaySuggestions(features) {
    if (!this.hasSuggestionsTarget || features.length === 0) {
      this.hideSuggestions();
      return;
    }

    this.suggestions = features;
    this.selectedIndex = -1;

    const suggestionsHtml = features
      .map((feature, index) => {
        const name = feature.place_name || feature.text || "";
        const context = this.getAddressContext(feature);

        return `
          <div class="cursor-pointer px-4 py-2 hover:bg-gray-100 border-b border-gray-200 last:border-b-0 transition-colors duration-150"
               data-index="${index}"
               data-action="click->address-search#selectSuggestion">
            <div class="font-medium text-gray-900">${this.escapeHtml(name)}</div>
            ${context ? `<div class="text-sm text-gray-600">${this.escapeHtml(context)}</div>` : ""}
          </div>
        `;
      })
      .join("");

    this.suggestionsTarget.innerHTML = suggestionsHtml;
    this.suggestionsTarget.classList.remove("hidden");
    // Force reflow before adding transition classes
    this.suggestionsTarget.offsetHeight;
    this.suggestionsTarget.classList.remove("scale-y-0", "opacity-0");
    this.suggestionsTarget.classList.add("scale-y-100", "opacity-100");
  }

  // Hide suggestions dropdown with Tailwind transitions
  hideSuggestions() {
    if (this.hasSuggestionsTarget) {
      this.suggestionsTarget.classList.remove("scale-y-100", "opacity-100");
      this.suggestionsTarget.classList.add("scale-y-0", "opacity-0");
      // Hide after transition completes
      setTimeout(() => {
        this.suggestionsTarget.classList.add("hidden");
        this.suggestionsTarget.innerHTML = "";
      }, 150);
    }
    this.suggestions = [];
    this.selectedIndex = -1;
  }

  // Handle suggestion selection
  selectSuggestion(event) {
    const index = parseInt(event.currentTarget.dataset.index);
    this.selectSuggestionByIndex(index);
  }

  // Select suggestion by index
  selectSuggestionByIndex(index) {
    if (index < 0 || index >= this.suggestions.length) return;

    const feature = this.suggestions[index];
    this.isSelecting = true;

    // Update input field
    this.inputTarget.value = feature.place_name || feature.text || "";

    // Update selected address display if target exists
    if (this.hasSelectedTarget) {
      this.selectedTarget.textContent =
        feature.place_name || feature.text || "";
      this.selectedTarget.classList.remove("hidden");
    }

    // Hide suggestions
    this.hideSuggestions();

    // Extract coordinates
    const coordinates = feature.geometry?.coordinates;
    if (coordinates && coordinates.length === 2) {
      // Dispatch event for other controllers to handle
      this.dispatch("addressSelected", {
        detail: {
          address: feature.place_name || feature.text || "",
          coordinates: coordinates, // [lng, lat]
          place: feature,
          source: "address-search",
        },
      });
    }

    this.isSelecting = false;
  }

  // Handle keyboard navigation
  handleKeydown(event) {
    if (!this.hasSuggestionsTarget || this.suggestions.length === 0) return;

    switch (event.key) {
      case "ArrowDown":
        event.preventDefault();
        this.selectedIndex = Math.min(
          this.selectedIndex + 1,
          this.suggestions.length - 1,
        );
        this.highlightSuggestion();
        break;

      case "ArrowUp":
        event.preventDefault();
        this.selectedIndex = Math.max(this.selectedIndex - 1, 0);
        this.highlightSuggestion();
        break;

      case "Enter":
        event.preventDefault();
        if (this.selectedIndex >= 0) {
          this.selectSuggestionByIndex(this.selectedIndex);
        }
        break;

      case "Escape":
        this.hideSuggestions();
        break;
    }
  }

  // Highlight selected suggestion with Tailwind classes
  highlightSuggestion() {
    const suggestions =
      this.suggestionsTarget.querySelectorAll("div[data-index]");

    suggestions.forEach((suggestion, index) => {
      if (index === this.selectedIndex) {
        suggestion.classList.add("bg-indigo-50", "text-indigo-600");
        suggestion.classList.remove("hover:bg-gray-100");
      } else {
        suggestion.classList.remove("bg-indigo-50", "text-indigo-600");
        suggestion.classList.add("hover:bg-gray-100");
      }
    });
  }

  // Handle clicks outside component
  handleClickOutside(event) {
    if (!this.element.contains(event.target)) {
      this.hideSuggestions();
    }
  }

  // Clear search and selection
  clear() {
    this.inputTarget.value = "";
    this.hideSuggestions();

    if (this.hasSelectedTarget) {
      this.selectedTarget.classList.add("hidden");
    }

    // Dispatch clear event
    this.dispatch("addressCleared", {
      detail: { source: "address-search" },
    });
  }

  // Get contextual address information
  getAddressContext(feature) {
    const context = feature.context || [];
    const relevantTypes = ["locality", "place", "region", "country"];

    const contextParts = context
      .filter((ctx) => relevantTypes.includes(ctx.id?.split(".")[0]))
      .map((ctx) => ctx.text)
      .slice(0, 2); // Limit to 2 context items

    return contextParts.join(", ");
  }

  // Escape HTML to prevent XSS
  escapeHtml(text) {
    const div = document.createElement("div");
    div.textContent = text;
    return div.innerHTML;
  }

  // Update proximity for better search results
  updateProximity(coordinates) {
    if (coordinates && coordinates.length === 2) {
      this.proximityValue = coordinates;
    }
  }

  // Reverse geocoding: look up address from coordinates
  async reverseGeocode(latitude, longitude) {
    if (!this.hasApiKeyValue) {
      return null;
    }

    try {
      const params = new URLSearchParams({
        key: this.apiKeyValue,
        language: this.languageValue,
      });

      const url = `https://api.maptiler.com/geocoding/${longitude},${latitude}.json?${params}`;

      const response = await fetch(url);

      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }

      const data = await response.json();

      if (data.features && data.features.length > 0) {
        const topResult = data.features[0];
        const address = topResult.place_name || topResult.text || "";

        return {
          address: address,
          feature: topResult,
        };
      }

      return null;
    } catch (error) {
      return null;
    }
  }

  // Update address field from coordinates without triggering search
  async updateAddressFromCoordinates(latitude, longitude) {
    const result = await this.reverseGeocode(latitude, longitude);

    if (result && result.address) {
      // Set flag to prevent search from being triggered
      this.isUpdatingFromReverseGeocode = true;

      // Update input value directly without using setAddress
      this.inputTarget.value = result.address;

      // Update selected address display if target exists
      if (this.hasSelectedTarget) {
        this.selectedTarget.textContent = result.address;
        this.selectedTarget.classList.remove("hidden");
      }

      // Hide suggestions
      this.hideSuggestions();

      // Reset flag after debounce timeout has passed (300ms) plus some buffer
      setTimeout(() => {
        this.isUpdatingFromReverseGeocode = false;
      }, 400);

      return true;
    }

    return false;
  }
}
