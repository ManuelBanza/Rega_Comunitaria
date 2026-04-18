import { Controller } from "@hotwired/stimulus";
import maplibregl from "maplibre-gl";

/**
 * Points Map Controller
 *
 * This controller extends the basic map functionality to add points-specific features:
 * - Loads and displays Point model data as markers with theme/portfolio colors
 * - Supports hover effects and detailed popups for points
 * - Auto-fits bounds to show all points and content
 * - Includes filtering methods for themes and portfolios
 * - Manages detail panel interactions
 * - Handles legend display and updates
 *
 * Data attributes:
 * - All maplibre controller attributes plus:
 * - data-points-map-points-url-value: API endpoint for points data
 *
 * This controller requires a base map to be already initialized.
 */

// Connects to data-controller="points-map"
export default class extends Controller {
  static targets = [
    "detailPanel",
    "mapContainer",
    "legend",
    "legendToggle",
    "legendContent",
  ];
  static values = {
    pointsUrl: String,
    interventionTypeOperationalLabel: String,
    interventionTypePlanningLabel: String,
  };

  connect() {
    this.legendVisible = false;
    this.pointsData = [];
    this.themesData = [];
    this.portfoliosData = [];
    this.interventionTypesData = {};
    this.selectedThemes = new Set();
    this.selectedPortfolios = new Set();
    this.selectedInterventionTypes = new Set();
    this.portfolioThemes = new Map(); // Map portfolio ID to theme IDs
    this.resolvedStatusFilter = "unresolved"; // all, resolved, unresolved

    // Wait for the base map to be loaded
    this.element.addEventListener(
      "maplibre:loaded",
      this.handleMapLoaded.bind(this),
    );

    // Handle browser back/forward navigation
    this.boundHandlePopState = this.handlePopState.bind(this);
    window.addEventListener("popstate", this.boundHandlePopState);

    // If map is already loaded, initialize immediately
    if (this.element.mapInstance) {
      this.handleMapLoaded({ detail: { map: this.element.mapInstance } });
    }
  }

  disconnect() {
    // Clean up event listeners if needed
    this.element.removeEventListener(
      "maplibre:loaded",
      this.handleMapLoaded.bind(this),
    );
    window.removeEventListener("popstate", this.boundHandlePopState);
  }

  handleMapLoaded(event) {
    this.map = event.detail.map;
    this.loadPointsFromAPI();
  }

  // Check URL for point ID and open if present
  checkUrlForPoint() {
    const url = new URL(window.location.href);
    const pointId = url.searchParams.get("point");
    if (pointId) {
      const point = this.pointsData.find((p) => p.id.toString() === pointId);
      if (point) {
        this.openDetailPanel(point);
        // Center map on the point
        if (this.map) {
          this.map.flyTo({
            center: [point.longitude, point.latitude],
            zoom: 15,
          });
        }
      }
    }
  }

  // Update URL with point ID without reloading page
  updateUrlWithPoint(pointId) {
    const url = new URL(window.location.href);
    if (pointId) {
      url.searchParams.set("point", pointId);
    } else {
      url.searchParams.delete("point");
    }
    window.history.pushState({ pointId: pointId }, "", url);
  }

  // Handle browser back/forward navigation
  handlePopState(event) {
    const url = new URL(window.location.href);
    const pointId = url.searchParams.get("point");

    if (pointId) {
      const point = this.pointsData.find((p) => p.id.toString() === pointId);
      if (point) {
        this.openDetailPanelWithoutUrlUpdate(point);
        if (this.map) {
          this.map.flyTo({
            center: [point.longitude, point.latitude],
            zoom: 15,
          });
        }
      }
    } else {
      this.closeDetailPanelWithoutUrlUpdate();
    }
  }

  // Load points data from API
  async loadPointsFromAPI() {
    if (!this.hasPointsUrlValue) {
      console.warn("No points URL provided");
      return;
    }

    try {
      const response = await fetch(this.pointsUrlValue);
      const data = await response.json();

      this.pointsData = data.points || [];
      this.themesData = data.themes || [];
      this.portfoliosData = data.portfolios || [];
      this.interventionTypesData = data.intervention_types || {};

      // Build portfolio-theme relationships
      this.buildPortfolioThemeMap();

      // Initialize all themes and portfolios as selected
      this.selectedThemes = new Set(this.themesData.map((theme) => theme.id));
      this.selectedPortfolios = new Set(
        this.portfoliosData.map((portfolio) => portfolio.id),
      );

      const interventionTypes =
        Object.keys(this.interventionTypesData).length > 0
          ? Object.keys(this.interventionTypesData)
          : Array.from(
              new Set(
                this.pointsData
                  .map((point) => point.intervention_type)
                  .filter(Boolean),
              ),
            );
      this.selectedInterventionTypes = new Set(interventionTypes);

      this.loadPoints();
      this.updateLegendContent();
      this.fitMapToContent();

      // Check if URL has a point to open
      this.checkUrlForPoint();
    } catch (error) {
      console.error("Error loading points data:", error);
    }
  }

