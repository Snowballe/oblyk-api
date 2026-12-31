# frozen_string_literal: true

class Organization < ApplicationRecord
  include StripTagable
  include Slugable
  include Emailable

  mattr_accessor :current, instance_accessor: false

  has_many :organization_users, dependent: :destroy
  has_many :users, through: :organization_users

  API_USAGE_LIST = %w[study personal commercial institutional ecosystem].freeze

  validates :name, :email, :api_usage_type, presence: true
  validates :name, uniqueness: { case_sensitive: false }, on: :create
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :api_usage_type, inclusion: { in: API_USAGE_LIST }

  after_create :send_email_notification

  # A new organization has no API access token until a super admin approves it
  scope :pending, -> { where(api_access_token: nil) }

  def app_path
    "/organizations/#{id}/#{slug_name}"
  end

  def approved?
    api_access_token.present?
  end

  def approve!
    return if approved?

    update!(api_access_token: self.class.generate_unique_secure_token)
  end

  def refresh_api_access_token!
    return false unless approved?

    update!(api_access_token: self.class.generate_unique_secure_token)
  end

  def app_path_with_domain
    "#{ENV.fetch('OBLYK_APP_URL', nil)}#{app_path}"
  end

  def summary_to_json
    {
      id: id,
      name: name,
      app_path: app_path,
      slug_name: slug_name,
      api_usage_type: api_usage_type,
      approved: approved?,
      phone: phone,
      email: email,
      address: address,
      city: city,
      zipcode: zipcode,
      website: website,
      company_registration_number: company_registration_number
    }
  end

  def detail_to_json
    summary_to_json.merge(
      {
        organization_users: organization_users.map { |organization_user| { id: organization_user.id, user: organization_user.user.summary_to_json(with_avatar: false) } },
        history: {
          created_at: created_at,
          updated_at: updated_at
        }
      }
    )
  end

  private

  def send_email_notification
    OrganizationMailer.with(
      organization_id: id,
      name: name,
      email: email,
      api_usage_type: api_usage_type
    ).new_organization.deliver_later
  end
end
