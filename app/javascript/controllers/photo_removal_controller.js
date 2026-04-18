import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="photo-removal"
export default class extends Controller {
  static targets = [
    "checkbox",
    "selectedCount",
    "count",
    "deleteButton",
    "photoContainer",
  ];

  connect() {
    this.updateSelectedCount();
  }

  toggleRemoval(event) {
    let checkbox, photoId, deleteButton;

    if (event.target.closest('[data-photo-removal-target="deleteButton"]')) {
      // Click came from delete button
      deleteButton = event.target.closest(
        '[data-photo-removal-target="deleteButton"]',
      );
      photoId = deleteButton.dataset.photoId;
      checkbox = this.checkboxTargets.find((cb) => cb.value === photoId);
    } else {
      // Click came from checkbox (fallback)
      checkbox = event.target;
      photoId = checkbox.value;
      deleteButton = this.deleteButtonTargets.find(
        (btn) => btn.dataset.photoId === photoId,
      );
    }

    const overlay = null; // Overlay removed

    // Toggle checkbox state
    checkbox.checked = !checkbox.checked;

    const photoContainer = this.photoContainerTargets.find(
      (container) => container.dataset.photoId === photoId,
    );
    const image = photoContainer?.querySelector("img");

    if (checkbox.checked) {
      // Photo is marked for removal
      // Update delete button appearance
      if (deleteButton) {
        deleteButton.classList.remove("bg-red-500", "hover:bg-red-600");
        deleteButton.classList.add("bg-green-500", "hover:bg-green-600");
        deleteButton.title = "Cancelar remoção";
        deleteButton.innerHTML = `
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="3" d="M5 13l4 4L19 7"></path>
          </svg>
        `;
      }

      // Add visual feedback to the image
      if (image) {
        image.classList.add("opacity-50", "border-red-500");
        image.classList.remove("border-gray-300");
      }
    } else {
      // Photo is not marked for removal
      // Update delete button appearance
      if (deleteButton) {
        deleteButton.classList.remove("bg-green-500", "hover:bg-green-600");
        deleteButton.classList.add("bg-red-500", "hover:bg-red-600");
        deleteButton.title = "Remover esta foto";
        deleteButton.innerHTML = `
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="3" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"></path>
          </svg>
        `;
      }

      // Remove visual feedback from the image
      if (image) {
        image.classList.remove("opacity-50", "border-red-500");
        image.classList.add("border-gray-300");
      }
    }

    this.updateSelectedCount();
  }

  updateSelectedCount() {
    const selectedCount = this.checkboxTargets.filter(
      (cb) => cb.checked,
    ).length;

    if (selectedCount > 0) {
      this.selectedCountTarget.classList.remove("hidden");
      this.countTarget.textContent = selectedCount;
    } else {
      this.selectedCountTarget.classList.add("hidden");
    }
  }
}
