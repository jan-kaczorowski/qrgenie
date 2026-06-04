class AnalyticsBuilder
  def initialize(scans_scope, range_days)
    @scans = scans_scope
    @range_days = range_days
  end

  def build
    all_scans = @scans.to_a
    total = all_scans.size
    mobile_count = all_scans.count { |s| s.device_type == "mobile" }
    mobile_pct = total > 0 ? (mobile_count.to_f / total * 100).round(1) : 0

    # Unique scans (approximate — count distinct referrer+device combos as proxy)
    unique_scans = all_scans.map { |s| "#{s.country}-#{s.device_type}-#{s.os}" }.uniq.size

    {
      totals: {
        scans: total,
        unique_scans: unique_scans,
        mobile_pct: mobile_pct
      },
      series: build_series(all_scans),
      top_countries: build_countries(all_scans),
      devices: build_devices(all_scans),
      top_codes: build_top_codes,
      campaigns: build_campaigns
    }
  end

  private

  def build_series(scans)
    by_date = scans.group_by { |s| s.scanned_at.to_date.to_s }
    (@range_days - 1).downto(0).map do |i|
      date = i.days.ago.to_date.to_s
      { date: date, scans: (by_date[date] || []).size }
    end
  end

  def build_countries(scans)
    total = scans.size
    return [] if total.zero?

    grouped = scans.group_by { |s| s.country.presence || "Unknown" }
    sorted = grouped.sort_by { |_, v| -v.size }.first(5)
    sorted.map do |name, arr|
      pct = (arr.size.to_f / total * 100).round(1)
      { name: name, scans: arr.size, pct: pct }
    end
  end

  def build_devices(scans)
    total = scans.size
    return [] if total.zero?

    grouped = scans.group_by { |s| s.device_type.presence || "unknown" }
    %w[mobile tablet desktop].map do |type|
      count = (grouped[type] || []).size
      pct = (count.to_f / total * 100).round(1)
      { type: type, pct: pct }
    end
  end

  def build_top_codes
    # Only relevant for global analytics scope
    return [] unless @scans.respond_to?(:group)

    @scans.joins(:qr_code)
          .group("qr_codes.id", "qr_codes.name")
          .order("count_all DESC")
          .limit(5)
          .count
          .map { |(id, name), count| { id: id, name: name, scans: count } }
  rescue
    []
  end

  def build_campaigns
    return [] unless @scans.respond_to?(:group)

    @scans.joins(qr_code: :campaign)
          .group("campaigns.id", "campaigns.name")
          .order("count_all DESC")
          .limit(5)
          .count
          .map { |(id, name), count| { id: id, name: name, scans: count } }
  rescue
    []
  end
end
