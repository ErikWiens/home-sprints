class AccountsController < ApplicationController
  def show = nil

  # Changing the password signs out this person's other devices.
  def update
    user = Current.user
    return back(alert: "The current password isn't right") unless user.authenticate(params[:current_password].to_s)
    return back(alert: "Enter a new password") if params[:password].blank?

    if user.update(password: params[:password])
      user.sessions.where.not(id: Current.session.id).destroy_all
      back notice: "Password changed"
    else
      back alert: problems(user)
    end
  end
end
