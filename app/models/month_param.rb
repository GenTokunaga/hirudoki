module MonthParam
  FORMAT = /\A(\d{4})-(0[1-9]|1[0-2])\z/

  def self.parse(text, fallback:)
    year, month = text.to_s.match(FORMAT)&.captures
    return fallback.beginning_of_month if year.nil?

    Date.new(year.to_i, month.to_i)
  end

  def self.format(date)
    date.strftime('%Y-%m')
  end
end
