import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "preview", "dropZone"]

  connect() {
    this.setupDragAndDrop()
  }

  setupDragAndDrop() {
    const dropZone = this.dropZoneTarget

    // Prevent default drag behaviors
    ;['dragenter', 'dragover', 'dragleave', 'drop'].forEach(eventName => {
      dropZone.addEventListener(eventName, this.preventDefaults, false)
      document.body.addEventListener(eventName, this.preventDefaults, false)
    })

    // Highlight drop zone when item is dragged over it
    ;['dragenter', 'dragover'].forEach(eventName => {
      dropZone.addEventListener(eventName, () => this.highlight(dropZone), false)
    })

    ;['dragleave', 'drop'].forEach(eventName => {
      dropZone.addEventListener(eventName, () => this.unhighlight(dropZone), false)
    })

    // Handle dropped files
    dropZone.addEventListener('drop', this.handleDrop.bind(this), false)
  }

  preventDefaults(e) {
    e.preventDefault()
    e.stopPropagation()
  }

  highlight(element) {
    element.classList.add('border-indigo-500', 'border-solid')
    element.classList.remove('border-gray-300', 'border-dashed')
  }

  unhighlight(element) {
    element.classList.remove('border-indigo-500', 'border-solid')
    element.classList.add('border-gray-300', 'border-dashed')
  }

  handleDrop(e) {
    const dt = e.dataTransfer
    const files = dt.files

    this.handleFiles(files)
  }

  handleFiles(files) {
    // Update the file input with the new files
    this.inputTarget.files = files
    this.previewImages(files)
  }

  // Handle file input change (when files are selected via click)
  change(event) {
    const files = event.target.files
    this.previewImages(files)
  }

  previewImages(files) {
    // Remove existing preview
    const existingPreview = this.element.querySelector('.photo-preview')
    if (existingPreview) {
      existingPreview.remove()
    }

    if (!files || files.length === 0) return

    // Create preview container
    const preview = document.createElement('div')
    preview.className = 'mt-4 grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-4 photo-preview'

    // Add title for preview
    if (files.length > 0) {
      const title = document.createElement('div')
      title.className = 'col-span-full text-sm font-medium text-gray-700 mb-2'

      // Check if we're on the edit page by looking for existing photos
      const isEditPage = document.querySelector('h1')?.textContent?.includes('Editar')
      title.textContent = isEditPage
        ? 'Pré-visualização das novas fotos:'
        : 'Pré-visualização das fotos:'

      preview.appendChild(title)
    }

    // Process files (max 10)
    Array.from(files).slice(0, 10).forEach((file, index) => {
      if (!this.isValidImageFile(file)) {
        this.showError(`Arquivo "${file.name}" não é uma imagem válida.`)
        return
      }

      if (file.size > 10 * 1024 * 1024) { // 10MB
        this.showError(`Arquivo "${file.name}" é muito grande (máximo 10MB).`)
        return
      }

      const reader = new FileReader()
      reader.onload = (e) => {
        const container = document.createElement('div')
        container.className = 'relative group'

        const img = document.createElement('img')
        img.src = e.target.result
        img.className = 'h-20 w-20 object-cover rounded-lg border border-gray-300'
        img.alt = `Preview ${index + 1}`

        const removeButton = document.createElement('button')
        removeButton.type = 'button'
        removeButton.className = 'absolute -top-2 -right-2 bg-red-500 text-white rounded-full w-5 h-5 flex items-center justify-center text-xs hover:bg-red-600 focus:outline-none focus:ring-2 focus:ring-red-500 opacity-0 group-hover:opacity-100 transition-opacity'
        removeButton.innerHTML = '×'
        removeButton.addEventListener('click', () => this.removePreview(container, index))

        const overlay = document.createElement('div')
        overlay.className = 'absolute inset-0 bg-black bg-opacity-0 group-hover:bg-opacity-20 transition-opacity duration-200 rounded-lg flex items-center justify-center'

        const fileInfo = document.createElement('div')
        fileInfo.className = 'absolute bottom-0 left-0 right-0 bg-black bg-opacity-50 text-white text-xs p-1 rounded-b-lg'
        fileInfo.textContent = this.formatFileSize(file.size)

        container.appendChild(img)
        container.appendChild(removeButton)
        container.appendChild(overlay)
        container.appendChild(fileInfo)

        preview.appendChild(container)
      }
      reader.readAsDataURL(file)
    })

    // Add the preview after the drop zone
    this.dropZoneTarget.appendChild(preview)

    // Show file count info
    this.updateFileInfo(files.length)
  }

  removePreview(container, index) {
    container.remove()
    // Note: Removing from FileList is complex, so we'll just remove the visual preview
    // The form will still submit all selected files
    this.updateFileInfo(this.element.querySelectorAll('.photo-preview img').length)
  }

  updateFileInfo(count) {
    const info = this.element.querySelector('.file-info')
    if (info) info.remove()

    if (count > 0) {
      const fileInfo = document.createElement('p')
      fileInfo.className = 'mt-2 text-sm text-gray-600 file-info'
      fileInfo.textContent = `${count} ${count === 1 ? 'arquivo selecionado' : 'arquivos selecionados'}`

      if (count > 10) {
        fileInfo.className += ' text-orange-600'
        fileInfo.textContent += ' (máximo 10 serão enviados)'
      }

      this.dropZoneTarget.appendChild(fileInfo)
    }
  }

  showError(message) {
    // Remove existing error
    const existingError = this.element.querySelector('.upload-error')
    if (existingError) existingError.remove()

    const error = document.createElement('div')
    error.className = 'mt-2 text-sm text-red-600 upload-error'
    error.textContent = message

    this.dropZoneTarget.appendChild(error)

    // Remove error after 5 seconds
    setTimeout(() => {
      if (error.parentNode) error.remove()
    }, 5000)
  }

  isValidImageFile(file) {
    const validTypes = ['image/jpeg', 'image/jpg', 'image/png', 'image/gif', 'image/webp']
    return validTypes.includes(file.type)
  }

  formatFileSize(bytes) {
    if (bytes === 0) return '0 Bytes'
    const k = 1024
    const sizes = ['Bytes', 'KB', 'MB']
    const i = Math.floor(Math.log(bytes) / Math.log(k))
    return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + ' ' + sizes[i]
  }

  disconnect() {
    // Clean up event listeners if needed
  }
}
