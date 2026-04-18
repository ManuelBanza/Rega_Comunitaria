import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["form"]
  static values = {
    delay: { type: Number, default: 300 },
    submitOnChange: { type: Boolean, default: true },
    submitOnInput: { type: Boolean, default: false }
  }

  connect() {
    this.timeout = null
    this.setupFormElements()
  }

  setupFormElements() {
    const form = this.hasFormTarget ? this.formTarget : this.element

    if (form.tagName !== 'FORM') {
      console.warn('Auto-submit controller should be used on a form element or contain a form target')
      return
    }

    // Add event listeners to form elements
    const inputs = form.querySelectorAll('input, select, textarea')
    inputs.forEach(input => {
      if (this.submitOnChangeValue) {
        input.addEventListener('change', this.handleChange.bind(this))
      }

      if (this.submitOnInputValue) {
        input.addEventListener('input', this.handleInput.bind(this))
      }
    })
  }

  handleChange(event) {
    if (this.shouldIgnoreElement(event.target)) return
    this.scheduleSubmit()
  }

  handleInput(event) {
    if (this.shouldIgnoreElement(event.target)) return
    this.scheduleSubmit()
  }

  shouldIgnoreElement(element) {
    // Don't auto-submit for these element types or attributes
    return (
      element.type === 'submit' ||
      element.type === 'button' ||
      element.type === 'reset' ||
      element.hasAttribute('data-auto-submit-ignore') ||
      element.closest('[data-auto-submit-ignore]')
    )
  }

  scheduleSubmit() {
    // Clear existing timeout
    if (this.timeout) {
      clearTimeout(this.timeout)
    }

    // Schedule new submission
    this.timeout = setTimeout(() => {
      this.submit()
    }, this.delayValue)
  }

  submit() {
    const form = this.hasFormTarget ? this.formTarget : this.element

    // Dispatch a custom event before submitting
    const beforeSubmitEvent = new CustomEvent('auto-submit:before', {
      bubbles: true,
      cancelable: true,
      detail: { form: form, controller: this }
    })

    if (!form.dispatchEvent(beforeSubmitEvent)) {
      return // Event was cancelled
    }

    // Check if the form uses Turbo
    if (form.hasAttribute('data-turbo') && form.getAttribute('data-turbo') !== 'false') {
      // Use Turbo to submit the form
      form.requestSubmit()
    } else {
      // Regular form submission
      form.submit()
    }

    // Dispatch event after submission
    form.dispatchEvent(new CustomEvent('auto-submit:after', {
      bubbles: true,
      detail: { form: form, controller: this }
    }))
  }

  // Manual trigger methods
  triggerSubmit() {
    this.scheduleSubmit()
  }

  triggerImmediateSubmit() {
    if (this.timeout) {
      clearTimeout(this.timeout)
    }
    this.submit()
  }

  // Prevent auto-submission temporarily
  pause() {
    if (this.timeout) {
      clearTimeout(this.timeout)
    }
    this.isPaused = true
  }

  resume() {
    this.isPaused = false
  }

  scheduleSubmitIfNotPaused() {
    if (!this.isPaused) {
      this.scheduleSubmit()
    }
  }

  disconnect() {
    if (this.timeout) {
      clearTimeout(this.timeout)
    }
  }
}
