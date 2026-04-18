class Avo::Resources::User < Avo::BaseResource
  # self.includes = []
  # self.attachments = []
  # self.search = {
  #   query: -> { query.ransack(id_eq: q, m: "or").result(distinct: false) }
  # }

  def fields
    field :id, as: :id
    field :email, as: :text
    field :admin, as: :boolean
    field :invitation_accepted_at, as: :date_time
    field :invitation_created_at, as: :date_time
    field :invitation_limit, as: :number
    field :invitation_sent_at, as: :date_time
    field :invitation_token, as: :text
    field :invitations_count, as: :number
    field :invited_by_id, as: :number
    field :invited_by_type, as: :text
    field :invited_by, as: :belongs_to, polymorphic_as: :invited_by, types: [] # Types weren't computed correctly. Please configure them.
    field :points, as: :has_many
  end
end
