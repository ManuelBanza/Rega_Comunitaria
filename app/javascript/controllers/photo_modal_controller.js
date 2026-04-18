import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["modal", "image", "caption", "ribbon"];
  static values = {
    currentIndex: Number,
    totalImages: Number,
    images: Array,
  };

  connect() {
    this.setupKeyboardListeners();
  }

  setupKeyboardListeners() {
    this.boundHandleKeydown = this.handleKeydown.bind(this);
  }

  // Open modal with specific image
  open(event) {
    event.preventDefault();

    const imageSrc = event.params.src || event.target.dataset.src;
    const caption = event.params.caption || event.target.dataset.caption || "";
    const index = parseInt(
      event.params.index || event.target.dataset.index || "0",
    );
    const context = event.params.context || event.target.dataset.context || "";

    this.currentIndexValue = index;
    this.showImage(imageSrc, caption, context);
    this.showModal();
  }

  // Close modal
  close(event) {
    if (event) {
      event.preventDefault();
    }
    this.hideModal();
  }

  // Close modal when clicking outside the image
  clickOutside(event) {
    if (event.target === this.modalTarget) {
      this.close();
    }
  }

  // Navigate to previous image
  previous(event) {
    if (event) event.preventDefault();

    const images = this.getAllImages();
    if (this.currentIndexValue > 0 && images.length > 0) {
      this.currentIndexValue--;
      this.updateImage();
      this.updateNavigation();
    }
  }

  // Navigate to next image
  next(event) {
    if (event) event.preventDefault();

    const images = this.getAllImages();
    if (this.currentIndexValue < images.length - 1) {
      this.currentIndexValue++;
      this.updateImage();
      this.updateNavigation();
    }
  }

  // Update image based on current index
  updateImage() {
    const images = this.getAllImages();
    if (images[this.currentIndexValue]) {
      const img = images[this.currentIndexValue];
      const src = img.src || img.dataset.src;
      const caption =
        img.alt || img.dataset.caption || `Foto ${this.currentIndexValue + 1}`;
      const context = img.dataset.context || "";
      this.showImage(src, caption, context);
    }
  }

  // Get all images in the gallery
  getAllImages() {
    return Array.from(
      document.querySelectorAll('[data-photo-modal-target="trigger"]'),
    );
  }

  // Show the modal
  showModal() {
    this.modalTarget.classList.remove("hidden");
    document.body.style.overflow = "hidden";
    document.addEventListener("keydown", this.boundHandleKeydown);

    // Update navigation visibility
    this.updateNavigation();
  }

  // Hide the modal
  hideModal() {
    this.modalTarget.classList.add("hidden");
    document.body.style.overflow = "auto";
    document.removeEventListener("keydown", this.boundHandleKeydown);
  }

  // Update the image and caption
  showImage(src, caption, context = "") {
    this.imageTarget.src = src;
    this.imageTarget.alt = caption;
    this.captionTarget.textContent = caption;
    this.updateRibbon(context);
  }

  // Update the context ribbon
  updateRibbon(context) {
    if (!this.hasRibbonTarget) return;

    if (context === "before") {
      this.ribbonTarget.classList.remove("hidden");
      this.ribbonTarget.textContent = "Antes";
      this.ribbonTarget.className = this.ribbonTarget.className.replace(
        /bg-\w+-\d+/g,
        "",
      );
      this.ribbonTarget.classList.add("bg-blue-600");
    } else if (context === "after") {
      this.ribbonTarget.classList.remove("hidden");
      this.ribbonTarget.textContent = "Depois";
      this.ribbonTarget.className = this.ribbonTarget.className.replace(
        /bg-\w+-\d+/g,
        "",
      );
      this.ribbonTarget.classList.add("bg-green-600");
    } else {
      this.ribbonTarget.classList.add("hidden");
    }
  }

  // Update navigation button visibility
  updateNavigation() {
    const images = this.getAllImages();
    this.totalImagesValue = images.length;

    const prevButton = this.modalTarget.querySelector(
      '[data-action*="photo-modal#previous"]',
    );
    const nextButton = this.modalTarget.querySelector(
      '[data-action*="photo-modal#next"]',
    );

    if (prevButton) {
      prevButton.style.display = this.currentIndexValue > 0 ? "block" : "none";
    }

    if (nextButton) {
      nextButton.style.display =
        this.currentIndexValue < this.totalImagesValue - 1 ? "block" : "none";
    }

    // Update counter if it exists
    const counter = this.modalTarget.querySelector(".photo-counter");
    if (counter) {
      counter.textContent = `${this.currentIndexValue + 1} / ${this.totalImagesValue}`;
    }
  }

  // Handle keyboard navigation
  handleKeydown(event) {
    switch (event.key) {
      case "Escape":
        this.close();
        break;
      case "ArrowLeft":
        this.previous();
        break;
      case "ArrowRight":
        this.next();
        break;
    }
  }

  // Setup images with proper data attributes and click handlers
  setupImages() {
    const images = this.getAllImages();
    images.forEach((img, index) => {
      img.dataset.index = index;
      img.style.cursor = "pointer";

      if (!img.hasAttribute("data-action")) {
        img.setAttribute("data-action", "click->photo-modal#open");
      }
    });
  }

  disconnect() {
    document.removeEventListener("keydown", this.boundHandleKeydown);
    document.body.style.overflow = "auto";
  }
}
