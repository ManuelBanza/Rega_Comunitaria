class CustomInvitationsController < Devise::InvitationsController
  before_action :authenticate_user!, except: [:edit, :update]

  # Override the create action to provide better feedback
  def create
    self.resource = resource_class.invite!(invite_params, current_user)

    if resource.errors.empty?
      if is_flashing_format?
        flash[:notice] = "Invitation sent successfully to #{resource.email}"
      end
      redirect_to dashboard_path
    else
      respond_with_navigational(resource) { render :new }
    end
  end

  # Override the edit action for invitation editing
  def edit
    super
  end

  # Override the update action for invitation acceptance
  def update
    raw_invitation_token = update_resource_params[:invitation_token]
    self.resource = accept_resource
    Devise.token_generator.digest(resource_class, :invitation_token, raw_invitation_token)

    if resource.errors.empty?
      flash_message = resource.active_for_authentication? ? :updated : :updated_not_active
      set_flash_message! :notice, flash_message
      resource.after_database_authentication
      sign_in(resource_name, resource)
      respond_with resource, location: after_accept_path_for(resource)
    else
      respond_with_navigational(resource) { render :edit }
    end
  end

  protected

  # Override to redirect to dashboard after accepting invitation
  def after_accept_path_for(resource)
    dashboard_path
  end

  # Override to redirect to dashboard after sending invitation
  def after_invite_path_for(inviter, invitee)
    dashboard_path
  end

  # Ensure only authenticated users can send invitations
  def authenticate_inviter!
    authenticate_user!
  end

  private

  def invite_params
    params.require(:user).permit(:email)
  end

  def update_resource_params
    params.require(:user).permit(:password, :password_confirmation, :invitation_token)
  end

  def accept_resource
    resource_class.accept_invitation!(update_resource_params)
  end
end
