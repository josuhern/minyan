class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # PostgreSQL cannot store a NUL byte in text, and raises on one. A text attribute that would save
  # one is refused like any other invalid value, before the database sees it.
  validate :text_without_null_characters

  private
    def text_without_null_characters
      changes_to_save.each do |attribute, (_, value)|
        errors.add(attribute, "cannot contain a null character") if value.is_a?(String) && value.include?("\0")
      end
    end
end
