describe MonthParam do
  describe '.parse' do
    it '「年-月」の形式なら、その月の1日を返すこと' do
      expect(MonthParam.parse('2026-12', fallback: Date.new(2026, 11, 15))).to eq Date.new(2026, 12, 1)
    end

    it '存在しない月なら、fallbackの月の1日を返すこと' do
      expect(MonthParam.parse('2026-13', fallback: Date.new(2026, 11, 15))).to eq Date.new(2026, 11, 1)
    end

    it '形式が違えば、fallbackの月の1日を返すこと' do
      expect(MonthParam.parse('2026/12', fallback: Date.new(2026, 11, 15))).to eq Date.new(2026, 11, 1)
    end

    it '指定がなければ、fallbackの月の1日を返すこと' do
      expect(MonthParam.parse(nil, fallback: Date.new(2026, 11, 15))).to eq Date.new(2026, 11, 1)
    end
  end

  describe '.format' do
    it '「年-月」の形式の文字列を返すこと' do
      expect(MonthParam.format(Date.new(2026, 3, 15))).to eq '2026-03'
    end
  end
end
