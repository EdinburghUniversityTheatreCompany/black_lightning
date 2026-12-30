class MakeAttachmentNamesUnique < ActiveRecord::Migration[8.1]
  # Production's pairs of one name (2026-12-30). The old name opened the lower id, and still does.
  RENAMES = [
    { id: 1100, kept: 1096, to: "wasted banner photoshop" },
    { id: 1224, kept: 1223, to: "DMX Plan Comic strip" },
    { id: 1776, kept: 1775, to: "Fundraiser banner" }
  ].freeze

  def up
    # A new name already in use is skipped, and add_index then stops on the pair left over.
    RENAMES.each do |rename|
      name = quote(rename[:to])
      safety_assured { execute <<~SQL.squish }
        UPDATE attachments twin
        JOIN attachments kept ON kept.id = #{rename[:kept]} AND kept.name = twin.name
        LEFT JOIN attachments taken ON taken.name = #{name}
        SET twin.name = #{name}
        WHERE twin.id = #{rename[:id]} AND taken.id IS NULL
      SQL
    end

    add_index :attachments, :name, unique: true, if_not_exists: true
  end

  # The three attachments keep their new names, which anyone may have linked to since.
  def down
    remove_index :attachments, :name, if_exists: true
  end
end
