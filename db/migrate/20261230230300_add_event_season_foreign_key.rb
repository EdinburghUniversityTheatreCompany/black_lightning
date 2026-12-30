class AddEventSeasonForeignKey < ActiveRecord::Migration[8.1]
  def up
    return if foreign_key_exists?(:events, column: :season_id)

    # Production's one event naming a season that no longer exists (2026-12-30).
    safety_assured { execute <<~SQL.squish }
      UPDATE events event LEFT JOIN events season ON season.id = event.season_id
      SET event.season_id = NULL
      WHERE event.id = 53 AND event.season_id = 882 AND season.id IS NULL
    SQL

    orphans = select_value(<<~SQL.squish).to_i
      SELECT COUNT(*) FROM events event LEFT JOIN events season ON season.id = event.season_id
      WHERE event.season_id IS NOT NULL AND season.id IS NULL
    SQL
    raise "#{orphans} events name a season that does not exist: fix them first" if orphans.positive?

    # Skipping the checks avoids copying the table; the count above did that check.
    safety_assured do
      execute "SET SESSION foreign_key_checks = 0"
      add_foreign_key :events, :events, column: :season_id, on_delete: :nullify
    ensure
      execute "SET SESSION foreign_key_checks = 1"
    end
  end

  # Event 53 keeps no season: season 882 is gone.
  def down
    remove_foreign_key :events, column: :season_id, if_exists: true
  end
end
