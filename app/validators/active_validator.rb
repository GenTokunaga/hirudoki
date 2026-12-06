class ActiveValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.nil? || value.active?

    record.errors.add(attribute, :inactive)
  end
end
