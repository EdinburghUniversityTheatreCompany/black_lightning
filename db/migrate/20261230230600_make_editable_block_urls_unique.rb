class MakeEditableBlockUrlsUnique < ActiveRecord::Migration[8.1]
  def up
    # A unique index allows any number of NULLs but only one "". 58 rows in production on 2026-12-30.
    safety_assured { execute "UPDATE admin_editable_blocks SET url = NULL WHERE url = ''" }

    add_index :admin_editable_blocks, :url, unique: true, if_not_exists: true
  end

  # The urls stay NULL: which rows held "" is not recorded, and every reader treats both alike.
  def down
    remove_index :admin_editable_blocks, :url, if_exists: true
  end
end
