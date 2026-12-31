# frozen_string_literal: true

require "test_helper"

module Api
  module V1
    class OrganizationAdministrationsControllerTest < ActionDispatch::IntegrationTest
      include ActionMailer::TestHelper

      setup do
        @pending = organizations(:pending_orga)
        @approved = organizations(:oblyk_orga)
        @admin_headers = api_headers(user: :super_admin_user)
        @user_headers = api_headers(user: :normal_user)
      end

      test "should list pending organizations only" do
        get requested_api_v1_organization_administrations_url, headers: @admin_headers

        assert_response :success
        ids = response.parsed_body.pluck("id")

        assert_includes ids, @pending.id
        assert_not_includes ids, @approved.id
        assert_includes response.parsed_body.first.keys, "organization_users"
      end

      test "should approve a pending organization and email it" do
        assert_enqueued_emails 1 do
          put accept_request_api_v1_organization_administrations_url, params: { id: @pending.id }, headers: @admin_headers, as: :json
        end

        assert_response :no_content
        assert_predicate @pending.reload, :approved?
      end

      test "should not approve an organization twice" do
        old_token = @approved.api_access_token
        put accept_request_api_v1_organization_administrations_url, params: { id: @approved.id }, headers: @admin_headers, as: :json

        assert_response :not_found
        assert_equal old_token, @approved.reload.api_access_token
      end

      test "should refuse a pending organization" do
        assert_difference({ "Organization.count" => -1, "OrganizationUser.count" => -1 }) do
          delete delete_request_api_v1_organization_administrations_url, params: { id: @pending.id }, headers: @admin_headers, as: :json
        end

        assert_response :no_content
      end

      test "should not refuse an approved organization" do
        assert_no_difference("Organization.count") do
          delete delete_request_api_v1_organization_administrations_url, params: { id: @approved.id }, headers: @admin_headers, as: :json
        end

        assert_response :not_found
      end

      test "should be forbidden to a user who is not super admin" do
        get requested_api_v1_organization_administrations_url, headers: @user_headers

        assert_response :forbidden

        put accept_request_api_v1_organization_administrations_url, params: { id: @pending.id }, headers: @user_headers, as: :json

        assert_response :forbidden
        assert_not @pending.reload.approved?
      end

      test "should be unauthorized without session" do
        get requested_api_v1_organization_administrations_url, headers: api_access_token_headers

        assert_response :unauthorized
      end
    end
  end
end
