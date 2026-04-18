module ApplicationHelper
  # Form configuration helpers for points form
  def point_theme_select_options
    base_class = "block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
    error_class = "border-red-300 focus:border-red-500 focus:ring-red-500" if @point.errors[:theme_id].any?

    options = {class: "#{base_class} #{error_class}".strip}

    options[:required] = true
    options[:data] = {
      form_validation_target: "field",
      name: "Tema"
    }

    options
  end

  def point_portfolio_select_options
    base_class = "block w-full rounded-md border-gray-300 shadow-sm focus:border-indigo-500 focus:ring-indigo-500 sm:text-sm"
    error_class = "border-red-300 focus:border-red-500 focus:ring-red-500" if @point.errors[:portfolio_id].any?

    options = {class: "#{base_class} #{error_class}".strip}

    options[:required] = true
    options[:data] = {
      form_validation_target: "field",
      name: "Pelouro"
    }

    options
  end

  def point_location_note_action
    @point.persisted? ? "atualize" : "insira"
  end

  def point_photos_label
    if @point.persisted? && @point.has_photos?
      "Novas Fotos (Opcional)"
    else
      "Fotos"
    end
  end

  def point_photos_field_data
    data = {
      photo_preview_target: "input",
      action: "change->photo-preview#change"
    }

    data.merge!(
      form_validation_target: "field",
      name: "Fotos",
      max_files: "10",
      max_size: "10485760",
      allowed_types: "image/jpeg,image/jpg,image/png,image/gif,image/webp"
    )

    data
  end

  def point_photos_button_text
    if @point.persisted? && @point.has_photos?
      "Carregar novas fotos"
    else
      "Carregar fotos"
    end
  end

  def point_form_actions_classes
    "px-6 py-4 bg-gray-50 border-t border-gray-200"
  end
end
