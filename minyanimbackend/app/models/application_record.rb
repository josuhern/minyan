class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # PostgreSQL cannot store a NUL byte in text, and raises on one. A text attribute that would save
  # one is refused like any other invalid value, before the database sees it.
  validate :text_without_null_characters

  # `validates :name, uniqueness: true` in a model finds this validator before Active Record's. A
  # uniqueness validation queries the database with the value, which raises on a NUL byte; such a
  # value already has the error above, so it is not checked again.
  class UniquenessValidator < ActiveRecord::Validations::UniquenessValidator
    def validate_each(record, attribute, value)
      return if value.is_a?(String) && value.include?("\0")

      super
    end
  end

  private
    def text_without_null_characters
      changes_to_save.each do |attribute, (_, value)|
        errors.add(attribute, "cannot contain a null character") if value.is_a?(String) && value.include?("\0")
      end
    end
end
