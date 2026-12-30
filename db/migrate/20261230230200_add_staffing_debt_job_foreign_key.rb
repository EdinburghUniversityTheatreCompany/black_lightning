class AddStaffingDebtJobForeignKey < ActiveRecord::Migration[8.1]
  # Production's debts still marked normal, each naming a job that no longer exists (2026-12-30).
  DEBT_JOBS = { 971 => 1844, 1073 => 1957, 1175 => 2073 }.freeze
  NORMAL = 0
  EXPIRED = 3

  def up
    return if foreign_key_exists?(:admin_staffing_debts, column: :admin_staffing_job_id)

    DEBT_JOBS.each do |debt_id, job_id|
      safety_assured { execute <<~SQL.squish }
        UPDATE admin_staffing_debts debt LEFT JOIN admin_staffing_jobs job ON job.id = debt.admin_staffing_job_id
        SET debt.admin_staffing_job_id = NULL, debt.state = #{EXPIRED}
        WHERE debt.id = #{debt_id} AND debt.admin_staffing_job_id = #{job_id} AND debt.state = #{NORMAL} AND job.id IS NULL
      SQL
    end

    orphans = select_value(<<~SQL.squish).to_i
      SELECT COUNT(*) FROM admin_staffing_debts debt LEFT JOIN admin_staffing_jobs job ON job.id = debt.admin_staffing_job_id
      WHERE debt.admin_staffing_job_id IS NOT NULL AND job.id IS NULL
    SQL
    raise "#{orphans} admin_staffing_debts rows name a job that does not exist: fix them first" if orphans.positive?

    # Skipping the checks avoids copying the table; the count above did that check.
    safety_assured do
      execute "SET SESSION foreign_key_checks = 0"
      add_foreign_key :admin_staffing_debts, :admin_staffing_jobs, column: :admin_staffing_job_id, on_delete: :nullify
    ensure
      execute "SET SESSION foreign_key_checks = 1"
    end
  end

  # The three debts stay expired with no job: the jobs they named are gone.
  def down
    remove_foreign_key :admin_staffing_debts, column: :admin_staffing_job_id, if_exists: true
  end
end
