# frozen_string_literal: true

require "test_helper"

class OrganizationTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    @organization = organizations(:oblyk_orga)
  end

  test "valid organization" do
    assert_predicate @organization, :valid?
  end

  test "invalid without name" do
    @organization.name = nil

    assert_not @organization.valid?
    assert_predicate @organization.errors[:name], :present?
  end

  test "invalid without email" do
    @organization.email = nil

    assert_not @organization.valid?
    assert_predicate @organization.errors[:email], :present?
  end

  test "invalid with bad email format" do
    @organization.email = "bad-email"

    assert_not @organization.valid?
    assert_predicate @organization.errors[:email], :present?
  end

  test "invalid without api_usage_type" do
    @organization.api_usage_type = nil

    assert_not @organization.valid?
    assert_predicate @organization.errors[:api_usage_type], :present?
  end

  test "invalid with wrong api_usage_type" do
    @organization.api_usage_type = "wrong_type"

    assert_not @organization.valid?
    assert_predicate @organization.errors[:api_usage_type], :present?
  end

  test "name must be unique" do
    duplicate_organization = Organization.new(
      name: @organization.name,
      email: "other@mail.com",
      api_usage_type: "personal"
    )

    assert_not duplicate_organization.valid?
    assert_predicate duplicate_organization.errors[:name], :present?
  end

  test "has many users" do
    assert_operator @organization.users.count, :>=, 1
    assert_kind_of User, @organization.users.first
  end

  test "refresh_api_access_token! updates the token" do
    old_token = @organization.api_access_token
    @organization.refresh_api_access_token!

    assert_not_equal old_token, @organization.api_access_token
  end

  test "refresh_api_access_token! does not give a token to a pending organization" do
    pending = organizations(:pending_orga)

    assert_not pending.refresh_api_access_token!
    assert_nil pending.reload.api_access_token
  end

  test "a new organization is pending, without api access token" do
    organization = Organization.create!(name: "Pending Orga", email: "pending@orga.com", api_usage_type: "personal")

    assert_nil organization.api_access_token
    assert_not organization.approved?
    assert_includes Organization.pending, organization
  end

  test "approved organizations are not pending" do
    assert_predicate @organization, :approved?
    assert_not_includes Organization.pending, @organization
  end

  test "approve! gives an api access token" do
    pending = organizations(:pending_orga)
    pending.approve!

    assert_predicate pending.reload, :approved?
    assert_predicate pending.api_access_token, :present?
  end

  test "approve! keeps the token of an approved organization" do
    old_token = @organization.api_access_token
    @organization.approve!

    assert_equal old_token, @organization.reload.api_access_token
  end

  test "app_path_with_domain prefixes the app url" do
    ENV["OBLYK_APP_URL"] = "https://oblyk.org"

    assert_equal "https://oblyk.org#{@organization.app_path}", @organization.app_path_with_domain
  ensure
    ENV.delete("OBLYK_APP_URL")
  end

  test "summary_to_json returns expected keys" do
    summary = @organization.summary_to_json

    assert_equal @organization.id, summary[:id]
    assert_equal @organization.name, summary[:name]
    assert_includes summary.keys, :slug_name
    assert_includes summary.keys, :api_usage_type
    assert summary[:approved]
    assert_not organizations(:pending_orga).summary_to_json[:approved]
  end

  test "detail_to_json returns expected keys" do
    detail = @organization.detail_to_json

    assert_equal @organization.id, detail[:id]
    assert_includes detail.keys, :organization_users
    assert_includes detail.keys, :history
    assert_kind_of Array, detail[:organization_users]
  end

  test "sends email notification after create" do
    assert_enqueued_emails 1 do
      Organization.create!(
        name: "New Orga",
        email: "new@orga.com",
        api_usage_type: "personal"
      )
    end
  end
end
