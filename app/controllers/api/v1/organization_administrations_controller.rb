# frozen_string_literal: true

module Api
  module V1
    class OrganizationAdministrationsController < ApiController
      before_action :protected_by_session
      before_action :protected_by_super_admin
      before_action :set_organization, only: %i[accept_request delete_request]

      def requested
        organizations = Organization.pending
                                    .includes(organization_users: :user)
                                    .order(created_at: :desc)
        render json: organizations.map(&:detail_to_json), status: :ok
      end

      def accept_request
        @organization.approve!
        OrganizationMailer.with(organization: @organization)
                          .approved_organization
                          .deliver_later
        head :no_content
      end

      def delete_request
        @organization.destroy
        head :no_content
      end

      private

      def set_organization
        @organization = Organization.pending.find params[:id]
      end
    end
  end
end
