class Avo::Resources::Point < Avo::BaseResource
  self.includes = [:theme, :portfolio, :user]

  def fields
    field :id, as: :id
    field :title, as: :text, sortable: true
    field :description, as: :textarea

    field :theme, as: :belongs_to
    field :portfolio, as: :belongs_to
    field :user, as: :belongs_to

    field :geometry_type, as: :text, readonly: true, hide_on: [:new, :edit]
    field :latitude, as: :number, format_using: -> { value&.round(6) }
    field :longitude, as: :number, format_using: -> { value&.round(6) }
    field :geometry_coordinates, as: :textarea,
      readonly: true,
      hide_on: [:index],
      format_using: -> { value&.to_json }

    # Display resolved status on index and show
    field :resolved_status, as: :text, readonly: true, hide_on: [:new, :edit] do
      if record.resolved?
        "✅ Resolvido (#{record.resolved_at.strftime("%d/%m/%Y")})"
      else
        "❌ Por resolver"
      end
    end

    # Resolved status - only editable by admins
    field :resolved_at, as: :date_time,
      readonly: -> { !current_user&.admin? },
      help: "Definir para a hora atual para marcar como resolvido, ou limpar para marcar como não resolvido",
      hide_on: [:index]

    field :created_at, as: :date_time, readonly: true, hide_on: [:new, :edit]
    field :updated_at, as: :date_time, readonly: true, hide_on: [:new, :edit]
  end

  def filters
    filter Avo::Filters::ResolvedStatusFilter
    filter Avo::Filters::PortfolioFilter
    filter Avo::Filters::ThemeFilter
  end
end
