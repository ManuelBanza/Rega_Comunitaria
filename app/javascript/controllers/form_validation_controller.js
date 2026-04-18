import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["field", "error", "submit"]
  static classes = ["invalid", "valid", "error"]
  static values = {
    realTime: { type: Boolean, default: false },
    showValid: { type: Boolean, default: false }
  }

  connect() {
    this.setupValidation()
    this.checkSubmitState()
  }

  setupValidation() {
    this.fieldTargets.forEach(field => {
      // Add event listeners for real-time validation
      if (this.realTimeValue) {
        field.addEventListener('blur', () => this.validateField(field))
        field.addEventListener('input', () => this.clearFieldError(field))
      }

      // Add event listener for form submission
      field.addEventListener('invalid', (event) => {
        event.preventDefault()
        this.showFieldError(field, field.validationMessage)
      })
    })

    // Handle form submission
    this.element.addEventListener('submit', this.handleSubmit.bind(this))
  }

  handleSubmit(event) {
    if (!this.validateAllFields()) {
      event.preventDefault()
      this.focusFirstInvalidField()
    }
  }

  validateAllFields() {
    let isValid = true

    this.fieldTargets.forEach(field => {
      if (!this.validateField(field)) {
        isValid = false
      }
    })

    this.checkSubmitState()
    return isValid
  }

  validateField(field) {
    this.clearFieldError(field)

    // Check HTML5 validation
    if (!field.checkValidity()) {
      this.showFieldError(field, field.validationMessage)
      return false
    }

    // Custom validations
    const customError = this.getCustomValidationError(field)
    if (customError) {
      this.showFieldError(field, customError)
      return false
    }

    // Field is valid
    if (this.showValidValue) {
      this.showFieldValid(field)
    }

    return true
  }

  getCustomValidationError(field) {
    // Password confirmation validation
    if (field.dataset.validatePasswordConfirmation) {
      const passwordField = document.getElementById(field.dataset.validatePasswordConfirmation)
      if (passwordField && field.value !== passwordField.value) {
        return "As senhas não coincidem"
      }
    }

    // Email validation (more strict than HTML5)
    if (field.type === 'email' && field.value) {
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
      if (!emailRegex.test(field.value)) {
        return "Por favor, insira um endereço de email válido"
      }
    }

    // File validation
    if (field.type === 'file' && field.files.length > 0) {
      return this.validateFiles(field)
    }

    // Custom required validation with better messages
    if (field.hasAttribute('required') && !field.value.trim()) {
      return this.getRequiredMessage(field)
    }

    return null
  }

  validateFiles(field) {
    const files = Array.from(field.files)
    const maxSize = parseInt(field.dataset.maxSize) || 10 * 1024 * 1024 // 10MB default
    const allowedTypes = field.dataset.allowedTypes?.split(',') || []
    const maxFiles = parseInt(field.dataset.maxFiles) || 10

    if (files.length > maxFiles) {
      return `Máximo de ${maxFiles} arquivos permitidos`
    }

    for (let file of files) {
      if (file.size > maxSize) {
        return `Arquivo "${file.name}" é muito grande (máximo ${this.formatFileSize(maxSize)})`
      }

      if (allowedTypes.length > 0 && !allowedTypes.includes(file.type)) {
        return `Tipo de arquivo "${file.type}" não é permitido`
      }
    }

    return null
  }

  getRequiredMessage(field) {
    const fieldName = field.dataset.name || field.name || 'Este campo'

    switch (field.type) {
      case 'email':
        return 'Por favor, insira seu endereço de email'
      case 'password':
        return 'Por favor, insira sua senha'
      case 'file':
        return 'Por favor, selecione um arquivo'
      default:
        return `${fieldName} é obrigatório`
    }
  }

  showFieldError(field, message) {
    // Add error class to field
    field.classList.add(...this.invalidClasses)
    field.classList.remove(...this.validClasses)

    // Find or create error message element
    let errorElement = this.findErrorElement(field)

    if (!errorElement) {
      errorElement = this.createErrorElement(field)
    }

    errorElement.textContent = message
    errorElement.classList.add(...this.errorClasses)
    errorElement.style.display = 'block'

    // Update ARIA attributes
    field.setAttribute('aria-invalid', 'true')
    field.setAttribute('aria-describedby', errorElement.id)
  }

  showFieldValid(field) {
    field.classList.add(...this.validClasses)
    field.classList.remove(...this.invalidClasses)
    field.setAttribute('aria-invalid', 'false')
  }

  clearFieldError(field) {
    // Remove error classes
    field.classList.remove(...this.invalidClasses)
    field.classList.remove(...this.validClasses)

    // Hide error message
    const errorElement = this.findErrorElement(field)
    if (errorElement) {
      errorElement.style.display = 'none'
      errorElement.textContent = ''
    }

    // Update ARIA attributes
    field.removeAttribute('aria-invalid')
    field.removeAttribute('aria-describedby')
  }

  findErrorElement(field) {
    // Look for existing error element
    return field.parentElement.querySelector(`[data-error-for="${field.name}"]`) ||
           field.parentElement.querySelector('.field-error') ||
           this.errorTargets.find(target => target.dataset.errorFor === field.name)
  }

  createErrorElement(field) {
    const errorElement = document.createElement('p')
    errorElement.id = `${field.name}-error`
    errorElement.dataset.errorFor = field.name
    errorElement.className = 'field-error mt-2 text-sm text-red-600'
    errorElement.style.display = 'none'

    // Insert after the field
    field.parentElement.appendChild(errorElement)

    return errorElement
  }

  checkSubmitState() {
    if (this.hasSubmitTarget) {
      const hasErrors = this.fieldTargets.some(field =>
        field.classList.contains(this.invalidClasses[0])
      )

      this.submitTarget.disabled = hasErrors
    }
  }

  focusFirstInvalidField() {
    const firstInvalid = this.fieldTargets.find(field =>
      field.classList.contains(this.invalidClasses[0])
    )

    if (firstInvalid) {
      firstInvalid.focus()
      firstInvalid.scrollIntoView({ behavior: 'smooth', block: 'center' })
    }
  }

  formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes'
    const k = 1024
    const sizes = ['Bytes', 'KB', 'MB', 'GB']
    const i = Math.floor(Math.log(bytes) / Math.log(k))
    return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + ' ' + sizes[i]
  }

  // Public methods for external use
  validate() {
    return this.validateAllFields()
  }

  reset() {
    this.fieldTargets.forEach(field => {
      this.clearFieldError(field)
    })
    this.checkSubmitState()
  }

  addCustomValidator(fieldName, validator) {
    const field = this.fieldTargets.find(f => f.name === fieldName)
    if (field) {
      field.customValidators = field.customValidators || []
      field.customValidators.push(validator)
    }
  }

  disconnect() {
    // Cleanup if needed
  }
}
