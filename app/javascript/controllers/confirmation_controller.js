import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    message: String,
    confirmText: String,
    cancelText: String
  }

  connect() {
    this.messageValue = this.messageValue || "Tem certeza que deseja continuar?"
    this.confirmTextValue = this.confirmTextValue || "Confirmar"
    this.cancelTextValue = this.cancelTextValue || "Cancelar"
  }

  confirm(event) {
    event.preventDefault()

    const isConfirmed = window.confirm(this.messageValue)

    if (isConfirmed) {
      // If it's a form, submit it
      if (this.element.tagName === 'FORM') {
        this.element.submit()
      }
      // If it's a link with data-method, follow it
      else if (this.element.tagName === 'A') {
        this.followLink()
      }
      // If it has a data-url, redirect to it
      else if (this.element.dataset.url) {
        window.location.href = this.element.dataset.url
      }
    }
  }

  followLink() {
    const method = this.element.dataset.method || 'GET'
    const href = this.element.href
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content')

    if (method.toLowerCase() === 'delete') {
      const form = document.createElement('form')
      form.method = 'POST'
      form.action = href
      form.style.display = 'none'

      const methodInput = document.createElement('input')
      methodInput.type = 'hidden'
      methodInput.name = '_method'
      methodInput.value = 'DELETE'
      form.appendChild(methodInput)

      if (csrfToken) {
        const csrfInput = document.createElement('input')
        csrfInput.type = 'hidden'
        csrfInput.name = 'authenticity_token'
        csrfInput.value = csrfToken
        form.appendChild(csrfInput)
      }

      document.body.appendChild(form)
      form.submit()
    } else {
      window.location.href = href
    }
  }

  // Enhanced confirmation with custom modal (optional enhancement)
  customConfirm(event) {
    event.preventDefault()

    this.createCustomModal()
  }

  createCustomModal() {
    // Remove existing modal if present
    const existingModal = document.querySelector('.confirmation-modal')
    if (existingModal) {
      existingModal.remove()
    }

    const modal = document.createElement('div')
    modal.className = 'confirmation-modal fixed inset-0 z-50 flex items-center justify-center bg-black bg-opacity-50'

    modal.innerHTML = `
      <div class="bg-white rounded-lg shadow-xl max-w-md w-full mx-4">
        <div class="p-6">
          <div class="flex items-center mb-4">
            <div class="flex-shrink-0">
              <svg class="w-6 h-6 text-red-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-2.5L13.732 4c-.77-.833-1.964-.833-2.732 0L3.732 16c-.77.833.192 2.5 1.732 2.5z"></path>
              </svg>
            </div>
            <div class="ml-3">
              <h3 class="text-lg font-medium text-gray-900">Confirmação</h3>
            </div>
          </div>
          <div class="mb-6">
            <p class="text-gray-600">${this.messageValue}</p>
          </div>
          <div class="flex justify-end space-x-3">
            <button type="button" class="cancel-btn inline-flex justify-center px-4 py-2 border border-gray-300 shadow-sm text-sm font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500">
              ${this.cancelTextValue}
            </button>
            <button type="button" class="confirm-btn inline-flex justify-center px-4 py-2 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-red-600 hover:bg-red-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-red-500">
              ${this.confirmTextValue}
            </button>
          </div>
        </div>
      </div>
    `

    document.body.appendChild(modal)

    // Add event listeners
    const cancelBtn = modal.querySelector('.cancel-btn')
    const confirmBtn = modal.querySelector('.confirm-btn')

    cancelBtn.addEventListener('click', () => {
      this.closeCustomModal(modal)
    })

    confirmBtn.addEventListener('click', () => {
      this.closeCustomModal(modal)
      this.proceedWithAction()
    })

    // Close on outside click
    modal.addEventListener('click', (e) => {
      if (e.target === modal) {
        this.closeCustomModal(modal)
      }
    })

    // Close on Escape key
    const handleEscape = (e) => {
      if (e.key === 'Escape') {
        this.closeCustomModal(modal)
        document.removeEventListener('keydown', handleEscape)
      }
    }
    document.addEventListener('keydown', handleEscape)

    // Prevent body scroll
    document.body.style.overflow = 'hidden'
  }

  closeCustomModal(modal) {
    modal.remove()
    document.body.style.overflow = 'auto'
  }

  proceedWithAction() {
    // Same logic as confirm method
    if (this.element.tagName === 'FORM') {
      this.element.submit()
    } else if (this.element.tagName === 'A') {
      this.followLink()
    } else if (this.element.dataset.url) {
      window.location.href = this.element.dataset.url
    }
  }
}