  // Load and display points on the map
  loadPoints() {
    if (!this.pointsData || !this.pointsData.length || !this.map) {
      return;
    }

    // Create a GeoJSON feature collection from points (supports mixed Point/Polygon geometry)
    const pointsGeoJSON = {
      type: "FeatureCollection",
      features: this.pointsData.map((point) => ({
        type: "Feature",
        geometry: point.geometry,
        properties: {
          id: point.id,
          title: point.title,
          description: point.description,
          theme_id: point.theme.id || null,
          theme_name: point.theme.name,
          theme_color: point.theme.color,
          portfolio_id: point.portfolio.id || null,
          portfolio_name: point.portfolio.name,
          portfolio_color: point.portfolio.color,
          intervention_type: point.intervention_type,
          photo_url: point.photo_url,
          photo_count: point.photo_count,
          resolved: point.resolved || false,
        },
      })),
    };

    // If source already exists (e.g. reloadPoints called), just update data
    if (this.map.getSource("points")) {
      this.map.getSource("points").setData(pointsGeoJSON);
      return;
    }

    this.map.addSource("points", {
      type: "geojson",
      data: pointsGeoJSON,
    });

    // Add points layer with theme color fill and portfolio color stroke (pin points only)
    this.map.addLayer({
      id: "points-layer",
      type: "circle",
      source: "points",
      filter: ["==", ["geometry-type"], "Point"],
      paint: {
        "circle-radius": [
          "interpolate",
          ["linear"],
          ["zoom"],
          8,
          4,
          12,
          7,
          16,
          11,
          20,
          16,
        ],
        "circle-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "circle-stroke-color": [
          "case",
          ["has", "portfolio_color"],
          ["get", "portfolio_color"],
          "#64748B",
        ],
        "circle-stroke-width": [
          "interpolate",
          ["linear"],
          ["zoom"],
          8,
          1.5,
          12,
          2.5,
          16,
          4,
        ],
        "circle-opacity": 0.9,
        "circle-stroke-opacity": 0.9,
      },
    });

