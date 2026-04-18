import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="photo-reorder"
export default class extends Controller {
  static targets = ["container", "item", "positionInput"];

  connect() {
    this.draggedItem = null;
  }

  dragstart(event) {
    this.draggedItem = event.target.closest("[data-photo-reorder-target='item']");
    this.draggedItem.classList.add("opacity-50");
    event.dataTransfer.effectAllowed = "move";
    event.dataTransfer.setData("text/plain", this.draggedItem.dataset.photoId);
  }

  dragend(event) {
    if (this.draggedItem) {
      this.draggedItem.classList.remove("opacity-50");
      this.draggedItem = null;
    }
    this.clearDropIndicators();
  }

  dragover(event) {
    event.preventDefault();
    event.dataTransfer.dropEffect = "move";

    const targetItem = event.target.closest("[data-photo-reorder-target='item']");
    if (!targetItem || targetItem === this.draggedItem) return;

    this.clearDropIndicators();

    const rect = targetItem.getBoundingClientRect();
    const midpoint = rect.left + rect.width / 2;

    if (event.clientX < midpoint) {
      targetItem.classList.add("border-l-4", "border-blue-500");
    } else {
      targetItem.classList.add("border-r-4", "border-blue-500");
    }
  }

  dragleave(event) {
    const targetItem = event.target.closest("[data-photo-reorder-target='item']");
    if (targetItem) {
      targetItem.classList.remove("border-l-4", "border-r-4", "border-blue-500");
    }
  }

  drop(event) {
    event.preventDefault();

    const targetItem = event.target.closest("[data-photo-reorder-target='item']");
    if (!targetItem || targetItem === this.draggedItem || !this.draggedItem) return;

    const rect = targetItem.getBoundingClientRect();
    const midpoint = rect.left + rect.width / 2;

    if (event.clientX < midpoint) {
      targetItem.parentNode.insertBefore(this.draggedItem, targetItem);
    } else {
      targetItem.parentNode.insertBefore(this.draggedItem, targetItem.nextSibling);
    }

    this.clearDropIndicators();
    this.updatePositions();
  }

  clearDropIndicators() {
    this.itemTargets.forEach((item) => {
      item.classList.remove("border-l-4", "border-r-4", "border-blue-500");
    });
  }

  updatePositions() {
    this.itemTargets.forEach((item, index) => {
      const photoId = item.dataset.photoId;
      const input = this.positionInputTargets.find(
        (input) => input.dataset.photoId === photoId
      );
      if (input) {
        input.value = index;
      }
    });
  }
}
