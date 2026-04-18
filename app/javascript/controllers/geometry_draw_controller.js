import { Controller } from "@hotwired/stimulus";

/**
 * Geometry Draw Controller
 *
 * Manages the geometry type toggle (point / polygon / line) in the point form.
 * - In "point" mode: defers to map_form_controller for the draggable pin.
 * - In "polygon" / "line" mode: activates MapboxDraw (loaded as a global UMD
 *   script), hides the pin-specific controls, writes drawn coordinates and the
 *   computed centroid into the relevant hidden form fields.
 *
 * Data attributes:
 * - data-geometry-draw-initial-geometry-type-value: geometry_type of the point
 *   being edited (defaults to "point" for new records)
 * - data-geometry-draw-initial-coordinates-value: JSON-encoded geometry_coordinates
 *   for the point being edited (used to restore the shape on the map)
 */

// Connects to data-controller="geometry-draw"
export default class extends Controller {
  static targets = [
    "geometryType",        // hidden input point[geometry_type]
    "geometryCoordinates", // hidden input point[geometry_coordinates]
    "latitude",            // hidden input point[latitude]
    "longitude",           // hidden input point[longitude]
    "pinControls",         // elements shown only in pin mode (geolocation, address search)
    "drawInstructions",    // elements shown only in draw mode
  ];

  static values = {
    initialGeometryType: { type: String, default: "point" },
    initialCoordinates: String,
  };

  connect() {
    this.draw = null;
    this.boundHandleMapLoaded = this.handleMapLoaded.bind(this);
    this.element.addEventListener("maplibre:loaded", this.boundHandleMapLoaded);

    if (this.element.mapInstance) {
      this.handleMapLoaded({ detail: { map: this.element.mapInstance } });
    }
  }

  disconnect() {
    this.removeDraw();
    this.element.removeEventListener("maplibre:loaded", this.boundHandleMapLoaded);
  }

  handleMapLoaded(event) {
    this.map = event.detail.map;
    this.applyMode(this.initialGeometryTypeValue, true);
  }

  // Called by the geometry type radio buttons via data-action
  switchMode(event) {
    const type = event.target.value;
    this.geometryTypeTarget.value = type;
    this.updateTabStyles(type);
    this.applyMode(type, false);
  }

  updateTabStyles(activeType) {
    this.element
      .querySelectorAll('[name="geometry_type_toggle"]')
      .forEach((input) => {
        const span = input.nextElementSibling;
        if (!span) return;
        const active = input.value === activeType;
        span.classList.toggle("bg-indigo-600", active);
        span.classList.toggle("text-white", active);
        span.classList.toggle("border-indigo-600", active);
        span.classList.toggle("bg-white", !active);
        span.classList.toggle("text-gray-700", !active);
        span.classList.toggle("border-gray-300", !active);
      });
  }

  applyMode(type, restoreExisting) {
    if (type === "point") {
      this.enterPinMode();
    } else {
      this.enterDrawMode(type, restoreExisting);
    }
  }

  enterPinMode() {
    this.removeDraw();
    if (this.map) this.map.getCanvas().style.cursor = "crosshair";
    this.geometryCoordinatesTarget.value = "";
    this.pinControlsTargets.forEach((el) => el.classList.remove("hidden"));
    this.drawInstructionsTargets.forEach((el) => el.classList.add("hidden"));
    this.dispatch("modeChanged", { detail: { mode: "point" } });
  }

  enterDrawMode(type, restoreExisting) {
    this.pinControlsTargets.forEach((el) => el.classList.add("hidden"));
    this.drawInstructionsTargets.forEach((el) => el.classList.remove("hidden"));

    if (!this.map) return;

    this.removeDraw();

    const shouldRestore =
      restoreExisting &&
      this.hasInitialCoordinatesValue &&
      this.initialCoordinatesValue;

    const drawMode =
      type === "polygon" ? "draw_polygon" : "draw_line_string";

    // MapboxDraw is loaded as a global UMD script
    this.draw = new MapboxDraw({ // eslint-disable-line no-undef
      displayControlsDefault: false,
      controls: {},
      defaultMode: shouldRestore ? "simple_select" : drawMode,
    });

    this.map.addControl(this.draw);

    this.boundDrawChange = this.handleDrawChange.bind(this);
    this.boundDrawDelete = this.handleDrawDelete.bind(this);
    this.map.on("draw.create", this.boundDrawChange);
    this.map.on("draw.update", this.boundDrawChange);
    this.map.on("draw.delete", this.boundDrawDelete);

    if (shouldRestore) {
      try {
        const coords = JSON.parse(this.initialCoordinatesValue);
        this.draw.add({
          type: "Feature",
          geometry: {
            type: type === "polygon" ? "Polygon" : "LineString",
            coordinates: coords,
          },
        });
      } catch (e) {
        console.warn("Could not restore geometry:", e);
      }
    }

    this.map.getCanvas().style.cursor = "crosshair";
    this.dispatch("modeChanged", { detail: { mode: type } });
  }

  removeDraw() {
    if (this.draw && this.map) {
      if (this.boundDrawChange) {
        this.map.off("draw.create", this.boundDrawChange);
        this.map.off("draw.update", this.boundDrawChange);
        this.map.off("draw.delete", this.boundDrawDelete);
      }
      this.map.removeControl(this.draw);
      this.draw = null;
    }
  }

  handleDrawChange(event) {
    const feature = event.features[0];
    if (!feature) return;

    this.geometryCoordinatesTarget.value = JSON.stringify(
      feature.geometry.coordinates,
    );

    const centroid = this.computeCentroid(feature.geometry);
    if (centroid) {
      this.latitudeTarget.value = centroid[1];
      this.longitudeTarget.value = centroid[0];
    }
  }

  handleDrawDelete() {
    this.geometryCoordinatesTarget.value = "";
    this.latitudeTarget.value = "";
    this.longitudeTarget.value = "";
    this.restartDrawMode();
  }

  // Called by the clear button in the form
  clearDraw() {
    if (this.draw) this.draw.deleteAll();
    this.geometryCoordinatesTarget.value = "";
    this.latitudeTarget.value = "";
    this.longitudeTarget.value = "";
    this.restartDrawMode();
  }

  restartDrawMode() {
    const type = this.geometryTypeTarget.value;
    const drawMode = type === "polygon" ? "draw_polygon" : "draw_line_string";
    if (this.draw) this.draw.changeMode(drawMode);
  }

  computeCentroid(geometry) {
    if (geometry.type === "Polygon") {
      const ring = geometry.coordinates[0];
      const n = ring.length - 1;
      const lng = ring.slice(0, n).reduce((sum, c) => sum + c[0], 0) / n;
      const lat = ring.slice(0, n).reduce((sum, c) => sum + c[1], 0) / n;
      return [lng, lat];
    } else if (geometry.type === "LineString") {
      const coords = geometry.coordinates;
      return coords[Math.floor(coords.length / 2)];
    }
    return null;
  }
}
