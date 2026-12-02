class TestEnvironment < ApplicationRecord
  include Redmine::SafeAttributes

  belongs_to :project
  has_many :test_cases, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 },
                   uniqueness: { scope: :project_id, case_sensitive: false }
  validates :project, presence: true

  scope :ordered, -> { order(:position, :name) }

  safe_attributes "project_id", "name", "description", "position"

  before_validation :assign_position, on: :create

  def to_s
    name
  end

  private

  def assign_position
    return if position.present? && position.to_i.positive? || project.nil?

    self.position = (TestEnvironment.where(:project_id => project_id).maximum(:position) || 0) + 1
  end
end
