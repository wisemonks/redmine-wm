# frozen_string_literal: true

require_dependency 'time_entry_query'

module TimeEntryQueryPatch
  def self.included(base)
    base.class_eval do
      self.available_columns << QueryAssociationColumn.new(:issue, :estimated_hours, 
        :caption => :field_estimated_hours, 
        :sortable => "#{Issue.table_name}.estimated_hours",
        :totalable => true)
      
      self.available_columns << QueryAssociationColumn.new(:issue, :private_estimated_hours,
        :caption => :field_private_estimated_hours,
        :sortable => "#{Issue.table_name}.private_estimated_hours",
        :totalable => true)
    end
  end

  def total_for_issue_estimated_hours(scope)
    total_for_issue_attribute(scope, :estimated_hours)
  end

  def total_for_issue_private_estimated_hours(scope)
    total_for_issue_attribute(scope, :private_estimated_hours)
  end

  private

  def total_with_scope(column, scope)
    if column.is_a?(QueryAssociationColumn)
      total_method = "total_for_#{column.name.to_s.tr('.', '_')}"
      return send(total_method, scope) if respond_to?(total_method, true)
    end

    super
  end

  def total_for_issue_attribute(scope, attribute)
    map_total(scope.sum("#{Issue.table_name}.#{attribute}")) {|t| t.to_f.round(2)}
  end
end
