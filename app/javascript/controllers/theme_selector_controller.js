import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["portfolioSelect", "themeSelect"];

  connect() {
    // Store all theme options when controller connects
    this.allThemeOptions = Array.from(this.themeSelectTarget.options).slice(1); // Skip the prompt option
    this.updateThemeOptions();
  }

  portfolioChanged() {
    this.updateThemeOptions();
  }

  updateThemeOptions() {
    const portfolioId = this.portfolioSelectTarget.value;
    const themeSelect = this.themeSelectTarget;

    // Clear current options except the prompt
    themeSelect.innerHTML = '<option value="">Selecione um tema</option>';

    if (!portfolioId) {
      // If no portfolio selected, disable theme select
      themeSelect.disabled = true;
      return;
    }

    // Enable theme select
    themeSelect.disabled = false;

    // Filter and add theme options for the selected portfolio
    const filteredThemes = this.allThemeOptions.filter((option) => {
      return option.dataset.portfolioId === portfolioId;
    });

    filteredThemes.forEach((option) => {
      themeSelect.appendChild(option.cloneNode(true));
    });

    // If no themes available for this portfolio
    if (filteredThemes.length === 0) {
      const noThemesOption = document.createElement("option");
      noThemesOption.value = "";
      noThemesOption.textContent = "Nenhum tema disponível para este pelouro";
      noThemesOption.disabled = true;
      themeSelect.appendChild(noThemesOption);
    }
  }
}
