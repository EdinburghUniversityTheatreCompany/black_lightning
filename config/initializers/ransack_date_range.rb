# MySQL refuses a year past 9999 as a DATE or DATETIME, a 500 on every Ransack search. Here, not on
# params[:q]: only the cast knows which values are dates, wherever they sit in the query. A nil
# cast drops the condition. 9999 is out too, as a time zone can push its last hours into 10000.
module RansackDateRange
  def cast(type)
    result = super
    return result unless result.acts_like?(:date) || result.acts_like?(:time)

    result if result.year.between?(1, 9998)
  end
end

Ransack::Nodes::Value.prepend(RansackDateRange)
