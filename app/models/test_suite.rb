class TestSuite < ApplicationRecord
  include Redmine::SafeAttributes

  belongs_to :project
  belongs_to :parent, class_name: 'TestSuite', optional: true, counter_cache: false
  has_many :children, class_name: 'TestSuite', foreign_key: :parent_id, dependent: :nullify
  has_many :test_cases, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 },
                   uniqueness: { scope: :project_id, case_sensitive: false }
  validates :project, presence: true
  validate :parent_belongs_to_same_project
  validate :parent_is_not_a_descendant

  scope :ordered, -> { order(:position, :name) }
  scope :roots, -> { where(:parent_id => nil).order(:position, :name) }

  safe_attributes "project_id", "parent_id", "name", "description", "position"

  before_validation :assign_position, on: :create

  def ancestors
    node = parent
    list = []
    while node
      list << node
      node = node.parent
    end
    list
  end

  def descendant_ids
    ids = children.pluck(:id)
    ids + TestSuite.where(:parent_id => ids).pluck(:id) if ids.any?
    ids
  end

  def to_s
    ancestors.reverse.push(self).map(&:name).join(' / ')
  end

  private

  def assign_position
    return if position.present? && position.to_i.positive? || project.nil?

    self.position = (TestSuite.where(:project_id => project_id).maximum(:position) || 0) + 1
  end

  def parent_belongs_to_same_project
    return if parent.nil?
    return if parent.project_id == project_id

    errors.add(:parent, :invalid)
  end

  def parent_is_not_a_descendant
    return if parent.nil? || new_record?

    errors.add(:parent, :invalid) if parent.id == id || parent.ancestors.map(&:id).include?(id)
  end
end
