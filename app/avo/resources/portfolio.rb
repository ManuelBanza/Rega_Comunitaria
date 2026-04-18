class Avo::Resources::Portfolio < Avo::BaseResource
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
    field :themes, as: :has_many
    field :points, as: :has_many
  end
end
