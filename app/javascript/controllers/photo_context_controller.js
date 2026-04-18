import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="photo-context"
export default class extends Controller {
  static targets = ["toggle", "ribbon", "hiddenInput"];

  toggleContext(event) {
    const photoId = event.target.dataset.photoId;
    const isAfterResolution = event.target.checked;
    const context = isAfterResolution ? "after" : "before";

    this.updateRibbon(photoId, isAfterResolution);
    this.updateHiddenInput(photoId, context);
  }

  updateRibbon(photoId, isAfterResolution) {
    const ribbon = this.ribbonTargets.find(
      (ribbon) => ribbon.dataset.photoId === photoId,
    );

    if (!ribbon) return;

    if (isAfterResolution) {
      ribbon.textContent = "Depois";
      ribbon.classList.remove("bg-blue-600");
      ribbon.classList.add("bg-green-600");
    } else {
      ribbon.textContent = "Antes";
      ribbon.classList.remove("bg-green-600");
      ribbon.classList.add("bg-blue-600");
    }
  }

  updateHiddenInput(photoId, context) {
    const hiddenInput = this.hiddenInputTargets.find(
      (input) => input.dataset.photoId === photoId,
    );

    if (hiddenInput) {
      hiddenInput.value = context;
    }
  }
}
