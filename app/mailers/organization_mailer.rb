# frozen_string_literal: true

class OrganizationMailer < ApplicationMailer
  def new_organization
    @organization_id = params[:organization_id]
    @name = params[:name]
    @email = params[:email]
    @api_usage_type = params[:api_usage_type]
    subject = t("mailer.organization.new_organization.title", organization_id: @organization_id)
    if use_send_in_blue?
      send_with_send_in_blue(ENV.fetch("SEND_IN_BLUE_REPLY_EMAIL", nil), subject, "organization_mailer/new_organization")
    else
      mail(to: ENV.fetch("SMTP_USER_NAME", nil), subject: t("mailer.organization.new_organization.title", organization_id: @organization_id))
    end
  end

  def approved_organization
    @organization = params[:organization]
    subject = t("mailer.organization.approved_organization.title", name: @organization.name)
    if use_send_in_blue?
      send_with_send_in_blue(@organization.email, subject, "organization_mailer/approved_organization")
    else
      mail(to: @organization.email, subject: subject)
    end
  end
end