    // Add hover effect layer
    this.map.addLayer({
      id: "points-hover",
      type: "circle",
      source: "points",
      paint: {
        "circle-radius": [
          "interpolate",
          ["linear"],
          ["zoom"],
          8,
          6,
          12,
          10,
          16,
          15,
          20,
          22,
        ],
        "circle-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "circle-stroke-color": [
          "case",
          ["has", "portfolio_color"],
          ["get", "portfolio_color"],
          "#64748B",
        ],
        "circle-opacity": 0.3,
        "circle-stroke-color": "#ffffff",
        "circle-stroke-width": 2,
        "circle-stroke-opacity": 0.8,
      },
      filter: ["all", ["==", ["geometry-type"], "Point"], ["==", ["get", "id"], ""]],
    });

    // Add polygon fill layer
    this.map.addLayer({
      id: "points-polygon-fill",
      type: "fill",
      source: "points",
      filter: ["==", ["geometry-type"], "Polygon"],
      paint: {
        "fill-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "fill-opacity": 0.35,
      },
    });

    // Add polygon outline layer
    this.map.addLayer({
      id: "points-polygon-outline",
      type: "line",
      source: "points",
      filter: ["==", ["geometry-type"], "Polygon"],
      paint: {
        "line-color": [
          "case",
          ["has", "portfolio_color"],
          ["get", "portfolio_color"],
          "#64748B",
        ],
        "line-width": 2,
        "line-opacity": 0.9,
      },
    });

    // Add polygon hover layer (hidden until hover)
    this.map.addLayer({
      id: "points-polygon-hover",
      type: "fill",
      source: "points",
      filter: ["all", ["==", ["geometry-type"], "Polygon"], ["==", ["get", "id"], ""]],
      paint: {
        "fill-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "fill-opacity": 0.6,
      },
    });

    // Add line layer
    this.map.addLayer({
      id: "points-line",
      type: "line",
      source: "points",
      filter: ["==", ["geometry-type"], "LineString"],
      paint: {
        "line-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "line-width": 4,
        "line-opacity": 0.9,
      },
    });

    // Add line hover layer (wider stroke on hover)
    this.map.addLayer({
      id: "points-line-hover",
      type: "line",
      source: "points",
      filter: ["all", ["==", ["geometry-type"], "LineString"], ["==", ["get", "id"], ""]],
      paint: {
        "line-color": [
          "case",
          ["has", "theme_color"],
          ["get", "theme_color"],
          "#3B82F6",
        ],
        "line-width": 8,
        "line-opacity": 0.6,
      },
    });

    // Add click event for polygon fill
    this.map.on("click", "points-polygon-fill", (e) => {
      const feature = e.features[0];
      this.openDetailPanel(feature.properties);
    });

    // Hover effects for polygons
    this.map.on("mouseenter", "points-polygon-fill", (e) => {
      this.map.getCanvas().style.cursor = "pointer";
      if (e.features.length > 0) {
        const pointId = e.features[0].properties.id;
        this.map.setFilter("points-polygon-hover", [
          "all",
          ["==", ["geometry-type"], "Polygon"],
          ["==", ["get", "id"], pointId],
        ]);
      }
    });

    this.map.on("mouseleave", "points-polygon-fill", () => {
      this.map.getCanvas().style.cursor = "";
      this.map.setFilter("points-polygon-hover", [
        "all",
        ["==", ["geometry-type"], "Polygon"],
        ["==", ["get", "id"], ""],
      ]);
    });

    // Click and hover handlers for lines
    this.map.on("click", "points-line", (e) => {
      this.openDetailPanel(e.features[0].properties);
    });

    this.map.on("mouseenter", "points-line", (e) => {
      this.map.getCanvas().style.cursor = "pointer";
      if (e.features.length > 0) {
        const pointId = e.features[0].properties.id;
        this.map.setFilter("points-line-hover", [
          "all",
          ["==", ["geometry-type"], "LineString"],
          ["==", ["get", "id"], pointId],
        ]);
      }
    });

    this.map.on("mouseleave", "points-line", () => {
      this.map.getCanvas().style.cursor = "";
      this.map.setFilter("points-line-hover", [
        "all",
        ["==", ["geometry-type"], "LineString"],
        ["==", ["get", "id"], ""],
      ]);
    });

    // Add click event for points
    this.map.on("click", "points-layer", (e) => {
      const feature = e.features[0];
      const props = feature.properties;
      this.openDetailPanel(props);
    });

    // Change cursor and show hover effect on mouseenter
    this.map.on("mouseenter", "points-layer", (e) => {
      this.map.getCanvas().style.cursor = "pointer";

      // Show hover effect for the hovered point
      if (e.features.length > 0) {
        const pointId = e.features[0].properties.id;
        this.map.setFilter("points-hover", ["==", ["get", "id"], pointId]);
      }
    });

    // Hide hover effect on mouseleave
    this.map.on("mouseleave", "points-layer", () => {
      this.map.getCanvas().style.cursor = "";
      this.map.setFilter("points-hover", ["==", ["get", "id"], ""]);
    });
  }

  // Open detail panel with point information via Turbo
  openDetailPanel(props) {
    // Update URL with point ID for sharing
    this.updateUrlWithPoint(props.id);
    this.openDetailPanelWithoutUrlUpdate(props);
  }

  // Open detail panel without updating URL (used for popstate handling)
  openDetailPanelWithoutUrlUpdate(props) {
    if (!this.hasDetailPanelTarget) return;

    // Load content via Turbo
    const overviewUrl = `/points/${props.id}/overview`;
    const turboFrame = document.getElementById("point-details");

    if (turboFrame) {
      turboFrame.src = overviewUrl;
    }

    this.detailPanelTarget.classList.remove("translate-x-full");

    // Hide legend when detail panel opens
    if (this.legendVisible) {
      this.toggleLegend();
    }

    // Adjust map container width to make room for panel
    if (this.hasMapContainerTarget) {
      this.mapContainerTarget.style.marginRight = "384px"; // 24rem (w-96)
    }

    // Trigger map resize after panel animation
    setTimeout(() => {
      if (this.map) {
        this.map.resize();
      }
    }, 300);
  }

  // Close detail panel
  closeDetailPanel() {
    // Remove point from URL
    this.updateUrlWithPoint(null);
    this.closeDetailPanelWithoutUrlUpdate();
  }

  // Close detail panel without updating URL (used for popstate handling)
  closeDetailPanelWithoutUrlUpdate() {
    if (!this.hasDetailPanelTarget) return;

    this.detailPanelTarget.classList.add("translate-x-full");

    // Reset map container width
    if (this.hasMapContainerTarget) {
      this.mapContainerTarget.style.marginRight = "0px";
    }

    // Trigger map resize after panel animation
    setTimeout(() => {
      if (this.map) {
        this.map.resize();
      }
    }, 300);
  }

  // Toggle legend visibility
  toggleLegend() {
    if (this.hasLegendTarget && this.hasLegendToggleTarget) {
      this.legendVisible = !this.legendVisible;

      if (this.legendVisible) {
        // Show legend
        this.legendTarget.classList.remove("-translate-x-full", "opacity-0");
        this.legendTarget.classList.add("translate-x-0", "opacity-100");
        this.legendToggleTarget.style.opacity = "0";
        this.legendToggleTarget.style.pointerEvents = "none";
      } else {
        // Hide legend
        this.legendTarget.classList.remove("translate-x-0", "opacity-100");
        this.legendTarget.classList.add("-translate-x-full", "opacity-0");
        this.legendToggleTarget.style.opacity = "1";
        this.legendToggleTarget.style.pointerEvents = "auto";
      }
    }
  }

  // Build portfolio-theme relationships
  buildPortfolioThemeMap() {
    this.portfolioThemes.clear();

    // Group themes by portfolio
    this.pointsData.forEach((point) => {
      const portfolioId = point.portfolio.id;
      const themeId = point.theme.id;

      if (!this.portfolioThemes.has(portfolioId)) {
        this.portfolioThemes.set(portfolioId, new Set());
      }
      this.portfolioThemes.get(portfolioId).add(themeId);
    });
  }

  // Update legend content with loaded data
  updateLegendContent() {
    if (!this.hasLegendContentTarget) return;

    // Resolved status filter section
    const resolvedStatusHtml = `
      <div class="mb-4 pb-3 border-b border-gray-200">
        <h4 class="text-xs font-semibold text-gray-700 mb-2">Estado</h4>
        <div class="space-y-1">
          <label class="flex items-center gap-2 text-xs cursor-pointer">
            <input
              type="radio"
              name="resolved-status"
              value="all"
              data-action="change->points-map#toggleResolvedFilter"
              ${this.resolvedStatusFilter === "all" ? "checked" : ""}
              class="w-3 h-3"
            >
            <span class="text-gray-700">Todos</span>
          </label>
          <label class="flex items-center gap-2 text-xs cursor-pointer">
            <input
              type="radio"
              name="resolved-status"
              value="resolved"
              data-action="change->points-map#toggleResolvedFilter"
              ${this.resolvedStatusFilter === "resolved" ? "checked" : ""}
              class="w-3 h-3"
            >
            <span class="text-green-700">✅ Resolvidos</span>
          </label>
          <label class="flex items-center gap-2 text-xs cursor-pointer">
            <input
              type="radio"
              name="resolved-status"
              value="unresolved"
              data-action="change->points-map#toggleResolvedFilter"
              ${this.resolvedStatusFilter === "unresolved" ? "checked" : ""}
              class="w-3 h-3"
            >
            <span class="text-yellow-700">⚠️ Por resolver</span>
          </label>
        </div>
      </div>
    `;

    const interventionTypeLabels = {
      operational: this.hasInterventionTypeOperationalLabelValue
        ? this.interventionTypeOperationalLabelValue
        : "Operacional",
      planning: this.hasInterventionTypePlanningLabelValue
        ? this.interventionTypePlanningLabelValue
        : "Planeamento",
    };
    const interventionTypeKeys = Array.from(
      new Set([
        ...Object.keys(this.interventionTypesData || {}),
        ...this.selectedInterventionTypes,
      ]),
    );
    const interventionTypesHtml =
      interventionTypeKeys.length > 0
        ? `
      <div class="mb-4 pb-3 border-b border-gray-200">
        <h4 class="text-xs font-semibold text-gray-700 mb-2">Tipo de intervenção</h4>
        <div class="space-y-1">
          ${interventionTypeKeys
            .map((type) => {
              const label = interventionTypeLabels[type] || type;
              const count =
                this.interventionTypesData &&
                this.interventionTypesData[type] !== undefined
                  ? this.interventionTypesData[type]
                  : null;
              return `
            <label class="flex items-center gap-2 text-xs cursor-pointer">
              <input
                type="checkbox"
                data-action="change->points-map#toggleInterventionTypeFilter"
                data-intervention-type="${type}"
                ${this.selectedInterventionTypes.has(type) ? "checked" : ""}
                class="w-3 h-3"
              >
              <span class="text-gray-700">${label}</span>
              ${count !== null ? `<span class="text-gray-500">(${count})</span>` : ""}
            </label>
          `;
            })
            .join("")}
        </div>
      </div>
    `
        : "";

    const portfoliosHtml =
      this.portfoliosData.length > 0
        ? `
      <div class="space-y-3">
        <h4 class="text-xs font-semibold text-gray-700 mb-2">Pelouro / Tema</h4>
        ${this.portfoliosData
          .map((portfolio) => {
            const portfolioThemeIds =
              this.portfolioThemes.get(portfolio.id) || new Set();
            const portfolioThemes = this.themesData.filter((theme) =>
              portfolioThemeIds.has(theme.id),
            );
            const allThemesSelected = portfolioThemes.every((theme) =>
              this.selectedThemes.has(theme.id),
            );
            const someThemesSelected = portfolioThemes.some((theme) =>
              this.selectedThemes.has(theme.id),
            );

            return `
                <div>
                  <label class="flex items-center gap-2 text-xs cursor-pointer mb-2 min-w-0">
                    <input
                      type="checkbox"
                      data-action="change->points-map#togglePortfolioFilter"
                      data-portfolio-id="${portfolio.id}"
                      ${allThemesSelected ? "checked" : ""}
                      ${someThemesSelected && !allThemesSelected ? 'style="opacity: 0.5;"' : ""}
                      class="w-3 h-3 shrink-0"
                    >
                    <div class="w-3 h-3 rounded-full shrink-0" style="background-color: ${portfolio.color};"></div>
                    <span class="text-gray-700 truncate font-medium min-w-0">${portfolio.name}</span>
                    <span class="text-gray-500 shrink-0">(${portfolio.count})</span>
                  </label>
                  ${
                    portfolioThemes.length > 0
                      ? `
                    <div class="ml-5 space-y-1">
                      ${portfolioThemes
                        .map(
                          (theme) => `
                        <label class="flex items-center gap-2 text-xs cursor-pointer min-w-0">
                          <input
                            type="checkbox"
                            data-action="change->points-map#toggleThemeFilter"
                            data-theme-id="${theme.id}"
                            data-portfolio-id="${portfolio.id}"
                            ${this.selectedThemes.has(theme.id) ? "checked" : ""}
                            class="w-3 h-3 shrink-0"
                          >
                          <div class="w-3 h-3 rounded-full shrink-0" style="background-color: ${theme.color};"></div>
                          <span class="text-gray-600 truncate min-w-0">${theme.name}</span>
                          <span class="text-gray-400 shrink-0">(${theme.count})</span>
                        </label>
                      `,
                        )
                        .join("")}
                    </div>
                  `
                      : ""
                  }
                </div>
              `;
          })
          .join("")}
      </div>
    `
        : "";

    const visiblePointsCount = this.getVisiblePointsCount();
    const pointsCountHtml =
      this.pointsData.length > 0
        ? `
      <div class="mt-4 border-t border-gray-200 pt-2">
        <div class="text-[11px] text-gray-500">
          ${visiblePointsCount} de ${this.pointsData.length} ponto${this.pointsData.length !== 1 ? "s" : ""} exibido${visiblePointsCount !== 1 ? "s" : ""}
        </div>
      </div>
    `
        : "";

    this.legendContentTarget.innerHTML = `
      ${resolvedStatusHtml}
      ${interventionTypesHtml}
      ${portfoliosHtml}
      ${pointsCountHtml}
    `;
  }

  // Fit map to show all content (points and boundary)
  fitMapToContent() {
    if (!this.map) return;

    const bounds = new maplibregl.LngLatBounds();
    let hasContent = false;

    // Include all points in bounds
    if (this.pointsData && this.pointsData.length > 0) {
      this.pointsData.forEach((point) => {
        if (point.geometry_type === "polygon" && point.geometry?.coordinates?.[0]) {
          point.geometry.coordinates[0].forEach((coord) => bounds.extend(coord));
        } else if (point.geometry_type === "line" && point.geometry?.coordinates) {
          point.geometry.coordinates.forEach((coord) => bounds.extend(coord));
        } else {
          bounds.extend([point.longitude, point.latitude]);
        }
        hasContent = true;
      });
    }

    // If we have points, fit to them with padding
    if (hasContent) {
      this.map.fitBounds(bounds, {
        padding: 50,
        maxZoom: 15, // Don't zoom in too close when there's only one point
      });
    }
    // Otherwise, the boundary fitting from the base controller will handle the view
  }

  // Toggle theme filter
  toggleThemeFilter(event) {
    const themeId = parseInt(event.target.dataset.themeId);
    const portfolioId = parseInt(event.target.dataset.portfolioId);

    if (event.target.checked) {
      this.selectedThemes.add(themeId);
    } else {
      this.selectedThemes.delete(themeId);
    }

    // Update portfolio selection state based on its themes
    const portfolioThemeIds =
      this.portfolioThemes.get(portfolioId) || new Set();
    const portfolioThemes = Array.from(portfolioThemeIds);
    const allThemesSelected = portfolioThemes.every((id) =>
      this.selectedThemes.has(id),
    );

    if (allThemesSelected) {
      this.selectedPortfolios.add(portfolioId);
    } else {
      this.selectedPortfolios.delete(portfolioId);
    }

    this.applyFilters();
    this.updateLegendContent();
  }

  // Toggle portfolio filter
  togglePortfolioFilter(event) {
    const portfolioId = parseInt(event.target.dataset.portfolioId);
    const portfolioThemeIds =
      this.portfolioThemes.get(portfolioId) || new Set();

    if (event.target.checked) {
      // Select portfolio and all its themes
      this.selectedPortfolios.add(portfolioId);
      portfolioThemeIds.forEach((themeId) => {
        this.selectedThemes.add(themeId);
      });
    } else {
      // Deselect portfolio and all its themes
      this.selectedPortfolios.delete(portfolioId);
      portfolioThemeIds.forEach((themeId) => {
        this.selectedThemes.delete(themeId);
      });
    }

    this.applyFilters();
    this.updateLegendContent();
  }

  // Apply current filters to map layers
  applyFilters() {
    if (!this.map || !this.map.getLayer("points-layer")) return;

    let filters = [];

    const hasThemeFilter = this.selectedThemes.size > 0;

    // Theme filter
    if (!hasThemeFilter) {
      filters.push(["==", ["get", "id"], -1]); // Filter that matches nothing
    } else {
      const themeIds = Array.from(this.selectedThemes);
      const themeFilter =
        themeIds.length === 1
          ? ["==", ["get", "theme_id"], themeIds[0]]
          : ["in", ["get", "theme_id"], ["literal", themeIds]];
      filters.push(themeFilter);
    }

    // Intervention type filter
    if (this.selectedInterventionTypes.size === 0) {
      filters.push(["==", ["get", "id"], -1]); // Filter that matches nothing
    } else {
      const interventionTypes = Array.from(this.selectedInterventionTypes);
      const interventionTypeFilter =
        interventionTypes.length === 1
          ? ["==", ["get", "intervention_type"], interventionTypes[0]]
          : [
              "in",
              ["get", "intervention_type"],
              ["literal", interventionTypes],
            ];
      filters.push(interventionTypeFilter);
    }

    // Resolved status filter
    if (this.resolvedStatusFilter === "resolved") {
      filters.push(["==", ["get", "resolved"], true]);
    } else if (this.resolvedStatusFilter === "unresolved") {
      filters.push(["==", ["get", "resolved"], false]);
    }

    // Combine filters with AND logic
    let finalFilter;
    if (filters.length === 1) {
      finalFilter = filters[0];
    } else if (filters.length > 1) {
      finalFilter = ["all", ...filters];
    } else {
      finalFilter = null;
    }

    // Build geometry-type-specific filters
    const pinFilter = finalFilter
      ? ["all", ["==", ["geometry-type"], "Point"], finalFilter]
      : ["==", ["geometry-type"], "Point"];

    const polygonFilter = finalFilter
      ? ["all", ["==", ["geometry-type"], "Polygon"], finalFilter]
      : ["==", ["geometry-type"], "Polygon"];

    this.map.setFilter("points-layer", pinFilter);
    this.map.setFilter("points-hover", [
      "all",
      ["==", ["geometry-type"], "Point"],
      ["==", ["get", "id"], ""],
    ]);

    if (this.map.getLayer("points-polygon-fill")) {
      this.map.setFilter("points-polygon-fill", polygonFilter);
      this.map.setFilter("points-polygon-outline", polygonFilter);
      this.map.setFilter("points-polygon-hover", [
        "all",
        ["==", ["geometry-type"], "Polygon"],
        ["==", ["get", "id"], ""],
      ]);
    }

    const lineFilter = finalFilter
      ? ["all", ["==", ["geometry-type"], "LineString"], finalFilter]
      : ["==", ["geometry-type"], "LineString"];

    if (this.map.getLayer("points-line")) {
      this.map.setFilter("points-line", lineFilter);
      this.map.setFilter("points-line-hover", [
        "all",
        ["==", ["geometry-type"], "LineString"],
        ["==", ["get", "id"], ""],
      ]);
    }
  }

  // Get count of visible points based on current filters
  getVisiblePointsCount() {
    if (this.selectedThemes.size === 0) {
      return 0;
    }

    return this.pointsData.filter((point) => {
      // Theme filter
      const matchesTheme = this.selectedThemes.has(point.theme.id);

      // Intervention type filter
      const matchesInterventionType = this.selectedInterventionTypes.has(
        point.intervention_type,
      );

      // Resolved status filter
      let matchesResolvedStatus = true;
      if (this.resolvedStatusFilter === "resolved") {
        matchesResolvedStatus = point.resolved === true;
      } else if (this.resolvedStatusFilter === "unresolved") {
        matchesResolvedStatus = point.resolved === false;
      }

      return matchesTheme && matchesInterventionType && matchesResolvedStatus;
    }).length;
  }

  // Handle intervention type filter changes
  toggleInterventionTypeFilter(event) {
    const interventionType = event.target.dataset.interventionType;

    if (event.target.checked) {
      this.selectedInterventionTypes.add(interventionType);
    } else {
      this.selectedInterventionTypes.delete(interventionType);
    }

    this.applyFilters();
    this.updateLegendContent();
  }

  // Handle resolved status filter changes
  toggleResolvedFilter(event) {
    this.resolvedStatusFilter = event.target.value;
    this.applyFilters();
    this.updateLegendContent();
  }

  // Filter points by theme ID (null shows all) - kept for backwards compatibility
  filterByTheme(themeId = null) {
    if (themeId) {
      this.selectedThemes.clear();
      this.selectedThemes.add(themeId);
    } else {
      this.selectedThemes = new Set(this.themesData.map((theme) => theme.id));
    }
    this.applyFilters();
    this.updateLegendContent();
  }

  // Filter points by portfolio ID (null shows all) - kept for backwards compatibility
  filterByPortfolio(portfolioId = null) {
    if (portfolioId) {
      this.selectedPortfolios.clear();
      this.selectedPortfolios.add(portfolioId);
    } else {
      this.selectedPortfolios = new Set(
        this.portfoliosData.map((portfolio) => portfolio.id),
      );
    }
    this.applyFilters();
    this.updateLegendContent();
  }

  // Get all themes data
  getThemes() {
    return this.themesData || [];
  }

  // Get all portfolios data
  getPortfolios() {
    return this.portfoliosData || [];
  }

  // Reset all filters
  resetFilters() {
    this.buildPortfolioThemeMap();
    this.selectedThemes = new Set(this.themesData.map((theme) => theme.id));
    this.selectedPortfolios = new Set(
      this.portfoliosData.map((portfolio) => portfolio.id),
    );
    const interventionTypes = Object.keys(this.interventionTypesData || {});
    this.selectedInterventionTypes =
      interventionTypes.length > 0
        ? new Set(interventionTypes)
        : new Set(
            this.pointsData
              .map((point) => point.intervention_type)
              .filter(Boolean),
          );
    this.resolvedStatusFilter = "unresolved";
    this.applyFilters();
    this.updateLegendContent();
  }

  // Public method to get points data
  getPointsData() {
    return this.pointsData || [];
  }

  // Public method to reload points data
  async reloadPoints() {
    await this.loadPointsFromAPI();
  }
}
