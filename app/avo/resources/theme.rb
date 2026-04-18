class Avo::Resources::Theme < Avo::BaseResource
  # self.includes = []
  # self.attachments = []
  # self.search = {
  #   query: -> { query.ransack(id_eq: q, m: "or").result(distinct: false) }
  # }

  def fields
    field :id, as: :id
    field :active, as: :boolean
    field :color, as: :text
    field :description, as: :textarea
    field :name, as: :text
    field :portfolio, as: :belongs_to
    field :points, as: :has_many
  end
end
